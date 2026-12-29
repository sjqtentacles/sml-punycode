(* punycode.sml

   RFC 3492 Bootstring/Punycode, implemented directly from the pseudocode in
   RFC 3492 sections 6.1-6.3, with the Punycode parameter values from
   section 5. See punycode.sig for the representation choice (int list of
   Unicode code points) and the overflow-handling strategy. *)

structure Punycode :> PUNYCODE =
struct
  (* ---- Punycode parameter values (RFC 3492 section 5) ---- *)
  val base        = 36
  val tmin        = 1
  val tmax        = 26
  val skew        = 38
  val damp        = 700
  val initialBias = 72
  val initialN    = 128 (* = 0x80 *)

  (* A fixed, compiler-independent overflow bound (RFC 3492 section 6.4).
     2147483647 = 2^31-1 is MLton's native 32-bit Int.maxInt and is far
     inside Poly/ML's native 63-bit range, so overflow triggers identically
     on both compilers regardless of each compiler's actual native int
     width -- necessary for the byte-identical dual-compiler contract. *)
  val overflowBound = 2147483647

  fun isBasic cp = cp >= 0 andalso cp < 0x80

  fun isValidCp cp =
    cp >= 0 andalso cp <= 0x10FFFF
    andalso not (cp >= 0xD800 andalso cp <= 0xDFFF)

  fun digitToChar d =
    if d < 26 then chr (d + ord #"a") else chr (d - 26 + ord #"0")

  fun charToDigit c =
    if c >= #"a" andalso c <= #"z" then SOME (ord c - ord #"a")
    else if c >= #"A" andalso c <= #"Z" then SOME (ord c - ord #"A")
    else if c >= #"0" andalso c <= #"9" then SOME (ord c - ord #"0" + 26)
    else NONE

  (* RFC 3492 section 6.1 "Bias adaptation function". *)
  fun adapt (delta, numPoints, firstTime) =
    let
      val d0 = if firstTime then delta div damp else delta div 2
      val d1 = d0 + d0 div numPoints
      fun loop (d, k) =
        if d > ((base - tmin) * tmax) div 2
        then loop (d div (base - tmin), k + base)
        else k + (((base - tmin + 1) * d) div (d + skew))
    in
      loop (d1, 0)
    end

  fun findLastDelim s =
    let
      fun loop i =
        if i < 0 then NONE
        else if String.sub (s, i) = #"-" then SOME i
        else loop (i - 1)
    in
      loop (String.size s - 1)
    end

  (* RFC 3492 section 6.2 "Decoding procedure". *)
  fun decode s =
    let
      val slen = String.size s
      val (basicLen, startIdx) =
        case findLastDelim s of
          NONE => (0, 0)
        | SOME 0 => (0, 0)   (* no basic code points: "-" is not consumed *)
        | SOME i => (i, i + 1)

      fun collectBasic i acc =
        if i < 0 then SOME acc
        else
          let val cp = ord (String.sub (s, i))
          in if cp < 0x80 then collectBasic (i - 1) (cp :: acc) else NONE
          end
    in
      case collectBasic (basicLen - 1) [] of
        NONE => NONE
      | SOME basic =>
          let
            fun readDigit pos =
              if pos >= slen then NONE
              else
                case charToDigit (String.sub (s, pos)) of
                  NONE => NONE
                | SOME d => SOME (d, pos + 1)

            (* One pass of the inner "for k = base to infinity" loop,
               threading the running value i (NOT reset between outer
               iterations -- only reduced via `mod` after each one). *)
            fun innerLoop (pos, bias, k, w, i) =
              case readDigit pos of
                NONE => NONE
              | SOME (digit, pos') =>
                  if digit > (overflowBound - i) div w then NONE
                  else
                    let
                      val i' = i + digit * w
                      val t =
                        if k <= bias then tmin
                        else if k >= bias + tmax then tmax
                        else k - bias
                    in
                      if digit < t then SOME (i', pos')
                      else if w > overflowBound div (base - t) then NONE
                      else innerLoop (pos', bias, k + base, w * (base - t), i')
                    end

            fun insertAt (lst, idx, v) =
              List.take (lst, idx) @ (v :: List.drop (lst, idx))

            fun outerLoop (pos, n, i, bias, output) =
              if pos >= slen then SOME output
              else
                let
                  val oldi = i
                in
                  case innerLoop (pos, bias, base, 1, i) of
                    NONE => NONE
                  | SOME (i1, pos1) =>
                      let
                        val outLen = length output
                        val newBias = adapt (i1 - oldi, outLen + 1, oldi = 0)
                      in
                        if i1 div (outLen + 1) > overflowBound - n then NONE
                        else
                          let
                            val n1 = n + i1 div (outLen + 1)
                            val i2 = i1 mod (outLen + 1)
                          in
                            if not (isValidCp n1) then NONE
                            else
                              outerLoop
                                (pos1, n1, i2 + 1, newBias,
                                 insertAt (output, i2, n1))
                          end
                      end
                end
          in
            outerLoop (startIdx, initialN, 0, initialBias, basic)
          end
    end

  (* RFC 3492 section 6.3 "Encoding procedure". *)
  fun encode cps =
    if not (List.all isValidCp cps) then NONE
    else
      let
        val totalLen = length cps
        val basic = List.filter isBasic cps
        val b = length basic
        val initOutput =
          String.implode (map chr basic) ^ (if b > 0 then "-" else "")

        fun minNonBasicGE n =
          List.foldl
            (fn (cp, acc) =>
               if (not (isBasic cp)) andalso cp >= n then
                 case acc of
                   NONE => SOME cp
                 | SOME a => SOME (Int.min (a, cp))
               else acc)
            NONE cps

        (* Emit the base36 digit string for one delta value q. *)
        fun digitsFor (q, k, bias, acc) =
          let
            val t =
              if k <= bias then tmin
              else if k >= bias + tmax then tmax
              else k - bias
          in
            if q < t then acc ^ String.str (digitToChar q)
            else
              let
                val d = t + ((q - t) mod (base - t))
                val q' = (q - t) div (base - t)
              in
                digitsFor (q', k + base, bias, acc ^ String.str (digitToChar d))
              end
          end

        fun mainLoop (n, delta, bias, h, outAcc) =
          if h >= totalLen then SOME outAcc
          else
            case minNonBasicGE n of
              NONE => NONE (* cannot happen while h < totalLen *)
            | SOME m =>
                let
                  val addAmt = m - n
                in
                  if addAmt > (overflowBound - delta) div (h + 1) then NONE
                  else
                    let
                      val delta1 = delta + addAmt * (h + 1)
                      val n1 = m

                      fun innerFold ([], delta, h, bias, outAcc) =
                            SOME (delta, h, bias, outAcc)
                        | innerFold (c :: cs, delta, h, bias, outAcc) =
                            if c < n1 then
                              if delta >= overflowBound then NONE
                              else innerFold (cs, delta + 1, h, bias, outAcc)
                            else if c = n1 then
                              let
                                val digitsStr = digitsFor (delta, base, bias, "")
                                val newBias = adapt (delta, h + 1, h = b)
                              in
                                innerFold (cs, 0, h + 1, newBias, outAcc ^ digitsStr)
                              end
                            else innerFold (cs, delta, h, bias, outAcc)
                    in
                      case innerFold (cps, delta1, h, bias, outAcc) of
                        NONE => NONE
                      | SOME (delta2, h2, bias2, outAcc2) =>
                          if n1 >= overflowBound then NONE
                          else mainLoop (n1 + 1, delta2 + 1, bias2, h2, outAcc2)
                    end
                end
      in
        mainLoop (initialN, 0, initialBias, b, initOutput)
      end

  fun toAscii cps =
    if List.all isBasic cps then String.implode (map chr cps)
    else
      case encode cps of
        SOME s => "xn--" ^ s
      | NONE => raise Fail "Punycode.toAscii: invalid code point sequence"

  fun toUnicode s =
    if String.isPrefix "xn--" s then decode (String.extract (s, 4, NONE))
    else SOME (map ord (String.explode s))
end

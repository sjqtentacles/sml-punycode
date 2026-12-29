(* Tests for sml-punycode. Primary vectors are transcribed verbatim from
   RFC 3492 ("Punycode: A Bootstring encoding of Unicode for Internationalized
   Domain Names"), section 7.1 "Sample strings"
   (https://www.rfc-editor.org/rfc/rfc3492#section-7.1). Unicode code points
   are given in the RFC as hex u+XXXX; each is transcribed below to decimal
   with the hex value noted in a comment for cross-checking.

   Vector (I) "Russian (Cyrillic)" uses the CORRECTED Punycode string per
   IETF errata #3026 against RFC 3492 (Reported By: Mathias Bynens; status:
   Held for Document Update): the RFC text has a typo'd uppercase "D" in
   "...bgefbaDotcwatmq2g4l" that should be lowercase "d"
   (https://www.rfc-editor.org/errata/rfc3492 -- Errata ID 3026). All real
   implementations (and the RFC's own decoding/encoding pseudocode) produce
   the lowercase form. *)

structure Tests =
struct
  open Harness
  structure P = Punycode

  (* checkEq (from Harness) handles any equality type generically; used here
     for int list option / string option comparisons, which Harness has no
     dedicated formatter for. On mismatch it reports "values differ"
     (no expected/actual dump), which is fine since the suite is green. *)
  fun checkCpsOpt name (expected : int list option, actual : int list option) =
    checkEq name (expected, actual)
  fun checkStrOpt name (expected : string option, actual : string option) =
    checkEq name (expected, actual)

  (* ---- RFC 3492 section 7.1 sample strings ---- *)

  (* (A) Arabic (Egyptian) *)
  val arabicCps =
    [0x0644,0x064A,0x0647,0x0645,0x0627,0x0628,0x062A,0x0643,0x0644,
     0x0645,0x0648,0x0634,0x0639,0x0631,0x0628,0x064A,0x061F]
  val arabicPuny = "egbpdaj6bu4bxfgehfvwxn"

  (* (B) Chinese (simplified) *)
  val chineseSimpCps =
    [0x4ED6,0x4EEC,0x4E3A,0x4EC0,0x4E48,0x4E0D,0x8BF4,0x4E2D,0x6587]
  val chineseSimpPuny = "ihqwcrb4cv8a8dqg056pqjye"

  (* (D) Czech: "Pro<ccaron>prost<ecaron>nemluv<iacute><ccaron>esky" *)
  val czechCps =
    [0x0050,0x0072,0x006F,0x010D,0x0070,0x0072,0x006F,0x0073,0x0074,
     0x011B,0x006E,0x0065,0x006D,0x006C,0x0075,0x0076,0x00ED,0x010D,
     0x0065,0x0073,0x006B,0x0079]
  val czechPuny = "Proprostnemluvesky-uyb24dma41a"

  (* (I) Russian (Cyrillic) -- corrected per errata #3026, see file header *)
  val russianCps =
    [0x043F,0x043E,0x0447,0x0435,0x043C,0x0443,0x0436,0x0435,0x043E,
     0x043D,0x0438,0x043D,0x0435,0x0433,0x043E,0x0432,0x043E,0x0440,
     0x044F,0x0442,0x043F,0x043E,0x0440,0x0443,0x0441,0x0441,0x043A,
     0x0438]
  val russianPuny = "b1abfaaepdrnnbgefbadotcwatmq2g4l"

  (* (M) <amuro><namie>-with-SUPER-MONKEYS *)
  val amuroCps =
    [0x5B89,0x5BA4,0x5948,0x7F8E,0x6075,0x002D,0x0077,0x0069,0x0074,
     0x0068,0x002D,0x0053,0x0055,0x0050,0x0045,0x0052,0x002D,0x004D,
     0x004F,0x004E,0x004B,0x0045,0x0059,0x0053]
  val amuroPuny = "-with-SUPER-MONKEYS-pc58ag80a8qai00g7n9n"

  (* (S) pure ASCII: "-> $1.00 <-" (breaks normal host-name rules; RFC notes
     IDNA never Punycode-encodes a pure-ASCII label -- included here only to
     pin down the Bootstring algorithm's own trivial case: encode = input
     with a trailing "-" delimiter appended, per RFC 3492 section 6.3.) *)
  val asciiCps =
    [0x002D,0x003E,0x0020,0x0024,0x0031,0x002E,0x0030,0x0030,0x0020,
     0x003C,0x002D]
  val asciiPuny = "-> $1.00 <--"

  fun runAll () =
    let
      val () = section "encode: RFC 3492 sec 7.1 sample strings"
      val () = checkStrOpt "(A) Arabic"          (SOME arabicPuny,       P.encode arabicCps)
      val () = checkStrOpt "(B) Chinese simpl."  (SOME chineseSimpPuny,  P.encode chineseSimpCps)
      val () = checkStrOpt "(D) Czech"           (SOME czechPuny,        P.encode czechCps)
      val () = checkStrOpt "(I) Russian"         (SOME russianPuny,      P.encode russianCps)
      val () = checkStrOpt "(M) amuro/namie"     (SOME amuroPuny,        P.encode amuroCps)
      val () = checkStrOpt "(S) pure ASCII"      (SOME asciiPuny,        P.encode asciiCps)

      val () = section "decode: RFC 3492 sec 7.1 sample strings"
      val () = checkCpsOpt "(A) Arabic"          (SOME arabicCps,       P.decode arabicPuny)
      val () = checkCpsOpt "(B) Chinese simpl."  (SOME chineseSimpCps,  P.decode chineseSimpPuny)
      val () = checkCpsOpt "(D) Czech"           (SOME czechCps,        P.decode czechPuny)
      val () = checkCpsOpt "(I) Russian"         (SOME russianCps,      P.decode russianPuny)
      val () = checkCpsOpt "(M) amuro/namie"     (SOME amuroCps,        P.decode amuroPuny)
      val () = checkCpsOpt "(S) pure ASCII"      (SOME asciiCps,        P.decode asciiPuny)

      val () = section "round trip: encode(decode(x)) = x and decode(encode(x)) = x"
      fun roundTrip name (cps, puny) =
        let
          val () = checkStrOpt (name ^ ": encode(decode(puny)) = puny")
                     (SOME puny, case P.decode puny of NONE => NONE | SOME cs => P.encode cs)
          val () = checkCpsOpt (name ^ ": decode(encode(cps)) = cps")
                     (SOME cps, case P.encode cps of NONE => NONE | SOME s => P.decode s)
        in () end
      val () = roundTrip "(A) Arabic"         (arabicCps, arabicPuny)
      val () = roundTrip "(B) Chinese simpl." (chineseSimpCps, chineseSimpPuny)
      val () = roundTrip "(D) Czech"          (czechCps, czechPuny)
      val () = roundTrip "(I) Russian"        (russianCps, russianPuny)
      val () = roundTrip "(M) amuro/namie"    (amuroCps, amuroPuny)
      val () = roundTrip "(S) pure ASCII"     (asciiCps, asciiPuny)

      val () = section "decode: accepts mixed-case base36 digits (RFC 3492 sec 5)"
      (* Same as (D) Czech, but with the extended/digit part (after the last
         "-") upper-cased; the basic-code-point literal prefix "Proprost..."
         must NOT be case-folded, only the digit characters carry case-
         insensitive digit-values. *)
      val () = checkCpsOpt "uppercased digit part decodes the same"
                 (SOME czechCps, P.decode "Proprostnemluvesky-UYB24DMA41A")
      val () = checkCpsOpt "mixed-case digit part decodes the same"
                 (SOME czechCps, P.decode "Proprostnemluvesky-uYb24DmA41a")

      val () = section "encode: invalid code points -> NONE"
      val () = checkStrOpt "negative code point"     (NONE, P.encode [~1])
      val () = checkStrOpt "beyond U+10FFFF"          (NONE, P.encode [0x110000])
      val () = checkStrOpt "surrogate U+D800"         (NONE, P.encode [0xD800])
      val () = checkStrOpt "surrogate U+DFFF"         (NONE, P.encode [0xDFFF])
      val () = check "valid boundary U+10FFFF encodes"
                 (case P.encode [0x10FFFF] of SOME _ => true | NONE => false)
      val () = check "valid boundary U+D7FF encodes"
                 (case P.encode [0xD7FF] of SOME _ => true | NONE => false)
      val () = checkCpsOpt "U+10FFFF round-trips"
                 (SOME [0x10FFFF], case P.encode [0x10FFFF] of NONE => NONE | SOME s => P.decode s)
      val () = checkCpsOpt "U+D7FF round-trips"
                 (SOME [0xD7FF], case P.encode [0xD7FF] of NONE => NONE | SOME s => P.decode s)

      val () = section "decode: malformed input -> NONE"
      val () = checkCpsOpt "space is not a base36 digit"  (NONE, P.decode "ab cd")
      val () = checkCpsOpt "truncated variable-length integer"
                 (NONE, P.decode "-k")
                 (* fails on the "-" already: with no basic code points before
                    it, it is not consumed as a delimiter (see below). *)

      val () = checkCpsOpt "truncated integer without a leading '-'" (NONE, P.decode "k")
                 (* single digit 'k' (value 10) with initial bias 72: at
                    k=36<=bias so t=tmin=1, and 10 is not < 1, so the decoder
                    expects another digit that never comes -- RFC 3492
                    sec 6.2 "fail if there was none to consume". *)

      val () = section "decode: result is always re-encodable"
      val () = checkCpsOpt "surrogate U+D800 -> NONE" (NONE, P.decode "ib9b")
      val () = checkCpsOpt "\"a\" then surrogate U+D800 -> NONE" (NONE, P.decode "a-rc4g")
      val () = check "every code point around the surrogate range decodes iff it encodes"
                 (List.all (fn cp => (case P.encode [cp] of
                                        NONE => false
                                      | SOME s => P.decode s = SOME [cp]))
                    [0xD7FE, 0xD7FF, 0xE000, 0xE001])

      val () = section "decode: a leading '-' that is the last '-' is no delimiter"
      val () = checkCpsOpt "\"-\" -> NONE" (NONE, P.decode "-")
      val () = checkCpsOpt "\"-\" ^ sample (A) -> NONE" (NONE, P.decode ("-" ^ arabicPuny))
      val () = checkCpsOpt "\"--\" is the encoding of \"-\"" (SOME [0x2D], P.decode "--")
      val () = checkStrOpt "\"-\" encodes to \"--\"" (SOME "--", P.encode [0x2D])

      val () = section "encode: trivial pure-ASCII cases"
      val () = checkStrOpt "empty input"     (SOME "",    P.encode [])
      val () = checkStrOpt "\"abc\" (all basic)" (SOME "abc-", P.encode [97,98,99])
      val () = checkCpsOpt "decode \"abc-\" back" (SOME [97,98,99], P.decode "abc-")
      val () = checkCpsOpt "decode \"\" back"     (SOME [], P.decode "")

      val () = section "toAscii / toUnicode (mechanical IDNA wrapper)"
      val () = checkString "pure-ASCII label passes through unchanged (no xn--, no trailing -)"
                 ("abc", P.toAscii [97,98,99])
      val () = checkCpsOpt "toUnicode of plain ASCII label (no xn-- prefix)"
                 (SOME [97,98,99], P.toUnicode "abc")
      val () = checkString "toAscii Arabic gets xn-- prefix"
                 ("xn--" ^ arabicPuny, P.toAscii arabicCps)
      val () = checkCpsOpt "toUnicode of xn-- Arabic label round-trips"
                 (SOME arabicCps, P.toUnicode ("xn--" ^ arabicPuny))
      val () = checkString "toAscii Czech (mixed basic+non-basic) gets xn-- prefix"
                 ("xn--" ^ czechPuny, P.toAscii czechCps)
      val () = checkCpsOpt "toUnicode of xn-- Czech label round-trips"
                 (SOME czechCps, P.toUnicode ("xn--" ^ czechPuny))
      fun fails cps = (ignore (P.toAscii cps); false) handle Fail _ => true | _ => false
      val () = check "toAscii of a negative code point raises Fail" (fails [~1])
      val () = check "toAscii of a negative code point among ASCII raises Fail" (fails [97, ~1, 98])
      val () = check "toAscii of a surrogate raises Fail" (fails [0xD800])
      val () = checkString "toAscii of U+0000 and U+007F passes through"
                 ("\000\127", P.toAscii [0, 0x7F])
      val () = checkCpsOpt "toUnicode: malformed xn-- payload -> NONE"
                 (NONE, P.toUnicode "xn--ab cd")
    in
      Harness.run ()
    end

  val run = runAll
end

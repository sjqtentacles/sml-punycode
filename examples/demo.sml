(* demo.sml - encode/decode a few of RFC 3492's own sample strings, and walk
   through the toAscii/toUnicode IDNA-label wrapper. Deterministic: identical
   output on every run and both compilers. *)

structure P = Punycode

fun cpsToString cps = "[" ^ String.concatWith "," (List.map Int.toString cps) ^ "]"

fun showOptStr NONE = "NONE"
  | showOptStr (SOME s) = "\"" ^ s ^ "\""

fun showOptCps NONE = "NONE"
  | showOptCps (SOME cps) = cpsToString cps

(* (A) Arabic (Egyptian), RFC 3492 sec 7.1 sample (A) *)
val arabicCps =
  [0x0644,0x064A,0x0647,0x0645,0x0627,0x0628,0x062A,0x0643,0x0644,
   0x0645,0x0648,0x0634,0x0639,0x0631,0x0628,0x064A,0x061F]

(* (D) Czech, RFC 3492 sec 7.1 sample (D) *)
val czechCps =
  [0x0050,0x0072,0x006F,0x010D,0x0070,0x0072,0x006F,0x0073,0x0074,
   0x011B,0x006E,0x0065,0x006D,0x006C,0x0075,0x0076,0x00ED,0x010D,
   0x0065,0x0073,0x006B,0x0079]

(* (M) <amuro><namie>-with-SUPER-MONKEYS, RFC 3492 sec 7.1 sample (M) *)
val amuroCps =
  [0x5B89,0x5BA4,0x5948,0x7F8E,0x6075,0x002D,0x0077,0x0069,0x0074,
   0x0068,0x002D,0x0053,0x0055,0x0050,0x0045,0x0052,0x002D,0x004D,
   0x004F,0x004E,0x004B,0x0045,0x0059,0x0053]

val () = print "Punycode encode/decode (RFC 3492 sec 7.1 sample strings):\n"

val arabicPuny = P.encode arabicCps
val () = print ("  (A) Arabic  encode -> " ^ showOptStr arabicPuny ^ "\n")
val () = print ("             decode <- "
                ^ showOptCps (case arabicPuny of NONE => NONE | SOME s => P.decode s)
                ^ "\n")

val czechPuny = P.encode czechCps
val () = print ("  (D) Czech   encode -> " ^ showOptStr czechPuny ^ "\n")
val () = print ("             decode <- "
                ^ showOptCps (case czechPuny of NONE => NONE | SOME s => P.decode s)
                ^ "\n")

val amuroPuny = P.encode amuroCps
val () = print ("  (M) amuro   encode -> " ^ showOptStr amuroPuny ^ "\n")
val () = print ("             decode <- "
                ^ showOptCps (case amuroPuny of NONE => NONE | SOME s => P.decode s)
                ^ "\n")

val () = print "\nIDNA-style label wrapper (toAscii / toUnicode):\n"
val () = print ("  toAscii pure-ASCII \"cafe\"    = \""
                ^ P.toAscii [99,97,102,101] ^ "\" (unchanged, no xn--)\n")
val () = print ("  toAscii Arabic label         = \"" ^ P.toAscii arabicCps ^ "\"\n")
val () = print ("  toUnicode of that label       = "
                ^ showOptCps (P.toUnicode (P.toAscii arabicCps)) ^ "\n")
val () = print ("  toAscii Czech label           = \"" ^ P.toAscii czechCps ^ "\"\n")
val () = print ("  toUnicode of that label       = "
                ^ showOptCps (P.toUnicode (P.toAscii czechCps)) ^ "\n")

(* punycode.sig

   Punycode (RFC 3492, "Punycode: A Bootstring encoding of Unicode for
   Internationalized Domain Names") in pure Standard ML, plus a thin,
   mechanical IDNA-style ToASCII/ToUnicode label wrapper.

   Representation choice: Unicode text is represented as `int list`, one
   element per Unicode *code point* (not UTF-16 code unit, not UTF-8 byte).
   SML's `string`/`char` are byte sequences, not code-point sequences, so an
   SML `string` cannot directly hold arbitrary Unicode text; `int list` sides
   steps that by requiring the caller to have already decoded their input
   (e.g. from UTF-8) into a list of code points before calling `encode`, and
   to re-encode the list `decode`/`toUnicode` return back into whatever
   external representation they need. UTF-8 decoding itself is out of scope
   for this library. `toAscii`/`toUnicode` still take/return plain SML
   `string` where the Bootstring/base36 payload itself is guaranteed pure
   ASCII by construction (the whole point of Punycode).

   `encode`/`decode` implement RFC 3492 section 6.2 ("Decoding procedure")
   and 6.3 ("Encoding procedure") precisely, with the Punycode parameter
   values from section 5 (base=36, tmin=1, tmax=26, skew=38, damp=700,
   initial_bias=72, initial_n=128). They operate on the Bootstring/Punycode
   string itself, WITHOUT the "xn--" ACE prefix.

   Overflow handling (RFC 3492 section 6.4): all internal delta/weight
   arithmetic is checked against a fixed 32-bit-safe bound (0x7FFFFFFF, many
   times the RFC's own "26-bit deltas suffice for valid IDNA labels"
   headroom) so behavior is identical on MLton (32-bit default int) and
   Poly/ML (63-bit default int) instead of depending on each compiler's
   native Int.maxInt. `encode`/`decode` return NONE rather than raising on
   overflow or malformed/invalid input.

   `toAscii`/`toUnicode` are a deliberately thin, mechanical wrapper, NOT a
   full IDNA (RFC 3490/5891) implementation: there is no Nameprep/IDNA2008
   mapping, no bidi rule checking, and no label-length (63 octet) enforcement.
   `toAscii` passes a pure-ASCII label through unchanged; otherwise it
   Punycode-encodes and prepends "xn--". `toUnicode` strips a literal "xn--"
   prefix (case-sensitive; real IDNA compares it case-insensitively) and
   Punycode-decodes the remainder, or passes the label through unchanged
   (verbatim as code points) if it has no "xn--" prefix. *)

signature PUNYCODE =
sig
  (* Punycode-encode a list of Unicode code points into the Bootstring/
     base36 ASCII payload (no "xn--" prefix). NONE if any code point is
     negative, exceeds U+10FFFF, falls in the UTF-16 surrogate range
     U+D800..U+DFFF, or if RFC 3492 section 6.4 overflow is detected. A
     pure-ASCII (all code points < 0x80) input encodes to itself with a
     single "-" delimiter appended (RFC 3492 section 7.1, sample (S)) --
     this is the Bootstring algorithm's own trivial case, distinct from
     IDNA's "don't touch pure-ASCII labels at all" policy implemented by
     toAscii below. *)
  val encode : int list -> string option

  (* Punycode-decode a Bootstring/base36 ASCII payload (no "xn--" prefix)
     back into Unicode code points. NONE if the string contains a
     non-ASCII/invalid digit character in the extended part, is truncated,
     overflows per RFC 3492 section 6.4, or yields a code point `encode`
     would refuse (above U+10FFFF or a surrogate). A "-" at index 0 that is
     the last one is an invalid digit, not a delimiter: RFC 3492 section 6.2
     consumes the delimiter only after at least one basic code point. Accepts
     mixed-case base36 digits in the extended part per the RFC's decoder
     requirement. *)
  val decode : string -> int list option

  (* Full (mechanical) IDNA-label ToASCII: if every code point is already
     ASCII (< 0x80), returned unchanged; otherwise Punycode-`encode`d and
     prefixed with "xn--". Raises Fail if `encode` would return NONE (an
     invalid code point sequence); see `encode` above for exactly when
     that happens. *)
  val toAscii : int list -> string

  (* Full (mechanical) IDNA-label ToUnicode: if `s` starts with the literal
     ACE prefix "xn--", `decode`s the remainder (NONE propagated on
     malformed input); otherwise returns `s`'s characters unchanged as code
     points (SOME (map ord (explode s))). *)
  val toUnicode : string -> int list option
end

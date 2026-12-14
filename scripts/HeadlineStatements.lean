import SlhDsa

/-!
# Headline statement freeze

Each `example` restates a headline theorem of `SlhDsa` and proves it by the theorem itself.
If a pull request changes what a headline theorem claims, this file stops compiling, and the
edit to it is where reviewers see the change of claim. CI runs
`lake env lean scripts/HeadlineStatements.lean`. List each theorem of `docs/API_SURFACE.md`
here as it is proved.
-/

open SLHDSA SlhDsa

example (set : ParamSet) :
    set.params.publicKeyBytes = set.expectedSizes.publicKey ∧
    set.params.secretKeyBytes = set.expectedSizes.secretKey ∧
    set.params.signatureBytes = set.expectedSizes.signature :=
  ParamSet.sizes set

example (set : ParamSet) : ParamSet.ofName? set.name = some set :=
  ParamSet.ofName?_name set

example (set : ParamSet) (framing : Framing) (skSeed skPrf pkSeed : List Byte)
    (message : List Byte) (optRand : Option (List Byte)) (encoded : List Byte)
    (hEncode : framing.encode message = .ok encoded) :
    ∃ signature, sign set framing (keygen set skSeed skPrf pkSeed).2 message optRand =
        .ok signature ∧
      verify set framing (keygen set skSeed skPrf pkSeed).1 message signature = true :=
  verify_sign set framing skSeed skPrf pkSeed message optRand encoded hEncode

example (set : ParamSet) (framing : Framing) (sk pk : List Byte)
    (message signature : List Byte) (optRand : Option (List Byte)) (e : String)
    (hEncode : framing.encode message = .error e) :
    (sign set framing sk message optRand).toBool = false ∧
      verify set framing pk message signature = false :=
  sign_verify_of_encode_error set framing sk pk message signature optRand e hEncode

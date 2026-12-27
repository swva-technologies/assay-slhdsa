/-
Copyright (c) 2026 swva-technologies. All rights reserved.
Released under the MIT license as described in the file LICENSE.
-/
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

section Security

open OracleComp SignatureAlg SLHDSA.Concrete SLHDSA.Security
open scoped ENNReal

example (set : ParamSet) (hShake : set.hashFamily = .shake) (ctx : PureContext)
    (optRand : PublicKeyCore (shakeCore set.validatedParams) →
      ProbComp (shakeCore set.validatedParams).Y)
    (pkSeedDist : ProbComp (shakeCore set.validatedParams).PkSeed)
    (pk message signature : List Byte) :
    ((wireShakeScheme set.validatedParams ctx optRand pkSeedDist).map
        (simulateQ' (unifFwdAnswerImpl (shakeAnswer set.validatedParams)))).verify pk message
        signature =
      pure (verify set (.pure ctx.bytes) pk message signature) :=
  verify_eq_wireShakeScheme set hShake ctx optRand pkSeedDist pk message signature

example (set : ParamSet) (ctx : PureContext)
    (pkSeedDist : ProbComp (shakeCore set.validatedParams).PkSeed)
    (sk : SecretKeyCore (shakeCore set.validatedParams)) (message : List Byte) :
    ((wireShakeScheme set.validatedParams ctx (deterministicRandomizer set) pkSeedDist).map
        (simulateQ' (unifFwdAnswerImpl (shakeAnswer set.validatedParams)))).sign
        (encodePublicKey (shakeWireCodec set.validatedParams.params) ⟨sk.pkSeed, sk.pkRoot⟩) sk
        message =
      pure (pureSignature set ctx sk message) :=
  wireShakeScheme_sign set ctx pkSeedDist sk message

example (set : ParamSet) (hShake : set.hashFamily = .shake) (ctx : PureContext)
    (sk : SecretKeyCore (shakeCore set.validatedParams)) (message : List Byte) :
    sign set (.pure ctx.bytes) (encodeSecretKey (shakeWireCodec set.validatedParams.params) sk)
        message none = .ok (pureSignature set ctx sk message) :=
  sign_encodeSecretKey set hShake ctx sk message

example (set : ParamSet) (ctx : PureContext)
    {optRand : PublicKeyCore (shakeCore set.validatedParams) →
      ProbComp (shakeCore set.validatedParams).Y}
    (adv : StrongUnforgeableAdversary (wireShakeScheme set.validatedParams ctx optRand
      ($ᵗ (shakeCore set.validatedParams).PkSeed)))
    {qh qs : ℕ} (hadv : adv.RomQueryBound qh qs) :
    strongUnforgeableAdvantage (shakeRuntime set.validatedParams) adv ≤
      byteBound set.validatedParams qh qs + honestAdrsCount set.validatedParams / 2 ^ 256 *
        weakSeedFactor set.validatedParams (everySeedBound set.validatedParams qh qs) :=
  strongUnforgeableAdvantage_le set ctx adv hadv

example (set : ParamSet) (ctx : PureContext)
    (adv : StrongUnforgeableAdversary (wireShakeScheme set.validatedParams ctx
      (fun _ => $ᵗ (shakeCore set.validatedParams).Y)
      ($ᵗ (shakeCore set.validatedParams).PkSeed)))
    {qh qs : ℕ} (hadv : adv.RomQueryBound qh qs) :
    strongUnforgeableAdvantage (shakeRuntime set.validatedParams) adv ≤
      byteBoundHedged set.validatedParams qh qs + honestAdrsCount set.validatedParams / 2 ^ 256 *
        weakSeedFactor set.validatedParams (everySeedBoundHedged set.validatedParams qh qs) :=
  strongUnforgeableAdvantage_le_hedged set ctx adv hadv

end Security

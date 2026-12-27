/-
Copyright (c) 2026 swva-technologies. All rights reserved.
Released under the MIT license as described in the file LICENSE.
-/
module

public import SlhDsa.Scheme
public import HashSig.SLHDSA.Security.Wire

/-!
# Unforgeability on the byte interface

VCVio proves strong unforgeability (SUF-CMA) of pure-mode SLH-DSA over one SHAKE random oracle,
on byte-string keys, messages and signatures (`SLHDSA.Security.wireShakeScheme` and
`SLHDSA.Security.wireStrongAdvantage_le_securityBound_validatedParams`). This file ties that
random-oracle scheme to the functions the ACVP vectors run, at the six SHAKE parameter sets:

* `verify_eq_wireShakeScheme`: with the oracle answered by SHAKE, the scheme's verifier is
  `SlhDsa.verify` with pure framing, on every public key, message and signature byte string;
* `wireShakeScheme_sign` and `sign_encodeSecretKey`: with the oracle answered by SHAKE and
  `opt_rand = PK.seed`, the scheme signs exactly as `SlhDsa.sign` does deterministically
  (`pureSignature`);
* `strongUnforgeableAdvantage_le` and `strongUnforgeableAdvantage_le_hedged`: VCVio's bounds,
  stated for that scheme, for every adversary within `qh` hash and `qs` signing queries.

The bound is a random-oracle statement: SHAKE is modelled as a random oracle, and the bridges say
that replacing the oracle by SHAKE gives this repository's byte functions. The SHA2 sets are not
covered: VCVio's bound is for the single-SHAKE oracle.
-/

@[expose] public section

namespace SlhDsa

open OracleComp SignatureAlg SLHDSA SLHDSA.Concrete SLHDSA.Security
open scoped ENNReal

/-- `H_msg`'s output is at least `n` bytes at every parameter set. -/
theorem n_le_m (set : ParamSet) : set.validatedParams.params.n ≤ set.validatedParams.params.m := by
  cases set <;> decide

/-- Deterministic signing in the random-oracle scheme: `opt_rand = PK.seed`. -/
def deterministicRandomizer (set : ParamSet) :
    PublicKeyCore (shakeCore set.validatedParams) → ProbComp (shakeCore set.validatedParams).Y :=
  fun pk => pure (shakeRandomizerOfPkSeed set.params pk.pkSeed)

/-- With the hash oracle answered by SHAKE, the random-oracle scheme's verifier is
`SlhDsa.verify` with pure framing under the same context. -/
theorem verify_eq_wireShakeScheme (set : ParamSet) (hShake : set.hashFamily = .shake)
    (ctx : PureContext)
    (optRand : PublicKeyCore (shakeCore set.validatedParams) →
      ProbComp (shakeCore set.validatedParams).Y)
    (pkSeedDist : ProbComp (shakeCore set.validatedParams).PkSeed) (pk message signature : List Byte) :
    ((wireShakeScheme set.validatedParams ctx optRand pkSeedDist).map
        (simulateQ' (unifFwdAnswerImpl (shakeAnswer set.validatedParams)))).verify pk message
        signature =
      pure (verify set (.pure ctx.bytes) pk message signature) := by
  rw [wireShakeScheme_map_shakeAnswer _ (n_le_m set)]
  cases set <;> try exact absurd hShake (by decide)
  all_goals
    simp only [SignatureAlg.Wire.scheme, verify, Framing.encode,
      PureContext.encode_eq_external, internalAlg]
  all_goals
    simp only [WireCodec.canonicalEncoding, decodeApprovedPublicKey, decodeApprovedSignature,
      approvedWireCodec, decodePublicKey, SLHDSA.decodeSignature, Except.mapError]
    simp only [FipsParameterSet.validatedParams, approvedPrimitives, FipsParameterSet.hashFamily]
    cases (publicKeyCodec _).decode pk <;> cases (signatureCodec _ _).decode signature <;> rfl

/-- The deterministic signature on `message` under `sk`, in pure mode with context `ctx`. -/
def pureSignature (set : ParamSet) (ctx : PureContext)
    (sk : SecretKeyCore (shakeCore set.validatedParams)) (message : List Byte) : List Byte :=
  encodeSignature set.validatedParams (Concrete.shakeWireCodec set.validatedParams.params)
    (GeneralScheme.signInternal set.validatedParams
      (Concrete.shakePrimitives set.validatedParams.params) (ctx.encode message) sk
      (shakeRandomizerOfPkSeed set.validatedParams.params sk.pkSeed))

/-- With the hash oracle answered by SHAKE and `opt_rand = PK.seed`, the random-oracle scheme
signs `message` under `sk` (with its public key encoded as key generation encodes it) as
`pureSignature`. -/
theorem wireShakeScheme_sign (set : ParamSet) (ctx : PureContext)
    (pkSeedDist : ProbComp (shakeCore set.validatedParams).PkSeed)
    (sk : SecretKeyCore (shakeCore set.validatedParams)) (message : List Byte) :
    ((wireShakeScheme set.validatedParams ctx (deterministicRandomizer set) pkSeedDist).map
        (simulateQ' (unifFwdAnswerImpl (shakeAnswer set.validatedParams)))).sign
        (encodePublicKey (Concrete.shakeWireCodec set.validatedParams.params)
          ⟨sk.pkSeed, sk.pkRoot⟩) sk message =
      pure (pureSignature set ctx sk message) := by
  rw [wireShakeScheme_map_shakeAnswer _ (n_le_m set)]
  have hread := SignatureAlg.CanonicalEncoding.read_encode
    (publicKeyCodec (Concrete.shakeWireCodec set.validatedParams.params)).canonicalEncoding
    ⟨sk.pkSeed, sk.pkRoot⟩
  simp only [SignatureAlg.Wire.scheme, internalAlg, deterministicRandomizer, encodePublicKey,
    pureSignature, encodeSignature]
  erw [hread]
  simp only [WireCodec.canonicalEncoding, shakeRandomizerOfPkSeed, bind_pure_comp, id]
  rfl

/-- `SlhDsa.sign`, deterministic with pure framing, signs `message` under the encoded secret key
`sk` as `pureSignature`, at every SHAKE parameter set. -/
theorem sign_encodeSecretKey (set : ParamSet) (hShake : set.hashFamily = .shake)
    (ctx : PureContext) (sk : SecretKeyCore (shakeCore set.validatedParams)) (message : List Byte) :
    sign set (.pure ctx.bytes) (encodeSecretKey (Concrete.shakeWireCodec set.validatedParams.params) sk)
        message none = .ok (pureSignature set ctx sk message) := by
  cases set <;> try exact absurd hShake (by decide)
  all_goals
    simp only [sign, Framing.encode, PureContext.encode_eq_external, decodeApprovedSecretKey]
    erw [decodeSecretKey_encode]
    simp only [Except.mapError, bind, Except.bind, pure, Except.pure, pureSignature,
      encodeApprovedSignature, approvedRandomizerOfPkSeed, approvedWireCodec, approvedPrimitives,
      FipsParameterSet.validatedParams]
    rfl

/-- SUF-CMA of deterministic or any other `opt_rand` signing, at the byte interface: for every
adversary within `qh` hash and `qs` signing queries against the pure-mode scheme over one SHAKE
random oracle (whose SHAKE instantiation computes `SlhDsa.sign` and `SlhDsa.verify`, by the
bridges above), the strong-forgery advantage is at most VCVio's bound. -/
theorem strongUnforgeableAdvantage_le (set : ParamSet) (ctx : PureContext)
    {optRand : PublicKeyCore (shakeCore set.validatedParams) →
      ProbComp (shakeCore set.validatedParams).Y}
    (adv : StrongUnforgeableAdversary (wireShakeScheme set.validatedParams ctx optRand
      ($ᵗ (shakeCore set.validatedParams).PkSeed)))
    {qh qs : ℕ} (hadv : adv.RomQueryBound qh qs) :
    strongUnforgeableAdvantage (shakeRuntime set.validatedParams) adv ≤
      byteBound set.validatedParams qh qs + honestAdrsCount set.validatedParams / 2 ^ 256 *
        weakSeedFactor set.validatedParams (everySeedBound set.validatedParams qh qs) :=
  wireStrongAdvantage_le_securityBound_validatedParams set ctx adv hadv

/-- SUF-CMA of hedged signing (`opt_rand` uniform), with VCVio's sharper hedged bound. -/
theorem strongUnforgeableAdvantage_le_hedged (set : ParamSet) (ctx : PureContext)
    (adv : StrongUnforgeableAdversary (wireShakeScheme set.validatedParams ctx
      (fun _ => $ᵗ (shakeCore set.validatedParams).Y)
      ($ᵗ (shakeCore set.validatedParams).PkSeed)))
    {qh qs : ℕ} (hadv : adv.RomQueryBound qh qs) :
    strongUnforgeableAdvantage (shakeRuntime set.validatedParams) adv ≤
      byteBoundHedged set.validatedParams qh qs + honestAdrsCount set.validatedParams / 2 ^ 256 *
        weakSeedFactor set.validatedParams (everySeedBoundHedged set.validatedParams qh qs) :=
  wireStrongAdvantage_le_securityBound_hedged_validatedParams set ctx adv hadv

end SlhDsa

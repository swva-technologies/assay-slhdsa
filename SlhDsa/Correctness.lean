/-
Copyright (c) 2026 swva-technologies. All rights reserved.
Released under the MIT license as described in the file LICENSE.
-/
module

public import SlhDsa.Scheme

/-!
# Correctness of the byte-level algorithms

The functions the ACVP vectors run (`SlhDsa.keygen`, `SlhDsa.sign`, `SlhDsa.verify`) are
correct at every parameter set, for every framing whose message encodes (a context of at most
255 bytes): a signature produced under the secret key from any seeds verifies under the public
key from the same seeds, deterministic or hedged. The proof decodes the wire encodings
(`SLHDSA.Concrete.decodeApprovedSecretKey_encode` and its public-key and signature analogues)
and applies VCVio's internal correctness theorem `SLHDSA.GeneralScheme.verifyInternal_signInternal`.
-/

@[expose] public section

namespace SlhDsa

open SLHDSA SLHDSA.Concrete

/-- The randomizer `SlhDsa.sign` uses: `PK.seed` when deterministic, the given bytes when
hedged. -/
def randomizer (set : ParamSet) (sk : SecretKeyCore (approvedPrimitives set).core) :
    Option (List Byte) → (approvedPrimitives set).Y
  | none => approvedRandomizerOfPkSeed set sk.pkSeed
  | some r => (approvedWireCodec set).y.equiv.symm (toBytes set.params.n r)

/-- Signing under an encoded secret key is `slh_sign_internal` on the framed message. -/
theorem sign_encode (set : ParamSet) (framing : Framing)
    (sk : SecretKeyCore (approvedPrimitives set).core) (message : List Byte)
    (optRand : Option (List Byte)) (encoded : List Byte)
    (hEncode : framing.encode message = .ok encoded) :
    sign set framing (encodeApprovedSecretKey set sk) message optRand =
      .ok (encodeApprovedSignature set (GeneralScheme.signInternal set.validatedParams
        (approvedPrimitives set) encoded sk (randomizer set sk optRand))) := by
  unfold sign
  rw [decodeApprovedSecretKey_encode]
  simp only [hEncode]
  cases optRand <;> rfl

/-- Verifying an encoded signature under an encoded public key is `slh_verify_internal` on
the framed message. -/
theorem verify_encode (set : ParamSet) (framing : Framing)
    (pk : PublicKeyCore (approvedPrimitives set).core)
    (signature : GeneralScheme.SignatureCore set.validatedParams (approvedPrimitives set).core)
    (message encoded : List Byte) (hEncode : framing.encode message = .ok encoded) :
    letI : DecidableEq (approvedPrimitives set).Y :=
      (approvedWireCodec set).y.equiv.decidableEq
    verify set framing (encodeApprovedPublicKey set pk) message
        (encodeApprovedSignature set signature) =
      GeneralScheme.verifyInternal set.validatedParams (approvedPrimitives set) encoded
        signature pk := by
  unfold verify
  rw [decodeApprovedPublicKey_encode, decodeApprovedSignature_encode, hEncode]

/-- **Correctness.** For seeds of any value, a message whose framing encodes, and either
signing mode, signing under the generated secret key succeeds and verification under the
generated public key accepts the signature. -/
theorem verify_sign (set : ParamSet) (framing : Framing) (skSeed skPrf pkSeed : List Byte)
    (message : List Byte) (optRand : Option (List Byte)) (encoded : List Byte)
    (hEncode : framing.encode message = .ok encoded) :
    ∃ signature, sign set framing (keygen set skSeed skPrf pkSeed).2 message optRand =
        .ok signature ∧
      verify set framing (keygen set skSeed skPrf pkSeed).1 message signature = true := by
  -- The generated keys are encodings; decode them and apply the internal correctness theorem.
  let codec := approvedWireCodec set
  let keys := GeneralScheme.keygenInternal set.validatedParams (approvedPrimitives set)
    (codec.skSeed.equiv.symm (toBytes set.params.n skSeed))
    (codec.skPrf.equiv.symm (toBytes set.params.n skPrf))
    (codec.pkSeed.equiv.symm (toBytes set.params.n pkSeed))
  have hKeys : keygen set skSeed skPrf pkSeed =
      (encodeApprovedPublicKey set keys.1, encodeApprovedSecretKey set keys.2) := rfl
  rw [hKeys]
  refine ⟨_, sign_encode set framing keys.2 message optRand encoded hEncode, ?_⟩
  let _ : DecidableEq (approvedPrimitives set).Y := (approvedWireCodec set).y.equiv.decidableEq
  exact (verify_encode set framing keys.1 _ message encoded hEncode).trans
    (GeneralScheme.verifyInternal_signInternal set.validatedParams (approvedPrimitives set)
      encoded _ _ _ (randomizer set keys.2 optRand))

/-- A message whose framing does not encode (a context over 255 bytes) is refused by signing
and by verification. -/
theorem sign_verify_of_encode_error (set : ParamSet) (framing : Framing) (sk pk : List Byte)
    (message signature : List Byte) (optRand : Option (List Byte)) (e : String)
    (hEncode : framing.encode message = .error e) :
    (sign set framing sk message optRand).toBool = false ∧
      verify set framing pk message signature = false := by
  constructor
  · simp only [sign, hEncode]
    cases decodeApprovedSecretKey set sk <;> rfl
  · simp only [verify, hEncode]
    split <;> simp_all

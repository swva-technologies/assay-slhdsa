/-
Copyright (c) 2026 swva-technologies. All rights reserved.
Released under the MIT license as described in the file LICENSE.
-/
module

public import SlhDsa.Parameters
public import HashSig.SLHDSA.External
public import HashSig.SLHDSA.Concrete.Codec
public import HashSig.SLHDSA.Concrete.Prehash

/-!
# SLH-DSA on byte strings

The FIPS 205 algorithms of VCVio's `HashSig.SLHDSA`, at the twelve approved parameter sets,
with keys, signatures, seeds and randomness as byte strings: the interface the NIST ACVP
vectors exercise.

* `SlhDsa.keygen`: Algorithm 18 (`slh_keygen_internal`) at caller-supplied seeds, giving the
  wire encodings `PK.seed ‖ PK.root` and `SK.seed ‖ SK.prf ‖ PK.seed ‖ PK.root`.
* `SlhDsa.sign`: Algorithm 19 (`slh_sign_internal`) under the framing of `SlhDsa.Framing`:
  none (the internal interface), pure (Algorithm 22) or pre-hash (Algorithm 23) with a
  context. Deterministic signing sets `opt_rand = PK.seed` (Algorithm 19, line 2); hedged
  signing takes `opt_rand` as an argument.
* `SlhDsa.verify`: Algorithm 20 (`slh_verify_internal`) under the same framing (Algorithms 24
  and 25), refusing keys and signatures of the wrong length.

The pre-hash framing is `HashSig.SLHDSA.External`'s descriptor form with a registry digest
(`SLHDSA.Concrete.Prehash.Algorithm.descriptor`), without the strength policy of
`SLHDSA.Concrete.Prehash.sign`, which refuses a digest of fewer than `2n` bytes. FIPS 205
§10.2.2 recommends that strength but does not require it, and the NIST ACVP vectors include
such pairs (SHA2-224 with the 256-bit sets, for example).
-/

@[expose] public section

namespace SlhDsa

open SLHDSA SLHDSA.Concrete SLHDSA.External

/-- The first `k` bytes of `l` as a vector, padded with zeros. -/
def toBytes (k : Nat) (l : List Byte) : Bytes k :=
  Vector.ofFn fun i => l.getD i 0

/-- How a message is framed before `slh_sign_internal`. -/
inductive Framing where
  /-- The internal interface: the message is signed as given. -/
  | internal
  /-- Pure SLH-DSA (Algorithms 22 and 24): `0 ‖ |ctx| ‖ ctx ‖ M`. -/
  | pure (context : List Byte)
  /-- HashSLH-DSA (Algorithms 23 and 25): `1 ‖ |ctx| ‖ ctx ‖ OID ‖ PH(M)`. -/
  | prehash (algorithm : Prehash.Algorithm) (context : List Byte)

/-- The message `slh_sign_internal` receives, or an error (a context over 255 bytes). -/
def Framing.encode : Framing → List Byte → Except String (List Byte)
  | .internal, m => .ok m
  | .pure ctx, m => (encodePureMessage ctx m).mapError fun _ => "context over 255 bytes"
  | .prehash alg ctx, m =>
      (encodePrehashMessageWithDescriptor alg.descriptor ctx m).mapError fun _ =>
        "context over 255 bytes, or digest failure"

/-- Algorithm 18 (`slh_keygen_internal`) at the seeds `SK.seed`, `SK.prf`, `PK.seed` (each
`n` bytes): the encoded public and secret keys. -/
def keygen (set : ParamSet) (skSeed skPrf pkSeed : List Byte) : List Byte × List Byte :=
  let n := set.params.n
  let codec := approvedWireCodec set
  let keys := GeneralScheme.keygenInternal set.validatedParams (approvedPrimitives set)
    (codec.skSeed.equiv.symm (toBytes n skSeed)) (codec.skPrf.equiv.symm (toBytes n skPrf))
    (codec.pkSeed.equiv.symm (toBytes n pkSeed))
  (encodeApprovedPublicKey set keys.1, encodeApprovedSecretKey set keys.2)

/-- Signing with framing `framing`: `optRand = none` signs deterministically
(`opt_rand = PK.seed`), `some r` hedged with `opt_rand = r` (`n` bytes). An error for a secret
key of the wrong length or a framing error. -/
def sign (set : ParamSet) (framing : Framing) (sk : List Byte) (message : List Byte)
    (optRand : Option (List Byte)) : Except String (List Byte) := do
  let sk ← (decodeApprovedSecretKey set sk).mapError fun _ => "secret key does not decode"
  let encoded ← framing.encode message
  let addrnd := match optRand with
    | none => approvedRandomizerOfPkSeed set sk.pkSeed
    | some r => (approvedWireCodec set).y.equiv.symm (toBytes set.params.n r)
  return encodeApprovedSignature set
    (GeneralScheme.signInternal set.validatedParams (approvedPrimitives set) encoded sk addrnd)

/-- Verification with framing `framing`; `false` for a key or signature of the wrong length
and for a framing error. -/
def verify (set : ParamSet) (framing : Framing) (pk : List Byte) (message : List Byte)
    (signature : List Byte) : Bool :=
  letI : DecidableEq (approvedPrimitives set).Y := (approvedWireCodec set).y.equiv.decidableEq
  match decodeApprovedPublicKey set pk, decodeApprovedSignature set signature,
      framing.encode message with
  | .ok pk, .ok sig, .ok encoded =>
      GeneralScheme.verifyInternal set.validatedParams (approvedPrimitives set) encoded sig pk
  | _, _, _ => false

end SlhDsa

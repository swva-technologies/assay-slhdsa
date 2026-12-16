/-
  assay-slhdsa - SLH-DSA on the Assay library
  MIT License; see LICENSE.
-/

import Assay.Kat.Differential
import SlhDsa

/-!
# Differential tests against a C implementation

Runs the byte interface (`SlhDsa.keygen`, `SlhDsa.sign`, `SlhDsa.verify`) of each parameter
set beside a C implementation of FIPS 205 (`pq-code-package/slhdsa-c`), through Assay's
differential runner (`Assay.Kat.Differential`), on fresh random inputs: the keys and
signatures must be byte-equal, and verification must give the C implementation's verdict on
the honest signature and on modified inputs. This complements the ACVP vectors
(`scripts/AcvpTests.lean`), which fix the outputs on NIST's own inputs.

The C side is `differential/slhdsa_nist_api.c`, which presents the implementation through the
NIST signature API that Assay's driver serves; `scripts/build_reference.sh` fetches the
implementation at a pinned commit and builds, per parameter set, the driver under
AddressSanitizer and UBSan into `.lake/reference/`. Both sides do the same thing with the
test's 48-byte seed: its SHAKE256 stream gives `SK.seed`, `SK.prf` and `PK.seed` (`3n`
bytes), then `opt_rand` (`n` bytes) for hedged pure signing with an empty context.

`DIFF_CASES` (default 10), `DIFF_TAMPER` (default 8), `DIFF_SEED`, `DIFF_MAX_MLEN` and
`DIFF_FILES` (parameter-set names such as `SLH-DSA-SHAKE-128f`) bound the run.
-/

open Assay.Kat

namespace SlhDsaDifferential

/-- The random bytes of one case: the SHAKE256 stream of its seed (`3n + n` bytes are used,
at most 128). -/
def stream : Harness.RandomBytes :=
  .ofExpansion (VCVio.Algorithms.Keccak.shake256 · 128)

/-- A parameter set as the differential runner sees it. It has no `.rsp` file: the
known-answer data of SLH-DSA are the ACVP vectors. -/
def scheme (set : SlhDsa.ParamSet) : SignatureScheme where
  name := set.name
  rspFile := ""
  publicKeyBytes := set.params.publicKeyBytes
  secretKeyBytes := set.params.secretKeyBytes
  signatureLength := .fixed set.params.signatureBytes
  randomness := stream
  keygen rng :=
    let n := set.params.n
    let (seeds, rng) := stream.draw rng (3 * n)
    let s := seeds.toList
    let (pk, sk) := SlhDsa.keygen set (s.take n) ((s.drop n).take n) (s.drop (2 * n))
    some ((⟨pk.toArray⟩, ⟨sk.toArray⟩), rng)
  sign sk msg rng :=
    let (optRand, _) := stream.draw rng set.params.n
    match SlhDsa.sign set (.pure []) sk.toList msg.toList (some optRand.toList) with
    | .ok sig => some ⟨sig.toArray⟩
    | .error _ => none
  verify pk msg sig := SlhDsa.verify set (.pure []) pk.toList msg.toList sig.toList

/-- The driver of a parameter set, as `scripts/build_reference.sh` names it. -/
def driver (set : SlhDsa.ParamSet) : String :=
  s!".lake/reference/{set.name}"

end SlhDsaDifferential

open SlhDsaDifferential in
/-- Compare every selected parameter set with the C implementation; any disagreement raises an
error. -/
def main : IO Unit := do
  let cfg ← Differential.Config.fromEnv
  Differential.run cfg <| SLHDSA.FipsParameterSet.all.map fun set =>
    (scheme set, Differential.Reference.ofProcess set.name (driver set))

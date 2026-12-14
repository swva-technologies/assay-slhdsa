# Design

How the model is organised, which parts are executable and which are specifications, and
each place where the specification document, the vectors and the model disagree.

## Layers

* **VCVio's `HashSig.SLHDSA`** holds the algorithms over abstract primitives
  (`SLHDSA.GeneralScheme`), the approved SHA-2 and SHAKE primitive bundles
  (`SLHDSA.Concrete.approvedPrimitives`), the wire codecs (`SLHDSA.Concrete.approvedWireCodec`)
  and the external framings (`SLHDSA.External`, `SLHDSA.Concrete.Prehash`).
* **`SlhDsa/Scheme.lean`** composes them into functions on byte lists: seeds and keys in,
  encoded keys and signatures out. Every definition is executable and is what the ACVP runner
  calls.
* **`SlhDsa/Correctness.lean`** proves that the composition preserves VCVio's correctness
  theorem: the codecs round-trip, so verifying an honest signature reduces to
  `slh_verify_internal` on `slh_sign_internal`'s output.
* **`SlhDsa/Security.lean`** ties VCVio's pure-mode random-oracle scheme over one SHAKE oracle
  (`SLHDSA.Security.wireShakeScheme`) to the byte functions: answering its oracle by SHAKE gives
  `SlhDsa.verify`, and deterministic `SlhDsa.sign`, at the six SHAKE parameter sets. Its
  SUF-CMA bounds are VCVio's, restated. The SHA2 sets use two hash families and are outside
  VCVio's single-oracle model.
* **`scripts/AcvpTests.lean`** maps each ACVP record to those functions on Assay's
  `Assay.Kat.Acvp` runner.

## The vectors

| Vector set | Records | Checks |
|------------|---------|--------|
| `SLH-DSA-keyGen-FIPS205` | 120 (10 per set) | keys from `skSeed`, `skPrf`, `pkSeed` |
| `SLH-DSA-sigGen-FIPS205` | 624 | signature bytes: internal, pure and pre-hash (all twelve digests) interfaces, deterministic and hedged |
| `SLH-DSA-sigVer-FIPS205` | 504 | verdicts: valid signatures, and modified `R`, FORS part, hypertree part, message, and too short or too long signatures |

`ACVP_TESTS`, `ACVP_FIRST` and `ACVP_SETS` bound a run. CI runs the first record of every group (see
`.github/workflows/lean4-build.yml`); a full run is local.

## Specification quirks

| Where | Document says | Vectors / VCVio do | The model follows |
|-------|---------------|--------------------|-------------------|
| Pre-hash digest strength (FIPS 205 §10.2.2) | the digest *should* offer at least `8n` bits of security (a recommendation) | ACVP signs and verifies with every registry digest at every set (152 sigGen records pair a digest of fewer than `2n` bytes with the set, such as SHA2-224 with the 256-bit sets); VCVio's checked `SLHDSA.Concrete.Prehash.sign` refuses those pairs | the standard and the vectors: `SlhDsa.Framing.prehash` uses VCVio's descriptor form without the strength check |
| Deterministic signing (Algorithm 19, line 2) | `opt_rand = PK.seed` | the same | the same (`sign` with `optRand = none`) |

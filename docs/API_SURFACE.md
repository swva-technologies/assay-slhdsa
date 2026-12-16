# API surface

Headline declarations of `SlhDsa` and their status: **Proved** (no hypotheses beyond the
explicit arguments), **Proved under assumption** (a named hypothesis), **Statement only**
(never cited as a result), **Tested** (executable, checked by the ACVP vectors, not a
theorem). A pull request that changes a headline statement updates this table and
`scripts/HeadlineStatements.lean` in the same diff.

| Declaration | Module | Status |
|-------------|--------|--------|
| `SlhDsa.ParamSet` (VCVio's `SLHDSA.FipsParameterSet`), `ParamSet.ofName?`, `ParamSet.ofName?_name` | `SlhDsa/Parameters.lean` | Data; Proved |
| `SlhDsa.ParamSet.sizes`: key and signature lengths are FIPS 205 Table 2's | `SlhDsa/Parameters.lean` | Proved |
| `SlhDsa.keygen`, `SlhDsa.sign`, `SlhDsa.verify`, `SlhDsa.Framing` | `SlhDsa/Scheme.lean` | Tested: all 1,248 records of the ACVP keyGen, sigGen and sigVer vector sets (`lake exe acvp`) |
| Agreement of `SlhDsa.keygen`, hedged pure `SlhDsa.sign` and pure `SlhDsa.verify` (empty context) with slhdsa-c, a C implementation of FIPS 205 built under AddressSanitizer and UBSan, on fresh inputs: keys, signatures, and verdicts on honest and modified signatures (`lake exe diff`, Assay's `Assay.Kat.Differential`) | `scripts/Differential.lean`, `differential/slhdsa_nist_api.c` | Tested |
| `SlhDsa.sign_encode`, `SlhDsa.verify_encode`: on encoded keys and signatures, `sign` and `verify` are VCVio's `slh_sign_internal` and `slh_verify_internal` on the framed message | `SlhDsa/Correctness.lean` | Proved |
| `SlhDsa.verify_sign`: at every parameter set, for every seed, message, framing whose message encodes and signing mode, the signature under the generated secret key verifies under the generated public key | `SlhDsa/Correctness.lean` | Proved |
| `SlhDsa.sign_verify_of_encode_error`: a context over 255 bytes is refused by signing and verification | `SlhDsa/Correctness.lean` | Proved |
| `SlhDsa.verify_eq_wireShakeScheme`: at every SHAKE parameter set, with the hash oracle answered by SHAKE, the verifier of VCVio's pure-mode random-oracle scheme `SLHDSA.Security.wireShakeScheme` is `SlhDsa.verify` with pure framing, on every byte string | `SlhDsa/Security.lean` | Proved |
| `SlhDsa.wireShakeScheme_sign`, `SlhDsa.sign_encodeSecretKey`: with the oracle answered by SHAKE and `opt_rand = PK.seed`, that scheme signs as `SlhDsa.sign` does deterministically (`SlhDsa.pureSignature`) | `SlhDsa/Security.lean` | Proved |
| `SlhDsa.strongUnforgeableAdvantage_le`, `SlhDsa.strongUnforgeableAdvantage_le_hedged`: SUF-CMA of that scheme, for every adversary within `qh` hash and `qs` signing queries, with VCVio's bounds | `SlhDsa/Security.lean` | Proved under assumption: random-oracle model (SHAKE modelled as one random oracle), the adversary's query budget `adv.RomQueryBound qh qs` |

The bounds are VCVio's `SLHDSA.Security.wireStrongAdvantage_le_securityBound_validatedParams` and
its hedged variant, restated; the bridges above tie their scheme to this repository's byte
functions at the six SHAKE parameter sets. The SHA2 parameter sets have no bound here or in
VCVio's single-oracle model. VCVio also proves quantum random-oracle bounds for SHAKE-128s
(`HashSig.SLHDSA.SHAKE128s`); cite them with VCVio's statement and assumptions.

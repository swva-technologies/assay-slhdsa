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
| `SlhDsa.sign_encode`, `SlhDsa.verify_encode`: on encoded keys and signatures, `sign` and `verify` are VCVio's `slh_sign_internal` and `slh_verify_internal` on the framed message | `SlhDsa/Correctness.lean` | Proved |
| `SlhDsa.verify_sign`: at every parameter set, for every seed, message, framing whose message encodes and signing mode, the signature under the generated secret key verifies under the generated public key | `SlhDsa/Correctness.lean` | Proved |
| `SlhDsa.sign_verify_of_encode_error`: a context over 255 bytes is refused by signing and verification | `SlhDsa/Correctness.lean` | Proved |

Unforgeability is proved in VCVio, not here: `SLHDSA.Security.wireStrongAdvantage_le_securityBound_validatedParams`
(SHAKE parameter sets, pure mode, random-oracle model) and the SHAKE-128s theorems of
`HashSig.SLHDSA.SHAKE128s`. Cite them with VCVio's statement and assumptions.

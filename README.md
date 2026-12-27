# assay-slhdsa

SLH-DSA (NIST FIPS 205, the standardized SPHINCS+) on
[Assay](https://github.com/swva-technologies/assay): the algorithms of VCVio's
`HashSig.SLHDSA` as executable Lean on byte strings, checked byte for byte against every NIST
ACVP vector for the twelve FIPS 205 parameter sets, with theorems on the same definitions.

**Target.** FIPS 205 (August 2024) and the NIST ACVP-Server vector sets at a pinned commit:
recorded in [`docs/PLAN.md`](docs/PLAN.md).

## Status

| Item | Status |
|------|--------|
| Parameter sets (Table 2) | VCVio's, sizes proved equal to the table |
| Key generation, signing (internal, pure, pre-hash; deterministic and hedged), verification | executable, on byte strings |
| ACVP vectors: 120 keyGen, 624 sigGen, 504 sigVer, all twelve parameter sets | all match |
| Correctness on the byte interface | Proved (`SlhDsa.verify_sign`) |
| Unforgeability (SUF-CMA), SHAKE sets, pure mode | Proved under assumption (random-oracle model, adversary query budget): VCVio's bound, restated for the scheme whose SHAKE instantiation is `SlhDsa.sign`/`SlhDsa.verify` (`SlhDsa.strongUnforgeableAdvantage_le`). The SHA2 sets have no bound here |
| Differential tests against slhdsa-c (a C implementation of FIPS 205, under ASan and UBSan) | Tested: keys, signatures and verdicts agree on fresh and modified inputs, all twelve sets |

Each theorem's status (Proved, Proved under assumption, Statement only, Tested) is in
[`docs/API_SURFACE.md`](docs/API_SURFACE.md); cite results only with it.

## Building

```bash
./scripts/setup_lean_env.sh     # elan and the Lean toolchain, SHA-256 verified
source ~/.elan/env
lake exe cache get              # Mathlib build cache
lake build                      # the SlhDsa library
./scripts/fetch_acvp.sh         # the ACVP vector sets into kat/acvp/, SHA-256 checked
lake exe acvp                   # every record; ACVP_TESTS=<n> (per group), ACVP_FIRST=<i>,
                                #   ACVP_SETS=SLH-DSA-SHAKE-128f,... bound the run
./scripts/build_reference.sh    # slhdsa-c (a C implementation of FIPS 205), under ASan and UBSan
lake exe diff                   # differential tests against it on fresh inputs
```

CI runs Assay's shared gates (`assay-gates.yml`) at the Assay commit pinned in
`lakefile.lean`: the build without warnings, no `sorry`, no `axiom` declarations, manifest
drift, hypothesis consumption, the axiom audit, the headline statement freeze, the naming
rule, a subset of the ACVP vectors (the first record of every group), and two differential
cases of the two fast 128-bit sets against slhdsa-c.

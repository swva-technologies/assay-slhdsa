# Plan

## Target

| Item | Value |
|------|-------|
| Specification | NIST FIPS 205, *Stateless Hash-Based Digital Signature Standard* (SLH-DSA), August 2024, all twelve parameter sets of Table 2 |
| Model of the algorithms | VCVio's `HashSig.SLHDSA` (github.com/swva-technologies/VCVio, at the commit Assay pins): Algorithms 1–25, the SHA-2 and SHAKE instantiations of Section 11, the wire encodings |
| Official vectors | NIST ACVP-Server (github.com/usnistgov/ACVP-Server) commit `c719d09ba78c58c8a2083f0967c23fafb2e088bc`, `gen-val/json-files/SLH-DSA-{keyGen,sigGen,sigVer}-FIPS205/internalProjection.json`, fetched and checked by SHA-256 in `scripts/fetch_acvp.sh` |

FIPS 205 has no reference implementation of its own and no `.rsp` known-answer files; NIST
validates implementations with ACVP. The round-3 SPHINCS+ submission's KATs belong to an earlier
version of the scheme (FIPS 205 changed message framing and the SHA-2 functions at levels 3 and
5), so the ACVP vectors are the official ones.

## Reuse

VCVio already formalizes SLH-DSA: the algorithms, their correctness
(`SLHDSA.GeneralScheme.verifyInternal_signInternal`), random-oracle and quantum random-oracle
unforgeability bounds, and a test of 25 ACVP internal-interface records at five parameter sets.
This repository does not repeat any of it. It adds the byte-level interface the ACVP vectors
exercise (`SlhDsa.keygen`, `SlhDsa.sign`, `SlhDsa.verify`, with the internal, pure and pre-hash
framings), all 1,248 ACVP records at all twelve parameter sets on Assay's ACVP runner, and
theorems on that interface.

## The scheme contract

A scheme joins Assay when this repository has (Assay `docs/DEVELOPMENT.md` § 4.5):

| # | Item | Status |
|---|------|--------|
| 1 | A pinned target (above) | done |
| 2 | The pinned chain: Assay at a commit, `lean-toolchain` equal to Assay's | done |
| 3 | Parameter sets as data, sizes proved equal to the specification's tables | done (`SlhDsa.ParamSet.sizes`, from VCVio) |
| 4 | Executable key generation, signing and verification on byte arrays | done (`SlhDsa/Scheme.lean`) |
| 5 | All official vectors reproduced (here the ACVP vector sets, through `Assay.Kat.Acvp`) | done: 120 keyGen, 624 sigGen, 504 sigVer |
| 6 | Specification quirks recorded (`docs/DEVELOPMENT.md`) | done |
| 7 | Bridge theorems, or each executable function listed as tested only | the byte functions are VCVio's definitions composed with its codecs; `SlhDsa.sign_encode`, `SlhDsa.verify_encode` |
| 8 | Correctness: honest signatures verify, for every parameter set | done (`SlhDsa.verify_sign`) |
| 9 | Security: the scheme's notion as a bound on a named reduction under named assumptions | done for the SHAKE sets: VCVio's SUF-CMA bounds (`HashSig.SLHDSA.Security.Wire`) restated in `SlhDsa/Security.lean`, with bridges showing its random-oracle scheme instantiated by SHAKE is `SlhDsa.sign`/`SlhDsa.verify` |
| 10 | The shared gates in CI (`assay-gates.yml`) | done |
| 11 | Differential tests against a C implementation (`Assay.Kat.Differential`; here slhdsa-c, since FIPS 205 has no NIST reference code) | done: all twelve sets agree on fresh and modified inputs, slhdsa-c under the sanitizers |

## Milestones

One pull request per milestone, each with every test passing locally.

1. **S0, ACVP conformance (done).** The byte-level interface, the fetch script, the ACVP runner on all
   three vector sets, correctness on the byte interface, CI.
2. **S1, security on the byte interface (done).** Restate VCVio's SHAKE unforgeability bound for the
   byte-level `sign`/`verify` of this repository, through the codec round trips.

# CLAUDE.md — assay-slhdsa project guidance

> This file and `AGENTS.md` must remain byte-identical below this header. When
> updating one, update both in the same commit.

## What this project is

assay-slhdsa checks SLH-DSA (NIST FIPS 205) on the Assay framework
(github.com/swva-technologies/assay) and VCVio. The algorithms, their correctness and their
unforgeability bounds are VCVio's `HashSig.SLHDSA`; this repository adds the byte-level
interface the NIST ACVP vectors exercise, reproduces every ACVP record of the twelve parameter
sets byte for byte, and proves theorems on that interface. Never duplicate what VCVio's
`HashSig.SLHDSA` provides: reuse it, and send generic improvements there. The target
(specification, ACVP-Server commit) is in `docs/PLAN.md`.

The Lean library and namespace are `SlhDsa`. Never declare anything in a top-level
`Torsor` namespace (Mathlib has `class Torsor`); Assay's namespace is `Assay`.

For state, see `docs/PLAN.md` (milestones and the scheme contract), `docs/API_SURFACE.md`
(headline declarations and status) and `docs/DEVELOPMENT.md` (design and specification
quirks).

## Build and run

```bash
./scripts/setup_lean_env.sh
source ~/.elan/env
lake exe cache get              # Mathlib build cache (blocked in some cloud sessions)
lake build
lake build SlhDsa.Parameters   # one module
.lake/packages/assay/gates/axiom_audit.sh SlhDsa
lake env lean scripts/HeadlineStatements.lean
./scripts/fetch_acvp.sh        # ACVP vector sets into kat/acvp/, SHA-256 checked
lake exe acvp                   # ACVP_TESTS, ACVP_FIRST, ACVP_SETS bound the run
./scripts/build_reference.sh   # slhdsa-c, under ASan and UBSan, into .lake/reference/
lake exe diff                   # differential tests against it (DIFF_CASES, DIFF_FILES, ...)
```

## Source layout

```
SlhDsa.lean              Root import file
SlhDsa/
  Parameters.lean        The twelve FIPS 205 parameter sets (VCVio's), names and sizes
  Scheme.lean            keygen, sign, verify on byte strings; internal, pure and pre-hash framing
  Correctness.lean       Honest signatures verify, on the byte interface
  Security.lean          VCVio's SUF-CMA bound for the SHAKE sets, bridged to the byte functions
scripts/
  setup_lean_env.sh      Lean environment setup
  HeadlineStatements.lean Headline statement freeze
  AcvpTests.lean         The ACVP vectors (`lake exe acvp`) on Assay's ACVP runner
  Differential.lean      Differential tests against a C implementation (`lake exe diff`) on Assay's runner
  fetch_acvp.sh          Fetches the ACVP vector sets at a pinned commit, checked by SHA-256
  build_reference.sh     Fetches slhdsa-c at a pinned commit, builds its drivers under ASan and UBSan
differential/
  slhdsa_nist_api.c, api.h  The NIST signature API over slhdsa-c, for Assay's differential driver
docs/
  PLAN.md                Target, reuse and milestones
  API_SURFACE.md         Headline declarations and status
  DEVELOPMENT.md         Design and specification quirks
```

**Dependencies.** `lakefile.lean` requires Assay at a pinned commit; Mathlib and VCVio come
through it. To move them, bump Assay first, then this pin, keep `lean-toolchain` equal to
Assay's, and pin the workflow in `.github/workflows/lean4-build.yml` to the same commit.

Before committing any `.lean` file, build that module with `lake build <Module.Path>`.

## Conventions

- `autoImplicit := false`; import only the Mathlib modules needed, never `import Mathlib`.
- Every file under `SlhDsa/` starts with `module`, imports its API with `public import`,
  and opens `@[expose] public section`. `scripts/*.lean` are not modules.
- One commit per completed work unit; every commit builds.
- No `axiom`, no `sorry`. Cryptographic assumptions are `Prop`-valued hypotheses.
- Generic results go upstream: a lemma that does not mention SLH-DSA belongs in Assay, a
  generic primitive (a block cipher, a hash, a generator) in VCVio's `VCVio/Algorithms/`.
- Names describe content, never provenance: no workstream, phase, audit, step, session or
  temporary markers in identifiers (Assay's `gates/check_naming.sh` in CI).
- Executable code on byte arrays; each executable function is proved equal to a
  mathematical specification or listed as tested only in `docs/API_SURFACE.md`.

## Absolute policies

- **Security-by-docstring prohibition.** An identifier named after a security property must
  prove it or carry it as an explicit hypothesis.
- **Release messaging.** Every external claim states the result's status from
  `docs/API_SURFACE.md`: Proved, Proved under assumption (name the assumption), Statement
  only (never cited), Tested.
- **Pull requests.** No agent-session URLs in PR bodies or review comments.
- **Findings about the reference.** A crash, an out-of-bounds access or a divergence from the
  specification is reported to the maintainer before anything else, and stays out of public
  repositories until its disclosure.

## Pre-merge checks

CI calls Assay's reusable workflow `assay-gates.yml` with roots `SlhDsa`: the build
without warnings, no `sorry`, no `axiom` declarations, manifest drift, hypothesis
consumption, the axiom audit, the headline statement freeze, the naming rule on new
declarations, a subset of the ACVP vectors (`lake exe acvp`), and differential tests
against a C implementation built under the sanitizers (`lake exe diff`).

/-
  SlhDsa on Assay
  Copyright (c) 2026 swva-technologies. MIT License; see LICENSE.
-/

import Lake
open Lake DSL

package assaySlhdsa where
  version := v!"0.1.0"
  leanOptions := #[
    ⟨`autoImplicit, false⟩,
    ⟨`linter.unusedVariables, true⟩,
    ⟨`weak.linter.docPrime, true⟩
  ]

-- The Assay framework at a pinned commit; Mathlib and VCVio come through it at its pins.
-- Keep `lean-toolchain` equal to Assay's, and pin `.github/workflows/lean4-build.yml` to the
-- same commit.
require assay from git "https://github.com/swva-technologies/assay" @ "7bfa27a8db4ae2e323ab2e32f6eaf964d3f0df03"

@[default_target]
lean_lib SlhDsa where
  srcDir := "."
  globs := #[.andSubmodules `SlhDsa]

-- The NIST ACVP vectors (`lake exe acvp`), on Assay's ACVP runner.
lean_exe acvp where
  root := `AcvpTests
  srcDir := "scripts"

-- Differential tests against a C implementation of FIPS 205, built by
-- `scripts/build_reference.sh` under the sanitizers.
lean_exe diff where
  root := `Differential
  srcDir := "scripts"

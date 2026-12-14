/-
  SlhDsa on Assay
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
require assay from git "https://github.com/swva-technologies/assay" @ "da6ce6a1a56ce45cdafd1e5d32b9ad8898d571e9"

@[default_target]
lean_lib SlhDsa where
  srcDir := "."
  globs := #[.andSubmodules `SlhDsa]

-- The NIST ACVP vectors (`lake exe acvp`), on Assay's ACVP runner.
lean_exe acvp where
  root := `AcvpTests
  srcDir := "scripts"

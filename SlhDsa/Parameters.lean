/-
Copyright (c) 2026 swva-technologies. All rights reserved.
Released under the MIT license as described in the file LICENSE.
-/
module

public import HashSig.SLHDSA.Params

/-!
# Parameter sets

The twelve parameter sets of FIPS 205 (Table 2) are VCVio's `SLHDSA.FipsParameterSet`, whose
arithmetic parameters and byte sizes VCVio proves equal to the table
(`SLHDSA.FipsParameterSet.derived_sizes_eq_expected`). This file names them as the NIST ACVP
vectors do and restates the sizes the vectors check.
-/

@[expose] public section

namespace SlhDsa

open SLHDSA

/-- A FIPS 205 parameter set (Table 2). -/
abbrev ParamSet := FipsParameterSet

/-- The parameter set named `name` in FIPS 205's spelling, such as `SLH-DSA-SHAKE-128f`. -/
def ParamSet.ofName? (name : String) : Option ParamSet :=
  FipsParameterSet.all.find? (·.name == name)

/-- Each parameter set is found by its name. -/
theorem ParamSet.ofName?_name (set : ParamSet) : ParamSet.ofName? set.name = some set := by
  cases set <;> rfl

/-- The public key, secret key and signature lengths of each parameter set are those of
FIPS 205 Table 2. -/
theorem ParamSet.sizes (set : ParamSet) :
    set.params.publicKeyBytes = set.expectedSizes.publicKey ∧
    set.params.secretKeyBytes = set.expectedSizes.secretKey ∧
    set.params.signatureBytes = set.expectedSizes.signature :=
  (FipsParameterSet.derived_sizes_eq_expected set).2

end SlhDsa

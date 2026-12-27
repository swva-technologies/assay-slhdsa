/-
Copyright (c) 2026 swva-technologies. All rights reserved.
Released under the MIT license as described in the file LICENSE.
-/
import Assay.Kat.Acvp
import SlhDsa

/-!
# NIST ACVP vectors

`lake exe acvp` checks the model against the three SLH-DSA vector sets of the NIST ACVP-Server
(`SLH-DSA-keyGen-FIPS205`, `SLH-DSA-sigGen-FIPS205`, `SLH-DSA-sigVer-FIPS205`), fetched into
`kat/acvp/` by `scripts/fetch_acvp.sh`, on `Assay.Kat.Acvp`'s runner:

* **keyGen**: the keys from the record's three seeds are the record's keys.
* **sigGen**: the signature of the record's message, under its interface (internal, pure or
  pre-hash with its digest), context and randomness (deterministic, or the record's
  `additionalRandomness`), is the record's signature.
* **sigVer**: verification returns the record's verdict (valid signatures, and signatures with
  a modified `R`, FORS or hypertree part, a modified message, or the wrong length).

`ACVP_TESTS`, `ACVP_FIRST` and `ACVP_SETS` bound the run (`Assay.Kat.Acvp.Config.fromEnv`).
-/

open Assay.Kat SlhDsa

namespace AcvpTests

/-- The bytes of a field as a list. -/
def field (t : Acvp.Test) (key : String) : IO (List SLHDSA.Byte) :=
  return (← t.bytes key).toList

/-- The record's parameter set. -/
def paramSet (t : Acvp.Test) : IO ParamSet := do
  let name ← t.str "parameterSet"
  let some set := ParamSet.ofName? name
    | throw (IO.userError s!"{t.label}: unknown parameter set {name}")
  pure set

/-- The record's framing: its interface, pre-hash mode, digest and context. -/
def framing (t : Acvp.Test) : IO Framing := do
  match ← t.str "signatureInterface" with
  | "internal" => pure .internal
  | "external" =>
    let context ← field t "context"
    match ← t.str "preHash" with
    | "pure" => pure (.pure context)
    | "preHash" =>
      let name ← t.str "hashAlg"
      let some alg := SLHDSA.Concrete.Prehash.Algorithm.ofName? name
        | throw (IO.userError s!"{t.label}: unknown digest {name}")
      pure (.prehash alg context)
    | m => throw (IO.userError s!"{t.label}: unknown preHash {m}")
  | i => throw (IO.userError s!"{t.label}: unknown signatureInterface {i}")

/-- keyGen: the keys from the record's seeds. -/
def keyGen (t : Acvp.Test) : IO Unit := do
  let set ← paramSet t
  let (pk, sk) := keygen set (← field t "skSeed") (← field t "skPrf") (← field t "pkSeed")
  Acvp.check (pk == (← field t "pk")) s!"{t.label}: public key mismatch"
  Acvp.check (sk == (← field t "sk")) s!"{t.label}: secret key mismatch"

/-- sigGen: the record's signature. -/
def sigGen (t : Acvp.Test) : IO Unit := do
  let set ← paramSet t
  let optRand ← if ← t.bool "deterministic" then pure none
    else pure (some (← field t "additionalRandomness"))
  match sign set (← framing t) (← field t "sk") (← field t "message") optRand with
  | .ok sig => Acvp.check (sig == (← field t "signature")) s!"{t.label}: signature mismatch"
  | .error e => throw (IO.userError s!"{t.label}: signing failed: {e}")

/-- sigVer: the record's verdict. -/
def sigVer (t : Acvp.Test) : IO Unit := do
  let set ← paramSet t
  let ok := verify set (← framing t) (← field t "pk") (← field t "message")
    (← field t "signature")
  Acvp.check (ok == (← t.bool "testPassed"))
    s!"{t.label}: verification returned {ok} ({← t.str "reason"})"

/-- The three vector sets, at ACVP-Server's revision `FIPS205`. -/
def checks : List Acvp.Check :=
  let mk (mode : String) (n : Nat) (run : Acvp.Test → IO Unit) : Acvp.Check :=
    { file := s!"SLH-DSA-{mode}-FIPS205", algorithm := "SLH-DSA", mode, revision := "FIPS205"
      expectedTests := n, paramSet := (·.str "parameterSet"), run }
  [mk "keyGen" 120 keyGen, mk "sigGen" 624 sigGen, mk "sigVer" 504 sigVer]

end AcvpTests

def main : IO Unit := do
  Acvp.run (← Acvp.Config.fromEnv { dir := "kat/acvp" }) AcvpTests.checks

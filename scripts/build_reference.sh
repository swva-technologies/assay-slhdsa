#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Fetch the C implementation of FIPS 205 by the PQ Code Package
# (github.com/pq-code-package/slhdsa-c) at a pinned commit into
# .lake/reference/src, and build, per parameter set, Assay's driver of the NIST
# signature API (differential/nist_sign_driver.c of the pinned Assay) over
# differential/slhdsa_nist_api.c, under AddressSanitizer and UBSan, as
# .lake/reference/<SLH-DSA-...>. `lake exe diff` runs them.
#
# Usage (from the repository root): scripts/build_reference.sh
set -euo pipefail

REPO="https://github.com/pq-code-package/slhdsa-c"
COMMIT="4d41884ab277ad7511fdc54123744a565b79b9a1"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/.lake/reference"
SRC="$OUT/src"
DRIVER="$ROOT/.lake/packages/assay/differential/nist_sign_driver.c"
CC="${CC:-cc}"
FLAGS=(-O1 -g -std=c99 -fsanitize=address,undefined -fno-sanitize-recover=all
  -fno-omit-frame-pointer)

[ -f "$DRIVER" ] || { echo "missing $DRIVER: run lake build first" >&2; exit 1; }

if ! { [ -d "$SRC/.git" ] && [ "$(git -C "$SRC" rev-parse HEAD)" = "$COMMIT" ]; }; then
  rm -rf "$SRC"
  mkdir -p "$SRC"
  git -C "$SRC" init -q
  git -C "$SRC" remote add origin "$REPO"
  git -C "$SRC" fetch -q --depth 1 origin "$COMMIT"
  git -C "$SRC" checkout -q FETCH_HEAD
fi

# FIPS 205's names and the implementation's.
for set in SHA2-128s:sha2_128s SHAKE-128s:shake_128s SHA2-128f:sha2_128f SHAKE-128f:shake_128f \
    SHA2-192s:sha2_192s SHAKE-192s:shake_192s SHA2-192f:sha2_192f SHAKE-192f:shake_192f \
    SHA2-256s:sha2_256s SHAKE-256s:shake_256s SHA2-256f:sha2_256f SHAKE-256f:shake_256f; do
  name="SLH-DSA-${set%:*}"
  "$CC" "${FLAGS[@]}" -DSLH_PARAM="slh_dsa_${set#*:}" -I"$ROOT/differential" -I"$SRC" \
    -o "$OUT/$name" "$DRIVER" "$ROOT/differential/slhdsa_nist_api.c" "$SRC"/*.c
  echo "built $OUT/$name"
done

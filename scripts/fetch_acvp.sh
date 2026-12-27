#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
#
# Fetch the NIST ACVP SLH-DSA vector sets into kat/acvp/ (data only), at a pinned commit of
# github.com/usnistgov/ACVP-Server, and check each file against its SHA-256.
set -euo pipefail

ACVP_COMMIT="c719d09ba78c58c8a2083f0967c23fafb2e088bc"
BASE="https://raw.githubusercontent.com/usnistgov/ACVP-Server/$ACVP_COMMIT/gen-val/json-files"

# vector set, SHA-256 of its internalProjection.json
FILES=(
  "SLH-DSA-keyGen-FIPS205 37e3005b8c9592ea602157e46eb7d9cd17d95455b9c5fc0c1a1a4726609c8592"
  "SLH-DSA-sigGen-FIPS205 88ebee9d9aa95a38cd4ecf6c0bb63668782c3af9a931acbcd6364f86e6693347"
  "SLH-DSA-sigVer-FIPS205 fc63f0985992bad1e68d24a74b3eec2b82199b4a94b06ba7195b61c44ec092d0"
)

dest="kat/acvp"
for entry in "${FILES[@]}"; do
  read -r name sum <<< "$entry"
  out="$dest/$name/internalProjection.json"
  if [ -f "$out" ] && echo "$sum  $out" | sha256sum -c --quiet - 2>/dev/null; then
    continue
  fi
  mkdir -p "$dest/$name"
  curl -fsSL --retry 4 -o "$out.tmp" "$BASE/$name/internalProjection.json"
  if ! echo "$sum  $out.tmp" | sha256sum -c --quiet -; then
    echo "error: $name/internalProjection.json does not match its SHA-256" >&2
    rm -f "$out.tmp"
    exit 1
  fi
  mv "$out.tmp" "$out"
done
echo "ACVP vector sets in $dest at ACVP-Server $ACVP_COMMIT"

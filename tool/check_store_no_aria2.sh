#!/usr/bin/env bash
# Fail if a store build artifact (AAB or APK) contains any aria2 native binary.
#
# Phase 2 downloads and any bundled `libaria2c.so` belong strictly to `full`
# builds. Gradle also excludes `**/libaria2c.so` when `FLAVOR=store`; this
# script verifies the final packaged artifact agrees.
#
# Usage: tool/check_store_no_aria2.sh <path/to/app-release.aab>
set -euo pipefail

artifact="${1:?usage: tool/check_store_no_aria2.sh <path/to/artifact.aab|apk>}"
if [ ! -f "$artifact" ]; then
  echo "error: artifact not found at $artifact" >&2
  exit 1
fi

if unzip -l "$artifact" | grep -i 'aria2'; then
  echo "FAIL: store artifact $artifact contains an aria2 binary!" >&2
  exit 1
fi

echo "OK: store artifact $artifact contains no aria2 binaries"

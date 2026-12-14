#!/usr/bin/env bash
# Fail if an Android `full` APK is missing bundled `libaria2c.so` for any
# release ABI, or if 64-bit binaries lack 16 KB ELF LOAD alignment.
#
# Companion to `tool/check_store_no_aria2.sh`.
#
# Usage: tool/check_full_has_aria2.sh <path/to/app-release.apk>
set -euo pipefail

artifact="${1:?usage: tool/check_full_has_aria2.sh <path/to/app-release.apk>}"
if [[ ! -f "$artifact" ]]; then
  echo "error: artifact not found at $artifact" >&2
  exit 1
fi

listing="$(unzip -l "$artifact")"
required_abis=(arm64-v8a armeabi-v7a x86_64)

for abi in "${required_abis[@]}"; do
  entry="lib/${abi}/libaria2c.so"
  if ! grep -Fq "$entry" <<< "$listing"; then
    echo "FAIL: full artifact $artifact is missing $entry!" >&2
    exit 1
  fi
done

# Verify 16 KB page alignment on 64-bit ABIs when readelf is available.
readelf_bin=""
if command -v readelf >/dev/null 2>&1; then
  readelf_bin="$(command -v readelf)"
elif command -v llvm-readelf >/dev/null 2>&1; then
  readelf_bin="$(command -v llvm-readelf)"
fi

if [[ -n "$readelf_bin" ]]; then
  tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/check-full-aria2.XXXXXX")"
  trap 'rm -rf "$tmp_dir"' EXIT
  for abi in arm64-v8a x86_64; do
    entry="lib/${abi}/libaria2c.so"
    unzip -q -o "$artifact" "$entry" -d "$tmp_dir"
    aligns="$("$readelf_bin" -lW "$tmp_dir/$entry" | awk '$1 == "LOAD" {print $NF}')"
    if [[ -z "$aligns" ]]; then
      echo "FAIL: could not read LOAD alignment of $entry" >&2
      exit 1
    fi
    while IFS= read -r align; do
      if (( $((align)) < 16384 )); then
        echo "FAIL: $entry has LOAD align $align (< 16384 / 16 KB)" >&2
        exit 1
      fi
    done <<< "$aligns"
  done
fi

echo "OK: full artifact $artifact bundles libaria2c.so for ${required_abis[*]}"

#!/usr/bin/env bash
# Build statically-linked, PIE, 16 KB page-aligned Android `libaria2c.so`
# executables from official upstream release tarballs (aria2, OpenSSL 3.5 LTS,
# zlib) using the Android NDK, and install them into:
#   android/app/src/full/jniLibs/<abi>/libaria2c.so
#
# Notes:
# - OpenSSL is configured with `no-shared no-module` so the legacy provider
#   (required by aria2's OpenSSL 3 initialization in `Platform.cc`) is compiled
#   statically into `libcrypto.a` with zero external `.so` modules.
# - `c-ares` is omitted so aria2 resolves DNS directly through Android Bionic's
#   `getaddrinfo()` / `netd` (works across Wi-Fi, cellular, VPN, Private DNS).
# - Every `LOAD` segment on 64-bit ABIs is aligned to 16 KB (`0x4000`) for
#   Android 15/16 16 KB page-size device compatibility.
# - `FLAVOR=store` Gradle builds still explicitly exclude `**/libaria2c.so`
#   even when these binaries exist on disk.
#
# Usage:
#   bash tool/build_android_aria2.sh [--abis "arm64-v8a armeabi-v7a x86_64"] [--out-dir <dir>]
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="${REPO_ROOT}/android/app/src/full/jniLibs"
TARGET_ABIS="arm64-v8a armeabi-v7a x86_64"
ANDROID_API="26"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --abis)
      TARGET_ABIS="$2"
      shift 2
      ;;
    --out-dir)
      OUT_DIR="$2"
      shift 2
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

# Pinned official upstream release tarballs + SHA-256 digests.
ZLIB_VERSION="1.3.1"
ZLIB_URL="https://github.com/madler/zlib/releases/download/v${ZLIB_VERSION}/zlib-${ZLIB_VERSION}.tar.gz"
ZLIB_SHA256="9a93b2b7dfdac77ceba5a558a580e74667dd6fede4585b91eefb60f03b72df23"

OPENSSL_VERSION="3.5.10"
OPENSSL_URL="https://github.com/openssl/openssl/releases/download/openssl-${OPENSSL_VERSION}/openssl-${OPENSSL_VERSION}.tar.gz"
OPENSSL_SHA256="809c73022dfbda5dc7c6c6908cb838d59cbbace61c02f4e6b5cbf0b3c456ca03"

ARIA2_VERSION="1.37.0"
ARIA2_URL="https://github.com/aria2/aria2/releases/download/release-${ARIA2_VERSION}/aria2-${ARIA2_VERSION}.tar.xz"
ARIA2_SHA256="60a420ad7085eb616cb6e2bdf0a7206d68ff3d37fb5a956dc44242eb2f79b66b"

find_ndk() {
  for candidate in \
    "${ANDROID_NDK_HOME:-}" \
    "${ANDROID_NDK_LATEST_HOME:-}" \
    "${ANDROID_NDK_ROOT:-}"; do
    if [[ -n "$candidate" && -d "$candidate/toolchains/llvm/prebuilt" ]]; then
      echo "$candidate"
      return 0
    fi
  done

  for sdk in \
    "${ANDROID_SDK_ROOT:-}" \
    "${ANDROID_HOME:-}" \
    "/usr/local/lib/android/sdk" \
    "${HOME}/Android/Sdk" \
    "${HOME}/Library/Android/sdk"; do
    if [[ -n "$sdk" && -d "$sdk/ndk" ]]; then
      local latest
      latest="$(find "$sdk/ndk" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -n 1)"
      if [[ -n "$latest" && -d "$latest/toolchains/llvm/prebuilt" ]]; then
        echo "$latest"
        return 0
      fi
    fi
  done

  return 1
}

NDK_DIR="$(find_ndk)" || {
  echo "error: Android NDK not found. Set ANDROID_NDK_HOME or ANDROID_NDK_LATEST_HOME." >&2
  exit 1
}
NDK_DIR="$(cd "$NDK_DIR" && pwd -P)"

TOOLCHAIN="$(find "$NDK_DIR/toolchains/llvm/prebuilt" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
if [[ -z "$TOOLCHAIN" || ! -x "$TOOLCHAIN/bin/clang" ]]; then
  echo "error: NDK LLVM toolchain not found under $NDK_DIR" >&2
  exit 1
fi

JOBS="$(nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 4)"
WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/myanime-aria2-build.XXXXXX")"
trap 'rm -rf "$WORK_DIR"' EXIT

DL_DIR="$WORK_DIR/downloads"
mkdir -p "$DL_DIR" "$OUT_DIR"

echo "Using Android NDK: $NDK_DIR"
echo "Using toolchain:   $TOOLCHAIN"
echo "Target ABIs:       $TARGET_ABIS (API $ANDROID_API)"
echo "Parallel jobs:     $JOBS"

sha256_check() {
  local file="$1"
  local expected="$2"
  local actual
  if command -v sha256sum >/dev/null 2>&1; then
    actual="$(sha256sum "$file" | awk '{print $1}')"
  else
    actual="$(shasum -a 256 "$file" | awk '{print $1}')"
  fi
  if [[ "$actual" != "$expected" ]]; then
    echo "error: SHA-256 mismatch for $file" >&2
    echo "  expected: $expected" >&2
    echo "  actual:   $actual" >&2
    exit 1
  fi
}

download_verified() {
  local url="$1"
  local dest="$2"
  local expected_sha="$3"
  echo "Downloading $(basename "$dest")..."
  curl -fsSL --retry 3 --retry-delay 2 -o "$dest" "$url"
  sha256_check "$dest" "$expected_sha"
}

download_verified "$ZLIB_URL" "$DL_DIR/zlib-${ZLIB_VERSION}.tar.gz" "$ZLIB_SHA256"
download_verified "$OPENSSL_URL" "$DL_DIR/openssl-${OPENSSL_VERSION}.tar.gz" "$OPENSSL_SHA256"
download_verified "$ARIA2_URL" "$DL_DIR/aria2-${ARIA2_VERSION}.tar.xz" "$ARIA2_SHA256"

verify_elf() {
  local bin="$1"
  local abi="$2"
  local check_16k="$3"
  local readelf_bin="$TOOLCHAIN/bin/llvm-readelf"
  if [[ ! -x "$readelf_bin" ]]; then
    readelf_bin="$(command -v readelf)"
  fi

  local elf_header
  elf_header="$("$readelf_bin" -h "$bin")"
  if ! grep -Eq 'Type:[[:space:]]+DYN' <<< "$elf_header"; then
    echo "FAIL: $bin ($abi) is not a PIE (DYN) ELF executable" >&2
    echo "$elf_header" >&2
    exit 1
  fi

  local elf_dynamic needed
  elf_dynamic="$("$readelf_bin" -d "$bin")"
  needed="$(awk -F'[][]' '/NEEDED/ {print $2}' <<< "$elf_dynamic")"
  while IFS= read -r lib; do
    [[ -z "$lib" ]] && continue
    case "$lib" in
      libc.so|libm.so|libdl.so|liblog.so) ;;
      *)
        echo "FAIL: $bin ($abi) has disallowed dynamic dependency: $lib" >&2
        echo "$elf_dynamic" >&2
        exit 1
        ;;
    esac
  done <<< "$needed"

  if [[ "$check_16k" == "yes" ]]; then
    local elf_segments aligns
    elf_segments="$("$readelf_bin" -lW "$bin")"
    aligns="$(awk '$1 == "LOAD" {print $NF}' <<< "$elf_segments")"
    if [[ -z "$aligns" ]]; then
      echo "FAIL: could not inspect LOAD segments of $bin ($abi)" >&2
      echo "$elf_segments" >&2
      exit 1
    fi
    while IFS= read -r align; do
      local align_dec=$((align))
      if (( align_dec < 16384 )); then
        echo "FAIL: $bin ($abi) LOAD segment align $align (< 16384 / 16 KB)" >&2
        echo "$elf_segments" >&2
        exit 1
      fi
    done <<< "$aligns"
  fi

  echo "Verified $bin ($abi): PIE, system-only NEEDED ($(echo "$needed" | tr '\n' ' ')), 16KB check=$check_16k, size=$(wc -c < "$bin") bytes"
}

build_abi() {
  local abi="$1"
  local host clang_prefix openssl_target extra_cflags extra_libs check_16k

  case "$abi" in
    arm64-v8a)
      host="aarch64-linux-android"
      clang_prefix="aarch64-linux-android${ANDROID_API}"
      openssl_target="android-arm64"
      extra_cflags=""
      extra_libs=""
      check_16k="yes"
      ;;
    armeabi-v7a)
      host="armv7a-linux-androideabi"
      clang_prefix="armv7a-linux-androideabi${ANDROID_API}"
      openssl_target="android-arm"
      extra_cflags="-march=armv7-a -mthumb"
      extra_libs="-latomic"
      check_16k="no"
      ;;
    x86_64)
      host="x86_64-linux-android"
      clang_prefix="x86_64-linux-android${ANDROID_API}"
      openssl_target="android-x86_64"
      extra_cflags=""
      extra_libs=""
      check_16k="yes"
      ;;
    *)
      echo "error: unsupported ABI: $abi" >&2
      exit 1
      ;;
  esac

  echo "============================================================"
  echo "Building aria2 ${ARIA2_VERSION} for Android ABI: ${abi}"
  echo "============================================================"

  local abi_work="$WORK_DIR/build_${abi}"
  local prefix="$abi_work/prefix"
  mkdir -p "$abi_work" "$prefix"

  local cc="$TOOLCHAIN/bin/${clang_prefix}-clang"
  local cxx="$TOOLCHAIN/bin/${clang_prefix}-clang++"
  local ar="$TOOLCHAIN/bin/llvm-ar"
  local ranlib="$TOOLCHAIN/bin/llvm-ranlib"
  local strip_bin="$TOOLCHAIN/bin/llvm-strip"

  # 1. Build static zlib
  tar -xzf "$DL_DIR/zlib-${ZLIB_VERSION}.tar.gz" -C "$abi_work"
  (
    cd "$abi_work/zlib-${ZLIB_VERSION}"
    CC="$cc" \
    AR="$ar" \
    RANLIB="$ranlib" \
    CFLAGS="-Os -fPIE ${extra_cflags}" \
    ./configure --static --prefix="$prefix" --libdir="$prefix/lib"
    make -j"$JOBS"
    make install
  )

  # 2. Build static OpenSSL 3.5 LTS with built-in legacy provider (`no-shared no-module`)
  tar -xzf "$DL_DIR/openssl-${OPENSSL_VERSION}.tar.gz" -C "$abi_work"
  (
    cd "$abi_work/openssl-${OPENSSL_VERSION}"
    unset CC CXX AR RANLIB LD CFLAGS CXXFLAGS CPPFLAGS LDFLAGS
    export ANDROID_NDK_ROOT="$NDK_DIR"
    export ANDROID_NDK_HOME="$NDK_DIR"
    export PATH="$TOOLCHAIN/bin:$PATH"
    ./Configure "$openssl_target" \
      "-D__ANDROID_API__=${ANDROID_API}" \
      no-shared \
      no-module \
      no-tests \
      no-docs \
      no-apps \
      no-ui-console \
      --prefix="$prefix" \
      --libdir=lib \
      -Os -fPIE
    make -j"$JOBS" build_sw
    make install_sw
  )

  # 3. Build aria2c (PIE executable, static deps, 16 KB page alignment)
  tar -xJf "$DL_DIR/aria2-${ARIA2_VERSION}.tar.xz" -C "$abi_work"
  (
    cd "$abi_work/aria2-${ARIA2_VERSION}"
    local build_triplet
    build_triplet="$(./config.guess)"
    ./configure \
      --host="$host" \
      --build="$build_triplet" \
      --prefix="$prefix" \
      --disable-nls \
      --disable-metalink \
      --disable-rpath \
      --enable-bittorrent \
      --with-openssl \
      --with-libz \
      --without-gnutls \
      --without-libnettle \
      --without-libgcrypt \
      --without-libgmp \
      --without-sqlite3 \
      --without-libxml2 \
      --without-libexpat \
      --without-libcares \
      --without-libssh2 \
      --without-libuv \
      CC="$cc" \
      CXX="$cxx" \
      AR="$ar" \
      RANLIB="$ranlib" \
      STRIP="$strip_bin" \
      CFLAGS="-Os -fPIE ${extra_cflags}" \
      CXXFLAGS="-Os -fPIE ${extra_cflags}" \
      CPPFLAGS="-I${prefix}/include -fPIE" \
      LDFLAGS="-fPIE -pie -L${prefix}/lib -static-libstdc++ -Wl,-z,max-page-size=16384 -Wl,-z,common-page-size=16384" \
      OPENSSL_CFLAGS="-I${prefix}/include" \
      OPENSSL_LIBS="-L${prefix}/lib -lssl -lcrypto -ldl ${extra_libs}" \
      ZLIB_CFLAGS="-I${prefix}/include" \
      ZLIB_LIBS="-L${prefix}/lib -lz" \
      PKG_CONFIG_LIBDIR="${prefix}/lib/pkgconfig" \
      PKG_CONFIG_PATH="${prefix}/lib/pkgconfig"

    make -j"$JOBS" -C lib
    make -j"$JOBS" -C deps
    # Pass `-Wc,-fPIE -Wc,-pie -Wc,-static-libstdc++` via libtool so libtool
    # does not strip `-pie` or `-static-libstdc++` when linking `aria2c`.
    make -j"$JOBS" -C src aria2c \
      LDFLAGS="-L${prefix}/lib -Wl,-z,max-page-size=16384 -Wl,-z,common-page-size=16384 -Wc,-fPIE -Wc,-pie -Wc,-static-libstdc++"

    local built_bin="src/aria2c"
    if [[ -f "src/.libs/aria2c" ]]; then
      built_bin="src/.libs/aria2c"
    fi
    mkdir -p "$OUT_DIR/$abi"
    cp "$built_bin" "$OUT_DIR/$abi/libaria2c.so"
    "$strip_bin" --strip-all "$OUT_DIR/$abi/libaria2c.so"
    chmod 0755 "$OUT_DIR/$abi/libaria2c.so"
  )

  verify_elf "$OUT_DIR/$abi/libaria2c.so" "$abi" "$check_16k"
}

for abi in $TARGET_ABIS; do
  build_abi "$abi"
done

echo "Done! Installed Android aria2c binaries under: $OUT_DIR"

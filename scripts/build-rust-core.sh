#!/bin/bash
set -euo pipefail

ROOT_DIR="${SRCROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
MANIFEST="$ROOT_DIR/rust-core/Cargo.toml"
OUTPUT_ROOT="$ROOT_DIR/rust-core/build"

export PATH="$HOME/.cargo/bin:$PATH"

if ! command -v cargo >/dev/null 2>&1; then
  echo "Cloudy requires Rust/Cargo. Install Rust with rustup, then reopen Xcode." >&2
  exit 1
fi

if [[ "${PLATFORM_NAME:-}" == "iphonesimulator" ]]; then
  ARM_TARGET="aarch64-apple-ios-sim"
  INTEL_TARGET="x86_64-apple-ios"

  cargo build --manifest-path "$MANIFEST" --release --target "$ARM_TARGET"
  cargo build --manifest-path "$MANIFEST" --release --target "$INTEL_TARGET"

  mkdir -p "$OUTPUT_ROOT/iphonesimulator"
  xcrun lipo -create \
    "$ROOT_DIR/rust-core/target/$ARM_TARGET/release/libcloudy_core.a" \
    "$ROOT_DIR/rust-core/target/$INTEL_TARGET/release/libcloudy_core.a" \
    -output "$OUTPUT_ROOT/iphonesimulator/libcloudy_core.a"
else
  DEVICE_TARGET="aarch64-apple-ios"
  cargo build --manifest-path "$MANIFEST" --release --target "$DEVICE_TARGET"

  mkdir -p "$OUTPUT_ROOT/iphoneos"
  cp "$ROOT_DIR/rust-core/target/$DEVICE_TARGET/release/libcloudy_core.a" \
    "$OUTPUT_ROOT/iphoneos/libcloudy_core.a"
fi

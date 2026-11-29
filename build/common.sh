#!/usr/bin/env bash
# AVR-Simulator-Toolchain: settings shared by every build script
# Carpenter Software, MIT (this file)

set -euo pipefail

# The repo's root, the versions, and the work folders
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/versions.env"
SRC="$ROOT/work/src"
BLD="$ROOT/work/build"
NATIVE="$ROOT/work/native"
WASMLIBS="$ROOT/work/wasm-libs"
DIST="$ROOT/dist"
JOBS="$(nproc)"
mkdir -p "$SRC" "$BLD" "$NATIVE" "$WASMLIBS" "$DIST"

# The native AVR tools (for avr-libc and the Arduino objects)
export PATH="$NATIVE/bin:$PATH"

# Emscripten's settings for each tool: an ES module that starts on
# callMain, with a file system the page writes into
EMCC_TOOL_FLAGS="-O2 -sMODULARIZE=1 -sEXPORT_ES6=1 -sINVOKE_RUN=0 \
-sEXPORTED_RUNTIME_METHODS=FS,callMain -sALLOW_MEMORY_GROWTH=1 \
-sINITIAL_MEMORY=33554432 -sSTACK_SIZE=8388608 -sFORCE_FILESYSTEM=1 \
-sENVIRONMENT=web,worker,node -sEXIT_RUNTIME=0"

say() {
  echo
  echo "==== $* ===="
}

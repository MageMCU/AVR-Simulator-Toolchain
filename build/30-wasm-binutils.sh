#!/usr/bin/env bash
# AVR-Simulator-Toolchain step 3: binutils for AVR built to WebAssembly (the
# assembler, the linker, and objcopy that run in the browser)
# Carpenter Software, MIT (this file)

source "$(dirname "$0")/common.sh"

# Emscripten's C library declares psignal(int, const char *), but
# configure's link test for it fails, so libiberty would define its own
# with another type and stop the build: configure is told it exists
export ac_cv_func_psignal=yes

say "binutils $BINUTILS_VERSION for AVR, to WebAssembly"
mkdir -p "$BLD/wasm-binutils" && cd "$BLD/wasm-binutils"
# The host is a 32 bit Linux to configure (WebAssembly is 32 bit); the
# compiler is emcc, and the build machine's own tools stay native
emconfigure "$SRC/binutils-$BINUTILS_VERSION/configure" --target=avr \
  --host=i686-pc-linux-gnu --build=x86_64-pc-linux-gnu \
  --disable-nls --disable-werror --disable-gdb --disable-sim \
  --disable-gprofng --disable-plugins --disable-shared \
  --enable-static --without-zstd --without-debuginfod \
  CC_FOR_BUILD=gcc CXX_FOR_BUILD=g++
emmake make -j"$JOBS" all-gas all-ld all-binutils \
  LDFLAGS="$EMCC_TOOL_FLAGS"

# Each tool as name.mjs (its loader) and name.wasm
mkdir -p "$DIST/avr/tools"
put() {
  local built="$1" name="$2"
  cp "$built" "$DIST/avr/tools/$name.mjs"
  cp "$built.wasm" "$DIST/avr/tools/$name.wasm"
}
put gas/as-new avr-as
put ld/ld-new avr-ld
put binutils/objcopy avr-objcopy
ls -l "$DIST/avr/tools"

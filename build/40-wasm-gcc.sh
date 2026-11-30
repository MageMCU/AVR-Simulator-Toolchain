#!/usr/bin/env bash
# AVR-Simulator-Toolchain step 4: GCC's C++ compiler for AVR (cc1plus) built to
# WebAssembly, with GMP, MPFR, and MPC built to WebAssembly first
# Carpenter Software, MIT (this file)

source "$(dirname "$0")/common.sh"

# Emscripten's C library declares psignal(int, const char *), but
# configure's link test for it fails, so libiberty would define its own
# with another type and stop the build: configure is told it exists
export ac_cv_func_psignal=yes

lib() {
  local name="$1" dir="$2"
  shift 2
  say "$name to WebAssembly"
  mkdir -p "$BLD/wasm-$name" && cd "$BLD/wasm-$name"
  emconfigure "$SRC/$dir/configure" --host=none --build=x86_64-pc-linux-gnu \
    --prefix="$WASMLIBS" --disable-shared --enable-static "$@" \
    CC_FOR_BUILD=gcc
  emmake make -j"$JOBS"
  emmake make install
}
lib gmp "gmp-$GMP_VERSION" --disable-assembly
lib mpfr "mpfr-$MPFR_VERSION" --with-gmp="$WASMLIBS"
lib mpc "mpc-$MPC_VERSION" --with-gmp="$WASMLIBS" --with-mpfr="$WASMLIBS"

say "GCC $GCC_VERSION cc1plus for AVR, to WebAssembly"
cd "$SRC/gcc-$GCC_VERSION"
# The in tree GMP, MPFR, and MPC links (from step 1) would be built for
# the host again; the WebAssembly builds above are used instead
rm -f gmp mpfr mpc
mkdir -p "$BLD/wasm-gcc" && cd "$BLD/wasm-gcc"
emconfigure "$SRC/gcc-$GCC_VERSION/configure" --target=avr \
  --host=i686-pc-linux-gnu --build=x86_64-pc-linux-gnu \
  --enable-languages=c,c++ --disable-nls --disable-libssp \
  --disable-shared --disable-plugin --disable-lto --with-dwarf2 \
  --with-avrlibc=yes --with-gmp="$WASMLIBS" --with-mpfr="$WASMLIBS" \
  --with-mpc="$WASMLIBS" MAKEINFO=missing \
  CC_FOR_BUILD=gcc CXX_FOR_BUILD=g++ \
  CFLAGS="-O2" CXXFLAGS="-O2 -std=gnu++98 -Wno-register"
# Only cc1plus: TARGET-gcc picks what is made in the gcc folder after its
# libraries (the default, all, also links tools such as gcov-tool, which
# need functions Emscripten lacks)
emmake make -j"$JOBS" all-gcc TARGET-gcc=cc1plus \
  LDFLAGS="$EMCC_TOOL_FLAGS"

mkdir -p "$DIST/avr/tools"
cp gcc/cc1plus "$DIST/avr/tools/cc1plus.mjs"
cp gcc/cc1plus.wasm "$DIST/avr/tools/cc1plus.wasm"
ls -l "$DIST/avr/tools"

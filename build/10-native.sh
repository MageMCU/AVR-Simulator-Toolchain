#!/usr/bin/env bash
# AVR-Simulator-Toolchain step 1: a native avr-gcc (binutils and GCC for the
# AVR, run on Linux), used to build avr-libc and the Arduino objects
# Carpenter Software, MIT (this file)

source "$(dirname "$0")/common.sh"

say "Native binutils $BINUTILS_VERSION for AVR"
mkdir -p "$BLD/native-binutils" && cd "$BLD/native-binutils"
"$SRC/binutils-$BINUTILS_VERSION/configure" --target=avr \
  --prefix="$NATIVE" --disable-nls --disable-werror \
  --disable-gdb --disable-sim --disable-gprofng
make -j"$JOBS"
make install

say "Native GCC $GCC_VERSION for AVR (C and C++)"
cd "$SRC/gcc-$GCC_VERSION"
ln -sfn "../gmp-$GMP_VERSION" gmp
ln -sfn "../mpfr-$MPFR_VERSION" mpfr
ln -sfn "../mpc-$MPC_VERSION" mpc
for p in "$ROOT"/patches/gcc-*.patch; do
  [ -f "$p" ] && patch -p1 -N < "$p" || true
done
mkdir -p "$BLD/native-gcc" && cd "$BLD/native-gcc"
"$SRC/gcc-$GCC_VERSION/configure" --target=avr --prefix="$NATIVE" \
  --enable-languages=c,c++ --disable-nls --disable-libssp \
  --disable-libada --with-dwarf2 --disable-shared \
  --with-avrlibc=yes MAKEINFO=missing \
  CFLAGS="-O2 -fcommon" CXXFLAGS="-O2 -std=gnu++98"
make -j"$JOBS" all-gcc all-target-libgcc
make install-gcc install-target-libgcc
avr-gcc --version

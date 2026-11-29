#!/usr/bin/env bash
# AVR-Simulator-Toolchain step 2: avr-libc (the C library for the AVR), built
# with the native avr-gcc
# Carpenter Software, MIT (this file)

source "$(dirname "$0")/common.sh"

say "avr-libc $AVRLIBC_VERSION"
mkdir -p "$BLD/avr-libc" && cd "$BLD/avr-libc"
"$SRC/avr-libc-$AVRLIBC_VERSION/configure" --host=avr \
  --build="$("$SRC/avr-libc-$AVRLIBC_VERSION/config.guess")" \
  --prefix="$NATIVE"
make -j"$JOBS"
make install

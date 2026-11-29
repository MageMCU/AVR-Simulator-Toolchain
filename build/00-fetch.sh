#!/usr/bin/env bash
# AVR-Simulator-Toolchain step 0: the source of every part, from its home
# Carpenter Software, MIT (this file)
#
# Each archive is kept in work/src and published with the release (the
# GPL's Corresponding Source); SHA256SUMS records the exact files.

source "$(dirname "$0")/common.sh"
cd "$SRC"

# get URL [NAME]: download once (NAME when the URL's own name is only
# a version number)
get() {
  local url="$1" file="${2:-$(basename "$1")}"
  if [ ! -f "$file" ]; then
    curl -fL --retry 5 -o "$file" "$url"
  fi
}

GNU=https://ftp.gnu.org/gnu
INFRA=https://gcc.gnu.org/pub/gcc/infrastructure
say "Fetching the sources"
get "$GNU/gcc/gcc-$GCC_VERSION/gcc-$GCC_VERSION.tar.xz"
get "$GNU/binutils/binutils-$BINUTILS_VERSION.tar.xz"
get "$INFRA/gmp-$GMP_VERSION.tar.bz2"
get "$INFRA/mpfr-$MPFR_VERSION.tar.bz2"
get "$INFRA/mpc-$MPC_VERSION.tar.gz"
# avr-libc 2.1.0 was released on Savannah (GitHub releases begin at
# 2.2.0)
get "https://download.savannah.gnu.org/releases/avr-libc/\
avr-libc-$AVRLIBC_VERSION.tar.bz2"
get "https://github.com/arduino/ArduinoCore-avr/archive/refs/tags/\
$ARDUINO_AVR_VERSION.tar.gz" "ArduinoCore-avr-$ARDUINO_AVR_VERSION.tar.gz"
get "https://github.com/arduino-libraries/Servo/archive/refs/tags/\
$SERVO_VERSION.tar.gz" "Servo-$SERVO_VERSION.tar.gz"

say "Unpacking"
for f in *.tar.*; do
  tar -xf "$f"
done
sha256sum *.tar.* > "$ROOT/work/SHA256SUMS"
cat "$ROOT/work/SHA256SUMS"

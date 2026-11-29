#!/usr/bin/env bash
# AVR-Simulator-Toolchain step 5: the compiler's assets: the Arduino core and
# the Wire, SPI, and Servo libraries compiled for the ATmega328P (the
# Uno), their headers, avr-libc, libgcc, the start up file, the linker
# script, and assets/manifest.json (the list avrc-worker.js reads)
# Carpenter Software, MIT (this file)

source "$(dirname "$0")/common.sh"

CORE_SRC="$SRC/ArduinoCore-avr-$ARDUINO_AVR_VERSION"
SERVO_SRC="$SRC/Servo-$SERVO_VERSION"
A="$DIST/avr/assets"
rm -rf "$A"
mkdir -p "$A/objects" "$A/libs" "$A/ldscripts" "$A/fs"

# The flags the Arduino IDE uses for the Uno (link time optimization is
# left out: the browser links without it)
MCU="-mmcu=atmega328p -DF_CPU=16000000L -DARDUINO=10819 \
-DARDUINO_AVR_UNO -DARDUINO_ARCH_AVR"
INC="-I$CORE_SRC/cores/arduino -I$CORE_SRC/variants/standard \
-I$CORE_SRC/libraries/Wire/src -I$CORE_SRC/libraries/Wire/src/utility \
-I$CORE_SRC/libraries/SPI/src -I$SERVO_SRC/src"
CFLAGS="-Os -w -std=gnu11 -ffunction-sections -fdata-sections $MCU $INC"
CXXFLAGS="-Os -w -std=gnu++11 -fpermissive -fno-exceptions \
-ffunction-sections -fdata-sections -fno-threadsafe-statics $MCU $INC"
SFLAGS="-x assembler-with-cpp $MCU $INC"

# One source file to one object, named prefix_name.o
build() {
  local prefix="$1" file="$2" base out
  base="$(basename "${file%.*}")"
  # wiring_pulse has both a .c and a .S: the assembly one keeps its own
  # name
  case "$file" in *.S) base="${base}_S" ;; esac
  out="$A/objects/${prefix}_${base}.o"
  case "$file" in
    *.c) avr-gcc $CFLAGS -c "$file" -o "$out" ;;
    *.cpp) avr-g++ $CXXFLAGS -c "$file" -o "$out" ;;
    *.S) avr-gcc $SFLAGS -c "$file" -o "$out" ;;
  esac
  echo "/objects/${prefix}_${base}.o"
}

say "The Arduino AVR core $ARDUINO_AVR_VERSION"
CORE_OBJS=()
for f in "$CORE_SRC"/cores/arduino/*.{c,cpp,S}; do
  [ -f "$f" ] || continue
  CORE_OBJS+=("$(build core "$f")")
done

say "Wire, SPI (core libraries) and Servo $SERVO_VERSION"
WIRE=("$(build lib "$CORE_SRC/libraries/Wire/src/Wire.cpp")"
  "$(build lib "$CORE_SRC/libraries/Wire/src/utility/twi.c")")
SPIO=("$(build lib "$CORE_SRC/libraries/SPI/src/SPI.cpp")")
SERVOO=("$(build lib "$SERVO_SRC/src/avr/Servo.cpp")")

say "Headers, libraries, start up file, linker script"
copy_h() {
  local from="$1" to="$2"
  mkdir -p "$A/fs$to"
  (cd "$from" && find . -name '*.h' -print0 | \
    xargs -0 -I{} cp --parents {} "$A/fs$to/")
}
copy_h "$CORE_SRC/cores/arduino" /arduino/core
copy_h "$CORE_SRC/variants/standard" /arduino/variant
copy_h "$CORE_SRC/libraries/Wire/src" /arduino/libraries/Wire/src
copy_h "$CORE_SRC/libraries/SPI/src" /arduino/libraries/SPI/src
copy_h "$SERVO_SRC/src" /libraries/Servo/src
# Ask the compiler where its files are, so the same lines work for the
# native build (work/native) and for a distribution's avr-gcc
where() {
  avr-gcc -mmcu=atmega328p -print-file-name="$1"
}
LIBC_INC="$(printf '#include <avr/io.h>\n' | \
  avr-gcc -mmcu=atmega328p -x c -M - | tr ' \\' '\n\n' | \
  grep '/avr/io.h$' | head -1)"
LIBC_INC="$(dirname "$(dirname "$LIBC_INC")")"
GCC_INC="$(where include)"
GCC_FIXED="$(where include-fixed)"
copy_h "$LIBC_INC" /sysroot/avr/include
copy_h "$GCC_INC" /sysroot/gcc/include
[ -d "$GCC_FIXED" ] && copy_h "$GCC_FIXED" /sysroot/gcc/include
# The simulator runs only the ATmega328P: avr/io.h picks iom328p.h, so
# the 265 other chips' files (19 MB) stay out of the download
find "$A/fs/sysroot/avr/include/avr" -name 'io?*.h' \
  ! -name 'iom328p.h' -delete
cp "$(avr-gcc -mmcu=atmega328p -print-libgcc-file-name)" "$A/libs/libgcc.a"
# libatmega328p.a holds the chip's own avr-libc functions (EEPROM)
for f in libc.a libm.a libatmega328p.a crtatmega328p.o; do
  cp "$(where "$f")" "$A/libs/$f"
done
# The linker script: avr-ld's own folder of scripts
LDS="$(dirname "$(where libc.a)")/../ldscripts/avr5.xn"
[ -f "$LDS" ] || LDS="$(find "$NATIVE" /usr/lib/avr /usr/avr \
  -path '*ldscripts/avr5.xn' 2>/dev/null | head -1)"
cp "$LDS" "$A/ldscripts/avr5.xn"

say "assets/manifest.json"
HEADERS=$(cd "$A/fs" && find . -type f | sed 's#^\.##' | sort)
python3 - "$A/manifest.json" "$TOOLCHAIN_VERSION" <<PY
import json, sys
out, version = sys.argv[1], sys.argv[2]
headers = """$HEADERS""".split()
core = """${CORE_OBJS[*]}""".split()
json.dump({
  "version": version,
  "headerFiles": headers,
  "core": core,
  "startup": "/libs/crtatmega328p.o",
  "linkerScript": "/ldscripts/avr5.xn",
  "link": ["/libs/libgcc.a", "/libs/libm.a", "/libs/libc.a",
           "/libs/libatmega328p.a"],
  "libraries": [
    {"header": "Wire.h", "dir": "/arduino/libraries/Wire/src",
     "objects": """${WIRE[*]}""".split()},
    {"header": "SPI.h", "dir": "/arduino/libraries/SPI/src",
     "objects": """${SPIO[*]}""".split()},
    {"header": "Servo.h", "dir": "/libraries/Servo/src",
     "objects": """${SERVOO[*]}""".split()},
  ],
}, open(out, "w"), indent=1)
PY
echo "core objects: ${#CORE_OBJS[@]}"
ls "$A/objects"

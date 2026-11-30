# AVR-Simulator-Toolchain

The compiler of the AVR Simulator (carpentersoftware.com, Tools):
GCC 7.3.0 and GNU binutils 2.42 for the ATmega328P, built to
WebAssembly so that a sketch compiles in the student's own browser, and
the Arduino AVR core compiled for the Uno. Nothing is sent to a server.

Author: Jesse Carpenter (Carpenter Software)
Designed: Jesse Carpenter and Claude (Anthropic)
Version: 1.0.0, 20261129

## Why this repository exists

GCC and binutils are licensed under the GNU GPL v3. A website that
serves them must also offer their Corresponding Source: the source, any
patches, and the scripts used to build them (GPL v3, sections 1 and 6).
This repository is that source for the files the AVR Simulator
serves. The site's avr/SOURCE.html links to the release tag it uses.
The simulator itself is MIT; the GPL does not extend to it (an
aggregate, GPL v3 section 5), nor to programs the students compile (the
GCC Runtime Library Exception).

## Versions

This toolchain has its own version (MAJOR.MINOR.FIXES), apart from the
simulator's; many simulator releases use the same toolchain.

| Part | Changes when |
|---|---|
| MAJOR | A new GCC or binutils version |
| MINOR | A new Arduino core version, or an added library |
| FIXES | A build fix that leaves the tools the same |

Each version is a tag (v1.0.0) with its release. The site's source page
names the tag it serves. Tags are never moved or deleted while a site
serves them.

## What the build makes

| File in the release | What it is |
|---|---|
| avr-toolchain-1.0.0.zip | The folder avr/ for the site: tools/ (cc1plus, avr-as, avr-ld, avr-objcopy as .wasm and .mjs) and assets/ (headers, the Arduino objects, avr-libc, libgcc, the start up file, the linker script, manifest.json), with the license texts |
| avr-toolchain-1.0.0-source.tar | The Corresponding Source: every upstream archive, this repository's scripts and patches, SHA256SUMS |
| SHA256SUMS | Checksums of both |

## How it builds

GitHub Actions (.github/workflows/build.yml) runs on every push and
keeps the result as a build artifact for 30 days; a version tag
(v1.0.0) also publishes the release. A push that changes only .md
files does not rebuild. The steps, each in build/:

| Step | Script | What |
|---|---|---|
| 0 | 00-fetch.sh | Fetches every source archive from its home and records SHA256SUMS |
| 1 | 10-native.sh | A native avr-gcc and binutils (to build the libraries) |
| 2 | 20-avr-libc.sh | avr-libc |
| 3 | 30-wasm-binutils.sh | as, ld, objcopy to WebAssembly (Emscripten) |
| 4 | 40-wasm-gcc.sh | GMP, MPFR, MPC, then cc1plus to WebAssembly |
| 5 | 50-arduino.sh | The Arduino core (with WInterrupts, so attachInterrupt() links), Wire, SPI, Servo; avr-libc for the ATmega328P only (with libatmega328p.a for EEPROM); assets/manifest.json, the list the site's compiler reads |
| 6 | 60-package.sh | The release files |
| 7 | tests/selftest.mjs | Compiles the sketches in tests/sketches with the new WebAssembly tools, the same four steps the site runs; the release is published only when every sketch builds and fits the Uno's 32,256 bytes |

The versions are pinned in versions.env. The licenses: COPYING (GPL v3),
COPYING.LIB (LGPL 2.1), COPYING.RUNTIME (the GCC Runtime Library
Exception), LICENSE (MIT, this repository's own files); see SOURCE.md.

## Revisions

| Version | Date | Change |
|---|---|---|
| 1.0.0 | 20261129 | The third build stopped at step 4 (steps 0 to 3 passed; binutils built to WebAssembly): make all-gcc also links gcov-tool, which needs ftw, absent in Emscripten; step 4 now makes only cc1plus (TARGET-gcc=cc1plus) |
| 1.0.0 | 20261129 | The second build stopped at step 3: libiberty's own psignal conflicted with Emscripten's; steps 3 and 4 now tell configure that psignal exists (reproduced and checked with Emscripten on GCC 7.3.0's libiberty) |
| 1.0.0 | 20261129 | The first build stopped at step 0: avr-libc 2.1.0 is fetched from Savannah, its home (GitHub releases begin at 2.2.0). The GitHub actions moved to their Node.js 24 versions (checkout v6, cache v5, upload-artifact v6, setup-node v6) |
| 1.0.0 | 20261129 | First version: the build scripts, the workflow, the self test, the notices. The toolchain keeps its own version, apart from the simulator's. Step 5 and the self test were run with a native avr-gcc 7.3.0 and stand-in WebAssembly tools: Blink, a sketch using every library with attachInterrupt, tone, and EEPROM, and a math and String sketch all build (2,402, 7,316, and 7,230 bytes); the assets are 2.7 MB |

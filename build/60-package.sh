#!/usr/bin/env bash
# AVR-Simulator-Toolchain step 6: the release: the site's avr/tools and
# avr/assets (avr-toolchain-<version>.zip), and the Corresponding
# Source (avr-toolchain-<version>-source.tar: every source archive,
# this repo's scripts and patches, and SHA256SUMS)
# Carpenter Software, MIT (this file)

source "$(dirname "$0")/common.sh"

say "Licenses and notices into the site files"
cp "$ROOT/COPYING" "$ROOT/COPYING.LIB" "$ROOT/COPYING.RUNTIME" "$DIST/avr/"
cp "$ROOT/SOURCE.md" "$DIST/avr/TOOLCHAIN-SOURCE.md"

say "The site files"
cd "$DIST"
rm -f "avr-toolchain-$TOOLCHAIN_VERSION.zip"
zip -qr "avr-toolchain-$TOOLCHAIN_VERSION.zip" avr

say "The Corresponding Source"
STAGE="$ROOT/work/source-$TOOLCHAIN_VERSION"
rm -rf "$STAGE" && mkdir -p "$STAGE/archives"
cp "$SRC"/*.tar.* "$STAGE/archives/"
cp "$ROOT/work/SHA256SUMS" "$STAGE/"
(cd "$ROOT" && git ls-files -z 2>/dev/null | \
  xargs -0 -I{} cp --parents {} "$STAGE/") || \
  cp -r "$ROOT/build" "$ROOT/patches" "$ROOT/versions.env" \
    "$ROOT/README.md" "$ROOT/SOURCE.md" "$ROOT"/COPYING* "$STAGE/"
tar -C "$ROOT/work" -cf "$DIST/avr-toolchain-$TOOLCHAIN_VERSION-source.tar" \
  "source-$TOOLCHAIN_VERSION"
(cd "$DIST" && sha256sum avr-toolchain-* > SHA256SUMS)
ls -l "$DIST"

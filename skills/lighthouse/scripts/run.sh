#!/usr/bin/env bash
# Run Lighthouse (mobile, simulated throttling) against a URL and save JSON.
# Usage: ./run.sh <report-name> <url>
# Requires setup.sh to have run (PREFIX defaults to /tmp/lh).
set -u
PREFIX=${PREFIX:-/tmp/lh}
cd "$PREFIX"
LIBDIRS=$(find "$PREFIX/libs" -name "*.so*" -printf '%h\n' | sort -u | tr '\n' ':')
export CHROME_PATH="$PREFIX/chrome-headless-shell-linux64/chrome-headless-shell"
export LD_LIBRARY_PATH="$LIBDIRS"
export FONTCONFIG_FILE="$PREFIX/fonts.conf"
./node_modules/.bin/lighthouse "$2" \
  --chrome-flags="--headless --no-sandbox --disable-gpu --disable-dev-shm-usage" \
  --only-categories=performance,accessibility,best-practices,seo \
  --form-factor=mobile \
  --output=json --output-path="$PREFIX/$1.json" --quiet

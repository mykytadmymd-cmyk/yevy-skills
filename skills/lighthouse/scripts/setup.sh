#!/usr/bin/env bash
# One-time Lighthouse probe setup in a container WITHOUT root.
# Verified on Ubuntu 24.04 agent container, Chrome for Testing 141, Lighthouse 13.
# Idempotent: safe to re-run; it overwrites the downloads and reinstalls lighthouse.
set -euo pipefail
PREFIX=${PREFIX:-/tmp/lh}
CHROME_VERSION=${CHROME_VERSION:-141.0.7390.54}
mkdir -p "$PREFIX" "$PREFIX/apt/lists" "$PREFIX/apt/cache" "$PREFIX/apt/archives" \
  "$PREFIX/apt/state" "$PREFIX/libs" "$PREFIX/fontcache"
cd "$PREFIX"

# 1. Chrome headless shell (lighter than full Chrome; enough for Lighthouse).
# Pinned version from Chrome for Testing's official bucket over HTTPS; the
# archive is integrity-tested and extracted member-by-member (no extractall:
# a malicious archive could write outside the prefix via ../ entries).
curl -fsS -o shell.zip \
  "https://storage.googleapis.com/chrome-for-testing-public/${CHROME_VERSION}/linux64/chrome-headless-shell-linux64.zip"
python3 - <<'PY'
import zipfile
prefix = "chrome-headless-shell-linux64/"
with zipfile.ZipFile("shell.zip") as z:
    bad = z.testzip()
    if bad:
        raise SystemExit(f"corrupt archive member: {bad}")
    members = [n for n in z.namelist() if n.startswith(prefix) and ".." not in n.split("/")]
    if not members:
        raise SystemExit("unexpected archive layout: no chrome-headless-shell members")
    z.extractall(".", members)
PY
chmod +x chrome-headless-shell-linux64/chrome-headless-shell

# 2. Shared libraries without root: run apt entirely in userland directories.
APT_OPTS=(-o Dir::State::lists="$PREFIX/apt/lists" -o Dir::Cache="$PREFIX/apt/cache" \
  -o Dir::Cache::archives="$PREFIX/apt/archives" -o Debug::NoLocking=1 \
  -o APT::Sandbox::User="$(whoami)")
apt-get "${APT_OPTS[@]}" update
cp /var/lib/dpkg/status "$PREFIX/apt/status"
apt-get "${APT_OPTS[@]}" -o Dir::State::status="$PREFIX/apt/status" \
  install --download-only --no-install-recommends -y \
  libnss3 libnspr4 libatk1.0-0t64 libatk-bridge2.0-0t64 libatspi2.0-0t64 libdbus-1-3 \
  libx11-6 libxcomposite1 libxdamage1 libxext6 libxfixes3 libxrandr2 libasound2t64 \
  libgbm1 libglib2.0-0t64 libxcb1 libxkbcommon0 fontconfig fonts-dejavu-core
for f in "$PREFIX"/apt/archives/*.deb; do dpkg -x "$f" "$PREFIX/libs"; done

# 3. Fontconfig. Without fonts Chrome aborts:
#    FATAL SkFontMgr_FontConfigInterface.cpp ... Not implemented
cat > "$PREFIX/fonts.conf" <<EOF
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "fonts.dtd">
<fontconfig>
  <dir>$PREFIX/libs/usr/share/fonts</dir>
  <cachedir>$PREFIX/fontcache</cachedir>
</fontconfig>
EOF

# 4. Lighthouse itself, pinned to the major verified here.
LIGHTHOUSE_VERSION=${LIGHTHOUSE_VERSION:-13}
npm init -y >/dev/null 2>&1
npm i "lighthouse@${LIGHTHOUSE_VERSION}" --no-audit --no-fund

echo "Setup complete. Run: $PREFIX/run.sh <report-name> <url>"

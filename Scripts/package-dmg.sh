#!/bin/zsh
# Build in a fresh staging directory. No app or HAL installation.
set -euo pipefail
cd "${0:A:h:h}"
version=$(plutil -extract CFBundleShortVersionString raw Packaging/SpeakerRouter-Info.plist)
[[ "$version" =~ '^[0-9]+\.[0-9]+\.[0-9]+$' ]] || { echo "Invalid app version" >&2; exit 1; }
release="$PWD/DerivedData/Releases"
tools="$PWD/DerivedData/dmg-tools"
mkdir -p "$release"
stage=$(mktemp -d "$release/build.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT

if [[ ! -x "$tools/bin/python" ]]; then
  python=${PYTHON:-python3}
  "$python" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 11) else "Set PYTHON to Python 3.11 or newer.")'
  "$python" -m venv "$tools"
fi
"$tools/bin/python" -m pip install --disable-pip-version-check -q -r Packaging/dmg-requirements.txt
UNIVERSAL=1 ./Scripts/build-app.sh "$stage"
swift Packaging/DMGBackground.swift "$stage"
name="SpeakerRouter-$version.dmg"
"$tools/bin/dmgbuild" -s Packaging/dmg-settings.py -D "stage=$stage" SpeakerRouter "$stage/$name"
./Scripts/verify-dmg.sh "$stage/$name"
cd "$stage"
shasum -a 256 "$name" > "$name.sha256"
mv "$name" "$name.sha256" "$release/"
cd "$release"
shasum -a 256 -c "$name.sha256"
cat "$name.sha256"
echo "$release/$name"

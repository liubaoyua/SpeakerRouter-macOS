#!/bin/zsh
set -euo pipefail
[[ $# == 1 ]] || { echo "Usage: $0 SpeakerRouter-X.Y.Z.dmg" >&2; exit 1; }
image=${1:A}
cd "${0:A:h:h}"
version=$(plutil -extract CFBundleShortVersionString raw Packaging/SpeakerRouter-Info.plist)
[[ ${image:t} == "SpeakerRouter-$version.dmg" ]] || { echo "Unexpected DMG name" >&2; exit 1; }
hdiutil verify "$image"
mount=$(mktemp -d)
trap 'rmdir "$mount"' EXIT
hdiutil attach -readonly -nobrowse -mountpoint "$mount" "$image"
trap 'hdiutil detach "$mount" && rmdir "$mount"' EXIT

app="$mount/SpeakerRouter.app"
contents="$app/Contents"
driver="$contents/Resources/SpeakerRouterHAL.driver"
adapter="$contents/Frameworks/MediaRemoteAdapter.framework"
[[ $(readlink "$mount/Applications") == /Applications ]]
cmp Packaging/SpeakerRouter-Info.plist "$contents/Info.plist"
cmp Driver/SpeakerRouterHAL/SpeakerRouterHAL-Info.plist "$driver/Contents/Info.plist"
test -s "$driver/Contents/Resources/en.lproj/Localizable.strings"
cmp Scripts/driver-manager.sh "$contents/Resources/driver-manager.sh"
cmp ThirdParty/mediaremote-adapter/bin/mediaremote-adapter.pl "$contents/Resources/MediaRemoteAdapter/mediaremote-adapter.pl"
cmp Assets/SpeakerRouter.icns "$contents/Resources/SpeakerRouter.icns"
for license in NullAudio SpeakerRouter MediaRemoteAdapter Lucide; do
  test -s "$contents/Resources/ThirdPartyLicenses/$license-LICENSE"
done
for bundle in "$driver" "$adapter" "$app"; do
  codesign --verify --deep --strict --all-architectures --verbose "$bundle"
done
for binary in "$contents/MacOS/SpeakerRouterApp" "$contents/Helpers/SpeakerRouterGuard" \
  "$contents/Helpers/SpeakerRouterBluetoothRecovery" "$driver/Contents/MacOS/SpeakerRouterHAL" \
  "$adapter/MediaRemoteAdapter"; do
  test -x "$binary"
  archs=$(lipo -archs "$binary")
  echo "${binary:t}: $archs"
  [[ " $archs " == *" arm64 "* && " $archs " == *" x86_64 "* ]]
done

DerivedData/dmg-tools/bin/python - "$mount" <<'PY'
import sys
from pathlib import Path
from ds_store import DSStore

root = Path(sys.argv[1])
with DSStore.open(str(root / ".DS_Store"), "r") as store:
    view = store["."]["icvp"]
    assert view["backgroundType"] == 2 and view["backgroundImageAlias"]
    assert (root / ".background.tiff").stat().st_size > 0
    assert view["arrangeBy"] == "none"
    assert store["SpeakerRouter.app"]["Iloc"] == (157, 208)
    assert store["Applications"]["Iloc"] == (503, 208)
    print("Finder:", store["."]["bwsp"]["WindowBounds"], "icon size", view["iconSize"])
PY

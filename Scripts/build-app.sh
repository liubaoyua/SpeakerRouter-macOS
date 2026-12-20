#!/bin/zsh

set -euo pipefail

script_dir=${0:A:h}
project_dir=${script_dir:h}
output_root=${1:-"${project_dir}/DerivedData/Products"}
bundle="${output_root}/SpeakerRouter.app"
contents="${bundle}/Contents"
driver_output_root="${project_dir}/DerivedData/ManualBuild"
adapter_output_root="${project_dir}/DerivedData/MediaRemoteAdapterBuild"

cd "${project_dir}"
"${project_dir}/Scripts/build-driver.sh" "${driver_output_root}"
"${project_dir}/Scripts/build-mediaremote-adapter.sh" "${adapter_output_root}"
build_args=(-c release)
if [[ ${UNIVERSAL:-0} == 1 ]]; then
  build_args+=(--arch arm64 --arch x86_64)
fi
for product in SpeakerRouterApp SpeakerRouterGuard SpeakerRouterBluetoothRecovery; do
  swift build "${build_args[@]}" --product "$product"
done
bin_dir=$(swift build "${build_args[@]}" --show-bin-path)

mkdir -p \
  "${contents}/MacOS" \
  "${contents}/Helpers" \
  "${contents}/Frameworks" \
  "${contents}/Resources/MediaRemoteAdapter" \
  "${contents}/Resources/ThirdPartyLicenses"
cp "${bin_dir}/SpeakerRouterApp" \
  "${contents}/MacOS/SpeakerRouterApp"
cp "${bin_dir}/SpeakerRouterGuard" \
  "${contents}/Helpers/SpeakerRouterGuard"
cp "${bin_dir}/SpeakerRouterBluetoothRecovery" \
  "${contents}/Helpers/SpeakerRouterBluetoothRecovery"
/usr/bin/ditto "${driver_output_root}/SpeakerRouterHAL.driver" \
  "${contents}/Resources/SpeakerRouterHAL.driver"
/usr/bin/ditto "${adapter_output_root}/MediaRemoteAdapter.framework" \
  "${contents}/Frameworks/MediaRemoteAdapter.framework"
cp "${project_dir}/ThirdParty/mediaremote-adapter/bin/mediaremote-adapter.pl" \
  "${contents}/Resources/MediaRemoteAdapter/mediaremote-adapter.pl"
cp "${project_dir}/LICENSE" "${contents}/Resources/ThirdPartyLicenses/SpeakerRouter-LICENSE"
cp "${project_dir}/Driver/SpeakerRouterHAL/LICENSE.txt" \
  "${contents}/Resources/ThirdPartyLicenses/NullAudio-LICENSE"
cp "${project_dir}/ThirdParty/mediaremote-adapter/LICENSE" \
  "${contents}/Resources/ThirdPartyLicenses/MediaRemoteAdapter-LICENSE"
cp "${project_dir}/ThirdParty/lucide/LICENSE" \
  "${contents}/Resources/ThirdPartyLicenses/Lucide-LICENSE"
cp "${project_dir}/Scripts/driver-manager.sh" \
  "${contents}/Resources/driver-manager.sh"
cp "${project_dir}/Assets/SpeakerRouter.icns" \
  "${contents}/Resources/SpeakerRouter.icns"
cp "${project_dir}/Packaging/SpeakerRouter-Info.plist" "${contents}/Info.plist"
codesign --force --deep --sign - "${bundle}"

echo "Built ${bundle}"

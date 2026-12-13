#!/bin/bash
# Builds an ad-hoc signed Release Glowlid.app and prints its path. No Apple Account, no certificate:
# an ad-hoc signature carries no name or email. Same build for everyone, so the DMG is reproducible in CI.
# Refuses a build that other processes could inject into, because the app gets Full Disk Access.
# BUILD_DIR=<dir> picks the build folder (default: a new temp folder).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
dd=${BUILD_DIR:-$(mktemp -d)}
xcodebuild -quiet -project "$here/Glowlid/Glowlid.xcodeproj" -scheme Glowlid -configuration Release \
  -derivedDataPath "$dd" build >&2
app="$dd/Build/Products/Release/Glowlid.app"
codesign --verify --deep --strict "$app"
ents=$(codesign -d --entitlements - --xml "$app" 2>/dev/null || true)
for bad in get-task-allow disable-library-validation allow-dyld-environment-variables allow-unsigned-executable-memory allow-jit; do
  [[ $ents != *$bad* ]] || { echo "refused: $bad" >&2; exit 1; }
done
info=$(codesign -dv "$app" 2>&1)
[[ $info == *'(adhoc,runtime)'* || $info == *'runtime'* ]] || { echo "refused: no hardened runtime" >&2; exit 1; }
# xcodebuild registers the build with Control Center; unregister so the installed copy is the only one.
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$app" || true
pluginkit -r "$app/Contents/PlugIns/GlowlidControls.appex" 2>/dev/null || true
echo "$app"

#!/bin/bash
# Builds an ad-hoc signed Release Glowlid.app and prints its path. No Apple Account, no certificate:
# an ad-hoc signature carries no name or email. Same build for everyone, so the DMG is reproducible in CI.
# Refuses a build that other processes could inject into, because the app gets Full Disk Access.
# BUILD_DIR=<dir> picks the build folder (default: a new temp folder).
# GLOWLID_SIGN_IDENTITY=<sha1> and GLOWLID_SIGN_KEYCHAIN=<path> sign with the maintainer's "Glowlid" certificate
# (CN only, no name or email) so Full Disk Access survives updates. Without them the build is ad-hoc signed.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
dd=${BUILD_DIR:-$(mktemp -d)}
xcodebuild -quiet -project "$here/Glowlid/Glowlid.xcodeproj" -scheme Glowlid -configuration Release \
  -derivedDataPath "$dd" build >&2
app="$dd/Build/Products/Release/Glowlid.app"
if [ -n "${GLOWLID_SIGN_IDENTITY:-}" ]; then
  # Xcode rejects an untrusted self-signed certificate, so re-sign after the build, extension first.
  kc=${GLOWLID_SIGN_KEYCHAIN:?set with GLOWLID_SIGN_IDENTITY}
  codesign --force --sign "$GLOWLID_SIGN_IDENTITY" --keychain "$kc" --options runtime \
    --entitlements "$here/Glowlid/Ext.entitlements" "$app/Contents/PlugIns/GlowlidControls.appex"
  codesign --force --sign "$GLOWLID_SIGN_IDENTITY" --keychain "$kc" --options runtime "$app"
fi
codesign --verify --deep --strict "$app"
ents=$(codesign -d --entitlements - --xml "$app" 2>/dev/null || true)
for bad in get-task-allow disable-library-validation allow-dyld-environment-variables allow-unsigned-executable-memory allow-jit; do
  [[ $ents != *$bad* ]] || { echo "refused: $bad" >&2; exit 1; }
done
info=$(codesign -dv "$app" 2>&1)
[[ $info == *runtime* ]] || { echo "refused: no hardened runtime" >&2; exit 1; }
# xcodebuild registers the build with Control Center; unregister so the installed copy is the only one.
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$app" || true
pluginkit -r "$app/Contents/PlugIns/GlowlidControls.appex" 2>/dev/null || true
echo "$app"

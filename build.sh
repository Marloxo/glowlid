#!/bin/bash
# Builds a signed Release Glowlid.app with your own free Apple Account and prints its path.
# Refuses a build that other processes could inject into, because the app gets Full Disk Access.
# TEAM_ID=<your team id> overrides the team read from your Apple Development certificate.
# BUILD_DIR=<dir> picks the build folder (default: a new temp folder).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
# The signing team is the OU of your Apple Development certificate (Xcode creates it on sign-in).
team=${TEAM_ID:-$(security find-certificate -c "Apple Development" -p 2>/dev/null | openssl x509 -noout -subject 2>/dev/null | sed -n 's/.*OU=\([A-Z0-9]\{10\}\).*/\1/p' | head -1)}
[[ $team =~ ^[A-Z0-9]{10}$ ]] || { echo "No Apple Development team found. Sign in to Xcode > Settings > Accounts, or run TEAM_ID=XXXXXXXXXX ./install.sh" >&2; exit 1; }

dd=${BUILD_DIR:-$(mktemp -d)}
xcodebuild -quiet -project "$here/Glowlid/Glowlid.xcodeproj" -scheme Glowlid -configuration Release \
  -derivedDataPath "$dd" -allowProvisioningUpdates TEAM_ID="$team" build >&2
app="$dd/Build/Products/Release/Glowlid.app"
codesign --verify --deep --strict "$app"
ents=$(codesign -d --entitlements - --xml "$app" 2>/dev/null) || { echo "refused: cannot read entitlements" >&2; exit 1; }
for bad in get-task-allow disable-library-validation allow-dyld-environment-variables allow-unsigned-executable-memory allow-jit; do
  [[ $ents != *$bad* ]] || { echo "refused: $bad" >&2; exit 1; }
done
info=$(codesign -dv "$app" 2>&1)
[[ $info == *'(runtime)'* ]] || { echo "refused: no hardened runtime" >&2; exit 1; }
echo "$app"

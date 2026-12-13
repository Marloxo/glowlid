#!/bin/bash
# Maintainer only: packs dist/Glowlid.dmg (the app and an Applications shortcut). With GLOWLID_SIGN_IDENTITY and GLOWLID_SIGN_KEYCHAIN set it signs with the "Glowlid" certificate, else ad-hoc.
# The file name has no version, so releases/latest/download/Glowlid.dmg always gets the newest one.
set -euo pipefail
cd "$(dirname "$0")"
app=$(./build.sh)
stage=$(mktemp -d)
cp -R "$app" "$stage/"
ln -s /Applications "$stage/Applications"
mkdir -p dist
rm -f dist/Glowlid.dmg
hdiutil create -quiet -volname "Glowlid" -srcfolder "$stage" -fs HFS+ -format UDZO -ov dist/Glowlid.dmg
rm -rf "$stage"
shasum -a 256 dist/Glowlid.dmg

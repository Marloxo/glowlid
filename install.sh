#!/bin/bash
# Builds and installs /Applications/Glowlid.app. Needs Xcode and a free Apple Account signed into it.
#   ./install.sh               touchscreen toggle only
#   ./install.sh --with-logo   also the lid-logo toggle: installs a root script and a sudoers rule
# TEAM_ID=<your team id> overrides the team read from your Apple Development certificate.
# By hand after install: System Settings > Privacy & Security > Full Disk Access > add Glowlid;
# Control Center > Edit Controls > add Lid Logo and Touchscreen.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
logo=0
case "${1:-}" in "") ;; --with-logo) logo=1 ;; *) echo "usage: ./install.sh [--with-logo]" >&2; exit 64 ;; esac

# The signing team is the OU of your Apple Development certificate (Xcode creates it on sign-in).
team=${TEAM_ID:-$(security find-certificate -c "Apple Development" -p 2>/dev/null | openssl x509 -noout -subject 2>/dev/null | sed -n 's/.*OU=\([A-Z0-9]\{10\}\).*/\1/p' | head -1)}
[[ $team =~ ^[A-Z0-9]{10}$ ]] || { echo "No Apple Development team found. Sign in to Xcode > Settings > Accounts, or run TEAM_ID=XXXXXXXXXX ./install.sh" >&2; exit 1; }

# Root runs a file in this path through sudoers: no part of it may be writable by anyone else.
[ $logo -eq 0 ] || for d in /usr /usr/local /usr/local/sbin; do
  [ ! -e $d ] || [[ $(/usr/bin/stat -f '%Su %Sp' $d) =~ ^root\ d...[r-]-[x-][r-]-[x-] ]] || { echo "refused: $d is not root-only writable" >&2; exit 1; }
  [ ! -e $d ] || [ "$(/bin/ls -led $d | wc -l)" -eq 1 ] || { echo "refused: $d has an ACL" >&2; exit 1; }
done

tmp=$(mktemp -d)
lsregister=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
xcodebuild -quiet -project "$here/Glowlid/Glowlid.xcodeproj" -scheme Glowlid -configuration Release \
  -derivedDataPath "$tmp/dd" -allowProvisioningUpdates TEAM_ID="$team" build
app="$tmp/dd/Build/Products/Release/Glowlid.app"
codesign --verify --deep --strict "$app"
# The app gets Full Disk Access: refuse a build that other processes could inject into.
ents=$(codesign -d --entitlements - --xml "$app" 2>/dev/null) || { echo "refused: cannot read entitlements" >&2; exit 1; }
for bad in get-task-allow disable-library-validation allow-dyld-environment-variables allow-unsigned-executable-memory allow-jit; do
  [[ $ents != *$bad* ]] || { echo "refused: $bad" >&2; exit 1; }
done
info=$(codesign -dv "$app" 2>&1)
[[ $info == *'(runtime)'* ]] || { echo "refused: no hardened runtime" >&2; exit 1; }

if [ $logo -eq 1 ]; then
  s=/usr/local/sbin/glowlid-logo
  rule="$s on, $s off, $s status"
  echo "$(id -un) ALL=(root) NOPASSWD: $rule" >"$tmp/sudoers"
  /usr/sbin/visudo -cf "$tmp/sudoers"
  sudo install -d -o root -g wheel -m 755 /usr/local/sbin
  sudo install -o root -g wheel -m 755 "$here/glowlid-logo" "$s"
  sudo install -o root -g wheel -m 440 "$tmp/sudoers" /etc/sudoers.d/glowlid-logo
fi

pkill -x Glowlid && while pgrep -x Glowlid >/dev/null; do sleep 0.2; done || true
dest=/Applications/Glowlid.app
sudo rm -rf "$dest"
sudo cp -R "$app" "$dest"
sudo chown -R root:wheel "$dest"
"$lsregister" -u "$app" || true
rm -rf "$tmp"
open -g "$dest"
echo "INSTALL DONE"

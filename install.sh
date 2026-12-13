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

tmp=$(mktemp -d)
lsregister=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
app=$(BUILD_DIR="$tmp/dd" "$here/build.sh")
[ $logo -eq 0 ] || "$here/enable-logo.sh"

pkill -x Glowlid && while pgrep -x Glowlid >/dev/null; do sleep 0.2; done || true
dest=/Applications/Glowlid.app
sudo rm -rf "$dest"
sudo cp -R "$app" "$dest"
sudo chown -R root:wheel "$dest"
"$lsregister" -u "$app" || true
rm -rf "$tmp"
open -g "$dest"
echo "INSTALL DONE"

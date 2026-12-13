#!/bin/bash
# Removes Glowlid completely. Needs sudo. Leaves your Apple Account and Xcode alone.
set -u
pkill -x Glowlid || true
sudo rm -rf /Applications/Glowlid.app /usr/local/sbin/glowlid-logo /etc/sudoers.d/glowlid-logo
rm -rf ~/Library/Group\ Containers/*.glowlid
sudo defaults delete com.apple.CoreBrightness LEBacklightMode 2>/dev/null || true   # lid logo back to lit
defaults write com.apple.universalaccess SidecarTouchInputDisabled -bool false 2>/dev/null || true   # touch back on
echo "Removed. By hand: System Settings > Login Items and Full Disk Access, delete the Glowlid entry."

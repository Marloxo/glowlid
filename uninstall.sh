#!/bin/bash
# Removes Glowlid completely. Needs sudo. Leaves your Apple Account and Xcode alone.
set -u
pkill -x Glowlid || true
rm -rf ~/Applications/Glowlid.app   # where Homebrew puts it with an app dir set
sudo rm -rf /Applications/Glowlid.app /usr/local/sbin/glowlid-logo /etc/sudoers.d/glowlid-logo
rm -rf ~/Library/Group\ Containers/*.glowlid   # left by 1.0.0 builds that used an app group
sudo defaults delete com.apple.CoreBrightness LEBacklightMode 2>/dev/null || true   # lid logo back to lit
defaults write com.apple.universalaccess SidecarTouchInputDisabled -bool false 2>/dev/null || true   # touch back on
echo "Removed. By hand: System Settings > Login Items and Full Disk Access, delete the Glowlid entry."

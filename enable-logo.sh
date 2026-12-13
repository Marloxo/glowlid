#!/bin/bash
# Lets Glowlid switch the lid logo: installs the root script /usr/local/sbin/glowlid-logo and a sudoers rule
# for exactly its three commands (on, off, status), no wildcard. Needs sudo. Run it from a clone of this repo.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
# The sudoers rule is for the user running this, so run it as yourself: it calls sudo when it needs to.
[ "$(id -u)" -ne 0 ] || { echo "refused: run as your own user, not root" >&2; exit 1; }
# Root runs a file in this path through sudoers: no part of it may be writable by anyone else.
for d in /usr /usr/local /usr/local/sbin; do
  [ ! -e $d ] || [[ $(/usr/bin/stat -f '%Su %Sp' $d) =~ ^root\ d...[r-]-[x-][r-]-[x-] ]] || { echo "refused: $d is not root-only writable" >&2; exit 1; }
  [ ! -e $d ] || [ "$(/bin/ls -led $d | wc -l)" -eq 1 ] || { echo "refused: $d has an ACL" >&2; exit 1; }
done
tmp=$(mktemp -d)
s=/usr/local/sbin/glowlid-logo
echo "$(id -un) ALL=(root) NOPASSWD: $s on, $s off, $s status" >"$tmp/sudoers"
/usr/sbin/visudo -cf "$tmp/sudoers"
sudo install -d -o root -g wheel -m 755 /usr/local/sbin
sudo install -o root -g wheel -m 755 "$here/glowlid-logo" "$s"
sudo install -o root -g wheel -m 440 "$tmp/sudoers" /etc/sudoers.d/glowlid-logo
rm -rf "$tmp"
echo "Lid logo enabled. Add Lid Logo in Control Center > Edit Controls."

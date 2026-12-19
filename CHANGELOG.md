# Changelog

## 1.2.0

- New Font Smoothing toggle: global font smoothing off or on (`AppleFontSmoothing`). Running apps pick it up when they relaunch.

## 1.1.0

- Releases are signed with a self-made certificate (`CN=Glowlid`, no name or email). Full Disk Access now survives updates. This update needs one last re-add of Glowlid in Full Disk Access.
- Releases are built and signed on the maintainer's Mac, not in CI, so the signing key never leaves it.

## 1.0.1

- Notification permission is asked for only after a toggle fails, not at every launch.
- `uninstall.sh` also removes the copy Homebrew installs with an app dir set.
- `build.sh` unregisters its build so Control Center keeps loading the installed extension.

## 1.0.0

- Touchscreen and Lid Logo toggles in Control Center with a real on/off state.
- Ad-hoc signed: no certificate, name or email in the app, and no Apple Account needed to build.
- Download (DMG) and Homebrew cask (`marloxo/tap/glowlid`).
- The lid logo toggle is opt-in (`./install.sh --with-logo`).

# Changelog

## 1.0.1

- Notification permission is asked for only after a toggle fails, not at every launch.
- `uninstall.sh` also removes the copy Homebrew installs with an app dir set.
- `build.sh` unregisters its build so Control Center keeps loading the installed extension.

## 1.0.0

- Touchscreen and Lid Logo toggles in Control Center with a real on/off state.
- Ad-hoc signed: no certificate, name or email in the app, and no Apple Account needed to build.
- Download (DMG) and Homebrew cask (`marloxo/tap/glowlid`).
- The lid logo toggle is opt-in (`./install.sh --with-logo`).

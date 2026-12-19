<div align="center">

<img src="docs/icon.png" width="128" alt="Glowlid icon">

# Glowlid

**Real on/off buttons in Control Center for a touchscreen MacBook Pro: the lid logo light, the touchscreen and font smoothing.**

[![Build](https://github.com/Marloxo/glowlid/actions/workflows/build.yml/badge.svg)](https://github.com/Marloxo/glowlid/actions/workflows/build.yml)
![macOS 26+](https://img.shields.io/badge/macOS-26%2B-black?logo=apple)
[![MIT license](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

</div>

<p align="center"><img src="docs/demo.gif" width="380" alt="Tapping the Lid Logo and Touchscreen toggles in Control Center: each goes off and back on"></p>

Glowlid adds three toggles to Control Center that show their state like Wi-Fi does:

- **Touchscreen:** turn touch input off for cleaning, or when you only want the keyboard and trackpad.
  Uses Ignore Touch Gestures, so System Settings and Glowlid always agree (changes show within 5 s).
- **Font Smoothing:** turn global font smoothing off for thinner text, on for the macOS default
  (`AppleFontSmoothing`). Running apps pick it up when they relaunch.
- **Lid Logo:** turn the lit logo on the lid off and on, through the setting Apple documents in
  [support article 149248](https://support.apple.com/en-us/149248). Optional, see below.

There is no window and no menu bar icon. A small helper starts at login and does the work.

## Requirements

- A touchscreen MacBook Pro on macOS 26 or later (built for 26, tested only on macOS 27.2 on one Mac)
- To build from source: Xcode 27. No Apple Account or developer account is needed.

## Install

### Homebrew

```
brew install --cask marloxo/tap/glowlid
```

### Download

1. Download [Glowlid.dmg](https://github.com/Marloxo/glowlid/releases/latest/download/Glowlid.dmg), open it and drag **Glowlid** to **Applications**.
2. Optional: check the download with `shasum -a 256 Glowlid.dmg`; the hash is at the end of the release notes.
3. Clear the macOS block once (the app is signed with a self-made "Glowlid" certificate, not notarized):
   `xattr -dr com.apple.quarantine /Applications/Glowlid.app`
4. Open Glowlid once. It then starts by itself at every login.

### Build from source

```
git clone https://github.com/Marloxo/glowlid.git
cd glowlid
./install.sh                # builds and installs, no Apple Account needed
```

### Then, once, by hand (macOS lets nothing else grant these)

1. **System Settings > Privacy & Security > Full Disk Access:** add and enable **Glowlid**.
   macOS refuses to change the touch setting from a background app without it.
2. **Control Center > Edit Controls:** add **Touchscreen**, **Font Smoothing** (and **Lid Logo**, below).

### Lid Logo (optional, needs root)

The logo setting needs root, so it is opt-in. From a clone of this repo, run `./enable-logo.sh` (or
`./install.sh --with-logo` when building from source). It installs one root script and a sudoers rule,
see Security. Without it, the Lid Logo toggle fails on tap and the Touchscreen toggle is unaffected.

Remove everything with `./uninstall.sh`.

## FAQ

**The toggle does nothing when I tap it.** Full Disk Access is missing, or the helper is not running. Add Glowlid
under System Settings > Privacy & Security > Full Disk Access, then `open -a Glowlid`. The log says which:
`log show --last 5m --predicate 'subsystem == "dev.glowlid"'`.

**Lid Logo fails but Touchscreen works.** The logo needs the root script, see "Lid Logo (optional, needs root)".

**The panel still shows the old state after I changed a setting elsewhere.** Control Center redraws an open
panel only when you tap a toggle in it. Close and reopen the panel to see the current state.

**macOS says the app is damaged or from an unidentified developer.** It is signed with a self-made certificate, not
notarized. Run `xattr -dr com.apple.quarantine /Applications/Glowlid.app` once.

**Why not the Mac App Store, or `brew install glowlid` without the tap?** Both need a notarized, Developer-ID
signed app, which needs the paid Apple Developer Program. Glowlid also needs a private API and Full Disk Access,
which the App Store sandbox does not allow.

**Does it phone home?** No. There is no network code.

## How it works

Control Center runs the buttons inside a sandboxed extension that cannot change system settings. A
tap posts a notification to the helper app, which makes the change and answers with another notification
that carries the real state in its name (`dev.glowlid.state.<logo><touch><smooth>`, each 1, 0 or x). A failed change
times out and shows as a failed tap, never as a false state. There is no app group, so no signing team is needed. The
two settings:

- Touch: the private `UASidecarTouchDisableManager` class (the setting behind Ignore Touch Gestures).
- Logo: `defaults write com.apple.CoreBrightness LEBacklightMode`, which needs root.

## Security

Read this before using `--with-logo`.

- The helper holds Full Disk Access, so the build refuses `get-task-allow`, library-validation and
  JIT entitlements and requires the hardened runtime, and the app is installed root-owned.
- `--with-logo` installs `/usr/local/sbin/glowlid-logo` and a sudoers rule for exactly three
  commands, `glowlid-logo on`, `off` and `status`, with no wildcard. `install.sh` checks that
  `/usr/local/sbin` is root-only writable first.
- Any process running as you can post the four notifications and flip these two settings. That is
  the accepted risk; they change only the touch input and the logo light.
- Releases are signed with a self-made certificate whose only field is `CN=Glowlid`: no name or email is in it. Source builds are ad-hoc signed. Nothing is sent anywhere.

## Limits

- Touch uses a private Apple class, so a macOS update can break it. The tap then fails visibly and a
  notification says why. [Open an issue](https://github.com/Marloxo/glowlid/issues) with your macOS version.
- Not notarized and not on the Mac App Store: it needs Full Disk Access, a private API and a root
  script, which the App Store sandbox does not allow.
- Full Disk Access follows the signing certificate. Release updates keep it. A source build is ad-hoc signed, so after a rebuild remove Glowlid from the Full Disk Access list and add it back.
- Tested on one Mac only. If the toggles do not move on yours, [open an issue](https://github.com/Marloxo/glowlid/issues).

## Development

```
./test.sh                               # the logo script against a stub, no root
./release.sh                            # maintainer: dist/Glowlid.dmg, signed if GLOWLID_SIGN_IDENTITY is set
./build.sh                              # build (ad-hoc unless GLOWLID_SIGN_IDENTITY is set), prints the .app path
log show --last 5m --predicate 'subsystem == "dev.glowlid"'
```

Glowlid is not affiliated with or endorsed by Apple. MacBook Pro is a trademark of Apple Inc.

## License

[MIT](LICENSE)

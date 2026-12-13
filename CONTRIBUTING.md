# Contributing

Bug reports and pull requests are welcome.

1. Build and install your change with `./install.sh` (add `--with-logo` to test the logo toggle).
2. Run `./test.sh`.
3. Say in the pull request which macOS version and Mac you tested on.

## Releasing (maintainer)

Releases are built and signed on the maintainer's Mac, never in CI, so the signing key stays local.

1. Bump `MARKETING_VERSION` in `Glowlid/Glowlid.xcodeproj/project.pbxproj` and add a `CHANGELOG.md` entry.
2. Unlock the signing keychain, set `GLOWLID_SIGN_IDENTITY` (the certificate's SHA-1) and `GLOWLID_SIGN_KEYCHAIN`, then run `./release.sh`.
3. Commit, tag `vX.Y.Z`, push, then `gh release create vX.Y.Z dist/Glowlid.dmg` with the SHA-256 at the end of the notes.
4. In `homebrew-tap`, set the cask `version` and `sha256`, and push.

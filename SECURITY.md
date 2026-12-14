# Security

## Report a vulnerability

Please don't open a public issue. Use GitHub's private reporting instead: on the [Security tab](https://github.com/leylinehq/leyline/security/advisories/new), choose **Report a vulnerability**. We'll reply as soon as we can, and credit you if you'd like.

## What's in scope

- The Leyline app and `leyline` command, such as a crafted game file that runs something it shouldn't.
- The build and release scripts and workflows.
- The Wine patches.

Wine, CrossOver, D3DMetal and the games themselves have their own maintainers. Please report problems in them there.

## Supported versions

Leyline is an early preview. We fix security problems in the latest release only.

## Good to know

- Leyline reads only its own folders, the bottles you point it at, and the Game Porting Toolkit you import.
- Its only network requests are for artwork: a search of Steam's public store by game name, then image downloads from Steam's image servers. Nothing else leaves your Mac.
- The app is ad-hoc signed, not notarized. Check downloads against `SHA256SUMS` from the release.

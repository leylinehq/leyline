# Security

## Reporting a vulnerability

Please don't open a public issue for a security problem. Use GitHub's private reporting instead: go to the [Security tab](https://github.com/leylinehq/leyline/security/advisories/new) and choose **Report a vulnerability**. We will reply as soon as we can, and credit you if you want that.

## What's in scope

- The Leyline app and `leyline` CLI: for example, a crafted game file that runs unintended commands.
- The build and release scripts and workflows.
- The Wine patches.

Wine, CrossOver, D3DMetal and games themselves have their own maintainers. Report problems in them to their projects.

## Supported versions

Leyline is an early preview. We fix security problems in the latest release only.

## Good to know

- Leyline reads only its own folders, the bottles you point it at, and the Game Porting Toolkit you import.
- The app's only network requests are for artwork: a search of Steam's public store by game name, then image downloads from Steam's image servers by app ID. Nothing else leaves your Mac.
- The app is ad-hoc signed and not notarized. Verify downloads against `SHA256SUMS` from the release.

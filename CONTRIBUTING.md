# Contributing to Leyline

Thank you for wanting to help. Leyline is small and young, so a good report or a tested game is worth as much as code.

## The quickest ways to help

- **Test a game and tell us how it went.** Use the [compatibility report form](https://github.com/leylinehq/leyline/issues/new?template=compatibility_report.yml). Include the log from **Show Log**.
- **Report a bug.** Use the [bug form](https://github.com/leylinehq/leyline/issues/new?template=bug_report.yml). Say what you did, what you expected and what happened.
- **Improve the docs.** If a step in [INSTALL.md](docs/INSTALL.md) confused you, it confuses others.

## Ground rules

These keep the project safe to use and to share. A pull request that breaks one will be closed.

1. **No anti-cheat bypasses and no hardware spoofing.** That includes faking a GPU vendor ID. Leyline reports when anti-cheat doesn't work; it doesn't hide Wine.
2. **Nothing from Apple's Game Porting Toolkit goes in the repository.** Leyline reads it from where the user puts it.
3. **Nothing copied from CrossOver's proprietary compatibility database.** Rules come from your own testing, written in your own words and code.
4. **No private data.** Strip your username, home folder, tokens and account details from logs and screenshots before you attach them.
5. **Be honest about compatibility.** A rating states the Mac, macOS version, backend and date.

## Building and testing

```sh
cd launcher
./build-app.sh     # builds the app; a clean build with no errors is the bar
```

For the CLI, check the syntax with `zsh -n launcher/cli/leyline`. For anything that changes how a game launches or quits, describe how you tried it on a real game.

Wine patches live in [`patches/`](patches). Keep each patch small, give it a subject line and a paragraph that says what breaks without it, and keep the option off by default unless it fixes something that is simply broken. See [docs/PATCHES.md](docs/PATCHES.md).

## Style

- **Code:** match the surrounding code. SwiftUI views stay small; the CLI stays one readable zsh script.
- **Words:** follow the voice in [brand/BRAND.md](brand/BRAND.md). Sentence case, plain language, no emoji, and error messages that say literally what happened.
- **Commits:** a short imperative subject, and a body that says why.

## Pull requests

Open an issue first for anything bigger than a small fix, so we can agree on the direction before you spend the time. In the pull request, say what you tested and on what hardware.

## Licensing

By contributing you agree that your work is released under the licence of the part you change: **GPL-3.0-or-later** for the launcher, CLI and scripts, and **LGPL-2.1-or-later** for the Wine patches.

# Contributing to Leyline

Thanks for helping. Leyline is small and young, so a clear bug report or a tested game is worth as much as code.

## The quickest ways to help

- **Test a game.** Use the [compatibility form](https://github.com/leylinehq/leyline/issues/new?template=compatibility_report.yml) and attach the log from **Show Log**.
- **Report a bug.** Use the [bug form](https://github.com/leylinehq/leyline/issues/new?template=bug_report.yml): what you did, what you expected, what happened.
- **Fix the docs.** If a step in [INSTALL.md](docs/INSTALL.md) tripped you up, it'll trip up others.

## Ground rules

These keep the project safe to use. A pull request that breaks one will be closed.

1. **No anti-cheat bypasses, no hardware spoofing.** That includes faking a GPU vendor ID. Leyline reports when anti-cheat doesn't work. It doesn't hide Wine.
2. **Nothing from Apple's Game Porting Toolkit.** Leyline reads it from where the user puts it.
3. **Nothing from CrossOver's proprietary compatibility database.** Our rules come from our own testing.
4. **No private data.** Remove your username, home folder, tokens and account details from logs and screenshots.
5. **Be honest about compatibility.** A rating names the Mac, macOS version, backend and date.

## Build and test

```sh
cd launcher
./build-app.sh                # a clean build with no errors is the bar
./tests/cli.zsh               # checks the command, needs no Wine
```

If you change how a game launches or quits, say how you tried it on a real game.

Wine patches live in [`patches/`](patches). Keep each one small, give it a subject line and a short paragraph on what breaks without it, and leave it off by default unless it fixes something that's simply broken. See [docs/PATCHES.md](docs/PATCHES.md).

## Style

- **Code:** match what's around it. Keep SwiftUI views small and the command one readable zsh script.
- **Words:** follow [brand/BRAND.md](brand/BRAND.md). Sentence case, plain language, no emoji, and error messages that say literally what happened.
- **Commits:** a short imperative subject, then a line on why.

## Pull requests

For anything bigger than a small fix, open an issue first so we can agree on direction before you spend the time. In the pull request, say what you tested and on what Mac.

## Licensing

Your work is released under the licence of the part you change: **GPL-3.0-or-later** for the launcher, command and scripts, and **LGPL-2.1-or-later** for the Wine patches.

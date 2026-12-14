# The `leyline` CLI

`leyline` is the single launch path. The app, scripts and Game Mode all go through it, so what the app does you can do from a terminal. It's one zsh script: `launcher/cli/leyline`. Inside the app it lives at `Leyline.app/Contents/Resources/leyline`.

```
leyline list                       one line per game: <id> <TAB> <name> <TAB> running|stopped
leyline run <id>                   launch a game; prints the log path once it has started
leyline status <id>                "running <pid> [<pid>…]" or "stopped"; exit 0 or 3
leyline stop <id> [--force|--bottle]
leyline logs <id>                  path of the newest log
```

`<id>` is a game's file name without `.json` in the games folder.

## Commands

### `run`

Prepares the environment from the game's settings, then starts the game and returns. It refuses to start when the game is already running, and it clears whatever a previous session left in the game's bottle first. It exits non-zero with a plain message when something is missing: no runtime, no bottle, D3DMetal not imported.

The log of the launch goes to `~/Library/Logs/Leyline/<id>-<date>.log`.

### `status`

Looks for the game's [process names](GAME-CONFIG.md) in the running processes, including another Wine's copy of the same files, because two copies can't share a game folder.

### `stop`

| Form | What it does |
|---|---|
| `stop <id>` | Asks every game process to quit, like ⌘Q in the game. If the game isn't running, it ends whatever is left in its bottle. |
| `stop <id> --force` | Ends the game's processes and everything in its bottle at once. Unsaved progress is lost. |
| `stop <id> --bottle` | Ends only the leftovers in the bottle. Refuses while the game is running. |

### `logs`

Prints the path of the game's newest launch log.

## Environment

| Variable | Meaning |
|---|---|
| `LEYLINE_HOME` | Where games and settings live. Default `~/Library/Application Support/Leyline`. |
| `LEYLINE_LOG_DIR` | Where logs go. Default `~/Library/Logs/Leyline`. |

## Exit codes

`0` success. `1` an error with a message on stderr. `2` usage. `3` from `status` when the game is stopped.

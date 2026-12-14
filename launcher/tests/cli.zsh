#!/bin/zsh -f
# Black-box checks for the leyline CLI, using a throwaway library. Needs no Wine.
# SPDX-License-Identifier: GPL-3.0-or-later
emulate -L zsh
setopt no_unset pipe_fail

CLI=${0:A:h:h}/cli/leyline
T=$(mktemp -d)
export LEYLINE_HOME=$T LEYLINE_LOG_DIR=$T/logs
mkdir -p $T/games $T/logs
print -r -- '{"name":"Spaced","prefix":"/nowhere","exe":"C:\\Program Files (x86)\\Zz Fake Game\\ZzFakeGameQ.exe"}' > $T/games/spaced.json
touch $T/logs/spaced-20261214-010101.log $T/logs/spaced-2-20261215-000000.log

fails=0
check() {  # check <description> <expected> <actual>
  if [[ $2 == $3 ]]; then print -r -- "ok    $1"; else print -r -- "FAIL  $1: expected '$2', got '$3'"; (( fails++ )); fi
}

out=$($CLI list); check "list shows the game as stopped" $'spaced\tSpaced\tstopped' "$out"

$CLI status spaced >/dev/null; check "status of a stopped game exits 3" 3 $?

$CLI status nosuch >/dev/null 2>&1; check "status of an unknown game exits 1" 1 $?
$CLI stop nosuch --force >/dev/null 2>&1; check "stop of an unknown game exits 1" 1 $?
$CLI logs '../x' >/dev/null 2>&1; check "a path-like id is refused" 1 $?

out=$($CLI logs spaced); check "logs ignores a game whose id starts with this id" "$T/logs/spaced-20261214-010101.log" "$out"

$CLI >/dev/null 2>&1; check "no arguments prints usage and exits 2" 2 $?

(( fails == 0 )) && print "all passed" || { print "$fails failed"; exit 1 }

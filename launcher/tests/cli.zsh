#!/bin/zsh -f
# Black-box checks for the leyline CLI, using a throwaway library. Needs no Wine.
# SPDX-License-Identifier: GPL-3.0-or-later
emulate -L zsh
setopt no_unset pipe_fail
zmodload zsh/datetime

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

# --- add, set, get, unset, remove -------------------------------------------------------------
B=$T/bottle                                     # a fake bottle with a program in it
mkdir -p "$B/drive_c/Program Files (x86)/Zz Game"
touch "$B/system.reg" "$B/drive_c/Program Files (x86)/Zz Game/Zz.exe"
out=$($CLI add "$B/drive_c/Program Files (x86)/Zz Game/Zz.exe" --name "Zz Game" 2>&1); check "add reports the new id" "Added Zz Game as 'zz-game'. Start it with: leyline run zz-game" "$out"
check "add finds the bottle" "$B" "$($CLI get zz-game prefix)"
check "add makes the Windows path" 'C:\Program Files (x86)\Zz Game\Zz.exe' "$($CLI get zz-game exe)"
check "add watches for the program's name" "Zz.exe" "$($CLI get zz-game processes)"
check "add starts it in the program's folder" "$B/drive_c/Program Files (x86)/Zz Game" "$($CLI get zz-game workdir)"
$CLI add "$B/drive_c/Program Files (x86)/Zz Game/Zz.exe" --name "Zz Game" >/dev/null; check "adding the same name again makes zz-game-2" "Zz Game" "$($CLI get zz-game-2 name)"
$CLI add "$B/drive_c/Program Files (x86)/Zz Game/Zz.exe" --id zz-game >/dev/null 2>&1; check "an id that exists is refused" 1 $?
$CLI add "$B/drive_c/Program Files (x86)/Zz Game/Zz.exe" --id zz-game --replace --rating playable --set fps_limit=144 --set hud=on >/dev/null; check "--replace overwrites, with rating" playable "$($CLI get zz-game rating)"
check "--set writes an option" 144 "$($CLI get zz-game fps_limit)"
check "--set writes a flag as a boolean" true "$($CLI get zz-game hud)"
$CLI add "$T/nowhere.exe" >/dev/null 2>&1; check "a missing program is refused" 1 $?
$CLI add "$B/../x.exe" >/dev/null 2>&1; check "a program that isn't there is refused" 1 $?
loose=$T/loose; mkdir -p $loose; touch $loose/Tool.exe
$CLI add $loose/Tool.exe >/dev/null 2>&1; check "a loose program needs a bottle" 1 $?
$CLI add $loose/Tool.exe --prefix "$B" --name Tool --id tool >/dev/null; check "a loose program runs from Z:" "Z:${loose//\//\\}\\Tool.exe" "$($CLI get tool exe)"
$CLI set tool fps_limit 90; check "set changes an option" 90 "$($CLI get tool fps_limit)"
$CLI set tool hud yes; check "set turns a flag on" true "$($CLI get tool hud)"
$CLI set tool hud maybe >/dev/null 2>&1; check "set refuses a bad flag" 1 $?
$CLI set tool backend vulkan >/dev/null 2>&1; check "set refuses a bad backend" 1 $?
$CLI set tool name "Tool One"; check "set changes the name" "Tool One" "$($CLI get tool name)"
$CLI unset tool fps_limit; $CLI get tool fps_limit >/dev/null 2>&1; check "unset puts a setting back" 1 $?
$CLI unset tool exe >/dev/null 2>&1; check "unset refuses to drop the program" 1 $?
out=$($CLI show tool | grep -c '"Tool One"'); check "show prints the settings" 1 "$out"
$CLI remove tool >/dev/null 2>&1 </dev/null; check "remove without --yes asks first" 1 $?
$CLI remove tool --yes >/dev/null; [[ ! -e $T/games/tool.json && -d $loose ]]; check "remove --yes drops the game, keeps the files" 0 $?
check "no stray files are left in games/" "" "$(ls -A $T/games | grep '^\.')"

# --- config, bottle, wine, exec ---------------------------------------------------------------
RT=$T/runtime; mkdir -p $RT/bin
print -r -- '#!/bin/sh
echo "wine:$WINEPREFIX:$PWD:$*"' > $RT/bin/wine; chmod +x $RT/bin/wine
$CLI config runtime $T/nowhere >/dev/null 2>&1; check "config refuses a folder with no wine" 1 $?
$CLI config runtime $RT; check "config sets the runtime" "${RT:a}" "$($CLI config runtime)"
$CLI config gptk $T >/dev/null 2>&1; check "config refuses a bad gptk folder" 1 $?
check "wine runs in the game's bottle and folder" "wine:$B:$B/drive_c/Program Files (x86)/Zz Game:winecfg -v" "$($CLI wine zz-game winecfg -v)"
check "exec sets the environment and finds wine on PATH" "wine:$B:x" "$($CLI exec zz-game -- sh -c 'wine x | sed "s/:[^:]*:x/:x/"')"
check "exec passes the exit code through" 7 "$($CLI exec zz-game sh -c 'exit 7'; print $?)"
$CLI wine zz-game >/dev/null 2>&1; check "wine with nothing to run is a usage error" 1 $?
check "bottle list finds the bottle" "$B" "$($CLI bottle list)"
# --- states: starting, active, ending, stopped ----------------------------------------------
mkdir -p $T/state
sleep_as() { ( exec -a "$1" /bin/sleep 30 ) >/dev/null 2>&1 & print $! }   # a process that looks like the game
now=$EPOCHSECONDS
check "a stopped game says stopped" stopped "$($CLI status spaced)"
check "status with no id lists every game" 1 "$($CLI status | grep -c '^spaced .*stopped')"
check "status --json says stopped" '"state" : "stopped"' "$($CLI status spaced --json | grep state | tr -d ', ' | sed 's/:/ : /')"
p=$(sleep_as 'C:\Program Files (x86)\Zz Fake Game\ZzFakeGameQ.exe'); sleep 0.3
check "a running game is active" "active $p" "$($CLI status spaced)"
check "list shows it as active" $'spaced\tSpaced\tactive' "$($CLI list | grep '^spaced')"
$CLI status spaced >/dev/null; check "active exits 0" 0 $?
print -r -- "ending $now 0" > $T/state/spaced
check "a game asked to quit is ending" "ending $p" "$($CLI status spaced)"
print -r -- "ending $(( now - 700 )) 0" > $T/state/spaced
check "an old ending marker is ignored" "active $p" "$($CLI status spaced)"
check "and cleared" 1 "$([[ -e $T/state/spaced ]]; print $?)"
$CLI wait spaced active --timeout 3; check "wait active returns at once when it's active" 0 $?
kill $p; sleep 0.3
q=$(sleep_as '/x/bin/wine C:\Program Files (x86)\Zz Fake Game\ZzFakeGameQ.exe'); sleep 0.3
print -r -- "starting $now $q" > $T/state/spaced
check "the loader still handing over is starting" "starting $q" "$($CLI status spaced)"
$CLI status spaced >/dev/null; check "starting exits 0" 0 $?
kill $q; sleep 0.3
print -r -- "starting $now 999999" > $T/state/spaced
check "a dead launch leaves nothing but stopped" stopped "$($CLI status spaced)"
check "and its marker is cleared" 1 "$([[ -e $T/state/spaced ]]; print $?)"
$CLI wait spaced active --timeout 2 >/dev/null 2>&1; check "wait active on a stopped game fails" 1 $?
$CLI wait spaced stopped --timeout 2; check "wait stopped returns at once when it's stopped" 0 $?
# --- help --------------------------------------------------------------------------------------
helptext=$($CLI help)
for c in list add remove show get set unset edit env run status watch wait stop logs errors report crash wine exec shell open bottle config version help; do
  [[ $helptext == *$'\n'"  ${c} "* ]]; check "help lists $c" 0 $?
  $CLI help $c >/dev/null 2>&1;    check "help $c has details" 0 $?
done
$CLI help nosuch >/dev/null 2>&1; check "help of an unknown command exits 1" 1 $?
check "run --help is the same as help run" "$($CLI help run)" "$($CLI run --help)"
check "version prints the version" "leyline $(sed -n 's/^VERSION=//p' $CLI)" "$($CLI version)"
check "the CLI and the app agree on the version" "$(sed -n 's/^VERSION=//p' $CLI)" "$(sed -n 's/^VERSION=//p' ${CLI:h:h}/build-app.sh)"

# --- crash reports -------------------------------------------------------------------------------
FX=${0:A:h}/fixtures/wine-crash-cef.txt
out=$($CLI crash $FX)
check "crash names the faulting module and instruction" 1 "$(print -r -- "$out" | grep -c 'Crash: libcef+0x4ac9afa: int3')"
check "crash names the crashed thread" 1 "$(print -r -- "$out" | grep -c 'CrBrowserMain')"
check "crash lists what else was up, without Wine's own services" "BloodStrike.exe, UniCrashReporter.exe, CCVideoPlayerApp64.exe" "$(print -r -- "$out" | sed -n 's/^  also up    //p')"
[[ $out == *"web view"* ]]; check "crash gives a hint for a browser crash" 0 $?
cat $FX > $T/logs/spaced-20261214-010101.log
print -r -- '0124:err:sync:Wait timed out in thread 0124' >> $T/logs/spaced-20261214-010101.log
out=$($CLI errors spaced)
check "errors shows a crash as one line" 1 "$(print -r -- "$out" | grep -c '^CRASH in .*webview_support_browser.EXE: libcef+0x4ac9afa (int3), thread CrBrowserMain')"
check "errors drops the module and thread listings" 0 "$(print -r -- "$out" | grep -c 'crashreportersupport\|UniCrashReporter')"
check "errors still shows the ordinary errors" 1 "$(print -r -- "$out" | grep -c 'Wait timed out')"
print -r -- "just words" | $CLI crash >/dev/null; check "crash with no crash report in the text exits 1" 1 $?
$CLI crash $T/nosuchfile >/dev/null 2>&1; check "crash with a missing file exits 1" 1 $?

# --- environment variables -----------------------------------------------------------------------
$CLI env zz-game FOO=bar "SPACED=a b" 'TRICKY=x&y<z "q" it'"'"'s' EMPTY=; check "env sets variables" 0 $?
check "env lists them" $'EMPTY=\nFOO=bar\nSPACED=a b\nTRICKY=x&y<z "q" it\'s' "$($CLI env zz-game | sort)"
check "env prints one value" "bar" "$($CLI env zz-game FOO)"
check "get reads env.NAME" "bar" "$($CLI get zz-game env.FOO)"
check "exec sees the variable" "bar" "$($CLI exec zz-game sh -c 'echo $FOO')"
check "exec keeps spaces" "a b" "$($CLI exec zz-game sh -c 'echo $SPACED')"
check "exec keeps odd characters" 'x&y<z "q" it'"'"'s' "$($CLI exec zz-game sh -c 'echo "$TRICKY"')"
check "wine sees the variable" "wine:$B:$B/drive_c/Program Files (x86)/Zz Game:x" "$($CLI wine zz-game x)"
$CLI set zz-game env.WINEDEBUG err-all; check "a game's variable wins over Leyline's" "err-all" "$($CLI exec zz-game sh -c 'echo $WINEDEBUG')"
$CLI set zz-game env.WINEPREFIX /tmp/x >/dev/null 2>&1; check "WINEPREFIX can't be set" 1 $?
$CLI env zz-game 1BAD=x >/dev/null 2>&1; check "a bad variable name is refused" 1 $?
$CLI env zz-game NOEQUALS=a NOVALUE b >/dev/null 2>&1; check "NAME without = is refused when setting several" 1 $?
$CLI env zz-game --unset FOO; check "env --unset removes one" "" "$($CLI env zz-game FOO)"
$CLI unset zz-game env.EMPTY; check "unset env.NAME removes one" 0 "$($CLI env zz-game | grep -c '^EMPTY=')"
$CLI add "$B/drive_c/Program Files (x86)/Zz Game/Zz.exe" --id withenv --env DXVK_HUD=1 --env WINE_D3D11=on >/dev/null; check "add --env sets variables" $'DXVK_HUD=1\nWINE_D3D11=on' "$($CLI env withenv | sort)"
$CLI add "$B/drive_c/Program Files (x86)/Zz Game/Zz.exe" --id badenv --env NOVALUE >/dev/null 2>&1; check "add --env needs NAME=value" 1 $?
check "no stray files are left in games/ after env edits" "" "$(ls -A $T/games | grep '^\.')"

# --- errors, report ---------------------------------------------------------------------------
print -r -- '00d0:err:kerberos:kerberos_LsaApInitializePackage no Kerberos support, expect problems
0124:err:sync:Wait section 0000AAAABBBB1234 timed out in thread 0124, blocked by 00d0
011c:err:sync:Wait section 0000AAAABBBB1234 timed out in thread 011c, blocked by 00d0
wineserver crashed, please enable coredumps
normal line' > $T/logs/zz-game-20260101-000000.log
out=$($CLI errors zz-game | tail -n +2)
check "errors counts repeats and hides the Kerberos noise" $'0124:err:sync:Wait section 0000AAAABBBB1234 timed out in thread 0124, blocked by 00d0   (x2)\nwineserver crashed, please enable coredumps' "$out"
check "errors --all shows the noise" 1 "$($CLI errors zz-game --all | grep -c kerberos)"
$CLI errors zz-game --log 9 >/dev/null 2>&1; check "errors refuses a log that isn't there" 1 $?
print -r -- "mention of $HOME/secret and C:\\users\\$USER\\x" >> $T/logs/zz-game-20260101-000000.log
print -r -- "0001:err:test:failed in $HOME/secret" >> $T/logs/zz-game-20260101-000000.log
rep=$($CLI report zz-game)
check "report leaves your home folder out" 0 "$(print -r -- "$rep" | grep -c -F "$HOME")"
check "report has the errors" 1 "$(print -r -- "$rep" | grep -c 'wineserver crashed')"
check "run needs D3DMetal for a d3dmetal game" 1 "$($CLI run zz-game >/dev/null 2>&1; print $?)"
$CLI set zz-game backend wined3d
log=$($CLI run zz-game --detach -- -windowed 2>/dev/null); [[ $log == $T/logs/zz-game-<->-<->.log ]]; check "run prints the log path" 0 $?
sleep 1; check "run passes the program's arguments" "wine:$B:$B/drive_c/Program Files (x86)/Zz Game:C:\\Program Files (x86)\\Zz Game\\Zz.exe -windowed" "$(cat $log)"


(( fails == 0 )) && print "all passed" || { print "$fails failed"; exit 1 }

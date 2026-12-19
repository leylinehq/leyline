#!/bin/zsh -f
# Black-box checks for the leyline CLI, using a throwaway library. Needs no Wine.
# SPDX-License-Identifier: GPL-3.0-or-later
emulate -L zsh
setopt no_unset pipe_fail
zmodload zsh/datetime

CLI=${0:A:h:h}/cli/leyline
T=$(mktemp -d)
export LEYLINE_HOME=$T LEYLINE_LOG_DIR=$T/logs
export LEYLINE_CX_SUPPORT=$T/no-crossover          # never pick up this Mac's own CrossOver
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
# --- graphics layers, Windows settings, drives, installers -------------------------------------
check "config components says when nothing is found" $'gptk       not found\ndxmt       not found\ndxvk       not found\ngstreamer  not found' "$($CLI config components)"
$CLI set zz-game backend dxvk; check "set accepts dxvk" dxvk "$($CLI get zz-game backend)"
$CLI run zz-game >/dev/null 2>&1; check "run refuses a graphics layer that isn't there" 1 $?
DV=$T/dxvk; mkdir -p $DV/x86_64-windows; touch $DV/x86_64-windows/d3d11.dll
$CLI config dxvk $T >/dev/null 2>&1; check "config refuses a folder that isn't DXVK" 1 $?
$CLI config dxvk $DV; check "config components shows a configured layer" "dxvk       ${DV:a}" "$($CLI config components | grep '^dxvk')"
check "dxvk is searched before Wine's own DLLs" "${DV:a}" "$($CLI exec zz-game sh -c 'echo $LEYLINE_DLLPATH')"
DM=$T/dxmt; mkdir -p $DM/x86_64-windows $DM/i386-windows $DM/x86_64-unix $B/drive_c/windows/system32 $B/drive_c/windows/syswow64
print x64 > $DM/x86_64-windows/winemetal.dll; print x86 > $DM/i386-windows/winemetal.dll; touch $DM/x86_64-unix/winemetal.so
$CLI config dxmt $T >/dev/null 2>&1; check "config refuses a folder that isn't DXMT" 1 $?
$CLI config dxmt $DM; $CLI set zz-game backend dxmt
check "dxmt runs from Leyline's component folder" "$T/components/dxmt" "$($CLI exec zz-game sh -c 'echo $LEYLINE_DLLPATH')"
check "the component folder links DXMT's DLLs" "${DM:a}/x86_64-windows" "$(readlink $T/components/dxmt/x86_64-windows)"
check "...and puts this runtime's ntdll.so beside winemetal.so" "${RT:a}/lib/wine/x86_64-unix/ntdll.so" "$(readlink $T/components/dxmt/x86_64-unix/ntdll.so)"
check "dxmt gives the bottle a winemetal.dll" x64 "$(<$B/drive_c/windows/system32/winemetal.dll)"
check "...and a 32-bit one" x86 "$(<$B/drive_c/windows/syswow64/winemetal.dll)"
$CLI set zz-game backend wined3d

ovr() { $CLI exec zz-game sh -c 'echo $WINEDLLOVERRIDES' | cut -d';' -f1 }
check "without Mono or Gecko, Wine isn't asked to fetch them" "mscoree,mshtml=" "$(ovr)"
mkdir -p $B/drive_c/windows/mono; check "with Mono in the bottle, .NET is left on" "mshtml=" "$(ovr)"
mkdir -p $B/drive_c/windows/system32/gecko/plugin; check "Wine's empty gecko/plugin folder doesn't count as Gecko" "mshtml=" "$(ovr)"
check "...and isn't listed as installed" 0 "$($CLI install zz-game | grep -c gecko)"
mkdir -p $B/drive_c/windows/system32/gecko/2.47.4; check "with Gecko too, nothing is turned off" "d3dcompiler_47,d3dcompiler_43=b" "$(ovr)"
check "...and it's listed with its version" 1 "$($CLI install zz-game | grep -c '^  gecko 2.47.4$')"
rmdir $B/drive_c/windows/mono $B/drive_c/windows/system32/gecko/plugin $B/drive_c/windows/system32/gecko/2.47.4 $B/drive_c/windows/system32/gecko

$CLI set zz-game windows_version win95 >/dev/null 2>&1; check "windows_version refuses an unknown version" 1 $?
$CLI set zz-game option_as_alt sideways >/dev/null 2>&1; check "option_as_alt refuses an unknown side" 1 $?
$CLI set zz-game dpi 50 >/dev/null 2>&1; check "dpi refuses a value out of range" 1 $?
$CLI set zz-game virtual_desktop huge >/dev/null 2>&1; check "virtual_desktop needs a size" 1 $?
$CLI set zz-game windows_version win10; $CLI set zz-game option_as_alt both; $CLI set zz-game retina on; $CLI set zz-game dpi 144
check "get reads a new option without the options. prefix" win10 "$(${CLI} get zz-game windows_version)"
print -r -- '#!/bin/sh
if [ "$1" = reg ] && [ "$2" = import ]; then cp "$WINEPREFIX/drive_c/windows/temp/$(echo "$3" | sed "s/.*\\\\//")" "$WINEPREFIX/last.reg"; fi
echo "wine:$WINEPREFIX:$PWD:$*"' > $RT/bin/wine
$CLI run zz-game >/dev/null 2>&1; sleep 0.3
reg=$(<$B/last.reg)
check "run writes the Windows version for the game's program" 1 "$(print -r -- "$reg" | grep -c '^"Version"="win10"$')"
check "...under the program's own key" 1 "$(print -r -- "$reg" | grep -cF '[HKEY_CURRENT_USER\Software\Wine\AppDefaults\Zz.exe]')"
check "...both Option keys as Alt" 2 "$(print -r -- "$reg" | grep -cE '^"(Left|Right)OptionIsAlt"="y"$')"
check "...Retina for the bottle" 1 "$(print -r -- "$reg" | grep -c '^"RetinaMode"="y"$')"
check "...and the DPI as a number" 1 "$(print -r -- "$reg" | grep -c '^"LogPixels"=dword:00000090$')"
check "run cleans up its .reg file" "" "$(ls $B/drive_c/windows/temp | grep leyline)"
rm -f $B/last.reg; $CLI run zz-game >/dev/null 2>&1; sleep 0.3
[[ -e $B/last.reg ]]; check "run doesn't rewrite the registry when nothing changed" 1 $?
$CLI unset zz-game windows_version; $CLI run zz-game >/dev/null 2>&1; sleep 0.3
check "unsetting a setting removes its value" 1 "$(grep -c '^"Version"=-$' $B/last.reg)"
$CLI unset zz-game option_as_alt; $CLI unset zz-game retina; $CLI unset zz-game dpi
$CLI set zz-game virtual_desktop 1920x1080
log=$($CLI run zz-game 2>/dev/null); sleep 0.3
check "virtual_desktop starts the game inside a desktop of that size" 1 "$(grep -cF 'explorer /desktop=Leyline-zz-game,1920x1080 C:\Program Files (x86)\Zz Game\Zz.exe' $log)"
$CLI set zz-game virtual_desktop off; $CLI run zz-game >/dev/null 2>&1

mkdir -p $B/dosdevices; ln -s ../drive_c $B/dosdevices/c:
check "drive lists the bottle's drives" "C:  ../drive_c" "$($CLI drive zz-game)"
check "drive add maps a Mac folder" "E: is ${loose:a}. Programs see it from their next start." "$($CLI drive zz-game add e $loose)"
check "...as a link in the bottle" "${loose:a}" "$(readlink $B/dosdevices/e:)"
$CLI drive zz-game add c $loose >/dev/null 2>&1; check "drive refuses to replace C:" 1 $?
$CLI drive zz-game add E $loose >/dev/null 2>&1; check "drive refuses a letter that's taken" 1 $?
$CLI drive zz-game add f $T/nofolder >/dev/null 2>&1; check "drive refuses a missing folder" 1 $?
$CLI drive zz-game remove E >/dev/null; [[ -L $B/dosdevices/e: ]]; check "drive remove unmaps it" 1 $?
$CLI drive zz-game remove E >/dev/null 2>&1; check "drive remove of a letter that isn't there fails" 1 $?

check "install --list names the one-click sets" 1 "$($CLI install --list | grep -c '^  essentials ')"
check "install with no names shows what the bottle has" "In $($CLI get zz-game name)'s bottle:"$'\n'"  nothing from Leyline's installers or winetricks yet" "$($CLI install zz-game)"
out=$(PATH=/usr/bin:/bin $CLI install zz-game vcrun 2>&1); check "install without winetricks says how to get it" 1 "$(print -r -- "$out" | grep -c 'install --setup')"
mkdir -p $T/fakebin; print -r -- '#!/bin/sh
echo "winetricks $*"; echo "WINE=$WINE OVR=${WINEDLLOVERRIDES:-none}"' > $T/fakebin/winetricks; chmod +x $T/fakebin/winetricks
out=$(PATH=$T/fakebin:$PATH $CLI install zz-game essentials directx d3dx9_43 2>/dev/null)
check "install expands the sets, each verb once" "Installed vcrun2022, d3dx9, d3dcompiler_47, corefonts, d3dx10_43, d3dx11_43, d3dcompiler_43, xact, xact_x64, d3dx9_43." "$(print -r -- "$out" | tail -1)"
ilog=$(ls -t $T/logs/zz-game-install-*.log | head -1)
check "install runs winetricks unattended with Leyline's wine" "winetricks --unattended vcrun2022 d3dx9 d3dcompiler_47 corefonts d3dx10_43 d3dx11_43 d3dcompiler_43 xact xact_x64 d3dx9_43" "$(sed -n 1p $ilog)"
check "...without Leyline's DLL overrides in the way" "WINE=${RT:a}/bin/wine OVR=none" "$(sed -n 2p $ilog)"
PATH=$T/fakebin:$PATH $CLI install zz-game 'Bad Name' >/dev/null 2>&1; check "install refuses a name that isn't one" 1 $?
print vcrun2022 > $B/winetricks.log; check "install lists what winetricks put in the bottle" 1 "$($CLI install zz-game | grep -c '^  vcrun2022$')"
mkdir -p $RT/lib/wine/x86_64-windows; print 'mono 10.4.1' > $RT/lib/wine/x86_64-windows/appwiz.cpl; mkdir -p $B/drive_c/windows/mono
check "install mono skips a bottle that has it" "Wine Mono 10.4.1 is already in the bottle." "$($CLI install zz-game mono 2>&1)"
rmdir $B/drive_c/windows/mono
p=$(sleep_as 'C:\Program Files (x86)\Zz Game\Zz.exe'); sleep 0.3
PATH=$T/fakebin:$PATH $CLI install zz-game vcrun >/dev/null 2>&1; check "install refuses while the game runs" 1 $?
kill $p 2>/dev/null; wait $p 2>/dev/null
print -r -- '#!/bin/sh
echo "wine:$WINEPREFIX:$PWD:$*"' > $RT/bin/wine
$CLI unset zz-game backend

# --- launch arguments, video, known fixes, Steam, runtimes -------------------------------------
print -r -- '#!/bin/sh
case "$1" in regsvr32|*regsvr32.exe) echo "$*" >> "$WINEPREFIX/regsvr.log" ;; esac
printf "wine:"; for a in "$@"; do printf "%s|" "$a"; done; echo' > $RT/bin/wine
$CLI set zz-game backend wined3d
$CLI set zz-game args '-windowed "-name=Big Game"'
log=$($CLI run zz-game 2>/dev/null); sleep 0.3
check "run passes the launch arguments, split like a shell" 1 "$(grep -cF 'Zz.exe|-windowed|-name=Big Game|' $log)"
log=$($CLI run zz-game -- -extra 2>/dev/null); sleep 0.3
check "...before the ones given to run" 1 "$(grep -cF 'Zz.exe|-windowed|-name=Big Game|-extra|' $log)"
$CLI set zz-game args $'two\nlines' >/dev/null 2>&1; check "args refuses a line break" 1 $?
$CLI unset zz-game args
$CLI add "$B/drive_c/Program Files (x86)/Zz Game/Zz.exe" --id zargs --args "-dx11" --no-fixes >/dev/null; check "add --args sets them" "-dx11" "$($CLI get zargs args)"
$CLI remove zargs --yes >/dev/null

gpath() { $CLI exec zz-game sh -c 'echo "${LEYLINE_DLLPATH:-}|${GST_PLUGIN_SYSTEM_PATH:-}"' }
check "with no GStreamer anywhere, no video folder" "|" "$(gpath)"
GS=$T/cxgst; mkdir -p $GS/lib/wine/x86_64-unix $GS/lib/wine/x86_64-windows $GS/lib/wine/i386-windows $GS/lib64/gstreamer-1.0
touch $GS/lib/wine/x86_64-unix/winegstreamer.so; print g64 > $GS/lib/wine/x86_64-windows/winegstreamer.dll; print g32 > $GS/lib/wine/i386-windows/winegstreamer.dll
$CLI config gstreamer $T >/dev/null 2>&1; check "config refuses a folder that isn't a GStreamer build" 1 $?
$CLI config gstreamer $GS
check "video searches Leyline's GStreamer folder, with plugins from the same place" "$T/components/gstreamer/lib/wine|$T/components/gstreamer/lib64/gstreamer-1.0" "$(gpath)"
check "...whose libraries are the build's" "${GS:a}/lib64" "$(readlink $T/components/gstreamer/lib64)"
check "...beside this runtime's ntdll.so" "${RT:a}/lib/wine/x86_64-unix/ntdll.so" "$(readlink $T/components/gstreamer/lib/wine/x86_64-unix/ntdll.so)"
check "video gives the bottle a winegstreamer.dll" g64 "$(<$B/drive_c/windows/system32/winegstreamer.dll)"
check "...and a 32-bit one" g32 "$(<$B/drive_c/windows/syswow64/winegstreamer.dll)"
$CLI run zz-game >/dev/null 2>&1; sleep 0.3; $CLI run zz-game >/dev/null 2>&1; sleep 0.3
check "run registers winegstreamer once, 64- and 32-bit" 2 "$(wc -l < $B/regsvr.log | tr -d ' ')"
$CLI set zz-game backend dxvk
check "video comes after the graphics layer" "${DV:a}:$T/components/gstreamer/lib/wine" "$($CLI exec zz-game sh -c 'echo $LEYLINE_DLLPATH')"
$CLI set zz-game backend wined3d
$CLI set zz-game video off; check "video off leaves GStreamer out" "|" "$(gpath)"
$CLI unset zz-game video
mkdir -p $RT/lib/wine/x86_64-unix; touch $RT/lib/wine/x86_64-unix/winegstreamer.so
check "a runtime with its own GStreamer doesn't need the folder" "|" "$(gpath)"
rm $RT/lib/wine/x86_64-unix/winegstreamer.so; $CLI config gstreamer --unset

export LEYLINE_FIXES=$T/myfixes.json
print -r -- '{"fixes":[{"name":"Zz Fixed","exe":"zz game\\zz.exe","set":{"backend":"dxvk","fps_limit":"120","hud":true},"env":{"ZZ_FIX":"1"},"install":"vcrun"},
{"name":"By App","steam_appid":4242,"set":{"rating":"playable"}}]}' > $T/myfixes.json
check "fixes lists yours" 1 "$($CLI fixes | grep -c '^Zz Fixed .*yours$')"
check "...and Leyline's" 1 "$($CLI fixes | grep -c '^Blood Strike .*Leyline$')"
out=$($CLI add "$B/drive_c/Program Files (x86)/Zz Game/Zz.exe" --id zf 2>&1)
check "add applies a fix matched by the end of the program's path" dxvk "$($CLI get zf backend)"
check "...its options" "120 true" "$($CLI get zf fps_limit) $($CLI get zf hud)"
check "...its variables" 1 "$($CLI env zf ZZ_FIX)"
check "...and says what to install" 1 "$(print -r -- "$out" | grep -c 'It also needs: leyline install zf vcrun')"
$CLI add "$B/drive_c/Program Files (x86)/Zz Game/Zz.exe" --id zf2 --backend wined3d >/dev/null 2>&1
check "add's own options win over a fix" wined3d "$($CLI get zf2 backend)"
$CLI add "$B/drive_c/Program Files (x86)/Zz Game/Zz.exe" --id zf3 --no-fixes >/dev/null 2>&1
$CLI get zf3 fps_limit >/dev/null 2>&1; check "add --no-fixes skips them" 1 $?
$CLI add $loose/Tool.exe --prefix "$B" --id zf4 --steam-appid 4242 >/dev/null 2>&1
check "a fix can match by Steam app id" playable "$($CLI get zf4 rating)"
$CLI set zf fps_limit 60; check "fixes <id> shows what differs" 1 "$($CLI fixes zf | grep -c 'fps_limit .*(now: 60)')"
$CLI fixes zf apply >/dev/null; check "fixes <id> apply sets it again" 120 "$($CLI get zf fps_limit)"
$CLI fixes zf3 apply >/dev/null; check "...also for a game added without them" dxvk "$($CLI get zf3 backend)"
$CLI fixes zz-game >/dev/null; check "fixes for a game with none... (zz-game is Zz.exe too)" 0 $?
$CLI fixes spaced >/dev/null 2>&1; check "fixes for a game with none exits 1" 1 $?
for g in zf zf2 zf3 zf4; do $CLI remove $g --yes >/dev/null; done
unset LEYLINE_FIXES

SB=$T/steambottle; SD="$SB/drive_c/Program Files (x86)/Steam"
mkdir -p "$SD/steamapps/common/Portal/bin" "$SB/drive_c/Lib2/steamapps/common/Other/Win64"; touch $SB/system.reg "$SD/steam.exe"
printf '"AppState"\n{\n\t"appid"\t\t"400"\n\t"name"\t\t"Portal"\n\t"installdir"\t\t"Portal"\n}\n' > "$SD/steamapps/appmanifest_400.acf"
printf '"AppState"\n{\n\t"appid"\t\t"228980"\n\t"name"\t\t"Steamworks Common Redistributables"\n}\n' > "$SD/steamapps/appmanifest_228980.acf"
printf '"AppState"\n{\n\t"appid"\t\t"9"\n\t"name"\t\t"Other"\n\t"installdir"\t\t"Other"\n}\n' > "$SB/drive_c/Lib2/steamapps/appmanifest_9.acf"
printf '"libraryfolders"\n{\n\t"1"\n\t{\n\t\t"path"\t\t"C:\\\\Lib2"\n\t}\n}\n' > "$SD/steamapps/libraryfolders.vdf"
mkdir -p $SB/dosdevices; ln -s ../drive_c $SB/dosdevices/c:
touch "$SD/steamapps/common/Portal/hl2.exe" "$SD/steamapps/common/Portal/unins000.exe" "$SD/steamapps/common/Portal/bin/crashhandler.exe"
touch "$SB/drive_c/Lib2/steamapps/common/Other/Win64/Other-Shipping.exe" "$SB/drive_c/Lib2/steamapps/common/Other/Launcher.exe"
$CLI steam setup $SB --id st >/dev/null; check "steam setup adds the bottle's Steam" 'C:\Program Files (x86)\Steam\steam.exe' "$($CLI get st exe)"
$CLI steam setup $SB --id st >/dev/null 2>&1; check "steam setup refuses an id that's taken" 1 $?
check "steam games lists every library, without the redistributables" $'400        Portal\n9          Other' "$($CLI steam games st)"
$CLI steam add st 400 >/dev/null
check "steam add starts the game through Steam" "C:\\Program Files (x86)\\Steam\\steam.exe|-silent -applaunch 400" "$($CLI get portal exe)|$($CLI get portal args)"
check "...watches the game's own program, not its helpers" hl2.exe "$($CLI get portal processes)"
check "...with its app id and folder" "400|$SD/steamapps/common/Portal" "$($CLI get portal steam_appid)|$($CLI get portal workdir)"
$CLI steam add st 9 --id other >/dev/null; check "steam add finds a game in another library" "Launcher.exe, Other-Shipping.exe" "$($CLI get other processes)"
$CLI steam add st 5 >/dev/null 2>&1; check "steam add refuses a game that isn't installed" 1 $?
$CLI steam games zz-game >/dev/null 2>&1; check "steam games in a bottle without Steam fails" 1 $?
$CLI steam open st 400 >/dev/null; sleep 0.5
check "steam open hands Steam a link" 1 "$(grep -cF 'steam.exe|steam://rungameid/400|' $T/logs/st-steam-open.log)"
$CLI steam open st nonsense >/dev/null 2>&1; check "steam open refuses what isn't a link or an app id" 1 $?
for g in st portal other; do $CLI remove $g --yes >/dev/null; done

PK=$T/pkg; mkdir -p $PK/leyline-runtime-9.9-x86_64/bin
print -r -- '#!/bin/sh
echo wine-9.9' > $PK/leyline-runtime-9.9-x86_64/bin/wine; chmod +x $PK/leyline-runtime-9.9-x86_64/bin/wine
tar -C $PK -cJf $PK/leyline-runtime-x86_64.tar.xz leyline-runtime-9.9-x86_64
( cd $PK && shasum -a 256 leyline-runtime-x86_64.tar.xz > leyline-runtime-x86_64.tar.xz.sha256 )
$CLI runtime install $PK/leyline-runtime-x86_64.tar.xz --sha256 00 >/dev/null 2>&1; check "runtime install refuses a wrong checksum" 1 $?
$CLI runtime install $PK/leyline-runtime-x86_64.tar.xz >/dev/null
check "runtime install unpacks it and switches to it" "$T/Runtimes/leyline-runtime-9.9-x86_64" "$($CLI config runtime)"
check "runtime shows its version" "version   wine-9.9" "$($CLI runtime | grep '^version')"
check "runtime list marks the one in use" "* leyline-runtime-9.9-x86_64" "$($CLI runtime list)"
$CLI runtime remove leyline-runtime-9.9-x86_64 >/dev/null 2>&1; check "runtime remove refuses the one in use" 1 $?
$CLI runtime use $RT >/dev/null; check "runtime use switches back" "${RT:a}" "$($CLI config runtime)"
$CLI runtime remove leyline-runtime-9.9-x86_64 >/dev/null; [[ -e $T/Runtimes/leyline-runtime-9.9-x86_64 ]]; check "runtime remove deletes it" 1 $?
$CLI runtime install $T/games/spaced.json >/dev/null 2>&1; check "runtime install refuses what isn't a package" 1 $?
$CLI runtime install http://example.invalid/x.tar.xz >/dev/null 2>&1; check "runtime install wants https" 1 $?

print -r -- '#!/bin/sh
echo "wine:$WINEPREFIX:$PWD:$*"' > $RT/bin/wine
$CLI unset zz-game backend

# --- help --------------------------------------------------------------------------------------
helptext=$($CLI help)
for c in list add remove show get set unset edit env install drive fixes steam runtime run status watch wait stop logs errors report crash wine exec shell open bottle config version help; do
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
$CLI errors zz-game --log 999 >/dev/null 2>&1; check "errors refuses a log that isn't there" 1 $?
print -r -- "mention of $HOME/secret and C:\\users\\$USER\\x" >> $T/logs/zz-game-20260101-000000.log
print -r -- "0001:err:test:failed in $HOME/secret" >> $T/logs/zz-game-20260101-000000.log
rep=$($CLI report zz-game)
check "report leaves your home folder out" 0 "$(print -r -- "$rep" | grep -c -F "$HOME")"
check "report has the errors" 1 "$(print -r -- "$rep" | grep -c 'wineserver crashed')"
check "run needs D3DMetal for a d3dmetal game" 1 "$($CLI run zz-game >/dev/null 2>&1; print $?)"
$CLI set zz-game backend wined3d
log=$($CLI run zz-game --detach -- -windowed 2>/dev/null); [[ $log == $T/logs/zz-game-<->-<->.log ]]; check "run prints the log path" 0 $?
sleep 1; check "run passes the program's arguments" "wine:$B:$B/drive_c/Program Files (x86)/Zz Game:C:\\Program Files (x86)\\Zz Game\\Zz.exe -windowed" "$(cat $log)"


# --- graphics options, hidden games, ratings -------------------------------------------------------
$CLI set zz-game backend auto; check "backend auto is accepted" auto "$($CLI get zz-game backend)"
$CLI set zz-game backend nope >/dev/null 2>&1; check "an unknown backend is refused" 1 $?
$CLI set zz-game dlss on; check "dlss is an option" true "$($CLI get zz-game dlss)"
$CLI set zz-game vulkan foo >/dev/null 2>&1; check "vulkan is moltenvk or kosmickrisp" 1 $?
$CLI set zz-game backend wined3d
$CLI set spaced hidden on
check "a hidden game is left out of list" 0 "$($CLI list | grep -c '^spaced')"
check "list --all shows it" 1 "$($CLI list --all | grep -c '^spaced')"
$CLI set spaced hidden off
print -r -- '{"format":1,"games":[{"name":"Zz","rating":"playable","reports":2,"backend":"dxvk"}]}' > $T/ratings.json
export LEYLINE_RATINGS_URL=file://$T/ratings.json LEYLINE_NO_OPEN=1
check "ratings finds a game by name" $'playable\t2\tdxvk' "$($CLI ratings zz-game)"
$CLI ratings spaced >/dev/null; check "ratings exits 3 for an unrated game" 3 $?
url=$($CLI rate zz-game broken)
check "rate sets the rating" broken "$($CLI get zz-game rating)"
check "rate fills in the report" 1 "$(print -r -- "$url" | grep -c 'template=compatibility_report.yml.*game=Zz&rating=Broken')"
check "rate's report has no file paths" 0 "$(print -r -- "$url" | grep -c -i -e "$(print -rn -- "$HOME" | sed 's|/|%2F|g')" -e "${HOME//\//%2F}")"
check "recent is empty at first" "[]" "$($CLI recent --json)"
check "cache clear is safe with nothing cached" 0 "$(HOME=$T/fakehome $CLI cache clear >/dev/null 2>&1; print $?)"

# --- uninstall ---------------------------------------------------------------------------------
H=$T/uhome; mkdir -p $H/.Trash
U=$T/ubottle                                    # one bottle, two games in their own folders
mkdir -p "$U/drive_c/Program Files/Aa/bin" "$U/drive_c/Program Files/Bb" "$U/drive_c/users/me/AppData/Local/Cc"
touch "$U/system.reg" "$U/drive_c/Program Files/Aa/bin/Aa.exe" "$U/drive_c/Program Files/Bb/Bb.exe" "$U/drive_c/users/me/AppData/Local/Cc/Cc.exe"
for g in Aa Bb; do $CLI add "$U/drive_c/Program Files/$g"/**/$g.exe(.) --id ${g:l} >/dev/null; done
$CLI add "$U/drive_c/users/me/AppData/Local/Cc/Cc.exe" --id cc >/dev/null
check "uninstall --dry-run takes only the game's folder in a shared bottle" "folder"$'\t'"$U/drive_c/Program Files/Aa" "$(HOME=$H $CLI uninstall aa --dry-run | cut -f1,2)"
check "uninstall finds an AppData install" "folder"$'\t'"$U/drive_c/users/me/AppData/Local/Cc" "$(HOME=$H $CLI uninstall cc --dry-run | cut -f1,2)"
HOME=$H $CLI uninstall aa </dev/null >/dev/null 2>&1; check "uninstall without --yes asks first" 1 $?
check "uninstall --dry-run changes nothing" 1 "$([[ -d "$U/drive_c/Program Files/Aa" && -f $T/games/aa.json ]]; print $(( ! $? )))"
HOME=$H $CLI uninstall aa --yes >/dev/null
[[ ! -e "$U/drive_c/Program Files/Aa" && -d "$H/.Trash/Aa" && ! -f $T/games/aa.json && -d "$U/drive_c/Program Files/Bb" ]]
check "uninstall --yes moves the folder to the Trash and drops the game" 0 $?
$CLI add "$U/drive_c/Program Files/Bb/Bb.exe" --id bb2 >/dev/null
HOME=$H $CLI uninstall bb --yes >/dev/null 2>&1; check "uninstall refuses a folder another game is installed in" 1 $?
$CLI remove bb2 --yes >/dev/null; HOME=$H $CLI uninstall cc --yes >/dev/null
check "uninstall takes the whole bottle when no other game uses it" "bottle"$'\t'"$U" "$(HOME=$H $CLI uninstall bb --dry-run | cut -f1,2)"
HOME=$H $CLI uninstall bb --yes >/dev/null; [[ ! -e $U && -d $H/.Trash/ubottle && ! -f $T/games/bb.json ]]
check "uninstall moves an unshared bottle to the Trash" 0 $?
HOME=$H $CLI uninstall nosuch --yes >/dev/null 2>&1; check "uninstall of an unknown game fails" 1 $?

(( fails == 0 )) && print "all passed" || { print "$fails failed"; exit 1 }

#!/usr/bin/env bash
# Opens the real card in a sway without a screen (it does not see your session). Needs sway, qs, grim, wl-copy and GTK 4 for Python.
#   tests/card.sh [FOLDER]   also leaves pictures of the card there
set -uo pipefail
R="$(cd "$(dirname "$0")/.." && pwd)"; OUT="${1:-}"
for c in sway qs grim setsid wl-copy python3 cmp; do command -v $c >/dev/null || { echo "missing: $c"; exit 1; }; done
W="$(mktemp -d /tmp/fotico.XXXXXX)"; mkdir -p "$W/run" "$W/bin" "$W/home/.config/fotico"; chmod 700 "$W/run"
printf 'xwayland disable\nswaybg_command -\noutput HEADLESS-1 resolution 1000x600\n' > "$W/sway.conf"
for c in xdg-open satty localsend notify-send; do printf '#!/bin/sh\necho "%s $*" >> "%s/ran"\n' $c "$W" > "$W/bin/$c"; done
printf '#!/bin/sh\n[ -e "%s/cancel" ] && exit 1\necho "100,100 300x200"\n' "$W" > "$W/bin/slurp"; chmod +x "$W/bin"/*
E=(env -i HOME="$W/home" XDG_RUNTIME_DIR="$W/run" PATH="$W/bin:/usr/bin:/bin" LANG=C.UTF-8 WAYLAND_DISPLAY=wayland-1 QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software)
setsid env -i HOME="$W" XDG_RUNTIME_DIR="$W/run" PATH=/usr/bin:/bin WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 sway -c "$W/sway.conf" > "$W/sway.log" 2>&1 & S=$!
trap '"${E[@]}" qs -p "$R/fotico.qml" ipc call fotico close >/dev/null 2>&1; kill -- -$S 2>/dev/null; rm -rf "${W:?}"' EXIT
for _ in $(seq 50); do [[ -S "$W/run/wayland-1" ]] && break; sleep .2; done
[[ -S "$W/run/wayland-1" ]] || { echo "sway did not start:"; tail -8 "$W/sway.log"; exit 1; }
E+=(SWAYSOCK="$(ls "$W"/run/sway-ipc.* | head -1)")
BAD=0; check() { if eval "$2"; then echo "  ok    $1"; else echo "  FAIL  $1"; BAD=1; fi; }
F() { "${E[@]}" "$R/fotico" "$@"; }
cards() { local p n=0; for p in $(pgrep -f "^qs -p $R/fotico.qml\$"); do grep -qzF "XDG_RUNTIME_DIR=$W/run" "/proc/$p/environ" 2>/dev/null && n=$((n + 1)); done; echo $n; }   # only ours
up() { [[ $(cards) != 0 ]]; }
until_() { local _; for _ in $(seq 40); do eval "$1" && return 0; sleep .15; done; return 1; }
shot() { local _; for _ in $(seq 25); do "${E[@]}" grim "$W/$1.png"; [[ -e "$W/empty.png" ]] || break; cmp -s "$W/empty.png" "$W/$1.png" || { sleep .6; "${E[@]}" grim "$W/$1.png"; break; }; sleep .2; done; if [[ -n "$OUT" ]]; then cp "$W/$1.png" "$OUT/"; fi; }
conf() { printf '%s\n' "$@" > "$W/home/.config/fotico/config.toml"; }
SHOTS="$W/home/Pictures/Screenshots"

conf 'seconds = 0'
shot empty
check "area saves the picture" 'F area >"$W/log" 2>&1 && [[ -s "$(cat "$W/log")" ]]'
check "the card opens" 'until_ up'
shot card
check "and it is seen" '! cmp -s "$W/empty.png" "$W/card.png"'
check "the picture is in the clipboard" '"${E[@]}" wl-paste --list-types | grep -q image/png'
check "a second one takes the place of the first, which does not show up in it" 'F screen > "$W/log2" 2>&1 && cmp -s "$W/empty.png" "$(cat "$W/log2")"'
check "two pictures, one card" '[[ $(ls "$SHOTS" | wc -l) == 2 && $(cards) == 1 ]]'
touch "$W/cancel"; check "cancelling leaves nothing" 'F area && until_ "! up" && [[ $(ls "$SHOTS" | wc -l) == 2 ]]'; rm "$W/cancel"
"${E[@]}" grim -g '0,0 60x400' "$W/tall ñ #1%.png"
for k in top-left top-right bottom-left; do conf 'seconds = 0' "corner = \"$k\"" 'size = 320' 'radius = 4' '[colors]' 'background = "#f4ecd8"' 'text = "#3b3024"' 'opacity = 1'
  F show "$W/tall ñ #1%.png"; until_ up; shot "$k"; check "corner $k" '! cmp -s "$W/empty.png" "$W/$k.png"'; "${E[@]}" qs -p "$R/fotico.qml" ipc call fotico close >/dev/null 2>&1; until_ '! up'; done
# Buttons and drag, with a virtual mouse
M() { "${E[@]}" python3 "$R/tests/pointer.py" 1000 600 "$@"; }
open_() { cp "$W/card.png" "$W/pic.png"; F show "$W/pic.png"; until_ up; sleep 1.8; }
conf 'seconds = 0' 'size = 300'; i=0
for b in edit copy phone delete close; do
  open_; rm -f "$W/ran"; M 824,500 $((824 + (i - 2) * 38)),550 .3 down up .2; i=$((i + 1)); sleep .5
  case $b in edit) ok='grep -q "^satty -f .*/pic.png" "$W/ran" && ! up' ;; copy) ok=up ;; phone) ok='grep -q "^localsend .*/pic.png" "$W/ran" && ! up' ;;
    delete) ok='! up && [[ ! -e "$W/pic.png" ]]' ;; close) ok='! up && [[ -e "$W/pic.png" ]]' ;; esac
  check "button $b" "$ok"
  "${E[@]}" qs -p "$R/fotico.qml" ipc call fotico close >/dev/null 2>&1; until_ '! up'
done
"${E[@]}" GSK_RENDERER=cairo python3 -B "$R/tests/drop.py" > "$W/drop.log" 2>&1 & DROP=$!; until_ 'grep -q READY "$W/drop.log"'; sleep 1
open_; M 824,440 .2 down .1 815,436 .1 800,430 .1 760,400 .1 600,350 .1 400,300 .1 250,220 .1 200,200 .5 up .5
check "dragging it to another window hands over the file" 'until_ "grep -qxF \"GOT $W/pic.png\" \"$W/drop.log\"" && until_ "! up"'
kill $DROP

conf 'seconds = 1'; F show "$W/card.png"; check "it leaves on its own" 'until_ up; until_ "! up"'
check "a file that is not a picture closes it" 'echo no > "$W/no.png"; F show "$W/no.png"; sleep 1.5; ! up'
conf 'seconds = 0'
( cd "$W"; "${E[@]}" bash -c "FOTICO=\"\$(python3 -B - <<P
import importlib.machinery as m, importlib.util as u, json
l=m.SourceFileLoader('f','$R/fotico'); f=u.module_from_spec(u.spec_from_loader('f',l)); l.exec_module(f); c=f.settings()
print(json.dumps({**{k:c[k] for k in ('corner','seconds','size','margin','radius','animations','buttons','colors')},'file':'$W/card.png','screen':'','commands':f.commands(c)}))
P
)\" timeout 4 qs -p '$R/fotico.qml'" ) > "$W/qml.log" 2>&1
check "no QML errors" 'grep -q "Configuration Loaded" "$W/qml.log" && ! grep -E " ERROR|\.qml\[[0-9]+:[0-9]+\]|ReferenceError|TypeError" "$W/qml.log"'
exit $BAD

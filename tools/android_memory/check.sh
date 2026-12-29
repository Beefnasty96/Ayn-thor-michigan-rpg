#!/bin/bash
# check.sh GAME.apk GODOT_LINUX_RELEASE_TEMPLATE [most sizes that may be full]
# Starts the game out of the APK as Android does (scenes/start.tscn), with Android's limits for memory blocks (scudo.c), and fails if Android
# would end it, or if it gets near that. v0.1.48 had 14 full sizes and ran on the Thor; v0.1.49 to v0.1.53 filled all 26 and crashed.
set -euo pipefail
APK=$(realpath "$1"); GODOT=$(realpath "$2"); MOST=${3:-13}
HERE=$(cd "$(dirname "$0")" && pwd); W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
cc -O2 -shared -fPIC -o "$W/scudo.so" "$HERE/scudo.c" -lpthread
unzip -q "$APK" 'assets/*' -d "$W"
cp "$GODOT" "$W/assets/godot"; chmod +x "$W/assets/godot"
printf '[application]\nrun/main_scene="res://scenes/start.tscn"\n' > "$W/assets/override.cfg"
cd "$W/assets"
XDG_DATA_HOME="$W/user" LD_PRELOAD="$W/scudo.so" ./godot --headless > "$W/log" 2>&1 &
PID=$!
# Until the scripts are there, and 25 seconds of the game itself.
for _ in $(seq 150); do
	sleep 1
	if grep -aq "Start: the game's scene" "$W/log" || ! kill -0 $PID 2>/dev/null; then break; fi
done
grep -aq "Start: the game's scene" "$W/log" || { echo "The game didn't get as far as its scene:"; tail -20 "$W/log"; kill $PID || true; exit 1; }
sleep 25
kill $PID 2>/dev/null || true
wait $PID 2>/dev/null || true
LINE=$(grep -a "^\[scudo\]\|\[scudo\] so far" "$W/log" | tail -1)
FULL=$(sed -E 's/.*; ([0-9]+) sizes full.*/\1/' <<< "$LINE")
echo "$LINE"
if grep -aq "WOULD END THE GAME" "$W/log" || [ "$FULL" -gt "$MOST" ]; then
	echo "::error::Android would end this game while it starts, or nearly: $FULL sizes of memory blocks are full, at most $MOST may be. See SCRIPTS in game/scripts/start_check.gd."
	exit 1
fi
echo "Good: $FULL sizes of memory blocks full, at most $MOST may be."

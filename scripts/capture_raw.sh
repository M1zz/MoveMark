#!/bin/bash
# Raw App Store captures from a Debug build in build/ (the example screens are Debug only).
# Usage: scripts/capture_raw.sh iphone|ipad <UDID> ["ko en"] ["02-list ..."]
set -uo pipefail
cd "$(dirname "$0")/.."
kind="$1"; udid="$2"; id=com.leeo.movemark; failed=0; booted_here=0
xcrun simctl list devices booted | grep -q "$udid" || { xcrun simctl boot "$udid"; booted_here=1; }
xcrun simctl bootstatus "$udid" >/dev/null
xcrun simctl status_bar "$udid" override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4 || true
xcrun simctl install "$udid" build/Build/Products/Debug-iphonesimulator/MoveMark.app
data="$(xcrun simctl get_app_container "$udid" $id data)/tmp"; mkdir -p "$data"
cp docs/screenshots/raw/scenes/*.png docs/screenshots/raw/scenes/marks/*.json "$data/"
for lang in ${3:-ko en}; do
  [ "$lang" = ko ] && loc=ko_KR || loc=en_US
  out="docs/screenshots/raw/$kind/$lang"; mkdir -p "$out"
  for shot in "01-move|study|editor" "02-list|move-in|export" "03-marks|study|editor" "04-crop|study|crop"; do
    IFS='|' read -r name scene screen <<<"$shot"
    [ -n "${4:-}" ] && [[ " $4 " != *" $name "* ]] && continue   # only the named shots
    rm -f "$out/$name.png"
    xcrun simctl launch --terminate-running-process "$udid" $id -demoImage "$data/$scene.png" -demoMarks "$data/$name-$lang.json" \
      -demoScreen "$screen" -AppleLanguages "($lang)" -AppleLocale $loc >/dev/null
    # Settled = the same picture twice in a row, and not a blank screen.
    prev=""; ok=0
    for _ in $(seq 1 12); do
      sleep 0.8; xcrun simctl io "$udid" screenshot "$out/$name.png" >/dev/null 2>&1 || continue
      cur=$(python3 -c 'import sys,hashlib
from PIL import Image
i=Image.open(sys.argv[1]).convert("RGB").resize((200,400)); c=i.getcolors(80000); print("blank" if len(c)<800 else hashlib.md5(i.tobytes()).hexdigest())' "$out/$name.png")
      [ "$cur" != blank ] && [ "$cur" = "$prev" ] && { ok=1; break; }
      prev="$cur"
    done
    [ $ok = 1 ] && echo "ok $out/$name.png" || { echo "FAILED $out/$name.png"; rm -f "$out/$name.png"; failed=1; }
  done
done
xcrun simctl status_bar "$udid" clear
[ $booted_here = 1 ] && xcrun simctl shutdown "$udid"
exit $failed

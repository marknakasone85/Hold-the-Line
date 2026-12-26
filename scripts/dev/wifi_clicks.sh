#!/bin/zsh
# PLAY TOGETHER with the real mouse, two copies at real speed (wifi_clicks.gd): scripts/dev/wifi_clicks.sh [folder for the logs] [port] [more flags for both]
# APP="/path/Jacobs War Front.app" can't be tested this way (a built app takes no script): wire_check.sh with WIRE_APP does that.
cd "$(dirname $0)/../.."
OUT=${1:-$(mktemp -d)}; PORT=${2:-27050}; mkdir -p "$OUT"; shift 2 2>/dev/null
unsetopt BG_NICE
G=(godot --headless --max-fps 60 --path . -s res://scripts/dev/wifi_clicks.gd -- --line-hands --port=$PORT --disc-port=$((PORT+200)) --no-fx --exit-after=300)
$G --role-host --profile=test_wc_host "$@" > "$OUT/host.txt" 2>&1 &
$G --role-friend --profile=test_wc_friend "$@" > "$OUT/friend.txt" 2>&1 &
wait
for f in host friend; do
  grep -h "^FAIL\|SCRIPT ERROR\|^WIFICLICKS" "$OUT/$f.txt"
  grep -q "^WIFICLICKS" "$OUT/$f.txt" || echo "FAIL $f never got to the end: $(tail -1 "$OUT/$f.txt" | cut -c1-200)"
done

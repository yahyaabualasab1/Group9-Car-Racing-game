#!/usr/bin/env bash
# Run from the project root after godot --headless --import.
set -eu
logs=$(mktemp -d)
echo "Test logs in $logs"
timeout 25 godot --headless res://scripts/qa/lan_test.tscn -- --host "$@" > "$logs/host" 2>&1 &
host=$!
sleep 2
timeout 22 godot --headless res://scripts/qa/lan_test.tscn -- "$@" > "$logs/client" 2>&1
wait "$host"
cat "$logs/host" "$logs/client"
if grep -Eq 'ERROR|WARNING' "$logs/host" "$logs/client"; then exit 1; fi
for file in host client; do
    grep -q '^MOTION ' "$logs/$file"
    grep -q '^GRID ' "$logs/$file"
done
diff <(grep '^GRID ' "$logs/host") <(grep '^GRID ' "$logs/client")
if [[ ${1:-} == --drop-host ]]; then
    grep -q 'HOST LOSS OK' "$logs/client"
else
    grep -q '^WINNER ' "$logs/host"
    diff <(grep '^WINNER ' "$logs/host") <(grep '^WINNER ' "$logs/client")
    grep -q '^DISCONNECT 1' "$logs/host"
fi

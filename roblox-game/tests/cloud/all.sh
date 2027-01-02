#!/bin/bash
# tests/cloud/all.sh VERSION: runs every live test at once and prints what isn't a pass, then the client test in parts
cd "$(dirname "$0")"
out=$(mktemp -d)
for t in server journey camps bosses saves swings models duel; do python3 run.py $t.luau "$1" > "$out/$t" 2>&1 & done
wait
for t in server journey camps bosses saves swings models duel; do echo "== $t: $(grep -c '^PASS\|^ok' "$out/$t") passed"; grep -v '^PASS\|^ok' "$out/$t" | cut -c1-600; done
bash client.sh "$1"

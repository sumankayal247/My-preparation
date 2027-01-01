#!/bin/bash
# bash tests/cloud/client.sh VERSION: the client test in four parts at once
cd "$(dirname "$0")/../.."
for part in a b c d; do
	sed "1s/\"all\"/\"$part\"/" tests/cloud/client.luau > /tmp/client_$part.luau
	(timeout 112 python3 tests/cloud/run.py /tmp/client_$part.luau "$1" > /tmp/client_$part.out 2>&1
	echo "$part: $(sed 's/\\n/\n/g' /tmp/client_$part.out | grep -E '^errors|slowest frame|FAILED|work per frame' | tr '\n' ' ')") &
done
wait

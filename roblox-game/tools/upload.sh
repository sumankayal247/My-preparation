#!/bin/bash
# tools/upload.sh [Saved|Published]: builds the place and sends it to Roblox (key is added by the network proxy)
set -e
cd "$(dirname "$0")/.."
lune run tools/check && lune run tests/rules && lune run tests/motion
rojo build -o /tmp/critter-clash.rbxl
curl -sS -X POST "https://apis.roblox.com/universes/v1/10797853981/places/114699859029861/versions?versionType=${1:-Saved}" -H 'Content-Type: application/octet-stream' --data-binary @/tmp/critter-clash.rbxl
echo

#!/usr/bin/env bash
# The thumbnail's sharp picture: Studio on the rotated monitor, device "Shorts 9x16", real screen pixels, lossless.
#   1. in Studio (Edit): P.device(true), pose, light   2. start this script   3. at once: P.shoot() (it waits 24 s for the rotation)
# Usage: bash scripts/poster_shot.sh <out-dir>   -> still.png, white.png, black.png for poster_thumb.py shade
set -euo pipefail
cd "$(dirname "$0")/.."
O=${1:?out dir}; mkdir -p "$O"
ENC=still PORT_W="${PORT_W:-1800}" PORT_H="${PORT_H:-3200}" bash scripts/record_studio.sh "${SECS:-34}" poster_raw.mkv
python3 scripts/poster_thumb.py frames outbox/raw/poster_raw.mkv "$O"
rm outbox/raw/poster_raw.mkv

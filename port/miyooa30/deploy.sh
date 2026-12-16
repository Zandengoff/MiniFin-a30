#!/bin/sh
# Copy an already-built dist/a30 to an A30 over SSH, for trying a change
# without unzipping. Settings, the sign-in and the log in App/MiniFin/ are
# left alone.
#
#   A30_HOST=spruce@192.168.0.119 sh port/miyooa30/deploy.sh
#
# It needs an SSH server on the device (spruceOS has one). The password is
# asked for by ssh/scp, or use a key.
set -eu
cd "$(dirname "$0")/../.."
HOST=${A30_HOST:-spruce@192.168.0.119}
DEST=${A30_DEST:-/mnt/SDCARD/App/MiniFin/}
SRC=dist/a30/App/MiniFin
[ -d "$SRC" ] || { echo "$SRC is missing; run make a30 first" >&2; exit 1; }

echo "deploying to $HOST:$DEST"
# The static player does not use the old bundled FFmpeg 2.4 shared libraries.
ssh "$HOST" "mkdir -p '$DEST' && rm -rf '$DEST/lib'"
scp -r "$SRC"/. "$HOST:$DEST"
echo "done; launch MiniFin from the spruceOS app menu"

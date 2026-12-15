#!/bin/sh
# Copy an already-built dist/a30 to an A30 over SSH, for trying a change
# without unzipping. Settings, the sign-in, downloads and the log in
# MiniFin/ are left alone.
#
#   A30_HOST=spruce@192.168.0.119 sh port/miyooa30/deploy.sh
#
# It needs an SSH server on the device (spruceOS has one). The password is
# asked for by ssh/scp, or use a key.
set -eu
cd "$(dirname "$0")/../.."
HOST=${A30_HOST:-spruce@192.168.0.119}
DEST=${A30_DEST:-/mnt/SDCARD/Roms/A30PORTS/}
[ -d dist/a30 ] || { echo "dist/a30 is missing; run make a30 first" >&2; exit 1; }

echo "deploying to $HOST:$DEST"
# The static player does not use the old bundled FFmpeg 2.4 shared libraries.
ssh "$HOST" "mkdir -p '$DEST/MiniFin' && rm -rf '$DEST/MiniFin/lib'"
scp -r dist/a30/MiniFin.sh dist/a30/README.txt dist/a30/MiniFin "$HOST:$DEST"
echo "done; launch MiniFin from Games -> Ports"

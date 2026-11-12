#!/bin/sh
# Copies the shared FFmpeg libraries the A30 player links against into the
# package tree, under their SONAMEs (libavcodec.so.56, not the full
# libavcodec.so.56.1.0). The player's NEEDED entries are those names and
# the launcher puts MiniFin/lib on LD_LIBRARY_PATH.
#
# Run inside the A30 player image:
#   sh tools/collect-a30-libs.sh build/a30/lib
set -eu
DEST=${1:-build/a30/lib}
SRC=${A30_FFMPEG:-/opt/ffmpeg-a30}/lib
mkdir -p "$DEST"
rm -f "$DEST"/*.so.* "$DEST"/COPYING.LGPLv2.1

n=0
for f in "$SRC"/*.so.*; do
    [ -e "$f" ] || continue
    base=${f##*/}
    major=${base##*.so.}
    case "$major" in
        *.*) continue ;; # the full versioned file; its SONAME copy is enough
    esac
    cp -L "$f" "$DEST/$base"
    n=$((n + 1))
done
[ "$n" -ge 5 ] || { echo "collect-a30-libs: only $n runtime libraries in $SRC" >&2; exit 1; }

if [ -f "$SRC/../COPYING.LGPLv2.1" ]; then
    cp "$SRC/../COPYING.LGPLv2.1" "$DEST/COPYING.LGPLv2.1"
fi
echo "collect-a30-libs: $n libraries -> $DEST"
ls -l "$DEST"

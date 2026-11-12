#!/bin/sh
# Package the A30 build into the A30PORTS layout and MiniFin-A30.zip.
#
#   sh a30/package.sh VERSION
#
# Result:
#   dist/a30/MiniFin.sh
#   dist/a30/MiniFin/{minifin,minifin-player,version.txt,licenses/}
#   dist/a30/README.txt
#   MiniFin-A30.zip
set -eu
cd "$(dirname "$0")/.."

V=${1:?usage: package.sh VERSION}
V=${V#v}
BIN=build/a30/minifin
PLAYER=build/a30/minifin-player
LIBS=build/a30/lib
[ -f "$BIN" ] || { echo "ERROR: $BIN is missing; run sh a30/build.sh" >&2; exit 1; }
[ -f "$PLAYER" ] || { echo "ERROR: $PLAYER is missing; run make -C player a30" >&2; exit 1; }
[ -d "$LIBS" ] || { echo "ERROR: $LIBS is missing; run make -C player a30" >&2; exit 1; }
for lib in libavcodec.so.56 libavformat.so.56 libavutil.so.54 libswresample.so.1 libswscale.so.3; do
    [ -f "$LIBS/$lib" ] || { echo "ERROR: $LIBS/$lib is missing; run make -C player a30" >&2; exit 1; }
done
LC_ALL=C grep -aq "minideck-version=$V" "$BIN" ||
    { echo "$BIN isn't version $V: rebuild with VERSION=$V" >&2; exit 1; }

DIST=dist/a30
APP="$DIST/MiniFin"
rm -rf "$DIST"
mkdir -p "$APP/licenses"

cp "$BIN" "$APP/minifin"
cp "$PLAYER" "$APP/minifin-player"
chmod 755 "$APP/minifin" "$APP/minifin-player"
echo "$V" > "$APP/version.txt"

# FFmpeg travels with the player (its SONAME files), loaded from
# MiniFin/lib by the launcher.
mkdir -p "$APP/lib"
cp -L "$LIBS"/*.so.* "$APP/lib/"
chmod 644 "$APP/lib"/*.so.*
[ -f "$LIBS/COPYING.LGPLv2.1" ] && cp "$LIBS/COPYING.LGPLv2.1" "$APP/licenses/ffmpeg-LGPLv2.1"

cp a30/MiniFin.sh "$DIST/MiniFin.sh"
chmod 755 "$DIST/MiniFin.sh"
cp a30/README.txt "$DIST/README.txt"
chmod 644 "$DIST/README.txt"
cp a30/README.txt "$APP/README.txt"

cp LICENSE "$APP/licenses/minifin-LICENSE"
cp licenses/* "$APP/licenses/"
cp player/LICENSE "$APP/licenses/minifin-player-LICENSE"
cp player/NOTICE "$APP/licenses/minifin-player-NOTICE"

OUT=MiniFin-A30.zip
rm -f "$OUT"
python3 - "$DIST" "$OUT" <<'PY'
import os, sys, zipfile
root, out = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for d, dirs, files in sorted(os.walk(root)):
        dirs.sort()
        rel = os.path.relpath(d, root)
        if rel != "." and not files and not dirs:
            info = zipfile.ZipInfo(rel + "/")
            info.external_attr = (0o40755 << 16) | 0x10
            z.writestr(info, "")
        for f in sorted(files):
            p = os.path.join(d, f)
            info = zipfile.ZipInfo.from_file(p, os.path.relpath(p, root))
            info.compress_type = zipfile.ZIP_DEFLATED
            with open(p, "rb") as fh:
                z.writestr(info, fh.read())
PY

echo
echo "=== $PWD/$OUT ==="
python3 -c "import zipfile,sys; [print('  %9d  %s' % (i.file_size, i.filename)) for i in zipfile.ZipFile(sys.argv[1]).infolist()]" "$OUT"
ls -lh "$OUT"

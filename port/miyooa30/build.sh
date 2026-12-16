#!/bin/sh
# Build MiniFin and minifin-player for the Miyoo A30, then package them in
# the spruceOS App layout (App/MiniFin/).
#
#   sh port/miyooa30/build.sh                 # VERSION=dev, dist/a30 + MiniFin-A30.zip
#   VERSION=1.0.3 sh port/miyooa30/build.sh
#
# The Go build runs in the golang image (CGO off: a static ARMv7 binary);
# the player is cross-compiled by player/Dockerfile.a30-static, which starts
# from the same A30 toolchain image the other ports use.
set -eu

HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="$(cd "$HERE/../.." && pwd)"
cd "$SRC"

VERSION=${VERSION:-dev}
GO_IMAGE=${GO_IMAGE:-golang:1.27.3-bookworm}
OUT="$PWD/build/a30"
mkdir -p "$OUT"

echo "== MiniFin (Go, linux/arm, CGO off) =="
docker run --rm \
    --user "$(id -u):$(id -g)" \
    -e HOME=/tmp -e GOCACHE=/tmp/gocache -e GOMODCACHE=/tmp/gomod \
    -v "$PWD":/src -w /src "$GO_IMAGE" \
    sh -c "CGO_ENABLED=0 GOOS=linux GOARCH=arm GOARM=7 GOFLAGS=-buildvcs=false \
        go build -trimpath -tags a30 \
        -ldflags '-s -w -X github.com/zakijss/minideck/version.stamp=minideck-version=$VERSION' \
        -o build/a30/minifin ./cmd/minifin"

echo "== minifin-player (C, A30: static FFmpeg 7.x + SDL2 audio + direct fb) =="
make -C player a30-static
cp -f player/build/a30-static/minifin-player "$OUT/minifin-player"
chmod 755 "$OUT/minifin-player"
rm -rf "$OUT/lib"
mkdir -p "$OUT/lib"
cp -fL player/cedar/lib/*.so* "$OUT/lib/"
chmod 755 "$OUT/lib/"*.so*

python3 "$HERE/package.py" "$VERSION"

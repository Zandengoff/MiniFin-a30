#!/bin/sh
# Build MiniFin and minifin-player for the Miyoo A30, then package them in
# the A30PORTS layout.
#
#   sh a30/build.sh                 # VERSION=dev, dist/a30 + MiniFin-A30.zip
#   VERSION=1.0.3 sh a30/build.sh
#
# The Go build runs in the golang image (CGO off: a static ARMv7 binary);
# the player is cross-compiled by player/Dockerfile.a30, which starts from
# the same A30 toolchain image the other ports use.
set -eu
cd "$(dirname "$0")/.."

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
        go build -trimpath \
        -ldflags '-s -w -X github.com/zakijss/minideck/version.stamp=minideck-version=$VERSION' \
        -o build/a30/minifin ./cmd/minifin"

echo "== minifin-player (C, A30: libavcodec + SDL2 audio + direct fb) =="
make -C player a30
cp -f player/build/a30/minifin-player "$OUT/minifin-player"
chmod 755 "$OUT/minifin-player"
rm -rf "$OUT/lib"
mkdir -p "$OUT/lib"
cp -fL player/build/a30/lib/*.so.* "$OUT/lib/"
[ -f player/build/a30/lib/COPYING.LGPLv2.1 ] && cp -f player/build/a30/lib/COPYING.LGPLv2.1 "$OUT/lib/"

sh a30/package.sh "$VERSION"

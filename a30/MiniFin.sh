#!/bin/sh
# MiniFin - Miyoo A30 (spruceOS), A30PORTS layout.
# Extract this folder into /mnt/SDCARD/Roms/A30PORTS/ so that this script and
# the MiniFin folder sit together; launch it from Games -> Ports.
GAME_DIR="$(CDPATH= cd -- "$(dirname "$0")" && pwd)/MiniFin"
cd "$GAME_DIR" || exit 1
export HOME="$GAME_DIR"
export MINIFIN_A30=1
# The device key seals the Jellyfin sign-in. Onion keeps it in internal
# flash; the A30 has no MiniScale, so keep it beside the app on the card.
export MINIDECK_DEVKEY="$GAME_DIR/minideck.key"
# No MiniScale on the A30: talk to the LAN directly.
export MINIDECK_SOCKS=off
export MINIDECK_HTTP_PROXY=off
# The A30 boots with lo down; MiniFin's video relay listens on 127.0.0.1.
ifconfig lo 127.0.0.1 netmask 255.0.0.0 up 2>/dev/null || {
    ip link set lo up 2>/dev/null
    ip addr add 127.0.0.1/8 dev lo 2>/dev/null
}
# spruceOS keeps the real zone in a shared JSON, with zoneinfo on the card;
# /etc/localtime is a broken symlink. Give Go (and SDL) the same zone the
# menu uses, so the clock and log timestamps match.
SPRUCE_SHARED=/mnt/SDCARD/Saves/spruce/shared-system.json
if [ -f "$SPRUCE_SHARED" ]; then
    ZONE=$(sed -n 's/.*"timezone"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$SPRUCE_SHARED" | head -n 1)
    if [ -n "$ZONE" ] && [ -f "/mnt/SDCARD/spruce/zoneinfo/$ZONE" ]; then
        export TZ="$ZONE"
        export ZONEINFO=/mnt/SDCARD/spruce/zoneinfo
    fi
fi
export LD_LIBRARY_PATH="/usr/miyoo/lib:/usr/miyoo/lib/sdl2:/usr/lib:$GAME_DIR/lib:$LD_LIBRARY_PATH"
export SDL_AUDIODRIVER=alsa
# the A30 stick daemon: d-pad mode while the app runs
killall -q -USR2 joystickinput 2>/dev/null
# Keep the log small: start afresh once it passes 64 KB.
sz=$( { wc -c < minifin.log; } 2>/dev/null)
[ $((${sz:-0})) -gt 65536 ] && mv -f minifin.log minifin.log.old
./minifin >> minifin.log 2>&1
ret=$?
killall -q -USR1 joystickinput 2>/dev/null
exit $ret

#!/bin/sh
# MiniFin - Miyoo A30 (spruceOS), A30PORTS layout.
# Extract this folder into /mnt/SDCARD/Roms/A30PORTS/ so that this script and
# the MiniFin folder sit together; launch it from Games -> Ports.
GAME_DIR="$(CDPATH= cd -- "$(dirname "$0")" && pwd)/MiniFin"
cd "$GAME_DIR" || exit 1
export HOME="$GAME_DIR"
export MINIFIN_A30=1
# Start every video at the player's maximum software gain (+3.5 dB). Up and
# Down still change it during playback. The player clamps to 0-150%.
export MINIFIN_VOLUME=150
# The device key seals the Jellyfin sign-in. Keep MiniFin's existing A30 key
# beside the app; MiniScale has its own /config/minideck.key for its login.
export MINIDECK_DEVKEY="$GAME_DIR/minideck.key"
# Use MiniScale's local proxies when it is running; tnet falls back to a
# direct LAN connection when the proxy is not listening.
export MINIDECK_SOCKS=127.0.0.1:1055
export MINIDECK_HTTP_PROXY=127.0.0.1:1056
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
# Route to a USB DAC when one is attached. The A30's USB-C port runs in host
# mode, so a self-powered DAC shows up as an extra ALSA card. Fall back to the
# internal codec when no DAC is present.
USB_CARD=$(awk '/USB-Audio/ { print $1; exit }' /proc/asound/cards 2>/dev/null)
USB_CTL=
if [ -n "$USB_CARD" ]; then
    export AUDIODEV="plughw:${USB_CARD},0"
    export MINIFIN_VOLUME=100
    for ctl in PCM Master Speaker Headphone; do
        if amixer -c "$USB_CARD" sset "$ctl" 50% unmute >/dev/null 2>&1; then
            USB_CTL=$ctl
            break
        fi
    done
    export MINIFIN_USB_CARD="$USB_CARD"
    export MINIFIN_USB_CTL="${USB_CTL:-PCM}"
    # Fallback for SDL builds that ignore AUDIODEV; scoped to MiniFin's HOME.
    printf 'pcm.!default {\n    type plug\n    slave.pcm "hw:%s,0"\n}\n' "$USB_CARD" > "$GAME_DIR/.asoundrc"
    echo "audio: USB card ${USB_CARD}, mixer 50%" >> minifin.log
else
    unset AUDIODEV MINIFIN_USB_CARD MINIFIN_USB_CTL
    rm -f "$GAME_DIR/.asoundrc"
fi
# the A30 stick daemon: d-pad mode while the app runs
killall -q -USR2 joystickinput 2>/dev/null
# Keep the log small: start afresh once it passes 64 KB.
sz=$( { wc -c < minifin.log; } 2>/dev/null)
[ $((${sz:-0})) -gt 65536 ] && mv -f minifin.log minifin.log.old
./minifin >> minifin.log 2>&1
ret=$?
killall -q -USR1 joystickinput 2>/dev/null
exit $ret

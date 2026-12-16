# MiniFin on the Miyoo A30

ARMv7 port of MiniFin, the unofficial Jellyfin client, for the Miyoo A30
(Allwinner A33, 480×640 panel, glibc 2.23 / Linux 3.4, spruceOS).

The Mini/Onion build is kept untouched: the Go app uses the `a30` build tag
and the `MINIFIN_A30` environment flag, and the player builds its A30
backends from separate source files in `player/src/`.

## Layout

All paths are relative to the repository root.

| Path | Purpose |
| --- | --- |
| `port/miyooa30/build.sh` | builds the Go app and the player in Docker, then packages the release |
| `port/miyooa30/package.py` | stages `dist/a30/App/MiniFin/` in the spruceOS App layout and writes `MiniFin-A30.zip` |
| `port/miyooa30/config.json` | SpruceOS app-menu entry (`App/MiniFin/config.json`) |
| `port/miyooa30/launcher.sh` | packaged as `launch.sh`; sets up the runtime environment, routes USB audio and starts MiniFin |
| `port/miyooa30/usb-audio.conf` | packaged as `usb-audio.conf`; `USB_AUDIO=1` by default, set `0` to disable USB audio |
| `port/miyooa30/README.txt` | user-facing install and controls text bundled in the zip |
| `port/miyooa30/deploy.sh` | copies an existing `dist/a30/` to a device over SSH |
| `port/miyooa30/harness.sh` | drives the device's ports launcher over SSH for testing |
| `player/Dockerfile.a30-static` | A30 player toolchain: GCC 13.3 + static FFmpeg 7.1.1 (H.264/AAC) on `a30-toolchain:latest` |
| `player/Dockerfile.a30` | older shared FFmpeg 2.4.14 player toolchain, kept for the legacy player build |
| `player/cedar/` | Allwinner CedarX headers and optional hardware decoder libraries |
| `docs/A30.md` | technical notes and verified results |

## 1. Get the build images

The A30 player is built inside `a30-toolchain:latest`, the shared GCC 13.3
ARM hard-float image used by the other A30 ports (A30 sysroot and SDL2 2.26.1
headers and libraries). It is not built by this repository and must already be
present in Docker:

```sh
docker image inspect a30-toolchain:latest
```

`player/Dockerfile.a30-static` adds a minimal static FFmpeg 7.1.1 (built with
H.264/AAC decoding, MPEG-TS/MP4 demuxing, HTTP/file input, swscale and
swresample) and is built automatically by `make -C player a30-static`. The Go
app uses the `golang:1.27.3-bookworm` image, which Docker pulls if needed.
`python3` is needed on the host for packaging.

## 2. Build

```sh
./port/miyooa30/build.sh        # or: make a30
VERSION=1.0.3 ./port/miyooa30/build.sh
```

The script:

1. builds `build/a30/minifin` with `CGO_ENABLED=0 GOOS=linux GOARCH=arm
   GOARM=7` and `-tags a30`, stamping `VERSION` into the binary;
2. builds `player/build/a30-static/minifin-player` and copies it to
   `build/a30/minifin-player`;
3. copies the Cedar libraries from `player/cedar/lib/` into `build/a30/lib/`;
4. runs `port/miyooa30/package.py`, which writes the staged tree in
   `dist/a30/App/MiniFin/` and `MiniFin-A30.zip` in the repository root.

Both `build/` and `dist/` and `*.zip` are git-ignored. `BUILD.txt` in the
app folder records the version, binary and player MD5/size, and the packaging
time.
Useful overrides: `VERSION`, `GO_IMAGE`.

Upstream checks and tests still work:

```sh
make check                      # gofmt, vet, tests, shell syntax
make test GO=go                 # if Go 1.27+ is installed locally
make -C player test             # host player tests
```

## 3. Install

Extract `MiniFin-A30.zip` onto the SD card root; it contains `App/MiniFin/`:

```
App/
  MiniFin/
    config.json
    icon.png
    launch.sh
    usb-audio.conf
    README.txt
    BUILD.txt
    minifin
    minifin-player
    version.txt
    lib/
      libvdecoder.so
      libVE.so
      libvideoengine.so
      libawh264.so
    licenses/
      minifin-LICENSE
      minifin-player-LICENSE
      minifin-player-NOTICE
      ffmpeg-LGPLv2.1
      ...
```

Launch it from the **spruceOS app menu**. The launcher (`launch.sh`) sets
`HOME` to `/mnt/SDCARD/App/MiniFin/`, `MINIFIN_A30=1`, the device key path
(`MINIDECK_DEVKEY`), MiniScale's local proxy addresses, and brings up `lo`
for MiniFin's video relay. It also copies spruceOS's timezone from
`shared-system.json`, switches the stick daemon to d-pad mode while the app
runs, and rotates the log at 64 KB.

By default downloads go to `/mnt/SDCARD/Roms/MEDIA/MiniFin/` (the same
MEDIA folder GVU scans); **Settings → Downloads folder** can switch new
downloads to `App/MiniFin/downloads/`.

USB audio is enabled by default. When a `USB-Audio` ALSA card is present, the
launcher routes SDL2 to it, sets its mixer to 50%, and the player's Up/Down
keys control that mixer. Edit `App/MiniFin/usb-audio.conf` and set
`USB_AUDIO=0` to disable USB audio and use the internal codec; see
[`docs/USB-AUDIO.md`](../../docs/USB-AUDIO.md) for the USB-C host-mode
requirement.

`App/MiniFin/lib/` carries the optional Cedar hardware decoder libraries. The
static player links FFmpeg 7.1 itself, so no FFmpeg shared libraries are
needed on the card. Settings → Decoding switches between Hardware (Cedar VE,
software fallback) and Software (libavcodec on the CPU); `MINIFIN_DECODER=sw`
forces software decoding and `MINIFIN_DECODER=cedar` selects the Cedar path
when available.

For development, copy the staged tree without re-zipping:

```sh
A30_HOST=spruce@192.168.0.119 ./port/miyooa30/deploy.sh
```

Settings, the sign-in and logs in `App/MiniFin/` are left alone;
`A30_DEST` overrides the default `/mnt/SDCARD/App/MiniFin/`.

## Controls

See the [Controls table](../../README.md#controls) in the root README, or the
bundled `README.txt` for the on-device copy. In short: **A** opens/plays and
pauses, **B** goes back, **X** searches and changes the audio track,
**Y** shows the overview and subtitles, **Left/Right** seek 10 seconds,
**L1/R1** seek a minute, **L2/R2** change episode, **Up/Down** set volume,
**Start** opens Settings / keeps the player overlay up, **Select** opens
Appearance, and **Menu** quits or stops playback.

## Known limitation

The port is still being worked on; see the root README's
[Known limitations](../../README.md#known-limitations) and
[`docs/A30.md`](../../docs/A30.md) for the A30 display, audio, decoder and
Cedar details.

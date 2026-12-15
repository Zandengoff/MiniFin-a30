# MiniFin — Miyoo A30

A Miyoo A30 port of [MiniFin](https://github.com/zakijss/MiniFin), an
unofficial [Jellyfin](https://jellyfin.org) client for movies and shows on
Miyoo handhelds. MiniFin is part of [MiniDeck](https://github.com/zakijss/MiniDeck);
music stays in [MiniTape](https://github.com/zakijss/MiniTape).

This repository is the A30 fork. The upstream project, its documentation and
its releases live here: **https://github.com/zakijss/MiniFin**

> [!IMPORTANT]
> **AI Disclosure — this is a heavily AI-assisted fork.**
>
> The A30 platform integration, the build system and packaging, the player's
> A30 display/audio/input/video backends and Cedar decoder path, the launcher,
> and this documentation were produced largely with AI coding agents under
> human direction, review, and hardware testing.
>
> AI-generated code can be incorrect, insecure, incomplete, or incompatible
> with your device or setup. Treat this port as experimental. The human
> maintainer is responsible for what is published here, but no warranty of any
> kind is provided. Review the code before relying on it.
>
> This fork is **not** endorsed by, affiliated with, or supported by the
> Jellyfin project, Miyoo, or the upstream MiniFin maintainers. If you are not
> comfortable with AI-generated code, use the upstream project instead.

## What this is

- A port of MiniFin to the **Miyoo A30** (Allwinner A33 ARMv7, 480×640
  portrait panel, glibc 2.23 / Linux 3.4, spruceOS).
- An unofficial Jellyfin client for movies and shows: it browses your
  libraries, streams transcoded video, and keeps downloads for offline use.
- Uses MiniFin's own player, **minifin-player**, with optional Cedar hardware
  H.264 decoding and a libavcodec software fallback.
- The Mini/Onion build is left intact: A30-specific code is behind the `a30`
  build tag and `MINIFIN_A30`; the player backends live in separate A30
  source files.
- **No Jellyfin server, media, or account is included.** You supply your own
  Jellyfin 10.9+ server with transcoding enabled.
- Not affiliated with the Jellyfin project, Miyoo, or the upstream MiniFin
  maintainers.

## A30 port features

- Finds your server without typing: servers on the Wi-Fi answer Jellyfin's
  discovery broadcast, and MiniFin asks each device on your tailnet (through
  [MiniScale](https://github.com/zakijss/MiniScale) when it is running).
  Quick Connect signs in with a six-digit code; a user name and password work
  too. Only the sign-in token is kept, sealed with the device key.
- Home rails for Continue Watching, Next Up, Recently Added and your
  libraries; libraries open as a poster grid that only fetches posters near
  the selection.
- Streams from Jellyfin as H.264 at up to 640×480 and 30 fps with AAC stereo.
  Seeking starts a new transcode at the target and stops the old one.
  Streaming quality is selectable in Settings.
- Continue Watching stays in step with the server, the next episode starts
  after a countdown, and downloads keep videos on the card for offline
  viewing with interrupted downloads resumable and offline positions synced
  when the server answers again.
- **minifin-player** decodes H.264 with the A30's Allwinner Cedar VE decoder
  when available and falls back to libavcodec (statically linked FFmpeg 7.1)
  on the CPU. **Settings → Decoding** switches between Hardware (Cedar VE) and
  Software (libavcodec).
- The 640×480 logical screen is rotated 90° counter-clockwise onto the A30's
  480×640 portrait framebuffer, in both the Go UI and the player.
- Audio plays through SDL2's ALSA backend; the launcher detects an attached
  USB DAC, routes audio to it and lets the player's volume keys drive its
  mixer (see [`docs/USB-AUDIO.md`](docs/USB-AUDIO.md)).
- The launcher brings up `lo` for the local video relay, uses spruceOS's
  timezone and switches the A30 stick daemon to d-pad mode while MiniFin runs.
- Appearance and themes are shared with the other MiniDeck apps.

## Install

### Requirements

| | |
| --- | --- |
| Device | Miyoo A30 running spruceOS, with Wi-Fi |
| Server | Jellyfin 10.9 or later, allowed to transcode video |
| Card | SD card with `/mnt/SDCARD/Roms/A30PORTS/` |

Jellyfin is asked for H.264 at up to 640×480 and 30 fps with AAC stereo. Other
devices and firmwares are not supported.

1. Download `MiniFin-A30.zip` from this repository's
   [Releases](https://github.com/Zandengoff/MiniFin-a30/releases).
2. Extract it into `/mnt/SDCARD/Roms/A30PORTS/`.
3. Launch **MiniFin** from **Games → Ports**.
4. On first start, approve the Quick Connect code on your phone or sign in
   with a user name and password. If the server is reachable only through
   Tailscale, WireGuard or NetBird, start MiniScale first.

Expected layout:

```
A30PORTS/
  MiniFin.sh
  README.txt
  BUILD.txt
  MiniFin/
    minifin
    minifin-player
    version.txt
    README.txt
    lib/            # optional Cedar hardware decoder libraries
    licenses/
```

Settings, downloads and logs stay in `MiniFin/`; the last run is
`minifin.log` (the previous one is `minifin.log.old`). The bundled
`README.txt` carries the full on-device instructions.

## Controls

| Action | A30 control |
| --- | --- |
| Open / play / pause | A |
| Back | B |
| Search (Home) / hide watched (library) / change audio track (player) | X |
| Show the whole overview / change library order / subtitles (player) | Y |
| Previous / next choice; skip 10 seconds (player) | Left / Right |
| Skip a minute (player) | L1 / R1 |
| Previous / next letter (library); previous / next episode (player) | L2 / R2 |
| Move; volume (player) | Up / Down |
| Appearance | Select |
| Settings on Home; keep the overlay up (player) | Start |
| Quit MiniFin; stop a video | Menu |

In the player, video plays in `minifin-player`. The A30 has no Onion `ffplay`
or `ffplay` fallback; Settings hides the video-player choice and offers the
decoder choice instead. `MINIFIN_DECODER=sw` forces software decoding;
`MINIFIN_DECODER=cedar` selects the Cedar path, which still falls back to
software if the decoder or driver is unavailable.

## Build from source

The A30 build uses Docker. The Go app is built with the `golang` image; the
player is cross-compiled by `player/Dockerfile.a30-static`, which starts from
the shared `a30-toolchain:latest` image (GCC 13.3 ARM hard-float toolchain,
A30 root filesystem and SDL2 2.26.1) and builds a minimal static FFmpeg 7.1.1
(H.264/AAC decode) for it.

```sh
./port/miyooa30/build.sh        # or: make a30
# -> build/a30/, dist/a30/, MiniFin-A30.zip in the repository root
VERSION=1.0.3 ./port/miyooa30/build.sh
A30_HOST=spruce@192.168.0.119 ./port/miyooa30/deploy.sh   # optional: copy to device
```

The build writes the A30PORTS archive, `dist/a30/` and `BUILD.txt`; build
outputs and `*.zip` are git-ignored. `player/cedar/` holds the optional
CedarX headers and libraries packaged into `MiniFin/lib`.

Full requirements, layout and troubleshooting:
[`port/miyooa30/README.md`](port/miyooa30/README.md)

Technical notes and verified results: [`docs/A30.md`](docs/A30.md)

The upstream Go build and tests still apply (`make check`, `make test`,
`make package`); the Mini/Onion player remains in `player/`.

## Known limitations

- This is a work-in-progress port; expect rough edges and verify behaviour on
  your own device.
- The Cedar hardware decoder is optional and uses the vendor kernel's
  `/dev/cedar_dev` interface. If it cannot be opened, playback falls back to
  libavcodec on the CPU, which uses more of the A30's limited CPU.
- The A30 has no Onion `ffplay`. MiniFin's player is `minifin-player`; there
  is no alternate player on the device.
- A Jellyfin 10.9+ server with transcoding enabled is required; MiniFin asks
  for H.264 up to 640×480 at 30 fps and AAC stereo.
- USB audio needs the A30's USB-C port in host mode (a boot-config change)
  and a self-powered DAC, because the port does not supply 5 V. See
  [`docs/USB-AUDIO.md`](docs/USB-AUDIO.md).
- Only the Miyoo A30 on spruceOS is supported by this fork; other devices and
  firmwares are not.

## Upstream and credits

- [zakijss/MiniFin](https://github.com/zakijss/MiniFin) — upstream Jellyfin
  client for Miyoo handhelds
- [zakijss/MiniDeck](https://github.com/zakijss/MiniDeck) — interface, themes
  and networking library (the A30 fork is vendored at `third_party/minideck`)
- [zakijss/MiniScale](https://github.com/zakijss/MiniScale) — optional
  SOCKS/HTTP proxy for servers on your tailnet
- [Jellyfin](https://jellyfin.org) — media server and HTTP API
- [FFmpeg](https://ffmpeg.org) — H.264/AAC decoding and remuxing
- Allwinner CedarX (`libvdecoder`, `libVE`, `libvideoengine`, `libawh264`) —
  optional A30 hardware video decoder
- The shared `a30-toolchain` build image and A30 porting patterns used by the
  other Miyoo A30 ports

## License

MiniFin (the app) is MIT; see [`LICENSE`](LICENSE). `minifin-player` in
`player/` is a separate program under the GPL, version 2 or later
([`player/LICENSE`](player/LICENSE)), because it links FFmpeg builds with
GPL licensing on some targets; its source is in this repository. Third-party
components are listed in [`NOTICE`](NOTICE) and
[`player/NOTICE`](player/NOTICE), and the release zip carries the licences in
`MiniFin/licenses/`.

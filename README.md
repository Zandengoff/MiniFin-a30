# MiniFin — Miyoo A30

A Miyoo A30 port of [MiniFin](https://github.com/zakijss/MiniFin), an
unofficial [Jellyfin](https://jellyfin.org) client for movies and shows.

This repository is the **A30 port only**. For the app's full feature list,
server setup, usage, screenshots and releases, see the main project:
**[zakijss/MiniFin](https://github.com/zakijss/MiniFin)**.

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

> [!NOTE]
> This port has only been tested with **spruceOS**. Other A30 operating systems
> are untested and unsupported.

## What this is

- A port of [MiniFin](https://github.com/zakijss/MiniFin) to the **Miyoo A30**
  (Allwinner A33 ARMv7, 480×640 portrait panel, glibc 2.23 / Linux 3.4,
  spruceOS).
- **Hardware video decoding:** `minifin-player` decodes H.264 with the A30's
  Allwinner **Cedar VE** hardware decoder through `/dev/cedar_dev` when
  available, and falls back to libavcodec (statically linked FFmpeg 7.1.1) on
  the CPU if the Cedar libraries or driver are unavailable.
- The 640×480 logical UI and video frame are rotated 90° counter-clockwise
  onto the A30's 480×640 portrait framebuffer.
- Sound plays through SDL2's ALSA backend, with USB DAC detection and mixer
  volume control enabled by default (`usb-audio.conf` can disable it).
- The Mini/Onion build is left intact: A30-specific code is behind the `a30`
  build tag and `MINIFIN_A30`; the player backends live in separate A30
  source files.
- **No Jellyfin server, media, or account is included.** You supply your own
  Jellyfin 10.9+ server with transcoding enabled.
- Not affiliated with the Jellyfin project, Miyoo, or the upstream MiniFin
  maintainers.

## A30 port features

- **Cedar VE hardware H.264 decoding** with automatic libavcodec fallback.
  **Settings → Decoding** switches between Hardware (Cedar VE) and Software
  (libavcodec); `MINIFIN_DECODER=sw` forces software and
  `MINIFIN_DECODER=cedar` selects the Cedar path when available.
- CedarX decoder libraries (`libvdecoder`, `libVE`, `libvideoengine`,
  `libawh264`) bundled in `App/MiniFin/lib/`; the static player links FFmpeg 7.1.1
  itself, so no FFmpeg shared libraries are needed on the card.
- Portrait display output for both the Go UI and `minifin-player` directly to
  `/dev/fb0`, including OSD and video scaling.
- SDL2/ALSA audio, with the launcher routing to an attached USB DAC and the
  player's Up/Down keys driving the DAC mixer. Set `USB_AUDIO=0` in
  `App/MiniFin/usb-audio.conf` to disable USB audio.
- A30 pad lookup on whichever evdev node carries the buttons, spruceOS timezone
  handling, `lo` setup for the local video relay, MiniScale proxy defaults
  and stick-daemon d-pad mode while running.
- SpruceOS App packaging under `/mnt/SDCARD/App/MiniFin/` (`config.json`,
  icon, launcher, bundled device `README.txt`, licences and `BUILD.txt`), so
  it launches from the spruceOS app menu instead of Games → Ports.
- Downloads go to `/mnt/SDCARD/Roms/MEDIA/MiniFin/` by default (the MEDIA
  folder GVU scans); Settings → Downloads folder can switch them to the app
  folder.

For the app's browsing, streaming, downloads, Quick Connect, themes and other
features, see the [main project README](https://github.com/zakijss/MiniFin#readme).

## Install

### Requirements

| | |
| --- | --- |
| Device | Miyoo A30 running spruceOS, with Wi-Fi |
| Server | Jellyfin 10.9 or later, allowed to transcode video |
| Card | SD card with `/mnt/SDCARD/App/` |

1. Download `MiniFin-A30.zip` from this repository's
   [Releases](https://github.com/Zandengoff/MiniFin-a30/releases).
2. Extract it onto the SD card root; the archive contains `App/MiniFin/`.
3. Launch **MiniFin** from the **spruceOS app menu**.
4. On first start, approve the Quick Connect code on your phone or sign in
   with a user name and password. If the server is reachable only through
   Tailscale, WireGuard or NetBird, start MiniScale first.

Expected layout:

```
App/
  MiniFin/
    config.json
    icon.png
    launch.sh
    usb-audio.conf  # USB_AUDIO=1 by default; set 0 to use internal audio
    README.txt
    BUILD.txt
    minifin
    minifin-player
    version.txt
    lib/            # optional Cedar hardware decoder libraries
    licenses/
```

Settings, `usb-audio.conf` and logs stay in `App/MiniFin/`; the last run is
`minifin.log` (the previous one is `minifin.log.old`). Downloads go to
`/mnt/SDCARD/Roms/MEDIA/MiniFin/` by default, or to
`App/MiniFin/downloads/` when Settings → Downloads folder is set to App
folder. The bundled `README.txt` carries the on-device instructions.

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

The A30 has no Onion `ffplay` fallback; Settings hides the video-player
choice and offers the decoder choice instead. See the
[main project README](https://github.com/zakijss/MiniFin#readme) for the full
app documentation.

## Build from source

The A30 build uses Docker: the Go app is built with the `golang` image and the
player is cross-compiled by `player/Dockerfile.a30-static` on the shared
`a30-toolchain:latest` image (GCC 13.3 ARM hard-float toolchain, A30 root
filesystem, SDL2 2.26.1) with a minimal static FFmpeg 7.1.1.

```sh
./port/miyooa30/build.sh        # or: make a30
# -> build/a30/, dist/a30/, MiniFin-A30.zip in the repository root
VERSION=1.0.3 ./port/miyooa30/build.sh
A30_HOST=spruce@192.168.0.119 ./port/miyooa30/deploy.sh   # optional: copy to device
```

Full requirements, layout and troubleshooting:
[`port/miyooa30/README.md`](port/miyooa30/README.md)

Technical notes and verified results: [`docs/A30.md`](docs/A30.md)

The upstream Go build and tests still apply (`make check`, `make test`,
`make package`); the Mini/Onion player remains in `player/`.

## Known limitations

- This is a work-in-progress port; expect rough edges and verify behaviour on
  your own device.
- MiniFin stores downloads in its own segmented format (`meta.json` plus
  `.ts` parts), so GVU scanning `/mnt/SDCARD/Roms/MEDIA/` won't list them as
  regular video files even though they live in that folder.
- The Cedar hardware decoder is optional and uses the vendor kernel's
  `/dev/cedar_dev` interface. If it cannot be opened, playback falls back to
  libavcodec on the CPU, which uses more of the A30's limited CPU.
- The A30 has no Onion `ffplay`; MiniFin's player is `minifin-player`.
- A Jellyfin 10.9+ server with transcoding enabled is required; MiniFin asks
  for H.264 up to 640×480 at 30 fps and AAC stereo.
- USB audio needs the A30's USB-C port in host mode (a boot-config change)
  and a self-powered DAC, because the port does not supply 5 V. See
  [`docs/USB-AUDIO.md`](docs/USB-AUDIO.md).
- Only the Miyoo A30 on spruceOS is supported by this fork.

## Main project and credits

- **[zakijss/MiniFin](https://github.com/zakijss/MiniFin)** — the main
  project: Jellyfin client for Miyoo handhelds, full documentation, issues and
  releases. This fork is based on it; all app credits belong there.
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
`App/MiniFin/licenses/`.

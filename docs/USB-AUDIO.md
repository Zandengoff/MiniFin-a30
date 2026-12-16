# A30 USB audio: what changed, and how to configure or revert it

Date: 2026-12-14

Goal: MiniFin plays through a USB DAC on the A30, with the DAC mixer at ~50%
and the player's Up/Down keys driving that mixer. The A30's USB-C port is the
only port; it was switched from device mode to host mode in the boot config.

USB audio is **enabled by default** in the A30 build. To disable it and always
use the A30's internal audio, edit `App/MiniFin/usb-audio.conf` on the card:

```sh
USB_AUDIO=0
```

Then restart MiniFin. The shipped file has `USB_AUDIO=1`; if the file is
missing, USB audio stays enabled.

Hardware caveat: this A30 does **not** supply 5 V on the port. The DAC used for
testing is self-powered. Bus-powered DACs/flash drives need 5 V injected (OTG
splitter/Y-cable) or an internal 5 V boost.

## 1. Boot config (firmware) change

- Location: SPI NOR `mtd0`, offset `0x8A000`, the `script.bin` blob.
- Change: `[usbc0] usb_port_type = 0` (device) -> `1` (host).
- Patched byte: `mtd0` offset `0x936a8` (4 bytes, `00 00 00 00` -> `01 00 00 00`).
- Effect: at boot the sunxi USB0 controller registers `sunxi_hcd_host0`
  instead of the gadget/UDC. USB-storage device mode is therefore unavailable.

Backups (host):

- `/home/zan/a30-usb-audio-probe/dumps/boot.bin` — full 640 KB `mtd0` before change
  (md5 `a5b25274e63433e42c3aebe2636415c7`)
- `/home/zan/a30-usb-audio-probe/dumps/block_147_orig.bin` — original 4 KB
  (md5 `73677ff1f28d8fdb834757d104eb2f4e`)
- `/home/zan/a30-usb-audio-probe/dumps/block_147_host.bin` — patched 4 KB
  (md5 `5e0e6f4f8c88aa86e47bd908bdcef176`)

Revert on the device (device copies are in `/mnt/SDCARD/tmpdump/`):

```sh
flash_erase /dev/mtd0 0x93000 1
dd if=/mnt/SDCARD/tmpdump/block_147_orig.bin of=/dev/mtd0 \
   bs=4096 seek=147 conv=notrunc
sync
reboot
```

Important: `flash_erase` takes a **byte offset** (0x93000). `dd seek` is in
4096-byte blocks (147). Do not pass `147` to `flash_erase`; that erases byte
147, i.e. sector 0.

Firmware updates will overwrite this change.

## 2. MiniFin launcher and config

Files:

- Source repo: `port/miyooa30/launcher.sh` and `port/miyooa30/usb-audio.conf`
- Deployed: `/mnt/SDCARD/App/MiniFin/launch.sh` and
  `/mnt/SDCARD/App/MiniFin/usb-audio.conf`

`usb-audio.conf` is parsed by the launcher. `USB_AUDIO=1` (the default) enables
the USB routing below; `USB_AUDIO=0` disables detection and always leaves audio
on the internal codec.

Behavior when USB audio is enabled and a USB audio card is present
(`USB-Audio` in `/proc/asound/cards`):

- exports `AUDIODEV=plughw:<card>,0` for SDL2's ALSA backend
- exports `MINIFIN_VOLUME=100` (unity software gain; DAC mixer sets the level)
- exports `MINIFIN_USB_CARD=<card>` and `MINIFIN_USB_CTL=<control>`
- sets the mixer to 50% (`PCM`, `Master`, `Speaker`, or `Headphone`)
- writes a scoped `App/MiniFin/.asoundrc` fallback for SDL builds that ignore
  `AUDIODEV`

Without a USB card, or with `USB_AUDIO=0`, it removes `.asoundrc`, unsets the
USB variables, and uses the normal internal-codec path with
`MINIFIN_VOLUME=150`.

## 3. Player (volume keys) change

Source: `player/src/player.c`, inside `#ifdef MINIFIN_A30`:

- added `sysvol_usb_query()`, `sysvol_usb_level()`, `sysvol_usb_step()`
- `sysvol_direct()` returns the USB mixer level (0-20) when
  `MINIFIN_USB_CARD` is set
- `sysvol_step()` adjusts the USB mixer instead of calling spruce's
  `step-volume.sh`

Mapping: mixer range (e.g. 0-11520) -> 0-20. Up/Down step 1/20 (~5%), and the
OSD shows `Vol N/20`. With no `MINIFIN_USB_CARD`, behavior is unchanged.

Build: `make -C player a30-static`

Deployed: `/mnt/SDCARD/App/MiniFin/minifin-player`

## Verify

```sh
cat /proc/asound/cards                 # expect the USB card
amixer -c 1 sget PCM                   # expect ~50%
grep 'audio:' /mnt/SDCARD/App/MiniFin/minifin.log
```

Launch MiniFin, play a video, press Up/Down; `amixer -c 1 sget PCM` should move
in 1/20 steps. If the DAC is unplugged or USB audio is disabled, audio falls
back to the internal codec.

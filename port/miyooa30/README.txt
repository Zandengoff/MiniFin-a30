MiniFin - Miyoo A30
===================

An unofficial Jellyfin client for movies and shows, ported to the Miyoo A30
(spruceOS) from the Miyoo Mini Plus version. Music stays in MiniTape.

Install (spruceOS):

1. Extract this archive onto the SD card root. It contains App/MiniFin/, so
   after extracting you should have:

       /mnt/SDCARD/App/MiniFin/config.json
       /mnt/SDCARD/App/MiniFin/icon.png
       /mnt/SDCARD/App/MiniFin/launch.sh
       /mnt/SDCARD/App/MiniFin/usb-audio.conf
       /mnt/SDCARD/App/MiniFin/minifin
       /mnt/SDCARD/App/MiniFin/minifin-player
       /mnt/SDCARD/App/MiniFin/README.txt
       /mnt/SDCARD/App/MiniFin/lib/libvdecoder.so
       /mnt/SDCARD/App/MiniFin/lib/libVE.so
       /mnt/SDCARD/App/MiniFin/lib/libvideoengine.so
       /mnt/SDCARD/App/MiniFin/lib/libawh264.so

   minifin-player is linked statically against FFmpeg 7.x (H.264/AAC).
   App/MiniFin/lib holds the optional Cedar hardware decoder libraries; keep
   the directory beside the player. Set MINIFIN_DECODER=sw to force software
   decoding, or MINIFIN_DECODER=cedar to require the hardware path.

2. Launch MiniFin from the spruceOS app menu.

The first start looks for Jellyfin servers on the Wi-Fi. Approve the Quick
Connect code on your phone, or sign in with a user name and password. The
server must be allowed to transcode video (MiniFin asks for H.264 at up to
640x480 and 30 fps, AAC stereo).

If MiniScale is installed and running, MiniFin uses its SOCKS/HTTP proxies
for destinations covered by /tmp/miniscale/routes and stays on the direct
LAN otherwise. Start MiniScale first when the Jellyfin server is only
reachable over its Tailscale, WireGuard or NetBird network.

Controls:

  A          open / play / pause
  B          back
  X          search (Home) / hide watched (library) / change audio track (player)
  Y          show the whole overview / change order / subtitles (player)
  Left/Right previous/next choice; in the player skip 10 seconds
  L1 / R1    skip a minute in the player
  L2 / R2    previous/next letter in a library; previous/next episode in the player
  Up / Down  move; in the player volume
  SELECT     Appearance (the look shared by MiniDeck apps)
  START      Settings on Home; keep the overlay up in the player
  MENU       quit MiniFin; stop a video

Video playback:

  MiniFin's own player, minifin-player, is included. It tries the A30's
  Cedar hardware H.264 decoder first and falls back to libavcodec on the CPU
  if the Cedar libraries or driver are unavailable. Sound goes through
  SDL2/ALSA and the picture is turned onto the A30's portrait panel by the
  player. Settings > Decoding toggles between Hardware (Cedar VE) and
  Software (libavcodec); the choice is saved in settings.json.
  Seeking works the same way as on the Mini: the server starts a new
  transcode where you skip to.

  Settings > Video player offers ffplay too, but there is no Onion ffplay
  on the A30; leave it on minifin-player.

USB audio:

  USB DAC audio is enabled by default. When a USB-Audio card is attached,
  MiniFin routes sound to it, sets its mixer to 50%, and Up/Down control the
  DAC mixer. To disable USB audio and always use the A30's internal audio,
  edit App/MiniFin/usb-audio.conf and set USB_AUDIO=0, then restart MiniFin.
  The A30's USB-C port must be in host mode and the DAC self-powered; see
  docs/USB-AUDIO.md in the repository.

Downloads:

  Downloaded videos are kept in /mnt/SDCARD/Roms/MEDIA/MiniFin by default
  (the same MEDIA folder GVU uses), or in App/MiniFin/downloads if you
  switch Settings > Downloads folder to App folder. They play offline in
  MiniFin and the positions you stop at are sent to the server when it
  answers again.

Logs:

  App/MiniFin/minifin.log is the last run (the previous one is
  minifin.log.old). Player diagnostics are in the same file.

Requirements:

  A Miyoo A30 on spruceOS with Wi-Fi, and a Jellyfin 10.9+ server that is
  allowed to transcode. Other devices and firmwares aren't supported.

MiniFin is not made by or affiliated with the Jellyfin project or Miyoo.
The app is MIT; minifin-player is GPL-2.0-or-later. Licences are in
App/MiniFin/licenses/.

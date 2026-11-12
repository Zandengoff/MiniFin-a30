MiniFin - Miyoo A30
===================

An unofficial Jellyfin client for movies and shows, ported to the Miyoo A30
(spruceOS) from the Miyoo Mini Plus version. Music stays in MiniTape.

Install (spruceOS):

1. Extract the contents of this archive into the A30PORTS folder on the SD
   card:

       /mnt/SDCARD/Roms/A30PORTS/

   After extracting you should have:

       /mnt/SDCARD/Roms/A30PORTS/MiniFin.sh
       /mnt/SDCARD/Roms/A30PORTS/MiniFin/minifin
       /mnt/SDCARD/Roms/A30PORTS/MiniFin/minifin-player
       /mnt/SDCARD/Roms/A30PORTS/MiniFin/lib/libavcodec.so.56
       /mnt/SDCARD/Roms/A30PORTS/MiniFin/lib/libavformat.so.56
       /mnt/SDCARD/Roms/A30PORTS/MiniFin/lib/libavutil.so.54
       /mnt/SDCARD/Roms/A30PORTS/MiniFin/lib/libswresample.so.1
       /mnt/SDCARD/Roms/A30PORTS/MiniFin/lib/libswscale.so.3
       /mnt/SDCARD/Roms/A30PORTS/README.txt

   MiniFin/lib holds the FFmpeg libraries minifin-player needs; keep it
   next to the player. The launcher puts it on LD_LIBRARY_PATH.

2. Launch MiniFin from Games -> Ports.

The first start looks for Jellyfin servers on the Wi-Fi. Approve the Quick
Connect code on your phone, or sign in with a user name and password. The
server must be allowed to transcode video (MiniFin asks for H.264 at up to
640x480 and 30 fps, AAC stereo).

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

  MiniFin's own player, minifin-player, is included. The A30 has no video
  decoder the player can use, so H.264 is decoded by libavcodec on the CPU.
  Sound goes through SDL2/ALSA
  and the picture is turned onto the A30's portrait panel by the player.
  Seeking works the same way as on the Mini: the server starts a new
  transcode where you skip to.

  Settings > Video player offers ffplay too, but there is no Onion ffplay
  on the A30; leave it on minifin-player.

Downloads:

  Downloaded videos are kept in MiniFin/downloads (or Videos/MiniFin on the
  card, from Settings). They play offline and the positions you stop at are
  sent to the server when it answers again.

Logs:

  MiniFin/minifin.log is the last run (the previous one is minifin.log.old).
  Player diagnostics are in the same file.

Requirements:

  A Miyoo A30 on spruceOS with Wi-Fi, and a Jellyfin 10.9+ server that is
  allowed to transcode. Other devices and firmwares aren't supported.

MiniFin is not made by or affiliated with the Jellyfin project or Miyoo.
The app is MIT; minifin-player is GPL-2.0-or-later. Licences are in
MiniFin/licenses/.

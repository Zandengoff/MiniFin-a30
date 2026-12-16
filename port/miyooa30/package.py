#!/usr/bin/env python3
"""Package a MiniFin A30 build into a release zip.

The archive uses the spruceOS App layout. Unzip it onto the SD card root to
create ``/mnt/SDCARD/App/MiniFin/``; spruceOS lists it in the app menu using
``config.json``.

Contents:
    App/MiniFin/config.json
    App/MiniFin/icon.png
    App/MiniFin/launch.sh
    App/MiniFin/minifin
    App/MiniFin/minifin-player
    App/MiniFin/version.txt
    App/MiniFin/usb-audio.conf
    App/MiniFin/README.txt
    App/MiniFin/BUILD.txt
    App/MiniFin/lib/        libvdecoder.so, libVE.so, libvideoengine.so, libawh264.so
    App/MiniFin/licenses/

Usage: package.py VERSION
"""
import hashlib
import os
import shutil
import sys
import time
import zipfile

GAME_DIR = "MiniFin"


def fail(msg):
    print("ERROR: " + msg, file=sys.stderr)
    return 1


def md5(path):
    h = hashlib.md5()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def copy(src, dst, mode):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.copyfile(src, dst, follow_symlinks=True)
    os.chmod(dst, mode)


def main():
    root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    here = os.path.join(root, "port", "miyooa30")
    os.chdir(root)

    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    version = sys.argv[1].lstrip("v")

    binary = os.path.join(root, "build", "a30", "minifin")
    player = os.path.join(root, "build", "a30", "minifin-player")
    if not os.path.exists(binary):
        return fail("%s is missing; run sh port/miyooa30/build.sh" % binary)
    if not os.path.exists(player):
        return fail("%s is missing; run sh port/miyooa30/build.sh" % player)

    with open(binary, "rb") as f:
        if ("minideck-version=" + version).encode() not in f.read():
            return fail("%s isn't version %s: rebuild with VERSION=%s" % (binary, version, version))

    dist = os.path.join(root, "dist", "a30")
    app = os.path.join(dist, "App", GAME_DIR)
    shutil.rmtree(dist, ignore_errors=True)
    os.makedirs(os.path.join(app, "licenses"), exist_ok=True)

    copy(os.path.join(here, "config.json"), os.path.join(app, "config.json"), 0o644)
    copy(os.path.join(here, "icon.png"), os.path.join(app, "icon.png"), 0o644)
    copy(binary, os.path.join(app, "minifin"), 0o755)
    copy(player, os.path.join(app, "minifin-player"), 0o755)
    with open(os.path.join(app, "version.txt"), "w") as f:
        f.write(version + "\n")

    # CedarX/libVE/libvideoengine/libawh264 for the optional A30 hardware decoder.
    cedar = os.path.join(root, "player", "cedar", "lib")
    lib_dir = os.path.join(app, "lib")
    os.makedirs(lib_dir, exist_ok=True)
    for name in sorted(os.listdir(cedar)):
        if ".so" in name:
            copy(os.path.join(cedar, name), os.path.join(lib_dir, name), 0o755)

    # FFmpeg is linked into minifin-player; only the licence text travels.
    ffmpeg_license = os.path.join(root, "player", "COPYING.FFmpeg-LGPLv2.1")
    if os.path.exists(ffmpeg_license):
        copy(ffmpeg_license, os.path.join(app, "licenses", "ffmpeg-LGPLv2.1"), 0o644)

    copy(os.path.join(root, "LICENSE"), os.path.join(app, "licenses", "minifin-LICENSE"), 0o644)
    license_dir = os.path.join(root, "licenses")
    for name in sorted(os.listdir(license_dir)):
        path = os.path.join(license_dir, name)
        if os.path.isfile(path):
            copy(path, os.path.join(app, "licenses", name), 0o644)
    copy(os.path.join(root, "player", "LICENSE"),
         os.path.join(app, "licenses", "minifin-player-LICENSE"), 0o644)
    copy(os.path.join(root, "player", "NOTICE"),
         os.path.join(app, "licenses", "minifin-player-NOTICE"), 0o644)

    copy(os.path.join(here, "launcher.sh"), os.path.join(app, "launch.sh"), 0o755)
    copy(os.path.join(here, "usb-audio.conf"), os.path.join(app, "usb-audio.conf"), 0o644)
    copy(os.path.join(here, "README.txt"), os.path.join(app, "README.txt"), 0o644)

    binary_md5 = md5(binary)
    binary_size = os.path.getsize(binary)
    player_md5 = md5(player)
    player_size = os.path.getsize(player)
    with open(os.path.join(app, "BUILD.txt"), "w") as f:
        f.write(
            f"MiniFin A30 build\n"
            f"version {version}\n"
            f"binary md5 {binary_md5}\n"
            f"binary size {binary_size}\n"
            f"player md5 {player_md5}\n"
            f"player size {player_size}\n"
            f"packed {time.strftime('%Y-%m-%d %H:%M')}\n"
        )

    out = os.path.join(root, "MiniFin-A30.zip")
    if os.path.exists(out):
        os.remove(out)
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for d, dirs, files in sorted(os.walk(dist)):
            dirs.sort()
            rel = os.path.relpath(d, dist)
            if rel != ".":
                info = zipfile.ZipInfo.from_file(d, rel)
                info.compress_type = zipfile.ZIP_STORED
                z.writestr(info, b"")
            for name in sorted(files):
                path = os.path.join(d, name)
                info = zipfile.ZipInfo.from_file(path, os.path.relpath(path, dist))
                info.compress_type = zipfile.ZIP_DEFLATED
                with open(path, "rb") as fh:
                    z.writestr(info, fh.read())

    print()
    print("=== %s ===" % out)
    with zipfile.ZipFile(out) as z:
        for info in z.infolist():
            print("  %9d  %s" % (info.file_size, info.filename))
    print("packaged %s (%d bytes, binary md5 %s, player md5 %s)"
          % (out, os.path.getsize(out), binary_md5, player_md5))
    return 0


if __name__ == "__main__":
    sys.exit(main())

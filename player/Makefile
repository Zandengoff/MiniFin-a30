# minifin-player: hardware H.264 player for the Miyoo Mini Plus (Onion OS).
#
#   make docker        build the toolchain image and cross-compile build/minifin-player
#   make test          build and run the host tests (any Unix with cc)
#   make cross         cross-compile (inside the toolchain container)
#
# "make cross" fetches the FFmpeg and MI SDK headers (tools/fetch-deps.sh) and
# makes link-only stand-ins for any device library missing from
# build/sysroot/lib (tools/build-linkonly-libs.sh). tools/import-device-libs.sh
# copies the device's own libraries there instead, over SSH.

CROSS   ?= arm-linux-gnueabihf-
IMAGE   ?= minifin-player-toolchain
B       := build
SYSROOT := $(B)/sysroot

PLAYER_SRCS := src/main.c src/player.c src/demux.c src/video_hw.c src/video_sw.c src/display.c \
               src/audio.c src/osd.c src/srt.c src/proto.c src/clock.c src/font.c src/input.c src/urlutil.c src/log.c
PLAYER_HDRS := $(wildcard src/*.h) src/third_party/font8x8.h
PURE_SRCS   := src/srt.c src/proto.c src/clock.c src/font.c src/osd.c src/urlutil.c

# ---- Miyoo A30 ----
# The A30 has no MI_VDEC/MI_GFX and no libpadsp: decode with libavcodec,
# draw/rotate straight into its 480x640 framebuffer and play through SDL2.
# FFmpeg is linked statically (built into Dockerfile.a30); SDL2 is the
# device's own at /usr/miyoo/lib.
A30_IMAGE   ?= minifin-player-a30-toolchain
A30_B       := $(B)/a30
A30_FFMPEG  ?= /opt/ffmpeg-a30
A30_SDL_INC ?= /workspace/SDL2-2.26.1/include
A30_SDL_LIB ?= /workspace/miyooa30/usr/miyoo/lib

# Static FFmpeg 7.x variant.  The player is linked against the static
# libav* archives, so MiniFin/lib is not needed on the card.
A30_STATIC_IMAGE  ?= minifin-player-a30-static
A30_STATIC_B      := $(B)/a30-static
A30_STATIC_FFMPEG ?= /opt/ffmpeg-a30-static
A30_STATIC_SRCS    = $(A30_SRCS) src/video_cedar.c src/ffmpeg_a30_stubs.c src/a30compat.c
A30_SRCS    := $(filter-out src/display.c src/audio.c src/video_hw.c,$(PLAYER_SRCS)) \
               src/display_a30.c src/audio_a30.c src/video_hw_a30.c
A30_CFLAGS  := -std=gnu99 -O2 -g -Wall -Wextra -Wno-unused-parameter -Wno-deprecated-declarations \
               -Wno-missing-field-initializers -D_GNU_SOURCE -D_FILE_OFFSET_BITS=64 -DMINIFIN_A30 \
               -mcpu=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard -ffunction-sections -fdata-sections \
               -I$(A30_SDL_INC) -I$(A30_FFMPEG)/include -I$(CURDIR)/cedar/include -Isrc
A30_FFLIBS  := -lavformat -lavcodec -lswresample -lswscale -lavutil
A30_LDFLAGS := -L$(A30_FFMPEG)/lib -L$(A30_SDL_LIB) -Wl,-rpath-link,$(A30_FFMPEG)/lib \
               -Wl,-rpath-link,$(A30_SDL_LIB) -Wl,--allow-shlib-undefined -Wl,--gc-sections \
               -Wl,--disable-new-dtags \
               -Wl,-rpath,'$$ORIGIN/lib:/usr/miyoo/lib:/usr/miyoo/lib/sdl2'
A30_LIBS    := $(A30_FFLIBS) -lSDL2 -lpthread -lm -ldl

ARM_CFLAGS  := -std=gnu99 -O2 -g -Wall -Wextra -Wno-unused-parameter -Wno-deprecated-declarations \
               -Wno-missing-field-initializers -D_GNU_SOURCE -D_FILE_OFFSET_BITS=64 \
               -mcpu=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard \
               -I$(B)/include -I$(B)/include/mi -Isrc
# Link against the device's own libraries; they are loaded from Onion's
# LD_LIBRARY_PATH at run time (the rpath is a fallback for a bare shell).
ARM_LDFLAGS := -L$(SYSROOT)/lib -Wl,-rpath-link,$(SYSROOT)/lib -Wl,--allow-shlib-undefined \
               -Wl,-rpath,/config/lib:/customer/lib:/mnt/SDCARD/.tmp_update/lib/parasyte
ARM_LIBS    := -lavformat -lavcodec -lswresample -lswscale -lavutil \
               -lmi_sys -lmi_vdec -lmi_divp -lmi_gfx -lmi_common -ldl -lpthread -lm

.PHONY: all cross deps docker image test a30 a30-image cross-a30 a30-static a30-static-image cross-a30-static clean
all: test

deps:
	sh tools/fetch-deps.sh
	sh tools/build-linkonly-libs.sh

cross: deps $(B)/minifin-player $(B)/probe

$(B)/minifin-player: $(PLAYER_SRCS) $(PLAYER_HDRS)
	$(CROSS)gcc $(ARM_CFLAGS) $(PLAYER_SRCS) -o $@.debug $(ARM_LDFLAGS) $(ARM_LIBS)
	$(CROSS)strip -o $@ $@.debug

$(B)/probe: probe/probe.c
	$(CROSS)gcc $(ARM_CFLAGS) $< -o $@ $(ARM_LDFLAGS) $(ARM_LIBS)

image:
	docker build -t $(IMAGE) -f Dockerfile tools

docker: image
	docker run --rm -v "$(CURDIR):/src" -w /src $(IMAGE) make cross

# The A30 image holds the cross compiler, the A30 SDL2 headers/libs and a
# minimal static FFmpeg for ARM.
a30-image:
	docker build -t $(A30_IMAGE) -f Dockerfile.a30 .

a30: a30-image
	docker run --rm --user "$$(id -u):$$(id -g)" -e HOME=/tmp \
	    -v "$(CURDIR):/src" -w /src $(A30_IMAGE) \
	    sh -c 'make cross-a30 && sh tools/collect-a30-libs.sh build/a30/lib'

cross-a30: $(A30_B)/minifin-player

$(A30_B)/minifin-player: $(A30_SRCS) $(PLAYER_HDRS) Makefile Dockerfile.a30
	@mkdir -p $(A30_B)
	$(CROSS)gcc $(A30_CFLAGS) $(A30_SRCS) -o $@.debug $(A30_LDFLAGS) $(A30_LIBS)
	$(CROSS)strip -o $@ $@.debug

# Static FFmpeg 7.x build for the A30.  No MiniFin/lib on the card.
a30-static-image:
	docker build -t $(A30_STATIC_IMAGE) -f Dockerfile.a30-static .

a30-static: a30-static-image
	docker run --rm --user "$$(id -u):$$(id -g)" -e HOME=/tmp \
	    -v "$(CURDIR):/src" -w /src $(A30_STATIC_IMAGE) \
	    sh -c 'make cross-a30-static'

cross-a30-static: $(A30_STATIC_B)/minifin-player

$(A30_STATIC_B)/minifin-player: $(A30_STATIC_SRCS) $(PLAYER_HDRS) Makefile Dockerfile.a30-static
	@mkdir -p $(A30_STATIC_B)
	$(CROSS)gcc $(A30_CFLAGS) \
	    -I$(A30_STATIC_FFMPEG)/include \
	    $(A30_STATIC_SRCS) -o $@.debug \
	    -L$(A30_STATIC_FFMPEG)/lib -L$(A30_SDL_LIB) -L$(CURDIR)/cedar/lib \
	    -Wl,-rpath-link,$(A30_STATIC_FFMPEG)/lib \
	    -Wl,-rpath-link,$(A30_SDL_LIB) \
	    -Wl,-rpath-link,$(CURDIR)/cedar/lib \
	    -Wl,--allow-shlib-undefined -Wl,--gc-sections \
	    -Wl,--disable-new-dtags -Wl,-rpath,'$$ORIGIN/lib:/usr/miyoo/lib:/usr/miyoo/lib/sdl2' \
	    -Wl,--start-group -lavformat -lavcodec -lswresample -lswscale -lavutil -Wl,--end-group \
	    -lvdecoder -lvideoengine -lVE \
	    -lSDL2 -lpthread -lm -ldl \
	    -Wl,-Bstatic -latomic -Wl,-Bdynamic
	$(CROSS)strip -o $@ $@.debug

# Host tests: the parts with no device dependency.
HOST_CC     ?= cc
HOST_CFLAGS := -std=gnu99 -O1 -g -Wall -Wextra -Wno-unused-parameter -Isrc -fsanitize=address,undefined
TESTS       := $(B)/host/test_srt $(B)/host/test_proto $(B)/host/test_clock $(B)/host/test_osd $(B)/host/test_url

test: $(TESTS)
	@for t in $(TESTS); do echo "== $$t"; $$t || exit 1; done
	@echo "all host tests passed"

$(B)/host/test_%: tests/test_%.c $(PURE_SRCS) $(PLAYER_HDRS) tests/check.h
	@mkdir -p $(B)/host
	$(HOST_CC) $(HOST_CFLAGS) $< $(PURE_SRCS) -o $@ -lm

clean:
	rm -rf $(B)/host $(B)/minifin-player $(B)/minifin-player.debug $(B)/probe $(B)/a30

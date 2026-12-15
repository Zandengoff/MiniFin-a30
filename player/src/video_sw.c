/* Copyright (C) 2026 Zaki. GPL-2.0-or-later. */
#include "video_sw.h"

#include <libswscale/swscale.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#include "demux.h"
#include "log.h"

#define SWQ 8

struct SwDec {
    AVCodecContext *c;
    AVFrame *f;
    AVFrame *q[SWQ];
    int qh, qn;
    AVPacket pending;
    int has_pending;
    int eof_sent, eof;
    struct SwsContext *sws;
    int skip;
};

static int send_pending(SwDec *s)
{
    if (!s->has_pending) return 0;
    int r = avcodec_send_packet(s->c, &s->pending);
    if (r == 0) {
        av_packet_unref(&s->pending);
        s->has_pending = 0;
        return 0;
    }
    if (r == AVERROR(EAGAIN)) return 1;
    return r;
}

static int receive_frames(SwDec *s)
{
    while (s->qn < SWQ) {
        AVFrame *dst = s->q[(s->qh + s->qn) % SWQ];
        av_frame_unref(dst);
        int r = avcodec_receive_frame(s->c, dst);
        if (r == 0) {
            s->qn++;
            continue;
        }
        if (r == AVERROR(EAGAIN) || r == AVERROR_EOF) {
            if (r == AVERROR_EOF) s->eof = 1;
            return 0;
        }
        return r;
    }
    return 0;
}

SwDec *swdec_open(AVCodecContext *ctx)
{
    SwDec *s;
    const AVCodec *codec;
    AVDictionary *o = NULL;
    if (!ctx) return NULL;
    codec = avcodec_find_decoder(ctx->codec_id);
    s = calloc(1, sizeof *s);
    if (!codec || !s) goto fail;
    /* The Mini has two cores; the A30 reports four online. Leave one for
     * the demuxer, audio and the video thread's own present. */
    long cores = sysconf(_SC_NPROCESSORS_ONLN);
    int threads = cores > 1 ? (int)cores : 1;
    if (threads > 3) threads = 3;
    ctx->thread_count = threads;
    ctx->thread_type = FF_THREAD_FRAME | FF_THREAD_SLICE;
    ctx->flags2 |= AV_CODEC_FLAG2_FAST;
    if (avcodec_open2(ctx, codec, &o) < 0) goto fail;
    s->c = ctx;
    s->f = av_frame_alloc();
    if (!s->f) goto fail;
    for (int i = 0; i < SWQ; i++) {
        s->q[i] = av_frame_alloc();
        if (!s->q[i]) goto fail;
    }
    memset(&s->pending, 0, sizeof s->pending);
    plog("swdec: %s, %d threads", codec->name, ctx->thread_count);
    return s;
fail:
    plog("swdec: cannot open the decoder");
    if (s) {
        for (int i = 0; i < SWQ; i++) av_frame_free(&s->q[i]);
        av_frame_free(&s->f);
        free(s);
    }
    avcodec_free_context(&ctx);
    return NULL;
}

int swdec_pending(SwDec *s)
{
    return s && (s->qn > 0 || s->has_pending);
}

int swdec_decode(SwDec *s, AVPacket *pkt, AVFrame **out)
{
    if (!s) return -1;
    if (pkt) {
        if (s->has_pending) return -1;
        memset(&s->pending, 0, sizeof s->pending);
        if (av_packet_ref(&s->pending, pkt) < 0) return -1;
        s->has_pending = 1;
    }
    int r = send_pending(s);
    if (r < 0) return r;
    r = receive_frames(s);
    if (r < 0) return r;
    if (s->qn > 0) {
        *out = s->q[s->qh];
        s->qh = (s->qh + 1) % SWQ;
        s->qn--;
        return 1;
    }
    return 0;
}

int swdec_drain(SwDec *s, AVFrame **out)
{
    if (!s) return -1;
    if (!s->eof_sent) {
        int r = avcodec_send_packet(s->c, NULL);
        if (r == 0 || r == AVERROR_EOF) s->eof_sent = 1;
        else if (r != AVERROR(EAGAIN)) return r;
    }
    int r = receive_frames(s);
    if (r < 0) return r;
    if (s->qn > 0) {
        *out = s->q[s->qh];
        s->qh = (s->qh + 1) % SWQ;
        s->qn--;
        return 1;
    }
    return 0;
}

int64_t swdec_pts(const AVFrame *f)
{
    int64_t t = f->best_effort_timestamp;
    return t == AV_NOPTS_VALUE ? TS_NONE : t;
}

int swdec_convert(SwDec *s, const AVFrame *f, Display *d)
{
    if (display_hw(d)) {
        /* same size, YUV 4:2:2 with U and V swapped (MI_GFX's byte order);
         * the 2D engine scales and converts to RGB */
        int stride;
        uint8_t *yuv = display_yuv_buffer(d, f->width & ~1, f->height & ~1, &stride);
        if (!yuv) return -1;
        s->sws = sws_getCachedContext(s->sws, f->width, f->height, f->format, f->width & ~1, f->height & ~1,
                                      AV_PIX_FMT_YUYV422, SWS_POINT, NULL, NULL, NULL);
        if (!s->sws) return -1;
        const uint8_t *src[4] = { f->data[0], f->data[2], f->data[1], NULL }; /* swap U, V */
        int ss[4] = { f->linesize[0], f->linesize[2], f->linesize[1], 0 };
        uint8_t *dst[4] = { yuv, NULL, NULL, NULL };
        int ds[4] = { stride, 0, 0, 0 };
        sws_scale(s->sws, src, ss, 0, f->height, dst, ds);
        display_stage_written(d);
        return 0;
    }
    int stride, x, y, w, h;
    uint32_t *stage = display_stage(d, NULL, &stride);
    display_video_rect(d, &x, &y, &w, &h);
    if (!stage) return -1;
    s->sws = sws_getCachedContext(s->sws, f->width, f->height, f->format, w, h, AV_PIX_FMT_BGRA,
                                  SWS_FAST_BILINEAR, NULL, NULL, NULL);
    if (!s->sws) return -1;
    uint8_t *dst[4] = { (uint8_t *)stage, NULL, NULL, NULL };
    int ds[4] = { stride * 4, 0, 0, 0 };
    sws_scale(s->sws, (const uint8_t *const *)f->data, f->linesize, 0, f->height, dst, ds);
    return 0;
}

void swdec_set_skip(SwDec *s, int level)
{
    if (level == s->skip) return;
    s->skip = level;
    s->c->skip_loop_filter = level >= 1 ? AVDISCARD_ALL : AVDISCARD_DEFAULT;
    s->c->skip_frame = level >= 2 ? AVDISCARD_NONREF : AVDISCARD_DEFAULT;
    plog("swdec: skip level %d", level);
}

void swdec_flush(SwDec *s)
{
    if (!s) return;
    for (int i = 0; i < SWQ; i++) av_frame_unref(s->q[i]);
    s->qh = s->qn = 0;
    av_packet_unref(&s->pending);
    s->has_pending = 0;
    s->eof_sent = s->eof = 0;
    avcodec_flush_buffers(s->c);
}

void swdec_close(SwDec *s)
{
    if (!s) return;
    av_frame_free(&s->f);
    for (int i = 0; i < SWQ; i++) av_frame_free(&s->q[i]);
    av_packet_unref(&s->pending);
    sws_freeContext(s->sws);
    avcodec_free_context(&s->c);
    free(s);
}

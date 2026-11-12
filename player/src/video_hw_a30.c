/* video_hw_a30.c -- the A30 has no MI_VDEC. The shared player code still
 * calls the hardware decoder's shutdown/statistics hooks, and this file
 * keeps those calls harmless. Decoding is libavcodec (video_sw.c).
 *
 * Copyright (C) 2026 Zaki. GPL-2.0-or-later. */
#include "video_hw.h"

Vdec *vdec_open(int hevc, int width, int height)
{
    (void)hevc; (void)width; (void)height;
    return NULL;
}

int vdec_send(Vdec *v, const uint8_t *data, int len, uint64_t pts)
{
    (void)v; (void)data; (void)len; (void)pts;
    return -1;
}

void vdec_send_eos(Vdec *v) { (void)v; }

int vdec_get(Vdec *v, HwFrame *f)
{
    (void)v; (void)f;
    return 0;
}

void vdec_put(Vdec *v, HwFrame *f)
{
    (void)v; (void)f;
}

void vdec_frame_size(const HwFrame *f, int *w, int *h)
{
    (void)f;
    if (w) *w = 0;
    if (h) *h = 0;
}

int vdec_convert(Vdec *v, HwFrame *f, uint8_t *dst, int dst_stride)
{
    (void)v; (void)f; (void)dst; (void)dst_stride;
    return -1;
}

int vdec_reset(Vdec *v)
{
    (void)v;
    return -1;
}

int vdec_alive(const Vdec *v)
{
    (void)v;
    return 0;
}

int vdec_queue(const Vdec *v)
{
    (void)v;
    return 0;
}

void vdec_close(Vdec *v) { (void)v; }

void vdec_emergency_close(void) {}

void vdec_stats(Vdec *v, unsigned *received, unsigned *decoded, int *err)
{
    (void)v;
    if (received) *received = 0;
    if (decoded) *decoded = 0;
    if (err) *err = 0;
}

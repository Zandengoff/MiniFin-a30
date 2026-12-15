/* Minimal FFmpeg 7.1 static-link stub for the A30.
 *
 * libavcodec's h2645_sei code references the AV1 film-grain teardown even
 * when every AV1 codec is disabled.  The real implementation lives in
 * aom_film_grain.o, which configure omits when libaom is absent.  MiniFin
 * only decodes H.264/AAC, so the structure is never populated; a local
 * teardown keeps the static link complete.
 *
 * Copyright (C) 2026. GPL-2.0-or-later.
 */
#include <string.h>

#include <libavutil/buffer.h>

/* Mirrors libavcodec/aom_film_grain.h; that internal header is not installed. */
typedef struct AVFilmGrainAFGS1Params {
    int enable;
    AVBufferRef *sets[8];
} AVFilmGrainAFGS1Params;

void ff_aom_uninit_film_grain_params(AVFilmGrainAFGS1Params *s)
{
    if (!s) return;
    for (int i = 0; i < 8; i++) av_buffer_unref(&s->sets[i]);
    memset(s, 0, sizeof *s);
}

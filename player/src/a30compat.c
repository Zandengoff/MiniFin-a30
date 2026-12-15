/* Glibc compatibility for the A30's glibc 2.23.
 *
 * The buster sysroot used to build FFmpeg 7.1 exposes fcntl64@GLIBC_2.28 and
 * powf/log2f/exp2f@GLIBC_2.27.  The A30 only has glibc 2.23, so provide
 * local definitions that resolve to older entry points.
 *
 * Copyright (C) 2026. GPL-2.0-or-later.
 */
#define _GNU_SOURCE
#include <math.h>
#include <stdarg.h>
#include <sys/syscall.h>
#include <unistd.h>

#ifndef SYS_fcntl64
#define SYS_fcntl64 221
#endif

__attribute__((visibility("hidden")))
int fcntl64(int fd, int cmd, ...)
{
    va_list ap;
    long arg;
    va_start(ap, cmd);
    arg = va_arg(ap, long);
    va_end(ap);
    return (int)syscall(SYS_fcntl64, fd, cmd, arg);
}

__attribute__((visibility("hidden")))
float exp2f(float x) { return (float)exp2((double)x); }

__attribute__((visibility("hidden")))
float log2f(float x) { return (float)log2((double)x); }

__attribute__((visibility("hidden")))
float powf(float x, float y) { return (float)pow((double)x, (double)y); }

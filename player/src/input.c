/* Copyright (C) 2026 Zaki. GPL-2.0-or-later. */
#include "input.h"

#include <fcntl.h>
#include <linux/input.h>
#include <stdio.h>
#include <string.h>
#include <sys/ioctl.h>
#include <unistd.h>

#include "log.h"

/* The pad on the Mini family is event0. On the A30 the same buttons arrive
 * on a different node (the stock SDL2 sees them as key events: A=Space,
 * B=LCtrl, X=LShift, Y=LAlt, the arrows, and so on), so look for a node
 * that has at least the d-pad and A. */
static int has_key(const unsigned long *bits, int code)
{
    const int per = (int)(8 * sizeof(unsigned long));
    return (bits[code / per] & (1UL << (code % per))) != 0;
}

static int pad_node(int fd)
{
    unsigned long bits[4]; /* 128 key bits: the arrows are above 63 */
    memset(bits, 0, sizeof bits);
    if (ioctl(fd, EVIOCGBIT(EV_KEY, sizeof bits), bits) < 0) return 1;
    return has_key(bits, KEY_SPACE) && has_key(bits, KEY_UP) && has_key(bits, KEY_DOWN);
}

int input_open(void)
{
    char path[32];
    for (int i = 0; i < 16; i++) {
        snprintf(path, sizeof path, "/dev/input/event%d", i);
        int fd = open(path, O_RDONLY | O_NONBLOCK | O_CLOEXEC);
        if (fd < 0) continue;
        if (pad_node(fd)) {
            plog("input: %s", path);
            return fd;
        }
        close(fd);
    }
    int fd = open("/dev/input/event0", O_RDONLY | O_NONBLOCK | O_CLOEXEC);
    if (fd < 0) plog("input: no pad event node");
    else plog("input: /dev/input/event0 (fallback)");
    return fd;
}

int input_next(int fd, int *code, int *value)
{
    struct input_event ev;
    while (fd >= 0 && read(fd, &ev, sizeof ev) == (ssize_t)sizeof ev) {
        if (ev.type != EV_KEY) continue;
        *code = ev.code;
        *value = ev.value;
        return 1;
    }
    return 0;
}

void input_close(int fd)
{
    if (fd >= 0) close(fd);
}

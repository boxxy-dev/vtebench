#!/usr/bin/env python3
"""Send a file to the terminal, then wait until the terminal has parsed it all.

The cursor position query is answered in order, so the reply only arrives once
everything before it has been processed. This does not prove it was drawn.
"""
import os
import re
import select
import sys
import termios
import time
import tty

REPLY = re.compile(rb"\x1b\[\d+;\d+R")
TIMEOUT = 120


def main():
    with open(sys.argv[1], "rb") as f:
        payload = memoryview(f.read())

    fd = os.open("/dev/tty", os.O_RDWR | os.O_NOCTTY)
    saved = termios.tcgetattr(fd)
    try:
        tty.setcbreak(fd, termios.TCSAFLUSH)
        while payload:
            payload = payload[os.write(fd, payload[:65536]):]
        os.write(fd, b"\x1b[6n")

        reply = b""
        deadline = time.monotonic() + TIMEOUT
        while not REPLY.search(reply):
            remaining = deadline - time.monotonic()
            if remaining <= 0 or not select.select([fd], [], [], remaining)[0]:
                sys.exit(f"No reply from the terminal within {TIMEOUT}s")
            reply += os.read(fd, 1024)
    finally:
        termios.tcsetattr(fd, termios.TCSAFLUSH, saved)
        os.close(fd)


if __name__ == "__main__":
    main()

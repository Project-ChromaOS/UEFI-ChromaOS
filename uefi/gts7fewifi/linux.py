#!/usr/bin/env python3
"""Read status or kernel logs, or request restart over SM-T733 Linux ACM."""
import argparse
import os
import select
import sys
import time
from menu import connect, request

parser = argparse.ArgumentParser(description=__doc__)
streams = ('LOG', 'HARDWARE', 'DISPLAY', 'TASKS', 'BOOTLOG', 'HEALTH')
parser.add_argument('command', choices=['STATUS', 'REPORT', *streams, 'TWRP', 'REBOOT'])
parser.add_argument('--timeout', type=int, default=35)
args = parser.parse_args()
fd = connect('T733FYDE001', args.timeout)
try:
    if args.command in streams:
        os.write(fd, ('T733 ' + args.command + '\n').encode())
        log = bytearray()
        while not log.endswith(b'T733 END\n'):
            if not select.select([fd], [], [], 3)[0]:
                break
            chunk = os.read(fd, 65536)
            if not chunk or len(log) > 512 * 1024:
                break
            log.extend(chunk)
            if log == b'T733 REJECT\n':
                raise RuntimeError(f'{args.command} unavailable in this boot mode')
        sys.stdout.buffer.write(log)
        if not log.endswith(b'T733 END\n'):
            raise RuntimeError(f'partial {args.command} response')
    elif args.command == 'REPORT':
        request(fd, 'REPORT')
    elif args.command == 'STATUS':
        if not request(fd, 'STATUS').startswith('T733 LINUX '):
            raise RuntimeError('unexpected status')
    else:
        if request(fd, 'BOOT ' + args.command) != 'T733 OK ' + args.command:
            raise RuntimeError('reboot failed')
        time.sleep(2)
finally:
    os.close(fd)

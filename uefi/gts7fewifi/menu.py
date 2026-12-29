#!/usr/bin/env python3
"""Control one ChromaBoot menu over its dedicated USB ACM interface."""
import argparse
import errno
import os
from pathlib import Path
import select
import termios
import time
import tty


def find_port(serial, vid='1209', pid='0001'):
    for entry in Path('/sys/class/tty').glob('ttyACM*'):
        try:
            for parent in entry.resolve().parents:
                if (parent / 'idVendor').exists():
                    attrs = [parent / k for k in ('serial', 'idVendor', 'idProduct')]
                    if [p.read_text().strip() for p in attrs] == [serial, vid, pid]:
                        return '/dev/' + entry.name
                    break
        except OSError as exc:
            # Device removal can occur between any two reads of sysfs.
            if exc.errno not in (errno.ENOENT, errno.ENODEV, errno.ENXIO):
                raise


def connect(serial, timeout, *ids):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        try:
            port = find_port(serial, *ids)
            if port and os.access(port, os.R_OK | os.W_OK):
                fd = os.open(port, os.O_RDWR | os.O_NOCTTY | os.O_NONBLOCK)
                try:
                    tty.setraw(fd)
                except BaseException:
                    os.close(fd)
                    raise
                print(time.ctime(), port, serial, flush=True)
                return fd
        except (OSError, termios.error) as exc:
            if exc.args[0] not in (errno.ENOENT, errno.ENODEV, errno.ENXIO, errno.EIO):
                raise
        time.sleep(0.1)
    raise TimeoutError(serial)


def request(fd, command, timeout=3):
    data = b''
    deadline = time.monotonic() + timeout
    print('>', command, flush=True)
    os.write(fd, ('T733 ' + command + '\n').encode())
    while not data.endswith(b'\n'):
        if not select.select([fd], [], [], max(0, deadline - time.monotonic()))[0]:
            raise TimeoutError(data)
        chunk = os.read(fd, 512)
        if not chunk or len(data) > 4096:
            raise OSError('lost ACM connection', data)
        data += chunk
    print('<', data.decode().strip(), flush=True)
    return data.decode().strip()


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('target', choices=['STATUS', 'TWRP', 'REBOOT', 'FYDEOS'])
    parser.add_argument('--timeout', type=int, default=95)
    parser.add_argument('--direct', action='store_true')
    args = parser.parse_args()
    fd = connect('T733UEFI001', args.timeout)
    try:
        if not args.direct or args.target == 'STATUS':
            request(fd, 'LAST')
            if request(fd, 'STATUS') != 'T733 MENU 3 FYDEOS TWRP REBOOT':
                raise RuntimeError('unexpected menu')
        if args.target != 'STATUS' and request(fd, 'BOOT ' + args.target) != 'T733 OK ' + args.target:
            raise RuntimeError('selection failed')
        if args.target != 'STATUS':
            # Avoid a last-close CDC control transfer during USB shutdown.
            poller = select.poll()
            poller.register(fd, select.POLLHUP | select.POLLERR)
            poller.poll(5000)
    finally:
        os.close(fd)

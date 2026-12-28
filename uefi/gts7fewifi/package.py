#!/usr/bin/env python3
"""Build a full SM-T733 v3 BOOT image with a RAM-disk FAT payload."""
import gzip
import hashlib
from pathlib import Path
import struct
import subprocess

root = Path(__file__).resolve().parents[3]
out = root / 'artifacts/output/uefi'
source = root / 'artifacts/output/backup/boot.img'
kernel = root / 'device-samsung-gts7fewifi/kernel'
fat = out / 'payload.fat'
boot = out / 'boot.img'
MiB = 1024 * 1024


def check(ok, what):
    if not ok:
        raise ValueError(what)


def page(n):
    return (n + 4095) & ~4095


orig = source.read_bytes()
check(len(orig) == 96 * MiB and orig[:8] == b'ANDROID!' and
      struct.unpack_from('<I', orig, 40)[0] == 3 and
      struct.unpack_from('<I', orig, 20)[0] == 1580, 'invalid BOOT header')
old_size, size = struct.unpack_from('<II', orig, 8)
start = 4096 + page(old_size)
check(size and start + size < len(orig), 'invalid ramdisk')
shim = (out / 'BootShim.bin').read_bytes()
fd = (out / 'SILICIUM_UEFI.fd').read_bytes()
check(len(fd) == 0x2bf000 and len(shim) == 128 and shim[56:60] == b'ARMd', 'wrong FD or shim')
blob = gzip.compress(shim + fd, mtime=0)
result = bytearray(len(orig))
result[:4096] = orig[:4096]
struct.pack_into('<I', result, 8, len(blob))
result[4096:4096 + len(blob)] = blob
pos = 4096 + page(len(blob))
result[pos:pos + size] = orig[start:start + size]
pos += page(size)
check(pos + 16 <= 8 * MiB, 'BOOT overlaps payload')
result[pos:pos + 16] = b'SEANDROIDENFORCE'
with fat.open('wb') as f:
    f.truncate(64 * MiB)
subprocess.run(['mkfs.fat', '-F', '32', '-n', 'T733ESP', fat], check=True)
subprocess.run(['mmd', '-i', fat, '::/fydeos'], check=True)
for path in [kernel / 'Image', kernel / 'sm7325-samsung-gts7fewifi.dtb',
             out / 'cmdline.txt', out / 'initrd-chroma.img']:
    dest = '::/fydeos/' + path.name
    subprocess.run(['mcopy', '-i', fat, path, dest], check=True)
    check(subprocess.check_output(['mtype', '-i', fat, dest]) == path.read_bytes(), dest)
subprocess.run(['fsck.fat', '-n', fat], check=True)
result[8 * MiB:72 * MiB] = fat.read_bytes()
check(len(result) == 96 * MiB and result[8 * MiB+71:8 * MiB+82] == b'T733ESP    ', 'payload')
boot.write_bytes(result)
print(hashlib.sha256(result).hexdigest(), boot)

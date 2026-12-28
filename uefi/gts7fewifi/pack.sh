#!/usr/bin/env bash
set -euo pipefail
src=$(cd "$(dirname "$0")" && pwd)
cd "$src/../../.."
export TMPDIR=$PWD/artifacts/tmp
out=$PWD/artifacts/output/uefi
mkdir -p "$out" "$TMPDIR"
bash ChromaOS/initramfs/build_initrd.sh "$out/initrd-chroma.img" "$PWD/device-samsung-gts7fewifi/initramfs/stage.sh"
case "${1:-}" in
   --probe) sed 's/$/ t733.probe=1/' "$src/cmdline.txt" >"$out/cmdline.txt" ;;
   --diagnostic) sed 's/$/ t733.diagnostic=1/' "$src/cmdline.txt" >"$out/cmdline.txt" ;;
   '') cp "$src/cmdline.txt" "$out/" ;;
   *) echo 'Usage: pack.sh [--diagnostic|--probe]' >&2; exit 2 ;;
esac
python3 "$src/package.py"
unpack_bootimg --boot_img "$out/boot.img" --out "$TMPDIR/verify-boot" >/dev/null
cmp "$TMPDIR/verify-boot/ramdisk" "$TMPDIR/boot/ramdisk"
gzip -dc "$TMPDIR/verify-boot/kernel" | cmp - <(cat "$out/BootShim.bin" "$out/SILICIUM_UEFI.fd")

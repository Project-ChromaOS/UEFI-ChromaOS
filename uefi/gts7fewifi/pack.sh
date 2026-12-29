#!/usr/bin/env bash
set -euo pipefail
src=$(cd "$(dirname "$0")" && pwd)
cd "$src/../../.."
export TMPDIR=$PWD/artifacts/tmp
out=$PWD/artifacts/output/uefi
mkdir -p "$out" "$TMPDIR"
target=RELEASE
export T733_DEBUG=0
extra=()
if [[ ${1:-} == --debug ]]; then
    shift
    target=DEBUG
    T733_DEBUG=1
    extra+=(cros_debug chromiumos.allow_overlayfs enforcing=0)
fi
if (( $# )); then
    if [[ $target != DEBUG || $# != 1 || ( $1 != --probe && $1 != --diagnostic ) ]]; then
        echo 'Usage: pack.sh [--debug [--diagnostic|--probe]]' >&2
        exit 2
    fi
    extra+=("t733.${1#--}=1")
fi
# Reject a stale DEBUG FD even if the caller requests a normal payload.
(cd "$out" && sha256sum --strict -c "$target.sha256")
bash ChromaOS/initramfs/build_initrd.sh "$out/initrd-chroma.img" "$PWD/device_samsung/gts7fewifi/initramfs/stage.sh"
echo "$(cat "$src/cmdline.txt")${extra[*]:+ ${extra[*]}}" >"$out/cmdline.txt"
python3 "$src/package.py"
unpack_bootimg --boot_img "$out/boot.img" --out "$TMPDIR/verify-boot" >/dev/null
cmp "$TMPDIR/verify-boot/ramdisk" "$TMPDIR/boot/ramdisk"
gzip -dc "$TMPDIR/verify-boot/kernel" | cmp - <(cat "$out/BootShim.bin" "$out/SILICIUM_UEFI.fd")

#!/usr/bin/env bash
# SPDX-License-Identifier: BSD-2-Clause-Patent
# Negative checks need no toolchain, network, vendor files or device.
set -euo pipefail
src=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/UEFI-ChromaOS/uefi" "$tmp/artifacts/output/uefi"
cp -R "$src" "$tmp/UEFI-ChromaOS/uefi/gts7fewifi"
board=$tmp/UEFI-ChromaOS/uefi/gts7fewifi
out=$tmp/artifacts/output/uefi
if grep -Ew 'cros_debug|enforcing=0|chromiumos.allow_overlayfs' "$board/cmdline.txt"; then exit 1; fi
for arg in --probe --diagnostic --unknown; do
    if bash "$board/pack.sh" "$arg" 2>"$tmp/error"; then exit 1; fi
    grep -q 'Usage: pack.sh' "$tmp/error"
done
export T733_MU_CACHE=$tmp/cache T733_OFFLINE=1
if bash "$board/fetch.sh" --fetch-only 2>"$tmp/error"; then exit 1; fi
grep -q 'Missing Mu source' "$tmp/error"
(
    cd "$out"
    echo release > SILICIUM_UEFI.fd
    touch BootShim.bin
    sha256sum SILICIUM_UEFI.fd BootShim.bin > RELEASE.sha256
    echo debug > SILICIUM_UEFI.fd
    sha256sum SILICIUM_UEFI.fd BootShim.bin > DEBUG.sha256
)
if bash "$board/pack.sh" >"$tmp/status" 2>&1; then exit 1; fi
grep -q 'SILICIUM_UEFI.fd: FAILED' "$tmp/status"
echo 'PASS offline cache, debug opt-in and mixed FD rejection'

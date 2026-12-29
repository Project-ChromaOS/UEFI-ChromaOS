#!/usr/bin/env bash
# SPDX-License-Identifier: BSD-2-Clause-Patent
set -euo pipefail
src=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$src/../../.." && pwd)
tools=$root/toolchains
mode=0
target=RELEASE
debug=0
for arg in "$@"; do
    case "$arg" in
        --autoboot) mode=1 ;;
        --debug) target=DEBUG; debug=1 ;;
        *) echo 'Usage: build.sh [--autoboot] [--debug]' >&2; exit 2 ;;
    esac
done
out=$(realpath -m "${T733_UEFI_OUT:-$root/artifacts/output/uefi}")
mkdir -p "$root/artifacts/tmp"
work=$(mktemp -d "$root/artifacts/tmp/mu.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
bash "$src/fetch.sh" "$work/mu-sm7325"
cd "$work/mu-sm7325"
# Check the four platform assets in the pinned export before using them.
sha256sum --strict --quiet -c "$src/assets.sha256"
# Header-only paths normally populated by optional submodules.
mkdir -p Mu_Basecore/MdeModulePkg/Library/BrotliCustomDecompressLib/brotli/c/include \
    Mu_Basecore/MdePkg/Library/MipiSysTLib/mipisyst/library/include \
    Mu_Basecore/SecurityPkg/DeviceSecurity/SpdmLib/libspdm/include Silicium-ACPI
export WORKSPACE=$PWD EDK_TOOLS_PATH=$PWD/Mu_Basecore/BaseTools
export EDK_TOOLS_BIN=$EDK_TOOLS_PATH/Source/C/bin
export PATH=$tools/mu-env/bin:$tools/host/usr/bin:$EDK_TOOLS_BIN:$EDK_TOOLS_PATH/BinWrappers/PosixLike:$PATH
export PACKAGES_PATH=$PWD/Platforms/Samsung:$PWD/Common/Mu:$PWD/Common/Mu_OEM_Sample:$PWD/Mu_Basecore:$PWD/Silicon/Qualcomm:$PWD/Silicon/Samsung:$PWD/Silicon/Silicium:$PWD/Silicium-ACPI
export LC_ALL=C.UTF-8
# Build native EDK tools even when invoked from a kernel cross-build shell.
(
  unset ARCH CROSS_COMPILE CC CXX LD AR AS CFLAGS CXXFLAGS LDFLAGS
  make -C "$EDK_TOOLS_PATH/Source/C" -j"${JOBS:-3}"
)
test -x "$EDK_TOOLS_BIN/GenFw"
pkg=Platforms/Samsung/gts7fewifiPkg
base=$tools/aloha/Platforms/KodiakPkg/Device/samsung-gts7fewifi
mkdir -p "$pkg/Vendor/PatchedBinaries" "$pkg/Vendor/RawFiles"
cp -ra "$base/Binaries/QcomPkg" "$pkg/Vendor/"
cp -ra "$base/PatchedBinaries/." "$pkg/Vendor/PatchedBinaries/"
cp -ran "$base/Binaries/RawFiles/." "$pkg/Vendor/RawFiles/"
python Resources/Scripts/patch_gts7fewifi_usb_config.py
mkdir -p Conf
for t in build_rule tools_def target;do cp "$EDK_TOOLS_PATH/Conf/$t.template" "Conf/$t.txt";done
for t in AsmMacroLib Auth-Service Boot-Manager Timer Usb-Bus Dxe-Ufs-Diagnostics;do
  f=$PWD/Resources/MuPatches/$t.patch
  git -C Mu_Basecore apply --reverse --check "$f" 2>/dev/null || git -C Mu_Basecore apply "$f"
done
make -C BootShim -B REQUIRES_KERNEL_HEADER=1 FD_BASE=0x9fc41000 FD_SIZE=0x2bf000
cp -ra "$src/ChromaBoot" "$pkg/"
# Regenerate only staged platform files from pinned upstream sources.
for f in gts7fewifi.dsc gts7fewifi.fdf;do
  sed -i -e '/UniXNULib\|DarwinBootPkg/d' -e 's,UniXNUPkg/Application/UniXNU/UniXNU.inf,gts7fewifiPkg/ChromaBoot/ChromaBoot.inf,' -e 's,UniXNUPkg/Driver/UniXNUDxe/UniXNUDxe.inf,gts7fewifiPkg/ChromaBoot/ChromaDxe.inf,' "$pkg/$f"
done
sed -i "/AARCH64_CC_FLAGS =/s/$/ -DCHROMA_AUTOBOOT=$mode/" "$pkg/gts7fewifi.dsc"
# The FAT payload lives in BOOT padding. Never read or overwrite TWRP.
f=$pkg/Drivers/RecoveryPayloadDxe/RecoveryPayload.c
sed -i 's/\brecovery\b/boot/g;s/Recovery:/BOOT:/g' "$f"
"$EDK_TOOLS_PATH/BinWrappers/PosixLike/build" -n "${JOBS:-5}" -a AARCH64 -t CLANGPDB -b "$target" -p "$pkg/gts7fewifi.dsc" \
  -D ENABLE_SECUREBOOT=0 -D FD_BASE=0x9fc41000 -D FD_SIZE=0x2bf000 -D FD_BLOCKS=0x2bf \
  -D DEVICE_MODEL=0 -D MEMORY_PROTECTION=TRUE -D SHIP_MODE=FALSE -D BUILDID_STRING=ChromaOS \
  -D T733_USERDATA_PAYLOAD=0 -D T733_USB_MENU="$debug"
mkdir -p "$out"
cp Build/gts7fewifiPkg/"${target}_CLANGPDB"/FV/SILICIUM_UEFI.fd BootShim/BootShim.bin "$out/"
(cd "$out" && sha256sum SILICIUM_UEFI.fd BootShim.bin > "$target.sha256")

#!/usr/bin/env bash
# SPDX-License-Identifier: BSD-2-Clause-Patent
set -euo pipefail
src=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$src/../../.." && pwd)
tools=$root/toolchains
mode=0
case "${1:-}" in
    '') ;;
    --autoboot) mode=1 ;;
    *) echo 'Usage: build.sh [--autoboot]' >&2; exit 2 ;;
esac
out=$(realpath -m "${T733_UEFI_OUT:-$root/artifacts/output/uefi}")
# Copy the selected source files and retain only the verified local non-source assets.
(cd "$root" && sha256sum --quiet -c "$src/assets.sha256")
(cd "$src" && sha256sum --quiet -c upstream.sha256)
cp -a "$src/upstream/mu-sm7325/." "$tools/mu-sm7325/"
cd "$tools/mu-sm7325"
while IFS= read -r name; do mkdir -p "$name"; done <"$src/include-dirs.txt"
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
  cat "$src/upstream/mu-sm7325/$pkg/$f" | sed -e '/UniXNULib\|DarwinBootPkg/d' -e 's,UniXNUPkg/Application/UniXNU/UniXNU.inf,gts7fewifiPkg/ChromaBoot/ChromaBoot.inf,' -e 's,UniXNUPkg/Driver/UniXNUDxe/UniXNUDxe.inf,gts7fewifiPkg/ChromaBoot/ChromaDxe.inf,' >"$pkg/$f"
done
sed -i "/AARCH64_CC_FLAGS =/s/$/ -DCHROMA_AUTOBOOT=$mode/" "$pkg/gts7fewifi.dsc"
# The FAT payload lives in BOOT padding. Never read or overwrite TWRP.
f=$pkg/Drivers/RecoveryPayloadDxe/RecoveryPayload.c
cat "$src/upstream/mu-sm7325/$f" | sed 's/\brecovery\b/boot/g;s/Recovery:/BOOT:/g' >"$f"
"$EDK_TOOLS_PATH/BinWrappers/PosixLike/build" -n "${JOBS:-5}" -a AARCH64 -t CLANGPDB -b DEBUG -p "$pkg/gts7fewifi.dsc" \
  -D ENABLE_SECUREBOOT=0 -D FD_BASE=0x9fc41000 -D FD_SIZE=0x2bf000 -D FD_BLOCKS=0x2bf \
  -D DEVICE_MODEL=0 -D MEMORY_PROTECTION=TRUE -D SHIP_MODE=FALSE -D BUILDID_STRING=ChromaOS \
  -D T733_USERDATA_PAYLOAD=0 -D T733_USB_MENU=1
mkdir -p "$out"
cp Build/gts7fewifiPkg/DEBUG_CLANGPDB/FV/SILICIUM_UEFI.fd BootShim/BootShim.bin "$out/"

# UEFI-ChromaOS

[![UEFI Builder (piano)](https://github.com/Project-ChromaOS/UEFI-ChromaOS/actions/workflows/build.yml/badge.svg)](https://github.com/Project-ChromaOS/UEFI-ChromaOS/actions/workflows/build.yml)
![Arch: ARM64](https://img.shields.io/badge/Arch-ARM64-blue)
![Device: Xiaomi Pad 8 Pro](https://img.shields.io/badge/Device-Xiaomi%20Pad%208%20Pro%20(piano)-orange)
![License: BSD-2-Clause-Patent](https://img.shields.io/badge/License-BSD--2--Clause--Patent-green)

**UEFI firmware (`Mu-Silicium` + `selector`) and the Visor boot manager for Project ChromaOS on Qualcomm SM8750 (`Xiaomi Pad 8 Pro / piano`), loaded non-destructively from `boot.img` without replacing vendor `uefi_a` or `dtbo_a` partitions.**

Part of [**Project ChromaOS**](https://github.com/Project-ChromaOS) · Downstream of [`xiaomi-pad-8-pro-development/android_device_xiaomi_piano-uefi`](https://github.com/xiaomi-pad-8-pro-development/android_device_xiaomi_piano-uefi)

> **Warning**: Requires an unlocked bootloader and a recovery path (`fastboot` / TWRP / OrangeFox). Always back up `boot_a`, `boot_b`, and your `ESP` before flashing.

## How It Boots

```text
ABL ──► boot.img (Android kernel + selector + Mu-Silicium UEFI)
          ├─ nothing held   UEFI ──► Visor (/EFI/BOOT/BOOTAA64.EFI) ──► Android / FydeOS / ChromaOS / Linux
          ├─ volume down    reboot to fastboot
          └─ volume up      reboot to recovery
```

### Verified Behavior (`Xiaomi Pad 8 Pro / piano`)

- `piano-uefi-installer.zip` flashed in TWRP patches `boot_a` & `boot_b` cleanly and installs Visor onto an existing GPT `ESP` while preserving existing boot entries (`EFI/Linux/`, `EFI/Microsoft/`, custom BLS entries).
- Enters UEFI and boots cleanly through Visor.
- When booting Linux / ChromaOS directly from Visor, copy your board `.dtb` to `\EFI\piano\piano.dtb` on the ESP (`PianoDtbInstall` publishes it as the UEFI FDT configuration table).

## Install & Uninstall

Run the **UEFI Builder (piano)** workflow in GitHub Actions (or build locally — see [docs/DETAILS.md](docs/DETAILS.md)), then flash the generated ZIP in **TWRP** or **OrangeFox** (decrypt `/data` first if shrinking `userdata` to create a fresh 512 MiB ESP):

| Zip | Action |
| --- | --- |
| `piano-uefi-installer.zip` | Injects `selector` + `Mu-piano` UEFI into `boot_a`/`boot_b` and installs/updates Visor on the ESP |
| `piano-uefi-uninstall.zip` | Restores original `boot_a`/`boot_b` kernels while keeping the ESP intact |
| `piano-uefi-uninstall-clean.zip` | Removes UEFI injection and reclaims an installer-created ESP back into `userdata` |

> Re-flash `piano-uefi-installer.zip` after Android ROM / boot image updates.

## Project ChromaOS Integration

In [`device_xiaomi/piano`](https://github.com/Project-ChromaOS/device_xiaomi/tree/main/piano) and [`ChromaOS`](https://github.com/Project-ChromaOS/ChromaOS), declare:

```yaml
boot:
  uefi_repo: Project-ChromaOS/UEFI-ChromaOS
  bootmgr: external
```

With `bootmgr: external`, `chroma-build.py` omits `systemd-boot`'s `EFI/Boot/bootaa64.efi` in `loopback` mode so ChromaOS entries (`/loader/entries/chroma-<codename>.conf`) integrate cleanly alongside `android.conf` inside Visor.

See [`docs/DETAILS.md`](docs/DETAILS.md) and [`Project-ChromaOS/docs`](https://github.com/Project-ChromaOS/docs/blob/main/03-uefi-and-boot-modes.md) for full details.

## Credits

- [`xiaomi-pad-8-pro-development/android_device_xiaomi_piano-uefi`](https://github.com/xiaomi-pad-8-pro-development/android_device_xiaomi_piano-uefi) — upstream `piano` selector, Visor ESP patches, and Mu-Silicium port
- [Project Silicium / Mu-Silicium](https://github.com/Project-Silicium/Mu-Silicium) & [Project SunUEFI](https://github.com/slwyts/Project-SunUEFI)
- [Visor BootManager](https://github.com/IO-ZetZor/Visor-BootManager)

## Community

- **QQ Group (交流群)**: `1092274657`

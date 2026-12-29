# Galaxy Tab S7 FE Wi-Fi (SM-T733)

Experimental firmware and BOOT packaging for the Wi-Fi model only. The
[board recipe](https://github.com/Project-ChromaOS/device_samsung/tree/main/gts7fewifi)
stages the kernel, device tree, Aloha vendor files, toolchain and private
Android v3 boot template. Keep the original BOOT and recovery backups private.

## Build

From the workspace root, use a Mu Python environment in `toolchains/mu-env`,
Clang, LLD, LLVM, NASM, iASL and the native BaseTools dependencies.
[fetch.sh](fetch.sh) downloads the [five pinned sources](UPSTREAM.md).
Set `T733_MU_CACHE` to an absolute cache directory to reuse the downloads.
Run `fetch.sh --fetch-only` to prefetch and set `T733_OFFLINE=1` to refuse
network access. Each build exports fresh files and applies the platform
patches there. The script never modifies an upstream checkout.

```sh
board=UEFI-ChromaOS/uefi/gts7fewifi
bash "$board/build.sh" --autoboot
bash "$board/pack.sh"
bash device_samsung/gts7fewifi/tests/test-normal-boot.sh
```

The default RELEASE build has local volume and power key navigation.
Without `--autoboot` it returns to recovery on timeout. With that switch it
selects FydeOS after ten seconds. The normal BOOT omits USB ACM control,
developer mode and permissive SELinux arguments. Secure Boot remains
disabled. No hardware boot or verified boot claim is made.

## Debug builds

For bring-up on a trusted USB host, pass `--debug` to **both** scripts.
This enables unauthenticated USB menu commands, the initramfs control
service, `cros_debug`, overlayfs and `enforcing=0`. A host can select a
boot target, read logs and reboot the device. Keep logs private. Packaging
checks the FD and shim against the selected build's checksum file to
detect mixed outputs. Only debug packaging accepts `--probe` or
`--diagnostic`. The Linux and menu clients are for these builds.

The output is a 96 MiB BOOT image with a 64 MiB FAT payload at offset
8 MiB. Packaging runs the board's initramfs hook on the host. Review the
hook first. These commands do not install the image or modify recovery.

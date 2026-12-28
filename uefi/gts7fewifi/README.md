# SM-T733 Wi-Fi boot firmware

Use the dedicated SM-T733 release workflow in the build repository. The Xiaomi setup script targets a different platform. This folder owns ChromaBoot, its build and the normal BOOT packaging rules. The [SM7325 Mu sources](UPSTREAM.md) are included in this tree. The [Aloha vendor subtree](sources.json) and four [non-source assets](assets.sha256) are supplied separately. Obtain permitted inputs separately. Keep device backups and vendor files out of Git.

The integrated workflow sets up a fresh disposable Mu staging directory. The build applies patches, regenerates the target DSC, FDF and payload driver from the pinned source, and compiles BootShim and the firmware. The build host needs a compatible Mu Python environment, Clang, LLD, LLVM tools, NASM, iASL and the native EDK II BaseTools build dependencies. The integrated release uses `build.sh --autoboot`. The default mode returns to recovery on timeout.

The SM-T733 uses an Android v3 BOOT template and a 64 MiB FAT volume at offset 8 MiB. Run the board's `tests/test-normal-boot.sh` against the packaged result. Firmware and disk images must be validated together. Do not use the reference device installer or write the payload to the recovery partition.

### Development settings

This port builds the DEBUG firmware target with Secure Boot disabled. The normal command line includes `cros_debug` and `enforcing=0`. ChromaBoot and the Linux initramfs expose USB ACM maintenance commands without authentication. A connected host can select a boot target, request a reboot and read diagnostic output including kernel logs. Use trusted USB hosts only. Keep logs private. This configuration is for bring-up and review.

The board initramfs staging script runs during packaging. Review it together with the device manifest. Only the Linux and menu clients are included here. Installation, recovery control and transfer tooling are outside this recipe. The Mu and Aloha repositories retain their own licenses and vendor restrictions.

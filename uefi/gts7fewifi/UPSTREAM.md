# SM7325 source attribution

These are original source files selected for the SM-T733 DEBUG firmware build. The tree contains the required Mu platform, BaseTools, project libraries, BootShim, headers and build metadata. The upstream authors retain their credits and licenses. The source checksum list covers the unmodified imported files. Modifications are applied only to a disposable staging copy by the sibling build.sh.

| Subtree | Source | Revision |
| --- | --- | --- |
| `.` | https://github.com/Kosiou/unixnu-mu-silicium.git | `84e48232c1fbf8279c4db5d3642fbd3a002f5e01` |
| `Common/Mu` | https://github.com/microsoft/mu_plus.git | `b8d46c71610318e36a661819e1e3c0b8bdda413a` |
| `Common/Mu_OEM_Sample` | https://github.com/microsoft/mu_oem_sample.git | `b70b4b7bb02c43bf9db2172dfb3ed0457e2361d6` |
| `Mu_Basecore` | https://github.com/RigoLigoRLC/unixnu-mu-basecore.git | `3567108fd6d690147f929c2f9d1a7f3854cb5973` |
| `Mu_Basecore/BaseTools/Source/C/BrotliCompress/brotli` | https://github.com/google/brotli | `e230f474b87134e8c6c85b630084c612057f253e` |

Build-time changes include the platform patch set, board USB configuration, ChromaBoot application and driver selection and BOOT payload routing. See build.sh for the complete sequence. The platform includes files derived from UniXNU and Project Mu. Review the license files under each source directory.

The following four non-source assets remain local. Supply the paths listed by assets.sha256 from the Mu revision above under toolchains/mu-sm7325 in the external input directory. Aloha vendor files remain separate as well. No prebuilt firmware, UFP executable or bitmap is committed here.

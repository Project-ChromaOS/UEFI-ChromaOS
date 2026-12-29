# SM7325 source attribution

[fetch.sh](fetch.sh) exports these exact commits from a local Git cache.
The build applies changes only in a temporary directory. The original
authors retain their credits and licenses.

| Subtree | Source | Revision |
| --- | --- | --- |
| `.` | https://github.com/Kosiou/unixnu-mu-silicium.git | `84e48232c1fbf8279c4db5d3642fbd3a002f5e01` |
| `Common/Mu` | https://github.com/microsoft/mu_plus.git | `b8d46c71610318e36a661819e1e3c0b8bdda413a` |
| `Common/Mu_OEM_Sample` | https://github.com/microsoft/mu_oem_sample.git | `b70b4b7bb02c43bf9db2172dfb3ed0457e2361d6` |
| `Mu_Basecore` | https://github.com/RigoLigoRLC/unixnu-mu-basecore.git | `3567108fd6d690147f929c2f9d1a7f3854cb5973` |
| `Mu_Basecore/BaseTools/Source/C/BrotliCompress/brotli` | https://github.com/google/brotli | `e230f474b87134e8c6c85b630084c612057f253e` |

Build-time changes include the platform patch set, board USB configuration, ChromaBoot application and driver selection and BOOT payload routing. See build.sh for the complete sequence. The platform includes files derived from UniXNU and Project Mu. Review the license files under each source directory.

The UFP executable and three bitmaps in the pinned platform export are
verified against [assets.sha256](assets.sha256). Aloha vendor files stay
separate and are identified by [sources.json](sources.json). No firmware
image, vendor tree, UFP executable or bitmap is committed here.

#!/usr/bin/env bash
# SPDX-License-Identifier: BSD-2-Clause-Patent
# Export pinned commits into a fresh build directory. Never edit a checkout.
set -euo pipefail
root=$(cd "$(dirname "$0")/../../.." && pwd)
cache=${T733_MU_CACHE:-$root/toolchains/mu-cache}
dest=${1:---fetch-only}
if [[ $dest != --fetch-only ]]; then mkdir "$dest"; fi

export_tree() {
    local path=$1 url=$2 commit=$3 repo=$cache/$3
    if ! git -C "$repo" cat-file -e "$commit^{commit}" 2>/dev/null; then
        if [[ ${T733_OFFLINE:-0} == 1 ]]; then
            echo "Missing Mu source $url at $commit in $cache" >&2
            exit 1
        fi
        git init -q --bare "$repo"
        git -C "$repo" fetch --depth=1 --no-tags "$url" "$commit:refs/heads/source"
    fi
    [[ $(git -C "$repo" rev-parse --verify "$commit^{commit}") == "$commit" ]]
    if [[ $dest != --fetch-only ]]; then
        mkdir -p "$dest/$path"
        git -C "$repo" archive "$commit" | tar -xf - -C "$dest/$path"
    fi
}
export_tree . https://github.com/Kosiou/unixnu-mu-silicium.git 84e48232c1fbf8279c4db5d3642fbd3a002f5e01
export_tree Common/Mu https://github.com/microsoft/mu_plus.git b8d46c71610318e36a661819e1e3c0b8bdda413a
export_tree Common/Mu_OEM_Sample https://github.com/microsoft/mu_oem_sample.git b70b4b7bb02c43bf9db2172dfb3ed0457e2361d6
export_tree Mu_Basecore https://github.com/RigoLigoRLC/unixnu-mu-basecore.git 3567108fd6d690147f929c2f9d1a7f3854cb5973
export_tree Mu_Basecore/BaseTools/Source/C/BrotliCompress/brotli https://github.com/google/brotli.git e230f474b87134e8c6c85b630084c612057f253e

#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode="${1:-release}"
case "$mode" in debug) opt=debug; symbols=1;; release) opt=fast; symbols=0;; *) echo "expected debug or release" >&2; exit 2;; esac
test "$(zig version)" = 0.17.1
if [[ -n "$(git status --porcelain --untracked-files=normal)" ]]; then echo "Commit source changes before building a publishable artifact" >&2; exit 1; fi
zig build --help >/dev/null
cache="$PWD/.koko-v8-cache"
mkdir -p "$cache" dist
zig build build-v8 -Doptimize="$opt" -Dsymbol_level="$symbols" -Dis_asan=false -Dis_tsan=false -Dv8_enable_sandbox=false -Dv8_enable_pointer_compression=true -Dinspector_subtype=false -Dcache_root="$cache"
src="$cache/v8-15.8.62.87-83c15b5eaa41"
archives=()
case "$(uname -m)" in arm64|aarch64) arch=aarch64;; x86_64) arch=x86_64;; *) exit 2;; esac
case "$(uname -s)" in Darwin) os=macos;; Linux) os=linux;; *) exit 2;; esac
while IFS= read -r a; do archives+=("$a"); done < <(find "$src/out/$os" -type f -path "*/${mode}_${arch}_pc1_sb0_asan0_tsan0_sym${symbols}/obj/zig/libc_v8.a")
if [[ "${#archives[@]}" != 1 ]]; then echo "expected exactly one $mode archive, got ${#archives[@]}" >&2; exit 1; fi
archive="${archives[0]}"
test -s "$archive"
zig build test -Doptimize="$opt" -Dprebuilt_v8_path="$archive" -Dinspector_subtype=false -Dv8_enable_pointer_compression=true -Dcache_root="$cache"
node scripts/package.mjs "$archive" "$src" "$mode" "$PWD/dist"

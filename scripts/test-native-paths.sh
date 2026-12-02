#!/usr/bin/env bash
# Offline regression: reproduce the relative root emitted by Zig's maker.
set -euo pipefail
script="$(cd "$(dirname "$0")" && pwd -P)/native-v8.sh"
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
cd "$temp"
mkdir -p 'wrapper root/src' 'wrapper root/build-tools' 'wrapper root/depot input'
cd 'wrapper root'
printf 'binding fixture\n' > src/binding.cpp
printf 'inspector fixture\n' > src/inspector.h
printf 'gn dotfile fixture\n' > build-tools/.gn
printf 'gn target fixture\n' > build-tools/BUILD.gn
cache="$PWD/cache root"
depot="$cache/depot_tools-test"
mkdir -p "$depot" "$cache/source-temp"
touch "$depot/.bootstrap-complete"
git -C "$cache/source-temp" init -q
git -C "$cache/source-temp" -c user.name=fixture -c user.email=fixture@example.invalid commit --allow-empty -qm fixture
revision="$(git -C "$cache/source-temp" rev-parse HEAD)"
src="$cache/v8-test-${revision:0:12}"
mv "$cache/source-temp" "$src"
touch "$src/.bootstrap-complete"
cat > "$depot/gn" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
test -f binding.cpp
test -f inspector.h
test -f zig/.gn
test -f zig/BUILD.gn
args="$*"
for flag in enable_rust=false v8_enable_i18n_support=true v8_enable_ecma402_icu4x=false v8_enable_temporal_support=false; do
  case "$args" in *"$flag"*) ;; *) echo "missing GN profile flag: $flag" >&2; exit 1;; esac
done
EOF
cat > "$depot/autoninja" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
test "$1" = -C
mkdir -p "$2/obj/zig"
printf 'fixture archive only\n' > "$2/obj/zig/libc_v8.a"
EOF
chmod +x "$depot/gn" "$depot/autoninja"
case "$(uname -s):$(uname -m)" in
  Darwin:arm64) os=macos; arch=aarch64;;
  Darwin:x86_64) os=macos; arch=x86_64;;
  Linux:x86_64) os=linux; arch=x86_64;;
  Linux:aarch64) os=linux; arch=aarch64;;
  *) exit 2;;
esac
bash "$script" . './depot input' './cache root' test "$revision" "$os" "$arch" fixture false 0 false false false true
cmp src/binding.cpp "$src/binding.cpp"
cmp src/inspector.h "$src/inspector.h"
cmp build-tools/.gn "$src/zig/.gn"
cmp build-tools/BUILD.gn "$src/zig/BUILD.gn"
test -s "$src/out/$os/fixture/obj/zig/libc_v8.a"
# Also confirm the next cached run preserves the staged inputs.
bash "$script" . './depot input' './cache root' test "$revision" "$os" "$arch" fixture false 0 false false false true
test ! -d "$cache/.native-build-lock"
echo 'PASS: relative wrapper/depot/cache paths with spaces and cached rebuild'

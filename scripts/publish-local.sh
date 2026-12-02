#!/usr/bin/env bash
# Build + test + package on a trusted native machine before creating a new release.
set -euo pipefail
cd "$(dirname "$0")/.."
tag="${1:?usage: bash scripts/publish-local.sh v0.1.0 [release|debug]}"
mode="${2:-release}"
[[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]
[[ "$mode" == release || "$mode" == debug ]]
command -v gh >/dev/null
gh auth status
sha="$(git rev-parse HEAD)"
test "$sha" = "$(git ls-remote origin refs/heads/main | awk '{print $1}')"
if gh release view "$tag" --repo ivanUri/koko-v8 >/dev/null 2>&1; then echo "Use a new release tag" >&2; exit 1; fi
bash scripts/build-prebuilt.sh "$mode"
case "$(uname -s):$(uname -m)" in Darwin:arm64) platform=macos-aarch64;; Linux:x86_64) platform=linux-x86_64;; *) exit 2;; esac
asset="koko-v8-$platform-$mode.tar.xz"
(cd dist && shasum -a 256 -c "$asset.sha256")
gh release create "$tag" --repo ivanUri/koko-v8 --target "$sha" --prerelease --title "Koko V8 $tag" --notes "Native local build and smoke test from commit $sha ($platform/$mode). Experimental." "dist/$asset" "dist/$asset.sha256"

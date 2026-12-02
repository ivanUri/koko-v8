# Koko V8

Native V8 build, C++ bridge and Zig bindings for the Koko ecosystem. This repository distributes static archives, not a JavaScript service. Koko Core links the archive directly into its executable.

**Experimental migration:** Zig 0.17.1 · V8 15.8.62.87 · revision 83c15b5eaa4150e2ea9151923c0cb917be0e5d2a. Native build and runtime compatibility must pass CI before use. The wrapper was extracted from Koko Core.

## Build and test

```sh
zig version
bash scripts/build-prebuilt.sh release
# or build a debug archive:
bash scripts/build-prebuilt.sh debug
```

Requires native Linux x86_64 (including WSL) or macOS arm64, Zig 0.17.1, Node 22, Python 3, Git, native SDK/build tools and adequate disk/RAM. Intermediate data stays in .koko-v8-cache and never goes into Git.

## Build and publish from a developer Mac

If hosted CI lacks resources, use the same native build/test/package pipeline locally. Install GitHub CLI, authenticate (`gh auth login`), check out the latest clean main commit, and run:

```sh
KOKO_V8_JOBS=4 bash scripts/build-prebuilt.sh release
# To build, test and publish an experimental release (only after license review):
KOKO_V8_JOBS=4 bash scripts/publish-local.sh v0.1.0 release
```

This uploads the tested compressed archive and checksum to GitHub Releases, not to Git. Use a new tag for each release. A macOS ARM64 archive cannot be reused on Linux. The build cap is optional; adjust to available memory. Local builds do not bypass smoke tests.

## Distribution

Pushes build and smoke-test macOS ARM64 Release first. The manual workflow supports macos-release, macos-all and all profiles; set publish=true and a new release tag (initially v0.1.0) to publish only after the selected jobs succeed. Pushes do not publish. If hosted runners cannot accommodate V8, use a suitable self-hosted runner.

Each compressed asset includes libc_v8.a, ABI manifest, GN profile, licensing notices, and a separate SHA-256 checksum. No snapshots are distributed in this first version; regenerate them against the same archive. Pointer compression is enabled; sanitizers and V8 sandbox are disabled in these profiles, matching ordinary Koko Core configuration. These are not browser sandbox guarantees. Intl (ICU4C) remains enabled. The Rust-backed ICU4X implementation and Temporal are disabled in the initial profile; this is an explicit compatibility choice, not full Chrome feature parity.

The manifest records V8 version and revision, Zig version, wrapper source digest, native OS/arch/ABI, profile, flags, producer commit and archive hash. Do not relabel old archives. Release tags must not be reused; checksum verification alone is not a signature.

## Status

Initial source extraction, migration and release pipeline. Pending native build, C++ API compatibility, actual ABI/runtime tests, broader lifecycle regression tests, and licensing review. See NOTICE.md. Existing source build remains available.

### V8 15.8 bridge migration constraints

The existing opaque C ABI is preserved for now. Microtask queues are cppgc-rooted on the isolate owner thread; release them only after associated contexts are detached or gone. Context/Object isolate lookup requires the owning isolate to be entered. The old property callback `This` compatibility symbol now returns V8's `Holder` (not necessarily the original receiver); receiver-sensitive DOM/WebIDL accessors must be audited and tested. Native setters use the V2 callback signature and must preserve its Boolean-result contract. Default pointer tags are for the current non-sandbox profile. Context disposal retains the deprecated integer-returning overload locally until consumers migrate. Compilation alone does not establish runtime correctness.

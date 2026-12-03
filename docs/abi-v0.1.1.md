# v0.1.1 ABI candidate

The v0.1.0 archive is immutable. This branch corrects the indexed handler C declaration for V8 15.8 and adds native alignment checks for eleven mirrored types, size/offset checks for indexed and named handler configurations, and offset checks for public CreateParams fields. Experimental handler callbacks remain reserved and must be null. This is a candidate, not a published release; other private C++ layouts still need stronger checks or opaque storage APIs.

Run `bash scripts/build-prebuilt.sh release` on macOS arm64; repeat on Linux x86_64 and debug profiles before claiming support. The existing packaging script runs verifyAbi via its native tests. Publish a new tag only after success, then synchronize Core's vendor files and lock the actual artifact checksum; remove the temporary Snapshot adapter in that same integration. Never mix v0.1.0 with the new native query symbols.

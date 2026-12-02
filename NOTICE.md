# Licensing and provenance

The initial wrapper source was copied from Koko Core commit bbc5477469322cccc0f81aa486c7d21f3c902ace, directory vendor/v8-wrapper. Preserve its existing MIT notice in LICENSE, the Deno attribution in the binding/GN files, and existing copyright statements. Koko Core's AGPL-3.0 text is included as LICENSE-CORE; this extraction does not purport to relicense Core-derived modifications. Review provenance and the applicable license for each file before redistributing binaries.

V8 and its bundled dependencies have their own licenses. The packaging script collects license/notice files from the exact V8 checkout. The source revision and build configuration are recorded in the artifact manifest. The initial releases are experimental and require successful native builds and smoke tests.

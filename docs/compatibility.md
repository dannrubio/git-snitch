# Compatibility and acceptance

Owner-reported Revision 16.4.3 results (2026-11-30): all six published directories passed the hardened validator; Windows x64 regenerated archive checksum, extracted smoke and cancellation passed. Two rejection runs each passed 20 applicable scenarios, with NEG-21 skipped on the case-insensitive fixture filesystem. NEG-21 remains pending on a case-sensitive filesystem.

| RID | Publish | Manifest | Native smoke | Native cancellation | Extracted package |
|---|---|---|---|---|---|---|
| win-x64 | Pass | Pass | Pass | Pass | Pass |
| win-arm64 | Pass | Pass | Pending | Pending | Pending |
| linux-x64 | Pass | Pass | Pending | Pending | Pending |
| linux-arm64 | Pass | Pass | Pending | Pending | Pending |
| osx-x64 | Pass | Pass | Pending | Pending | Pending |
| osx-arm64 | Pass | Pass | Pending | Pending | Pending |

Record OS version, architecture, Git/SDK versions, commit, commands, exit codes and archive SHA-256. Run on matching native architecture; record emulation separately. Linux targets here are glibc, not musl. No minimum OS version has been independently established.

Smoke checks cover help, default/explicit text, raw UTF-8 without BOM, JSON schema/counts/attribution, author filter, whitespace aliases, commit suffix, invalid argument, missing file and Git subcommand discovery. The 83-case source suite remains the fuller compatibility check. Run it on each available platform and verify the cancellation probe against the published executable. See [publishing](publishing.md) and [testing](../GitSnitch.Tests/README.md).

All twelve runtime/apphost pack records report 8.0.34. Runtime notices and four non-Windows host notices came from resolved packs; Windows host notices came from matching NuGet packages. This is manifest-level provenance, not authenticity verification. Other five archives and native checks remain pending. Public release remains on hold. Existing timeout/cleanup, localized diagnostic and concurrent packaging concerns remain deferred to Revision 17.

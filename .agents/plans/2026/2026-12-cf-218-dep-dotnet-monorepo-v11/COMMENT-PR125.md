# COMMENT — PR #125 findings (AD-218, two research rounds)

Draft for PR #125 (`renovate/major-dotnet-monorepo`, `mcr.microsoft.com/dotnet/{runtime,sdk}` 10.0 → 11.0). Coordinator posts at run end (plan Q2).

## Round 1 — external changelog source: none viable

- No CHANGELOG/RELEASES file exists in `dotnet/{runtime,sdk,dotnet}`; release notes live only in GitHub Releases.
- `dotnet/runtime` publishes **no v11 GitHub release** (tags `v11.0.0`/`v11.0.1` exist, releases 404), and the tag families never match docker version `11.0` (`v11.0.x` runtime / SDK-band `v11.0.101`), so embedded Release Notes are unreachable for this dep — upstream's publishing shape, not a config defect.
- The images carry no OCI source label; Renovate's curated `source-urls.json` already resolves both to `github.com/dotnet/{runtime,sdk}` — no `sourceUrl` fix needed.
- Per the OWNER NOTE on card AD-218 (prefer an existing changelog source where one exists): none exists, so the utilization path is the **link-only `changelogUrl` rule** added on this branch (commit `a382853`, C02) → https://github.com/dotnet/dotnet/releases — zero lookup impact. Expect these PRs to keep shipping without an embedded Release Notes section.

## Round 2 — version change: PR #125 alone breaks the worker

- **Roll-forward does not cross majors.** The app targets `net10.0` and publishes framework-dependent; on an 11.0-only runtime image it fails to start. The forge CI build would pass green (SDK 11 builds net10.0 fine) and the live pod CrashLoops. Merging this PR in isolation is merge-hostile.
- Base OS jumps Ubuntu 24.04 → 26.04 (snapclient bookworm .deb, ffmpeg, glibc — certifiable only by the CI build + pod smoke).
- Test pins (t1/t5) go red on merge.
- Support parity: .NET 11 (STS) and .NET 10 (LTS) share end-of-support **2028-11-14** — no runway lost; the move buys the shared-framework slim-down.

## Recommendation: NEEDS CONFIGURATION CHANGES — paired on this branch

Branch `cf-218-dep-dotnet-monorepo-v11` delivers the pair (commit `7136d7c`, C01 + `a382853`, C02): Dockerfile `sdk:11.0`/`runtime:11.0` pins (resolve SDK 11.0.101 / runtime 11.0.1, Ubuntu 26.04), csproj `net11.0`, the three `Microsoft.Extensions.{Hosting,Logging,Logging.Console}` refs at one identical **11.0.1** pin, refreshed test pins, and the link-only changelogUrl rule. This PR can then be merged as part of (or superseded by) that change.

Verification owed on the node (x86-64-v2 baseline, .NET 11 refuses older hosts): `grep -o 'cx16\|popcnt\|sse4_2' /proc/cpuinfo | sort -u`.

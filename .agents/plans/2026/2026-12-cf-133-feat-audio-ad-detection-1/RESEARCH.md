# RESEARCH — cf-133 Audio Ad Detection (re-run -1)

## R5 — snapcast version compatibility + the live snapclient exit-1 root cause

Grounded 2026-12-17 (Pre Plan Research, commissioned by Exploration OQ1/OQ2).
Method: direct primary-source fetches (snapcast GitHub API for issues/PRs/releases/tags/commits;
raw source at the v0.28.0 / v0.30.0 / v0.31.0 / v0.32.0 / v0.33.0 / v0.35.0 tags and `develop`;
`doc/binary_protocol.md`; the v0.35.0 sample `snapserver.conf`; the vendored `common/popl.hpp`) plus a
SearXNG corpus sweep, cross-checked against EXPLORE.md's live-cluster evidence and the prior run's
R2 section (mined, not re-derived). Every claim below carries a fetched source; the two local-evidence
claims cite the worktree files.

### TL;DR

- **Root cause found, and it is NOT a protocol incompatibility**: the supervisor passes
  `--volume 100` (SnapClientSupervisor.cs:343), an option that **has never existed** in snapclient
  ≥0.13 (absent from the v0.28.0 and v0.35.0 option tables). snapclient **0.32.0 added a fatal
  unknown-option check** → the child throws `SnapException("Unknown command line argument: '--volume'")`
  in `main()` before opening a socket, logs `[Fatal] ... Exception: ...`, then
  `[Notice] Snapclient terminated.` and `exit(1)` — byte-for-byte the live signature
  (exit code=1 after 0 s, no Hello server-side). Pre-0.32 clients silently ignore unknown args
  (popl collects them, nobody inspects the list), which is why the R2-era command shape "worked" in
  the old mental model. [R5-1][R5-2][R5-3][R5-4]
- **Wire compatibility verdict: snapclient 0.35.0 ↔ snapserver 0.28.0 is compatible.** Both emit
  Hello with `SnapStreamProtocolVersion = 2`; the 0.28 server only logs the peer's protocol version,
  enforces no minimum, and reads Hello fields with tolerant defaults. No changelog entry 0.29→0.35
  touches the client↔server binary protocol. No documented minimum-version handshake exists. [R5-5][R5-6][R5-7][R5-8]
- **#1563 / #1571 status changed after the prior run closed**: PR #1571 (the 5-line file-player
  alive-token fix) was **MERGED into `develop` on 2026-11-25** by badaix (merge commit `2bafdb56`);
  issue #1563 is still OPEN; **no release contains the fix** — the newest release is still v0.35.0
  (2026-03-10), and develop's new 0.36.0 changelog scaffold doesn't list the fix yet. Watchdog-only
  stays correct for every released deb; revisit when 0.36.0 ships. [R5-9][R5-10][R5-11][R5-12]
- **Cheapest fix is a one-line argv change** (drop `--volume 100`), not a version move. Server
  upgrade 0.28→0.35 is independently valuable (default_source, Stream.Add/Remove, live-config drift
  cleanup) and is config-safe for this deployment; client downgrade to ≤0.31 is strictly worse.

### 1. Root cause: `--volume` is not a snapclient option, and 0.32+ treats unknown options as fatal

Deployed argv (read in this worktree — `containers/audio-ad-detection/src/SnapClientSupervisor.cs:332-348`):

```
snapclient --player file:filename=stdout --sampleformat 5512:16:* --logsink stderr \
           --hostID audio-ad-detection --volume 100 tcp://home-snapcast:1704
```

Evidence chain:

1. **`--volume` is not in snapclient's option table — at v0.35.0 or v0.28.0.** The complete
   `op.add<...>` enumerations at both tags contain: help, groff, version, host, port, instance,
   hostID, cert, cert-key, key-password, server-cert, list, soundcard, latency, sampleformat,
   player, sharingmode, mixer, daemon, user, logsink, logfilter. No `volume` anywhere (the only
   volume-adjacent surface is the `--mixer script` `SUPPORTS_VOLUME_SCRIPT` ifdef text). Client
   volume is a SERVER-side group setting (visible in the JSON-RPC client-config payloads,
   `config.volume.percent`) — 0.27.0 even added "Server: Configurable default volume for new
   clients"; there is no client CLI flag. [R5-1][R5-2][R5-6]
2. **v0.35.0 fails hard on unknown options.** `client/snapclient.cpp` at the v0.35.0 tag:
   `if (!op.unknown_options().empty()) throw SnapException("Unknown command line argument: '" +
   op.unknown_options().front() + "'");`. The throw lands in `main()`'s
   `catch (const std::exception& e) { LOG(FATAL, ...) << "Exception: " << e.what(); exitcode = EXIT_FAILURE; }`
   and then `LOG(NOTICE) << "Snapclient terminated."; exit(exitcode);` → **stderr shows
   `[Notice] Snapclient terminated.` with exit code 1, before any TCP connect**. This is the live
   signature exactly: `snapclient exited code=1 after 0s`, snapserver logs no Hello (the client
   never opens the socket — so the "dies before completing the handshake" observation is an
   *argument-parse* death, not a protocol one). [R5-1]
3. **The strictness appeared in 0.32.0.** The `unknown_options()` check is ABSENT from
   `client/snapclient.cpp` at tags v0.28.0, v0.30.0 and v0.31.0, and PRESENT at v0.32.0, v0.33.0 and
   v0.35.0. The vendored popl at v0.28.0 already *collected* unknown options
   (`unknown_options_.push_back(...)`) but **nobody inspected the list → pre-0.32 clients silently
   ignore `--volume 100`**; 0.32+ exit 1. So the same argv is tolerated by ≤0.31 and fatal at 0.32+. [R5-2][R5-3][R5-4][R5-13]
4. **Why the worker's log never showed the error line**: the supervisor's stderr drain logs a line
   only if it contains one of `StderrTailKeywords = { "Version ", "Connected to", "Reconnecting",
   "Snapclient terminated." }` (`SnapClientSupervisor.cs:44-47, 451-465`). The decisive
   `[Fatal] (Snapclient) Exception: Unknown command line argument: '--volume'` matches none of them
   and is dropped — the C13 "known blind spot" recorded in EXPLORE §2.1(c) swallowed the smoking
   gun; only the trailing `[Notice] Snapclient terminated.` matched a keyword. [local evidence]
5. **Known signature class (ask 4)?** There is no upstream report of `--volume`-specifically, but
   the class is upstream-documented: issue **#1411** "Case of command line arguments changed?"
   (2025-08-08, closed 2025-09-24) shows `snapclient[...]: (Snapclient) Exception: Unknown command
   line argument: '--latency'` — that was a 0.32.0 option-*case* regression fixed by 0.33.0
   "Client: Fix case of command line arguments". Same death mode (fatal exception in `main()` →
   exit 1 at ~0 s), different trigger. The 0.35.0 `--hostID` spelling the worker uses is correct at
   the tag (`op.add<Value<string>>("", "hostID", ...)`), so case is not a factor here. Conclusion:
   the code=1-at-0s + no-Hello pattern means **client-side startup exception**, and against an OLDER
   server it is NOT a known/expected behavior — no protocol version gate exists pre-Hello. [R5-14][R5-1]

Weighing vs the prior cycle-4 symptom: EXPLORE notes cycle 4 read `code=0 after ~1s` (pre .NET 11
bump). A clean-TERM exit 0 is what the supervisor's own stop path produces (`kill -TERM` → the
signal handler → `io_context.stop()` → exit 0); with the C13 per-death discriminator not yet in
place then, that older observation is ambiguous and does not contradict the deterministic argv
finding — with this argv, snapclient cannot reach a socket at all on 0.32+.

### 2. Protocol / codec-header compatibility 0.28 server ↔ 0.35 client (ask 1)

- **Hello is byte-identical in shape**: both `common/message/hello.hpp` at v0.28.0 and v0.35.0
  serialize `SnapStreamProtocolVersion = 2`; the getter defaults missing keys to 1
  (`get("SnapStreamProtocolVersion", 1)`); 0.35's only addition is an OPTIONAL `msg["Auth"]` block
  sent only when credentials are configured (not our case — anonymous, no `[auth]` server-side). [R5-7][R5-8]
- **The 0.28 server enforces no minimum version**: `server/server.cpp` at v0.28.0 `onHello` logs
  `"Hello from <id>, host: ..., v<version>, ClientName: ..., Protocol version: N"` and proceeds to
  group assignment / ServerSettings / CodecHeader — no version gate, no rejection branch. The
  join sequence (Hello → Server Settings → Codec Header → Wire Chunks) and the typed-message table
  (IDs 0-8, incl. Error used for auth failures) are the documented stable protocol. [R5-5][R5-6]
- **No protocol break 0.29→0.35**: the changelog lines for those releases are stream readers
  (Jack, PipeWire readers/players), RPC surface (`Stream.AddStream` re-add in 0.31.0, HTTPS/WSS in
  0.30.0), client websocket transport (0.32.0), config-section moves (0.33.0), SDL2 player +
  `default_source` (0.35.0) — none changes the client↔server wire messages. The 0.32.0 line
  "Update binary_protocol.md (Issue #1339)" is a documentation update. No compatibility matrix or
  minimum-version note exists anywhere upstream (searched changelog, docs, issues). [R5-5][R5-15]
- Live corroboration in the other direction: the deployed 0.28.0 server happily accepts v0.27.0 and
  v0.28.0 clients (EXPLORE §2.1) — cross-version pairing on protocol 2 is the server's normal
  operating state. The R2 blanket claim "the 0.35.0 client vs 0.28.0 server pairing is fine" stands,
  now with direct source evidence; **the live failure is not in this matrix cell at all.**

**Verdict (compat matrix): client 0.35.0 ↔ server 0.28.0 = compatible. The breakage is the worker's
own argv, introduced at planning/dev time, latent until the pinned client crossed 0.32.**

### 3. #1563 / #1571 status as of 2026-12-17 (ask 2)

- **PR #1571 MERGED**: state closed, `merged: true`, `merged_at 2026-11-25T14:42:56Z`, merged by
  badaix into `develop` (merge commit `2bafdb56a784978fe3a6938f3a176da66277752b`, commit message
  "Client: file player skips a timer tick queued for a destroyed player (#1571)"; +5/−2 across
  `client/player/file_player.{cpp,hpp}`). The prior run's "watchdog-only, PR unmerged" snapshot was
  overtaken two days after the run closed. [R5-9][R5-10]
- **Issue #1563 still OPEN** (updated 2026-11-09; last comments: badaix "please go ahead and open a
  PR", reporter "opened: #1571"). Maintainer did not close it after the merge. [R5-11]
- **No released snapclient contains the fix**: newest release/tag = **v0.35.0** (published
  2026-03-10); the tags API returns nothing newer; `develop` carries a **0.36.0 changelog scaffold**
  whose Bugfixes section lists only the "crash when removing the last stream (#1559)" — the
  file-player fix is not (yet) written into it, and there is no v0.36 tag or release. Also on
  develop: CI drops armhf and Debian bullseye packages for 0.36.0, and adds an explicit
  `BUILD_WITH_SOXR` CMake option. So: **no 0.35.x patch line exists; the fixed deb will first be
  downloadable as `snapclient_0.36.0-1_amd64_{bookworm,trixie}.deb` whenever 0.36.0 releases.** [R5-12][R5-16][R5-17]
- Calculus: for every currently-installable official deb (≤0.35.0) the #1563 use-after-free is
  present, so **the watchdog-only posture stands unchanged** (prior Q5 ruling still correct);
  add a dated revisit trigger = v0.36.0 release (then optionally bump the ARG pin; keep the
  watchdog as belt-and-braces).

### 4. Fix directions, ranked (ask 3)

**(c1) — RECOMMENDED, minimal — keep snapclient 0.35.0 and delete `--volume 100` from the
supervisor argv.** One-line change in `SnapClientSupervisor.cs:343`. Evidence: the remaining argv
(`--player file:filename=stdout --sampleformat 5512:16:* --logsink stderr --hostID … tcp://…:1704`)
is exactly R2's verified-valid command shape; volume is server-side (default 100% for new clients
via `[server]` config, or `Client.SetVolume` over the 1780 JSON-RPC — no client flag exists or is
needed). Do this REGARDLESS of any version decision, because every other option below still carries
the flag's poison into 0.32+ clients. Pair it with the already-carried stderr-visibility item:
add `"Exception"` (or `"Unknown command line argument"`) to `StderrTailKeywords` so the next
startup-exception class self-reports in the pod log. The R2-verified sampleformat behavior and the
file player are unaffected. Zero config consequence, zero deploy surface beyond the image.

**(a) — strategically good, not required for the breakage — upgrade `containers/snapcast` snapserver
0.28.0 → 0.35.0** (the prior run's deferred roll item #2). Gains: `default_source` ([stream]
`default_source = <name>`, simplifies L2.5's first-boot group/stream assignment),
`Stream.AddStream`/`Stream.RemoveStream` RPC (removed 0.30.0 for CVE-2023-36177, re-added 0.31.0),
0.33/0.35 server fixes, and it forces the live `:latest`-vs-`:main` drift cleanup. Config-compat of
the EFFECTIVE config (`services/home/prod/values.yaml:422-458`, the configMap override that wins
over the chart): it uses only `[stream]` (five `source =`/`stream =` lines + `buffer = 700`) and
`[http] doc_root` — both section names and keys are unchanged at 0.35; the 0.33.0 renames
(`[tcp]`→`[tcp-control]`, TCP-streaming settings from `[stream]` to a new `[tcp-streaming]`
section) are **no-ops for this config** because it defines neither section (defaults apply; 0.33
added a benign "Log warning if default config is missing"). Fetch-leg rewrite needed: v0.35.0 has
NO `.zip` asset (the 0.28-era `snapcast_0.28.0_amd64-debian-bookworm.zip` shape is retired) — the
assets are per-component debs, e.g. `snapserver_0.35.0-1_amd64_bookworm.deb` (1,609,116 B, sha256
`afb012318bb8cbf82c63c2084de3b290f53108c49976ff364100882cd8816b41`), and the org moved
`badaix/snapcast` → `snapcast/snapcast` (Issue #1458) so the current Dockerfile URL only survives
via the rename redirect. Keep the bookworm build (the image base is `debian:bookworm-slim`). Old
clients (audio-kitchen 0.28.0, house-lights 0.27.0) against a 0.35 server: same protocol-2 evidence
in reverse, expected fine, but it's the riskier half of the matrix (their hello/meta is old) —
schedule the roll when the TV clients can be watched. Residual risk to record: 0.30.0 made the
server "listen to both IPv4 and IPv6 for incoming connections" (bind defaults unchanged; no
action visible from disk). [R5-5][R5-15][R5-16][R5-18][R5-19][local: containers/snapcast/Dockerfile:15-17]

**(b) — NOT recommended — downgrade the worker's snapclient pin.** The only versions that tolerate
`--volume` are ≤0.31.0 (pre-strictness), and 0.31.0 LACKS the positional-URL form (added 0.32.0) —
so a downgrade STILL requires an argv change (`--host home-snapcast --port 1704`, both deprecated
and removed-from-help later), gains nothing (the file player, SOXR `--sampleformat 5512:16:*` and
the identical `channels must be *` validation exist since 0.19/0.22; the 0.31.0 bookworm deb is a
SOXR build — CI installs `libsoxr-dev`), and keeps the #1563 bug (reporter confirmed it on 0.31.0).
Strictly dominated by (c1). If (c1) is taken, keeping 0.35.0 is best (newest released player,
renovate-pinned for an eventual 0.36.0 bump).

**Decision framing for the plan:** (c1) is the fix for the live failure; (a) is an independent
platform improvement that additionally de-risks L2.5 via `default_source`. They compose; nothing in
(a) requires (c1) to wait and vice versa. Both touch different containers, so (a) can be its own
chunk with its own validation.

### Contradictions & how to weigh them

1. **EXPLORE's headline hypothesis ("version compatibility killed the handshake") vs source**: the
   client never reaches the handshake — it dies in argument parsing. Weigh: source argv semantics
   win; the compat hypothesis is refuted (§2). Fix the argv before concluding anything about the
   0.35-vs-0.28 pairing at runtime.
2. **Prior cycle-4 `code=0 after ~1s` vs today's `code=1 after 0s`**: a deterministic argv
   exception is always code=1-at-0s; the cycle-4 reading predates the C13 per-death discriminator
   and is plausibly a stop-path/TERM observation. Weigh: record, don't re-explain — after (c1) both
   disappear or the truth surfaces with the now-logged FATAL line.
3. **develop's 0.36.0 changelog scaffold vs the merged #1571**: the changelog (dated "Thu 31 Dec
   2026" — ahead of today, i.e. a pre-dated draft) does not list the file-player fix, but the merge
   commit is on develop. Weigh: git history over prose — the fix is in the source line for 0.36.0;
   the changelog entry can catch up before release.
4. **R2's "pairing is fine" (2026-11-23) vs the live no-Hello symptom**: both true — R2's claim is
   about the wire (verified §2); the symptom is argv (verified §1). No retraction needed, but the
   plan should know R2's command shape did NOT contain `--volume 100` — the dev-added flag is a
   code-vs-plan deviation that shipped through review.

### Implications for the plan

1. **Chunk 0 (hot fix): remove `--volume 100`** from `BuildChildStartInfo`
   (`SnapClientSupervisor.cs:343`); optionally (recommended) extend `StderrTailKeywords` with
   `"Exception"` so fatal child startup lines reach the pod log. Validation: the existing t-suite +
   a CI-built image; live acceptance = snapserver logs `Hello from audio-ad-detection ... v0.35.0`
   and stdout bytes start flowing (watchdog goes quiet).
2. **Do NOT block the hot fix on any server decision** — the compat matrix says client 0.35 ↔
   server 0.28 is fine. Volume stays at server default (100% for new clients; the group's volume is
   server-side JSON-RPC anyway).
3. **Snapserver roll (option a) as a separate chunk**: edit `containers/snapcast/Dockerfile` to the
   v0.35.0 `snapserver_0.35.0-1_amd64_bookworm.deb` direct-deb URL (new org path), rebuild via CI,
   bump the services/home chart pin, then — owner leg — clean the live `:latest` drift. Their
   effective snapserver.conf needs NO section renames (§4a). If the owner takes (a), plan
   `default_source` (or keep the startup `Group.SetStream` one-shot, which works on both versions).
4. **#1563 posture**: keep watchdog-only; record the revisit trigger as "v0.36.0 released"
   (then bump `ARG SNAPCAST_VERSION` — the renovate pin already tracks it — and keep the watchdog).
   Issue #1563 being open does not mean unfixed: the fix is merged, unreleased.
5. **Test-lane additions to consider** (test session's call): a t-arm grepping the supervisor argv
   construction for `--volume` (cheap regression pin), and a t-arm asserting the stderr keyword list
   includes an error-class keyword.
6. **Owner-leg data still useful but no longer needed for root cause** (EXPLORE OQ1's manual probe):
   `snapclient --version` inside the pod would have discriminated instantly; with the argv finding it
   is optional — if the owner runs anything, `snapclient --player file:filename=null
   --logsink stderr tcp://home-snapcast:1704` in-pod is the post-fix smoke.

### Open questions

1. Does the owner want the snapserver roll (option a) IN this ticket's scope or as its own card?
   (It also feeds L2.5's stream/group decision — `default_source` becomes available with it.)
2. With `--volume` gone: does the owner want the worker to pin group/client volume via
   `Client.SetVolume` at startup, or accept the server-side default? (R2 §5 mechanics; no client
   flag exists — prior `--volume 100` intent was server-side state.)
3. Stderr-visibility depth (carried item): keyword-add only, vs full stderr dump at Debug — plan's
   call; this incident is evidence for at least the keyword add.

### Sources (R5-local keys)

- [R5-1] snapclient `client/snapclient.cpp` at tag **v0.35.0** (fetched 2026-12-17): full option
  table (no `volume`); `if (!op.unknown_options().empty()) throw SnapException("Unknown command line
  argument: ...")`; `catch (const std::exception&) → FATAL log + exitcode=EXIT_FAILURE`; trailing
  `LOG(NOTICE) "Snapclient terminated."; exit(exitcode);`; `--hostID` exact spelling.
  https://raw.githubusercontent.com/snapcast/snapcast/v0.35.0/client/snapclient.cpp
- [R5-2] snapclient `client/snapclient.cpp` at tag **v0.28.0**: option table (no `volume`; `--host`/
  `--port` non-deprecated), **no unknown_options check**.
  https://raw.githubusercontent.com/snapcast/snapcast/v0.28.0/client/snapclient.cpp
- [R5-3] snapclient `client/snapclient.cpp` at tags v0.30.0, v0.31.0 (no unknown_options check) vs
  v0.32.0, v0.33.0 (check present, identical wording to v0.35.0) — locates the strictness at 0.32.0.
  https://raw.githubusercontent.com/snapcast/snapcast/v0.30.0/client/snapclient.cpp ,
  https://raw.githubusercontent.com/snapcast/snapcast/v0.31.0/client/snapclient.cpp ,
  https://raw.githubusercontent.com/snapcast/snapcast/v0.32.0/client/snapclient.cpp ,
  https://raw.githubusercontent.com/snapcast/snapcast/v0.33.0/client/snapclient.cpp
- [R5-4] vendored `common/popl.hpp` at v0.28.0 and v0.35.0: `parse()` collects unknown options into
  `unknown_options_` without throwing in either version (the behavior change is the caller's).
  https://raw.githubusercontent.com/snapcast/snapcast/v0.28.0/common/popl.hpp
- [R5-5] snapcast `changelog.md` (master, fetched 2026-12-17): 0.29→0.35 full entry list — no binary
  protocol change; 0.32.0 "Update binary_protocol.md (Issue #1339)" (docs), 0.32.0 `--host`/`--port`
  deprecation + client websockets, 0.33.0 `[tcp]`→`[tcp-control]` rename + TCP-streaming settings
  moved to `[tcp-streaming]` + "Client: Fix case of command line arguments (Issue #1411)", 0.31.0
  Stream.AddStream re-add, 0.30.0 CVE-2023-36177 removal + HTTPS/WSS + dual-stack listen.
  https://raw.githubusercontent.com/snapcast/snapcast/master/changelog.md
- [R5-6] snapserver `server/server.cpp` at tag v0.28.0: `onHello` logs "Hello from ... Protocol
  version: N" and proceeds — no minimum-version enforcement anywhere in the handler.
  https://raw.githubusercontent.com/snapcast/snapcast/v0.28.0/server/server.cpp
- [R5-7] `common/message/hello.hpp` at tag **v0.35.0**: `msg["SnapStreamProtocolVersion"] = 2;`
  (+ optional `msg["Auth"]` only when auth configured); getter `get("SnapStreamProtocolVersion", 1)`.
  https://raw.githubusercontent.com/snapcast/snapcast/v0.35.0/common/message/hello.hpp
- [R5-8] `common/message/hello.hpp` at tag v0.28.0: same protocol-version literal and tolerant getter.
  https://raw.githubusercontent.com/snapcast/snapcast/v0.28.0/common/message/hello.hpp
- [R5-9] GitHub PR API `snapcast/snapcast/pulls/1571` (fetched 2026-12-17): state closed,
  **merged true**, merged_at 2026-11-25T14:42:56Z, merged_by badaix, merge_commit_sha 2bafdb56…,
  +5/−2 in 2 files. https://api.github.com/repos/snapcast/snapcast/pulls/1571
- [R5-10] GitHub commits API for `2bafdb56a784978fe3a6938f3a176da66277752b`: "Client: file player
  skips a timer tick queued for a destroyed player (#1571)", committed 2026-11-25 (on develop).
  https://api.github.com/repos/snapcast/snapcast/commits/2bafdb56a784978fe3a6938f3a176da66277752b
- [R5-11] GitHub issue API `1563` (fetched 2026-12-17): state **open**, updated 2026-11-09.
  https://api.github.com/repos/snapcast/snapcast/issues/1563
- [R5-12] GitHub releases API (list, 2026-12-17): newest = **v0.35.0** (published 2026-03-10), then
  0.34.0/0.33.0/… — no 0.35.x patch, no 0.36.0. Tags API confirms v0.35.0 head.
  https://api.github.com/repos/snapcast/snapcast/releases?per_page=5
- [R5-13] vendored popl `unknown_options_` collection sites (long/short option paths) — cited in
  [R5-4]; parse never throws for unknown options at either tag.
- [R5-14] GitHub issue `1411` "Case of command line arguments changed?" (closed 2025-09-24 = 0.33.0
  day): body shows `Exception: Unknown command line argument: '--latency'` from a 0.32-era package —
  the upstream-documented instance of this exact death mode.
  https://github.com/snapcast/snapcast/issues/1411
- [R5-15] `doc/binary_protocol.md` at tag v0.35.0: message table (Base/Codec Header/Wire Chunk/
  Server Settings/Time/Hello/Client Info/Error) and the client-joining sequence — unchanged shape.
  https://raw.githubusercontent.com/snapcast/snapcast/v0.35.0/doc/binary_protocol.md
- [R5-16] `changelog.md` at branch **develop**: new `## Version 0.36.0` scaffold — Bugfixes list
  only "Fix crash when removing the last stream (Issue #1559, PR #1560)"; General: OpenBSD support,
  SECURITY.md, CI removes armhf builds + Debian bullseye packages, explicit BUILD_WITH_SOXR option.
  No file-player entry yet. https://raw.githubusercontent.com/snapcast/snapcast/develop/changelog.md
- [R5-17] v0.35.0 release assets (GitHub API): `snapserver_0.35.0-1_amd64_bookworm.deb`
  (1,609,116 B, sha256 afb012318bb8…) and `snapclient_0.35.0-1_amd64_bookworm.deb` (591,928 B,
  sha256 b71575bcc2b4…, matching R2's recorded digest); **no .zip assets** (the 0.28-era zip naming
  is retired); org move "Move project to https://github.com/snapcast/snapcast (Issue #1458)" in the
  release body. https://api.github.com/repos/snapcast/snapcast/releases/tags/v0.35.0
- [R5-18] `server/etc/snapserver.conf` sample at tag v0.35.0: sections `[server] [ssl] [http]
  [tcp-control] [tcp-streaming] [stream] [streaming_client] [logging]`; `# default_source = default`
  in `[stream]`. https://raw.githubusercontent.com/snapcast/snapcast/v0.35.0/server/etc/snapserver.conf
- [R5-19] v0.31.0 release assets + `.github/workflows/package.yml` at v0.31.0:
  `snapclient_0.31.0-1_amd64_bookworm.deb` exists; the Linux build env installs `libsoxr-dev` →
  0.31.0 debs are SOXR builds (sampleformat-capable, same `channels must be *` validation per [R5-3]).
  https://api.github.com/repos/snapcast/snapcast/releases/tags/v0.31.0
- [local] Worktree evidence: `containers/audio-ad-detection/src/SnapClientSupervisor.cs:332-348`
  (argv with `--volume 100`), `:44-47` (StderrTailKeywords), `:451-465` (keyword-filtered stderr
  drain); `containers/audio-ad-detection/src/Config.cs:11,19,66,68` (SnapUrl/SnapSampleFormat
  defaults); `containers/snapcast/Dockerfile:13-17` (badaix-org v0.28.0 zip fetch);
  `services/home/prod/values.yaml:422-458` (effective snapserver.conf: `[stream]` sources +
  `buffer = 700` + `[http]` only).
- Negative results (searched 2026-12-17): no upstream issue/report of `--volume`-specifically; no
  published client↔server version-compatibility matrix or minimum-version handshake note anywhere in
  changelog/docs/issues; no v0.36.0 tag or release; SearXNG corpus for the exit-1 signature returned
  only the #1411 class.

RESULT
status: DONE
chunk: pre-plan-research
files_changed: [.agents/plans/2026/2026-12-cf-133-feat-audio-ad-detection-1/RESEARCH.md]
commands_run: [read EXPLORE.md + prior-run RESEARCH.md/DECISIONS.md => pass; read containers/*/Dockerfile + SnapClientSupervisor.cs/Config.cs + services/home values snapserver.conf block => pass; webfetch raw.githubusercontent changelog (master+develop) => pass; GitHub API fetches (issues 1563/1411, pulls 1571, commits 2bafdb56, releases list + v0.35.0/v0.31.0 tags, tags list) => pass; source fetches at tags v0.28.0/v0.30.0/v0.31.0/v0.32.0/v0.33.0/v0.35.0 (snapclient.cpp, popl.hpp, server.cpp, message/hello.hpp, binary_protocol.md, sample snapserver.conf, package.yml) => pass; searxng_web_search exit-1 signature => pass (one searxng tool-name miss first => corrected)]
deviations: storm fan-out run inline (single-ask scope, subagent-internal); no storm-runs/ scaffolding written — the launch's "do not write any other file" bound; perspectives applied as lenses (protocol archaeology, release/packaging, failure-signature corpus, fix-direction) rather than separate interview files.
friction: searxng tool surface exposes searxng_web_search not 'search' (first call errored); several search engines degraded (duckduckgo CAPTCHA, wikipedia/yandex rate limits) — primary-source fetches carried the load; v0.35.0 message.cpp grep missed Hello (code lives in common/message/hello.hpp — resolved via tree API).
open_questions: [owner: snapserver 0.28→0.35 roll in this ticket or its own card (it feeds L2.5 default_source); volume policy after dropping --volume (server default vs startup Client.SetVolume); stderr-visibility depth (keyword add vs Debug full dump)]
next_suggested: plan the hot-fix chunk (drop --volume 100 + stderr keyword) with the live acceptance "server logs Hello from audio-ad-detection v0.35.0", batch the server-roll scope question with L2.5/L4 in the owner round, and keep the #1563 watchdog with a v0.36.0-release revisit trigger

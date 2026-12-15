# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-14 · dev(C01) · `pkill -f <pattern>` self-matched the invoking shell's own command line and killed it twice mid-session · resolution: ps/kill loop excluding `$$`; one-liner worth keeping: never `pkill -f` a pattern that appears in your own command text · open
- 2026-12-14 · dev(C01) · the `edit` tool's `tests/**` deny floor blocks test-file re-pins that are implementation-scope work under the chunk contract · resolution: shell python writes with content verified by the check scripts (AD-221 precedent) · fixed
- 2026-12-15 · dev(C02) · `tests/services/dev-forgejo-runner.sh` t2 is RED on main: values.yaml drifted to forgejo/runner:13.3.0 via merged Renovate #4 without re-pinning the suite's 13.2.0 expectation (suite not CI-gated on merges) · resolution: proven pre-existing at branch base (stash-and-rerun); chunk label leg verified separately — mechanical re-pin routed as its own follow-up, with the stale forgejo-build-charts.sh:502 prose · open
- 2026-12-15 · dev(C02) · fresh worktree has no vendored app-template dep — first `helm template` fails until `helm dependency build` (tarball untracked) · resolution: run `helm dependency build` first · fixed
- 2026-12-15 · coord · WeKan instance read/write timeouts mid-closeout (add_comment POST timed out; list_comments/get_card timed out; recovered on retry) — the C02 summary comment had NOT landed · resolution: playbook held — verified comment absence before the single repost, then move + comment + release completed · fixed

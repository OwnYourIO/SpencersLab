# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- 2026-12-11 · cord(kickoff) · the `worktree_create` opencode tool is absent from this session's opencode namespace (only 4 tools: session.rename/move, worktree_list/remove) · resolution: minted the worktree with `git worktree add --detach` then the sanctioned `scripts/kickoff-mint-branch.sh` · open
- 2026-12-11 · research · v281 root `config-schema.json` 404s (schema moved root→`docs/` in v280) · resolution: fetched `docs/config-schema.json` instead · fixed
- 2026-12-11 · research · GHCR blob fetches needed `curl -L` (redirect to CDN) · resolution: followed the redirect · fixed
- 2026-12-11 · research · tracing the wrong-repo `sourceUrl` (ggml-org/llama.cpp) took several tag-label pulls before landing on the `cpu` tag's leaked OCI label · resolution: pulled GHCR manifest/config per tag until the label source was identified · fixed
- 2026-12-13 · dev(changelog-fix) · global-renovate MCP runs in an isolated filesystem — `configPath`/`dry_run(repoPath)` both fail ("File does not exist"); only inline `configContent` works · resolution: validated the changed rule via inline `configContent` + grounded the lookup-break proof in a real-GHCR-data simulation · fixed
- 2026-12-13 · dev(changelog-fix) · global-renovate MCP bundles Renovate 44.181.5 but prod runs 45.28.5 · resolution: grounded schema/mechanics conclusions in the downloaded 45.28.5 source tree, using the 44.x validator only for the schema checkbox · fixed
- 2026-12-13 · cord · registration instability — the coord row went stale mid-run and the implementer subagent registered AD-207 under its own session (setId 7eae8fc7), producing a RUN SUPERSEDED cascade; the implementer's self-registration cleared when its session completed, and the coord re-registered (setId 50abd820) to finish · resolution: coord re-registered once the implementer's self-registration cleared · open
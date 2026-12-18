# Questions

Append-only. Never delete entries — re-status them: open → resolved. Written only by the coord; everyone reads this at run start (the FRICTION.md discipline).

Questions = every question the coord considered while triaging it before asking the user — each with its possible answers and the one it picked — recorded regardless of which rung settled it.

## Batched round 1 (2026-12-18 — ANSWERED)

- 2026-12-18 · planner→user · Q1 — card Type checklist unchecked; slug type undetermined — options: chore | feat | docs — taken: chore — **user confirmed chore** · resolved
- 2026-12-18 · planner→user · Q2 — which interpretation of the empty-description card? — options: A | A+C | B | D | E — taken: A+C — **user: the description was forgotten; the actual request was pasted in-session (HANDOFF-actual-request.md); the A+C draft is SUPERSEDED, not approved** · resolved
- 2026-12-18 · planner→user · Q3 — refresh scope depth — taken: audit-only — **rode with Q2; moot under the replan** · resolved

## Batched round 2 (2026-12-18 — ANSWERED)

- 2026-12-18 · planner · Q4 — which cluster hosts the two changelog MCP servers? — options: dev (utility fleet) | gpu | other — taken: **dev** (best guess) — **user answer: GPU cluster** (services/gpu hivetools entries, beside the existing github-mcp) · resolved
- 2026-12-18 · planner · Q5 — release-notes-mcp GitHub token: anonymous (60 req/h) vs Bitwarden+ExternalSecret secret leg? — options: anonymous first | wire the secret — taken: **anonymous first** (best guess) — **user answer: WIRE GITHUB_TOKEN** (ExternalSecret + Bitwarden custom-values UUID per repo secrets law; higher rate ceiling) · resolved
- 2026-12-18 · planner · Q6 — packagetrackdev-mcp scope: keyless-core (3 public tools) vs API-key tools too? — options: keyless-core | full — taken: **keyless-core** — **user confirmed keyless-core** (project-report tools stay API-key-gated, unused; packagetrack.dev SaaS dependency recorded as a risk) · resolved
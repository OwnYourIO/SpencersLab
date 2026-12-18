# PLAN: AD-306 — renovate-sweep envelope fix (`Result` capital-R) + five-creations cap removal

feature: 2026/2026-12-bug-renovate-sweep-envelope-fix
card: `CARD.yaml` — BOARD RUNS ONLY. The card this run holds (AD-306, `TQveaSLFrJZhFq2nj`); coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal

Pin the forge `list_repo_pull_requests` response-envelope fact (`{"Result": [...]}`, capital-R `Result` the only key) in the agent-facing prose that instructs consumers to parse it, so a lowercase-key parse can never again silently produce a false-clean renovate sweep — and remove the "at most five creations per tick" cap from the boards sweep paragraph per the owner directive of 2026-12-18. This is a prose-only fix: the card-runner plugin's forge leg reads raw credential-free REST and has no envelope on that path, so the audit leg lands as a recorded no-fix finding (EXPLORE.md Section 2, DECISIONS.md D1), never a manufactured edit.

## Out of scope

- Any code edit under `.opencode/plugin/card-runner/` — the forge leg (`forge.ts`) never calls the MCP tool and has no envelope to miss (EXPLORE.md Section 2 FACT).
- Historical plan folders under `.agents/plans/` (AD-298/AD-297 folders are dated history, not live consumer surfaces).
- The AD-298 RESEARCH.md envelope finding — it stays as the dated record; this plan makes the fact live in the skill prose.
- Re-adding any creation cap in another form — the owner directive removes the limit outright; the tracked-check-first law stays.

## Commands

- validate (regen currency): `rulesync generate --check` (from repo root; verifies `.opencode/skills/` mirrors are current with `.rulesync/skills/` sources)
- validate (surface pins): `bash tests/ad-298/surface.sh` (t1 token check over src + mirror: `list_repo_pull_requests`, `renovate/`, `limit`, `truncat`, `sweep=`, `readonly-forgejo` — the cap token `five` is NOT pinned, so cap removal is not test-blocked; the suite is the gate)
- validate (envelope present): `grep -c '{"Result"' .rulesync/skills/boards/SKILL.md .opencode/skills/boards/SKILL.md .rulesync/skills/pipeline-role-dependency/SKILL.md .opencode/skills/pipeline-role-dependency/SKILL.md skills/dependency-management/SKILL.md` — ≥1 hit in each (the dependency-management skill is hand-edited, NOT rulesync-generated — its hit is direct, no regen)
- validate (cap gone): `grep -ri "at most five\|five creations" .rulesync/ .opencode/skills/ skills/ tests/` — zero live-surface hits (historical `.agents/plans/` folders excluded and allowed)
- note: `rulesync generate` itself sits behind ask-as-deny for unattended agents (pipeline-role-coord Git section) — if denied, dev reports the command as not-run honestly; the `--check` leg is covered CI-side by the PR, and the mirror files can also be verified by diffing source vs mirror lines directly.

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Envelope fact + cap removal across skill prose, then regen | S | 1 | [] | none — single cohesive prose edit; the source edit and its regen mirrors must land in one commit (parity pin: source + generated committed together, AGENTS.md hard rule) |

## Wave order

1. C01 (only chunk — everything ships together; splitting source edits from their regen would leave a red `rulesync generate --check` between commits).

## Risks / assumptions

- The sweep paragraph at `.rulesync/skills/boards/SKILL.md:226` is a SINGLE line (mirror `.opencode/skills/boards/SKILL.md:260`, byte-identical); edits stay inside that line — the t1 2600-char window and every pinned token survive (cap token `five` is not pinned).
- Generated surfaces are NEVER hand-edited: `.opencode/skills/**` changes only via `rulesync generate`; `skills/dependency-management/SKILL.md` is self-written and hand-edited directly (EXPLORE.md Section 3).
- Commit carries the board trailer `Card: AD-306 ad-306-bug-renovate-sweep-envelope-fix` via `git interpret-trailers` (Committers' laws).
- Work is small (<4 containers/charts/services untouched; no Helm surface); Planning is NOT a checked HITL stop, so no plan-approval pause.

## Open questions

- **Q1 (scout, EXPLORE.md Section 3).** Should the `Result` envelope fact ALSO be stated in `pipeline-role-dependency` (line 16) and `skills/dependency-management/SKILL.md` (lines 140/151) prose — the same latent silent-empty trap on the dependency-manager walk — or scoped strictly to the boards sweep paragraph? — recommended/best-guess taken: YES, state it in both (one sentence each; the dependency walk hits the identical envelope through the identical tool, and leaving the trap open on the sibling lane invites the same bug there) — impact: +2 prose edits + the pipeline-role-dependency mirror rides the same `rulesync generate`; no behavior change either way.
- **Q2 (launch brief NOTE).** `rulesync generate` may be denied for an unattended dev session — plan proceeds regardless; dev reports not-run honestly and `rulesync generate --check` verifies CI-side — recommended/best-guess taken: accept the deny outcome rather than escalating — impact: none if `--check` passes; if it fails, dev escalates per the lane channel.

## Decisions (seeded in DECISIONS.md)

- D1: audit leg lands as a NO-FIX FINDING (recorded, not edited) — forge leg is raw REST, no envelope on that path.
- D2: envelope fact extended to the two dependency-lane prose sites (Q1 best guess).
- D3: cap sentence removed; tracked-check-first wording kept verbatim.
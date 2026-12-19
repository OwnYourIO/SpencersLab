# PLAN: Dep-update note — non-functional-only ⇒ no commit, findings as PR comment
feature: 2026/2026-12-chore-ad-352-dep-update-note
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal

Add one owner-directed law (AD-352, owner ask 2026-12-18, reading A ruled): when a dependency update requires NO functional code changes for tests to pass — the needed change is confined to tests and/or context — the agent does NOT commit its work; it leaves its findings as a comment on the PR. The law names the coord family, `agent-deploy` and `agent-dep-mgr`.

## Out of scope

- Permission-block changes of any kind — this is prose law only; dep-mgr's existing `git add/commit/push` allow rows stay as they are (EXPLORE.md §4: the note is a behavior law, not a permission change).
- The `changelog ladder`, `comment duty`, ready-flip duty and branch discipline of `pipeline-role-dependency` — the note sharpens their commit hedge; it does not rewrite them.
- New comment-posting capability for coord/deploy where a write channel is absent (see Open questions Q4) — the note degrades to RESULT/card-comment, never invents a grant.
- Helm/gitops charts, services, proxy wiring — nothing in this ticket touches `charts/` or `services/`.

## Commands

Prose/source edit only — no helm, no unit tests. Validation is the rulesync regeneration law plus the repo quality gates:

- generate: `rulesync generate` (regenerates `.opencode/agents/`, `.opencode/commands/`, `.opencode/skills/`, `AGENTS.md` from `.rulesync/` sources)
- check: `rulesync generate --check` (committed output is current — the hard-rule validation)
- slop: `npx aislop ci --changes` (every touched file clears the score floor, no error-severity findings — CI gate)
- perms (belt-and-braces, expect no drift): `bash tests/agent-perms` — prose-only change should not touch permission rows; run to prove it.
- Never run `rulesync gitignore`. Never hand-edit generated surfaces.

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Author the no-commit law once in `pipeline-conventions`, cite it from the three role skills, the two agent sources and `overview.md`, regenerate | S | 1 | [] | — (single chunk: one law, one commit; the generate step forces all surfaces to land together) |

## Wave order

1. C01

## Risks / assumptions

- Twin law: the coord skill (`pipeline-role-coord`) is ONE shared file for all four coord variants — no per-variant source edit is needed for the coord family, so the coord `-local`↔`-pr` twin law is not engaged by a skill edit. Agent sources edited (`agent-dep-mgr.md`, `agent-deploy.md`) ship once each (EXPLORE.md §8) — nothing to twin.
- Generated mirrors must be committed alongside sources (AGENTS.md hard rule); `rulesync generate --check` proves it.
- The law must be readable by each agent at its own MUST-load set: `pipeline-conventions` is MUST-loaded by coord/deploy/dep-mgr alike (every agent body lists it), so the single-authority home is reachable by all three named agents without new loads.

## Open questions

- **Q1 (Type checklist unchecked).** Card type item left blank. Best guess taken: `chore` (machinery/prose edit, not a feature). Impact: folder/type naming only — already minted as `chore`; a different ruling only renames surfaces.
- **Q2 (one shared line vs three copies).** Best guess taken: ONE authored law in `pipeline-conventions` Committers' laws section (the laws-that-travel-with-the-commit-right home; all three agents MUST-load it), cited by section name from `pipeline-role-coord` Git section, `pipeline-role-deploy`, `pipeline-role-dependency`, the two agent sources and `overview.md` — per the repo's cite-never-restate convention and the triage ladder's prose rung ("write the law completely once in its home"). Impact: file count and review surface; three copies would drift silently.
- **Q3 (AGENTS.md doctrine line?).** Best guess taken: yes — one short sentence in `.rulesync/rules/overview.md` → Pipeline specifics, beside the existing committers-roster summary, citing the home rather than restating. Impact: one generated line in AGENTS.md; the doctrine is discoverable without reading the skill.
- **Q4 (coord/deploy comment channel).** dep-mgr POSTs findings by contract; the coord family carries a `global-forgejo` write row, but `agent-deploy`'s forge reads are `readonly-forgejo` and its contract has no PR-comment duty. Best guess taken: the note is prose-only — where the agent holds no comment-write channel, the "comment on the PR" leg degrades to RESULT + card comment (the dep-mgr scheduled-path pattern), never a new grant. Impact: wording of the cite line in `pipeline-role-deploy`; no permission change either way.
- **Q5 (restatement vs real boundary for dep-mgr).** Card asked the plan round to rule. Ruling taken: a REAL boundary — dep-mgr's permission block allows commits today (`agent-dep-mgr.md` lines ~187–195) and its Hard rule says "Your commits (when you make any)…"; the note converts that hedge into an explicit no-commit law for the non-functional-only case, closing a live capability the walk has no business using. Recorded in DECISIONS.md. Impact: the dep-mgr cite is a sharpening of the existing hedge, not a duplicate of the comment duty.
- **Q6 (exact trigger wording).** Owner's parenthetical was self-contradictory; reading A was ruled 2026-12-18: "no functional code needed, tests/context only". The law text uses the ruled wording verbatim. Impact: none — decided by owner.
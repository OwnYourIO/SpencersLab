# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- Source-of-truth law: edit `.rulesync/subagents/agent-card-reconcile.md`, regenerate `.opencode/agents/agent-card-reconcile.md` via `rulesync generate` — never hand-edit generated surfaces (repo hard rule; agents-sync "Editing the pipeline").

## Decisions
- 2026-12-16 plan: Single S chunk (C01) — the source edit and its regenerated surface land in ONE commit. Rejected: splitting edit and regenerate into separate chunks; generated files are tracked and must stay current with sources (parity pin, agents-sync step 2).
- 2026-12-16 plan: Amend the ordered clause INSIDE the existing `## Compaction & fresh-start` paragraph (source line 183) rather than adding a new section, bullet, or a second paragraph. Rejected: new bullet in `## The reconciler` (line-163 bullet cites the contract, not the order — EXPLORE §1); new section (redundant — the paragraph IS the re-grounding order's home). Why: the card asks to fix the ORDERED sequence; the paragraph already owns it, and the surrounding sentences (re-tell sentence, dies-in-band sentence, citation tail) stay verbatim.
- 2026-12-16 plan: The MUST-load set in the new step names exactly the file's own `## Skills` list (`/wekan-mcp`, `/boards`, `/opencode`); `wekan-api` stays on-demand. Rejected: enumerating `wekan-api` — the file itself rules it out of the MUST-load list.
- 2026-12-16 plan: Boards skill and sibling agent sources left untouched despite carrying the same nominal gap (EXPLORE §2/§6) — the card's scope bound is reconcile-agent instruction text only; the sibling finding goes to the plan's Open questions as a report, and the hook note (`HANDOFF_FULL_NOTE`, card-runner plugin) already carries the skill-load leg so the fix does not depend on the skill text.
- 2026-12-16 plan: Validation = rulesync generate + `--check` idempotence + git-diff scoping + loop-file byte-freeze check; no unit tests (repo has none; instruction text has no test harness). Rejected: inventing a test file for markdown — nothing in the repo gates instruction text that way.
- 2026-12-16 plan: Two open questions carried to the batched round (boards-skill parity scope; final wording) with best guesses taken — planning did not park on either (pipeline-role-plan step 1).
- 2026-12-16 human (batched round): Q1 ANSWERED — EXTEND to the boards skill too: the same skill-load-first leg applies to `.rulesync/skills/boards/SKILL.md`'s two reconcile re-grounding sentences (Context handoff ~line 247, Reconcile ~line 390), regenerated alongside as `.opencode/skills/boards/SKILL.md`. This WIDENS the card's literal scope bound ("instruction text only" for the reconcile agent) per the explicit user answer. Alternatives rejected: report-only follow-up card (the earlier plan best guess); sibling-agent edits (user answer named the boards skill only). Consequence: C01 grows to cover both sources + both generated surfaces in one commit (same parity law), size S→M; supersedes the 4th decision above's boards-skill half.
- 2026-12-16 human (batched round): Q2 ANSWERED — best guess as stated: four-step order exactly as the card's ask; surrounding text and the "no successor spawn, no handoff release, no end" tail verbatim.
- 2026-12-16 plan: Fold-in of both answers completed and `plan_status` set to `approved` in STATE.json — the approval act's completion per the coord's fold-in instruction.

## Deferred
- (none)
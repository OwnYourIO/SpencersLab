# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- Source/generated parity: edit `.rulesync/skills/boards/SKILL.md`, regenerate `.opencode/skills/boards/SKILL.md` via `rulesync generate` — never hand-edit the mirror (AGENTS.md hard rule).

## Decisions
- 2026-12-15 plan: the exclusion lives DOCTRINE-SIDE — the reconciler derives N with its existing board-membership read (preload_board) and row-1 Form read; no card-runner plugin change. Alternatives rejected: plugin-side `scope:running`/`runningCount` change — the plugin's read path makes zero board calls (reconcile.ts:651-657 law) and `awaiting-answers.jsonl` is append-only/stale (rows outlive resumes), so plugin-side exclusion breaks the no-board-read law or keys on a signal that cannot answer live membership. The plugin's flat `runningCount` is diagnostic, never N.
- 2026-12-15 plan: "otherwise blocked" KEEPS counting in N; only question-paused (pending question Form / Awaiting Answers membership) is excluded. Alternative rejected: broadening the exclusion to every blocked class — the owner ruling names parked/question runs only; the conservative posture survives where the ruling is silent. (Pending Q2 confirmation.)
- 2026-12-15 plan: the N derivation never reads `.pipeline/awaiting-answers.jsonl` — it stays append-only degrade evidence, plugin-owned, never agent-read (Transport law). (Pending Q3 confirmation; forecloses the plugin-side variant of D1.)
- 2026-12-15 plan: matrix row 1's dead-verdict precedence, the never-spawn-replacement law, the liveness floor, and the t14-frozen `pipeline_cap` paragraph stay byte-intact; the edit touches the counting sentence only. Alternative rejected: rewording adjacent paragraphs — the ruling is budget counting only.
- 2026-12-15 plan: one chunk (C01) — source edit, regenerated mirror, and the pinning test arm land in one commit; K3 reads both homes, so parity forces them together. Alternative rejected: splitting doctrine and test arms — a mirror that regenerates without its pin reddens K3 mid-flight.
- 2026-12-15 coord (from agent-dev-pr C01 RESULT): plugin no-change verdict VERIFIED, not assumed — `reconcile.ts` `scope:running` (`!rowTerminal(row)`, :633) and `rowTerminal` (:96-103) are registry-row terminality only, neither is N; `overflowCounts.runningCount` (:382) is the diagnostic flat count; `awaitingCount` keys on parked-Form presence, not membership; reconcile.ts:651-657 confirms zero board reads on the read path; no `awaiting-answers.jsonl`/`AWAITING_FILE` reference exists in reconcile.ts (Q3 confirmed); `git diff` 0 bytes under `.opencode/plugin/**`. `registry.ts:364`/`:379` describe exactly that predicate.

## Deferred
- (none)
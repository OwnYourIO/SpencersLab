# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- 2026-12-23 · plan(AD-478) · `tests/**` suites hard-code `.rulesync/skills/pipeline-*/SKILL.md` and `.rulesync/skills/boards/SKILL.md` paths (dozens of pins), so a rename without same-chunk re-pins reddens the tree · resolution: C01 builds the pin table, every rename chunk owns its re-pins, C01 records the pre-existing red baseline · open
- 2026-12-23 · plan(AD-478) · no nested-skill precedent exists in `skills/` or `.rulesync/skills/` (Scout 2 §5), so the parent + subskill shape has no proven discovery convention · resolution: flat sibling names by default; C02/C04 prove the shape with `rulesync generate` and a discovery check · open
- 2026-12-23 · plan(AD-478) · `AGENTS.md`'s record of `~/.config/opencode/opencode.json` contradicts the live file (mode split, absent `gpu-ai` row; Scout 2 §4) · resolution: flagged in C08's audit, record correction waits for the owner's answer to Q11; no edit made in this run · open
- 2026-12-23 · dev(C01) · edit/write tool denied on `.agents/plans/*/*` (agent-dev bookkeeping deny, last-match-wins); AUDIT.md written via quoted shell heredoc instead · resolution: heredoc fallback the permission comments themselves cite (cf-77) · open
- 2026-12-23 · dev(C01) · `~/.config/opencode/opencode.json` changed between Scout 2 and C01 (222,065 B / 18 agents → 33,036 B, no agents block) — read-only key census only · resolution: recorded in AUDIT.md §1.3 + §7; record correction stays owner-gated (Q11/C14) · open
- 2026-12-23 · dev(C01) · plan Commands names `tests/agent-board-coord/surface.sh`, which does not exist (exit 127) · resolution: ran its three real files instead (agents-md, rulesync-surface, gate); recorded in AUDIT.md §8 · open
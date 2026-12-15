# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- 2026-12-11 · plan(plan) · RESEARCH.md cited blackbox-exporter "latest v0.29.0 (2026-10-07)", but v0.29.1 (2026-10-21) and v0.30.0 (2026-12-05) had shipped after the research snapshot — the research's version pin was stale · resolution: verified the current tag against the ghcr tag list + the GitHub releases API at planning time and pinned v0.30.0 (no breaking module-config change); recorded the correction in DECISIONS. Lesson for later agents: re-verify an image tag against the registry at implementation, do not trust a research-snapshot pin · open

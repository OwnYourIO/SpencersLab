# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- 2026-12-11 · agent-explore · `readonly-gpu-kubernetes resources_list` returns flattened rows (Name/Ready/Images), not the k8s object shape — first parses threw · resolution: parse the flattened rows; also the machine-global `opencode.json` is JSONC (comment-strip before json parse) and carries NO gpu-ai row at all (launch-brief assumption corrected in EXPLORE §8) · fixed
- 2026-12-11 · agent-research (R2) · a batched background curl lost one tarball to the session-tmp sweep between calls; the shell tool's timeout param reads milliseconds · resolution: fetch + extract inside ONE shell call; pass ms values · fixed

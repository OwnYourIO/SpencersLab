# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-19 · deploy(plan) · remote branch lagged local head at watcher launch (coord launched the watcher pre-push) — no CI could run on the head sha · resolution: watcher fast-forwarded the ticket branch (6698eab..c186856, ff only, ticket branch), verified via ls-remote · fixed
- 2026-12-19 · deploy(plan) · CI quality-gate RED (aislop security x2 on pre-existing ExternalSecret template key-names) does not reproduce locally — identical aislop@0.20.0 ci --changes on identical content exits 0 · resolution: owner ruled Q3 — managed config-level exclusion applied (C02: .aislop/config.yml exclude: charts/*/templates/secret-*.yaml, security engine untouched); CI re-read on the post-push head is the remaining evidence leg · fixed

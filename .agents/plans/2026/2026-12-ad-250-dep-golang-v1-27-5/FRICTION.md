# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-16 · test(C01,C02) · global-renovate test_package_rules takes dep fields as top-level params, not a deps array — first call returned matchedRuleCount 0 with missing-input-field unevaluatables · resolution: refactored the call with flat top-level fields, matched on retry (same class as the AD-229 record — the skill's reference should name the flat shape) · fixed
- 2026-12-16 · test(C02) · the plan's grounded-facts enumeration missed two count-pin surfaces beyond the named five (chart-yaml-legs k11 census 9→10, github-runners-hold-rule T3 41→42); without them the wave leaves suites red · resolution: both re-pinned per pair-whole law; T2's adjacency conflict surfaced and routed to coord — resolved by DECISIONS coord entry (index 39, T2 byte-intact) · fixed

# C02 tests — renovate.json rule-extension assertions (agent-test wrote; review runs)

Validation is assertions + recorded tool evidence, NOT helm/pytest (plan Commands: the repo's helm
gates do not apply). Run all commands from the worktree root. The rule under test is the ONE
`changelogUrl: https://github.com/nodejs/node/releases` rule (pre-edit: `renovate.json:600-606`).

## T1 — rule shape matches AC1 exactly (python assertion)

```sh
python3 - <<'PY'
import json
cfg = json.load(open('renovate.json'))
rules = [r for r in cfg['packageRules']
         if r.get('changelogUrl') == 'https://github.com/nodejs/node/releases']
assert len(rules) == 1, f'expected exactly one node changelogUrl rule, found {len(rules)}'
r = rules[0]
# AC1: both package forms listed — bare `node` (PR #3) and the qualified form (cf-224's PR #91)
assert set(r['matchPackageNames']) == {'docker.io/library/node', 'node'}, r['matchPackageNames']
# AC1: the npm-`node` guard is present (a hypothetical npm package named `node` must not match)
assert r.get('matchDatasources') == ['docker'], r.get('matchDatasources')
# AC1: existing description text otherwise unchanged + the added AD-277 bare-form clause
assert 'link-only is the honest ceiling' in r['description'], r['description']
assert 'AD-277' in r['description'], r['description']
# AC1/Notes: the rule stays link-only — no sourceUrl added
assert 'sourceUrl' not in r, r.get('sourceUrl')
# Chunk task: sourceUrl-less key order (matchDatasources/matchPackageNames first, changelogUrl last)
assert list(r.keys()) == ['description', 'matchDatasources', 'matchPackageNames', 'changelogUrl'], list(r.keys())
print('T1 ok')
PY
```

## T2 — packageRules count is still 41 (AC2; mirrors the suite's t8 pin)

```sh
python3 -c "import json; assert len(json.load(open('renovate.json'))['packageRules']) == 41, 'count moved'; print('T2 ok')"
bash tests/services/forgejo-renovate.sh   # t8 leg green — in-place edit, no count re-pin (AD-214 pair-whole)
```

## T3 — recorded `global-renovate` evidence (AC3)

Dev/review RUN steps on the inline `configContent` (AD-214 C04 discipline: isolated filesystem,
no `configPath`). Paste the actual outputs here; review re-runs both calls.

### test_package_rules — three probes

| probe | expected | recorded output |
|-------|----------|-----------------|
| packageName `node`, datasource `docker` (PR #3's bare form) | MATCHES the node rule | _(paste)_ |
| packageName `docker.io/library/node`, datasource `docker` | MATCHES the node rule | _(paste)_ |
| packageName `node`, datasource `npm` (the guard hypothetical) | does NOT match the node rule | _(paste)_ |

### validate_config

- result: _(paste — must be clean)_

## T4 — repo greps (plan Commands; must hold after the C02 edit)

| # | AC | Command | Expected |
|---|----|---------|----------|
| T4a | AC1 | `grep -c '"docker.io/library/node"' renovate.json` | `1` — the qualified form is still listed (in-place extension, not a replacement) |
| T4b | plan | `grep -rn 28147155 containers/ tests/ services/` | hits ONLY `containers/renovate-mcp/Dockerfile:21` — C02 touches no digest pin, nothing in tests re-pins |
| T4c | AC4 | `git diff --stat <C02-commit>^..<C02-commit>` | touches `renovate.json` ONLY |
| T4d | AC5/plan | `git status --porcelain` at end of the wave | only ticket-folder paths + `renovate.json`; zero edits outside those |

## Baseline state at test-write time (2026-12-16)

- T1 red: `matchPackageNames` lacks bare `node`, `matchDatasources` absent, description lacks the
  AD-277 clause — expected; these are C02 dev's output.
- T2 green now: count is 41 and `bash tests/services/forgejo-renovate.sh` passed in full
  (10 ok, t8's pin reads 41) at test-write time — the assertion's job is to keep it green after
  the edit.
- T3 not run: needs the edited config; `test_package_rules` on the PRE-edit rule already measured
  bare `node` as unmatched (RESEARCH.md Round 1 finding 4) — that red is the gap C02 closes.
- T4a pass now (rule exists); T4b pass now (single Dockerfile pin); T4c/T4d pending C02's commit.
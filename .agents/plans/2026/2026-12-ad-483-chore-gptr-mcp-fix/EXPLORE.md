# EXPLORE — AD-483 (ad-483-chore-gptr-mcp-fix), leg 2 only

Read-only scout, branch `ad-483-chore-gptr-mcp-fix` (verified with
`git branch --show-current`; not `main`, so this file is written in-tree).
Base carries leg 1, commit `5e3bba7e9` ("chore(gptr-mcp): drop the pinned
timeout object so execution inherits the 12h default") — not re-done here.
Leg 2 to plan: repin `services/dev/prod/values.yaml` gptr-mcp
`FAST_LLM`/`SMART_LLM`/`STRATEGIC_LLM` per owner ruling (FAST = Small,
SMART = Medium, STRATEGIC = Medium, the ai-router tier aliases) and align
the t1 expectations in `tests/services/ad-388-gptr-mcp.sh` to the same ruling.

## 1. `.opencode/opencode.jsonc` — `dev-gptr-mcp` as it stands

Evidence: `.opencode/opencode.jsonc:86-95`, plus `git show 5e3bba7e9`
(diff removed exactly the 5-line `timeout` object).

```jsonc
// GPT Researcher's first-party MCP server (AD-388 C03) — agent-driven research
// against the ai-router tiers + lab SearXNG; the key rides the server
// side (hivetools secrets[]), like the rest of the credential-free dev
// fleet, so this entry carries no oauth/headers keys (dev-searxng
// shape).
"dev-gptr-mcp": {
  "type": "remote",
  "url": "https://mcp.dev.scifi.farm/gptr-mcp/mcp",
  "disabled": false
},
```

- **Timeout object: gone** (leg 1 landed). The entry is now the only
  `mcp.servers` entry with no `timeout` block: every sibling
  (`readonly-dev-kubernetes`, `admin-dev-kubernetes`, `dev-playwright`,
  `dev-renovate`, `dev-searxng`, `dev-boards`, both `*-wuulf-budget`,
  `gpu-ai-mcp`, all three forgejo entries) still carries
  `"timeout": {"catalog": 60000, "execution": 60000}`. Execution now
  inherits OpenCode's 12 h default; commit message notes the catalog
  falls to the 30 s default.
- No `oauth`/`headers` keys — credential-free dev-fleet shape, key is
  server-side.
- Sibling entries are the dev fleet on `https://mcp.dev.scifi.farm/<name>/mcp`
  (`dev-playwright`, `dev-renovate`, `dev-searxng`, `dev-boards`,
  `dev-forgejo`), plus the wuulf/gpu-ai-mcp/forgejo entries above.
  Nothing in leg 2 touches this file.

## 2. `tests/services/ad-388-gptr-mcp.sh` — t1 and t2 verbatim

Evidence: the whole file, read 2026-12-23; header AC trace at lines 2-28,
harness (path constants, `want` filter, helm discovery) at lines 33-66.
`DEV_VALUES="services/dev/prod/values.yaml"`,
`HIVETOOLS_CHART="charts/hivetools"`, `OC_CFG=".opencode/opencode.jsonc"`.
Usage: `bash tests/services/ad-388-gptr-mcp.sh [t1] [t2] ...` (no args = all).

### t1 — full leg, verbatim (lines 70-169)

t1 copies `charts/hivetools` to a `/tmp` workdir, runs `helm dependency
update` (OCI deps; registry-unreachable is **skip-with-warning**, not a
failure), builds a fixture lifting `hivetools.mcp` from
`services/dev/prod/values.yaml` to the chart root (the production lift
shape; wrapping as `{"hivetools": ...}` renders zero servers), then
`helm template dev <copy> -f fixture.yaml` and asserts on the rendered
`MCPServer mcp-gptr-mcp`:

```python
docs = [d for d in yaml.safe_load_all(open(os.environ["HIVETOOLS_RENDER"])) if d]
servers = [d for d in docs
           if d.get("kind") == "MCPServer"
           and d["metadata"]["name"] == "mcp-gptr-mcp"]
if len(servers) != 1:
    sys.exit(f"FAIL: t1: expected exactly one MCPServer mcp-gptr-mcp; found {len(servers)}")
spec = servers[0]["spec"]
env = {e["name"]: e.get("value") for e in spec.get("env", [])}
bad = []
if spec.get("image") != "git.spencerslab.com/curatedforest/gptr-mcp:main":
    bad.append(f"image={spec.get('image')!r} (owner ruling 2026-12-19 option b: the forge registry literal)")
if spec.get("transport") != "streamable-http":
    bad.append(f"transport={spec.get('transport')!r}")
if spec.get("mcpPort") != 8000:
    bad.append(f"mcpPort={spec.get('mcpPort')!r}")
for name, want in (
    ("MCP_TRANSPORT", "streamable-http"),
    ("OPENAI_BASE_URL", "https://ai-router.spencerslab.com/v1"),
    ("FAST_LLM", "openai:qwen3.8-flash-next-radiance-tp1"),
    ("SMART_LLM", "openai:swift-qwen4-35b-radiance-tp2"),
    ("STRATEGIC_LLM", "openai:swift-qwen4-35b-radiance-tp2"),
    ("RETRIEVER", "searx"),
    ("SEARX_URL", "http://dev-searxng.default.svc.cluster.local:8080"),
):
    if env.get(name) != want:
        bad.append(f"env {name}={env.get(name)!r} want {want!r}")
# C04 repin (owner ruling 2026-12-19): EMBEDDING RETURNS as a clean
# provider:model token routed at the LiteLLM embedding row — the exact value
# join (openai:<litellm model_name>) is tests/services/ad-388-c04-embedding.sh
# t2's contract; here the shape plus the still-dropped HF_HOME are pinned.
if not re.fullmatch(r"openai:[A-Za-z0-9._-]+", str(env.get("EMBEDDING", ""))):
    bad.append(f"EMBEDDING={env.get('EMBEDDING')!r} — the C04 repin owes a clean openai:<model> value")
if "HF_HOME" in env:
    bad.append("env HF_HOME present — the embedding bake was dropped (owner ruling 2026-12-19)")
secrets = spec.get("secrets") or []
if not secrets:
    bad.append("secrets[] empty — the C01 key seat must wire OPENAI_API_KEY")
else:
    targets = [s.get("targetEnvName") for s in secrets]
    if "OPENAI_API_KEY" not in targets:
        bad.append(f"secrets[] targets {targets}; none is OPENAI_API_KEY")
ingress = [d for d in docs if d.get("kind") == "Ingress"
           and "mcp" in d["metadata"]["name"]]
found_path = False
for ing in ingress:
    for rule in ing["spec"].get("rules", []):
        for p in rule.get("http", {}).get("paths", []):
            if p.get("path") == "/gptr-mcp":
                found_path = True
                backend = p["backend"]["service"]
                if backend.get("name") != "mcp-mcp-gptr-mcp-proxy":
                    bad.append(f"ingress /gptr-mcp routes to {backend.get('name')!r}, "
                               "want mcp-mcp-gptr-mcp-proxy")
if not found_path:
    bad.append("no ingress path /gptr-mcp rendered")
if bad:
    sys.exit("FAIL: t1: " + "; ".join(bad))
print("ok: t1: MCPServer mcp-gptr-mcp renders with image/transport/port/env/secrets + ingress path (C03 AC1+AC2)")
```

**Staleness (the leg-2 needle):** t1 pins the *old* `-radiance-` served ids
(`openai:qwen3.8-flash-next-radiance-tp1`, `openai:swift-qwen4-35b-radiance-tp2`
×2). The current `values.yaml` already dropped the `radiance` word
(`openai:qwen3.8-flash-next-tp1` / `openai:swift-qwen4-35b-tp2` — see §3),
so **t1 fails today on all three model pins even before leg 2**. Leg 2
must rewrite these three tuples to the tier aliases (see §4):
`("FAST_LLM", "openai:Small")`, `("SMART_LLM", "openai:Medium")`,
`("STRATEGIC_LLM", "openai:Medium")`. Everything else in t1
(image/transport/port/OPENAI_BASE_URL/RETRIEVER/SEARX_URL/EMBEDDING shape/
HF_HOME absence/secrets/ingress) is unaffected by leg 2.

### t2 — full leg, verbatim (lines 171-205, post-leg-1)

```bash
# --- t2: client row in .opencode/opencode.jsonc (C03 AC3) ---------------------
if want t2; then
  grep -q '"dev-gptr-mcp"' "$OC_CFG" \
    || fail "t2: $OC_CFG carries no dev-gptr-mcp entry"
  grep -q 'https://mcp.dev.scifi.farm/gptr-mcp/mcp' "$OC_CFG" \
    || fail "t2: dev-gptr-mcp does not point at https://mcp.dev.scifi.farm/gptr-mcp/mcp"
  # Fleet remote-entry shape: type remote + the standard timeout pair on the
  # same entry (dev-searxng is the shape reference; grep the entry's block).
  python3 - "$OC_CFG" <<'PY'
  import re, sys
  text = open(sys.argv[1]).read()
  m = re.search(r'"dev-gptr-mcp"\s*:\s*\{', text)
  if not m:
      sys.exit("FAIL: t2: no dev-gptr-mcp object in the mcp.servers map")
  start = m.end() - 1
  depth = 0
  for i in range(start, len(text)):
      if text[i] == "{":
          depth += 1
      elif text[i] == "}":
          depth -= 1
          if depth == 0:
              block = text[start:i + 1]
              break
  else:
      sys.exit("FAIL: t2: dev-gptr-mcp block has unbalanced braces")
  for frag in ('"type": "remote"', '"disabled": false'):
      if frag not in block:
          sys.exit(f"FAIL: t2: dev-gptr-mcp entry lacks {frag} (fleet remote-entry shape)")
  if '"timeout"' in block:
      sys.exit("FAIL: t2: dev-gptr-mcp must NOT pin a timeout object - execution inherits OpenCode's 12 h default so deep_research can outlive the 60 s fleet pair")
  print("ok: t2: dev-gptr-mcp carries the fleet's exact remote-entry shape (C03 AC3)")
  PY
  checks=$((checks + 1))
fi
```

Note the stale comment at lines 177-178 ("the standard timeout pair …
dev-searxng is the shape reference") now contradicts the assertion below
it; leg 1 left it untouched. Leg 2 does not touch t2.

**Verified:** `bash tests/services/ad-388-gptr-mcp.sh t2` => `ok: t2 …`
`PASS: ad-388-gptr-mcp (1 checks)`, exit 0.

### Other legs (not leg 2)

- **t3** (lines 207-217): `npx --no-install rulesync generate --check`
  must be clean (skip if `npx` absent). Irrelevant to leg 2 (no rulesync
  sources change), but part of a full run.
- **t4** (lines 219-245): runs `tests/renovate/dockerfile-pins.sh` and
  fails only on failures beyond the documented 2026-12-19 baseline
  (`c2: new manager`, `c2: git-pin manager`, `g6: default leg B on
  gpt-researcher` filtered out). Skip if `node` absent. Irrelevant to
  leg 2 (no Dockerfile change).

## 3. `services/dev/prod/values.yaml` — gptr-mcp entry

Evidence: read lines 669-742; `services/dev/` contains only
`prod/values.yaml` (plus `templates/`, `Chart.yaml`). The entry is
`hivetools.mcp.gptr-mcp` at lines 678-742. Current env block, verbatim:

```yaml
      env:
        - name: MCP_TRANSPORT
          value: "streamable-http"
        - name: OPENAI_BASE_URL
          # Public ai-router front literal: service values are fleet config
          # and already carry cross-cluster host literals (the searxng
          # entry's own URL); the compose-from-domain law (AD-388 Q6)
          # scopes to charts/gpt-researcher, never the fleet entry.
          value: "https://ai-router.spencerslab.com/v1"
        # AD-382 tier anchors (charts/litellm): flash-TP1 = Fast, swift-TP2
        # = Smart; STRATEGIC shares SMART's model per the card. PARKED-lane
        # caveat (cf-205 C13): 429/502-class until the owner boots the
        # lanes; tolerated (AD-388 Q5).
        - name: FAST_LLM
          value: "openai:qwen3.8-flash-next-tp1"
        - name: SMART_LLM
          value: "openai:swift-qwen4-35b-tp2"
        - name: STRATEGIC_LLM
          value: "openai:swift-qwen4-35b-tp2"
        # AD-388 C04 (owner ruling 2026-12-19): retrieval embeddings ride the
        # LiteLLM embedding row (bare served-id model_name — colon-free so the
        # provider:model parse stays clean); the bake is dropped, HF_HOME stays
        # absent.
        - name: EMBEDDING
          value: "openai:qwen3-embedding-0.6b"
        - name: RETRIEVER
          value: "searx"
        - name: SEARX_URL
          value: "http://dev-searxng.default.svc.cluster.local:8080"
```

- The `radiance` word is already gone from the three pins (C20 rename-in-place);
  what remains stale is that they name raw lane ids (`qwen3.8-flash-next-tp1`,
  `swift-qwen4-35b-tp2`) instead of the AD-441 tier aliases. The comment
  block at lines 703-706 ("AD-382 tier anchors … flash-TP1 = Fast,
  swift-TP2 = Smart … PARKED-lane caveat (cf-205 C13)") describes the
  pre-AD-441 anchor scheme and must be reworded with the repin — the new
  pins address tier *groups*, not lanes.
- Surrounding entry (unchanged by leg 2): `enabled: true`,
  `image: git.spencerslab.com/curatedforest/gptr-mcp:main`,
  `transport: streamable-http`, `mcpPort: 8000`, resources 1 CPU/2 Gi
  limit, 250m/1 Gi request, `secrets:` wiring `OPENAI_API_KEY` via
  `gpt-researcher-llm-key`, `podTemplateSpec` (runAsUser/Group 65532,
  non-root, drop ALL, `imagePullPolicy: Always`).
- **custom-values/: no override touches this entry.** `custom-values/dev/prod-values.yaml`
  lines 142-150 define only `hivetools.bitwardenIds.mcp-sso` (UUID) and
  `hivetools.keycloak.realm` — no `hivetools.mcp`, no `gptr-mcp`, no env
  keys. Repo-wide grep for `gptr-mcp` in `custom-values/` hits only
  generic `hivetools:` SSO comments. So the three values above are the
  single source of truth for the deployed env.

## 4. `charts/litellm` — exact spelling of the Small/Medium tier picks

Evidence: `charts/litellm/values.yaml` `config.model_list` (lines 388-443)
and `charts/litellm/tests/golden/config.yaml` (lines 106, 124, 141, 158 —
same `model_name` bytes), cross-checked with the `gpu-ai` roster in
`.opencode/opencode.jsonc`.

- **`Small` — exactly one row**, `values.yaml:388`:
  `model_name: Small`, backend `hosted_vllm/swift-qwen4-35b-tp1`
  (`http://gpu-radiance-swift-tp1…:8000/v1`), `max_input_tokens: 1048576`.
- **`Medium` — exactly three rows** (failover group, `order` inside
  `litellm_params`): `:405` `order: 1`, `hosted_vllm/muse-glimmer-30b-i4r`,
  `model_info.id: medium-glimmer-q4-tp2`, 1048576; `:418` `order: 2`,
  `hosted_vllm/swift-flash-tp2`, id `medium-swift-flash-tp2`, 524288;
  `:431` `order: 3`, `hosted_vllm/qwen3.8-flash-next-tp2`, id
  `medium-flash-tp2`, 524288. A client addressing `Medium` gets the
  lowest-`order` member present (glimmer first).
- **No `Fast`/`Smart` rows and no alias for them.** `grep 'model_name:
  (Fast|Smart)' charts/litellm` = zero hits; `router_settings.model_group_alias`
  (`values.yaml:339-373`) holds only the 4 trio keys
  (`qwen3.8-flash-next-tp1 → lane:flash-tp1-524k`, …-tp2, `swift-qwen4-35b-tp1/tp2`).
  `Fast`/`Smart` were renamed to `Small`/`Medium` in AD-441 (chunk C01:
  "Rename the `Fast` tier row to `Small` … Replace the single `Smart` row
  with three `model_name: Medium` entries").
- **`gpu-ai` roster agrees**: `.opencode/opencode.jsonc:277-286`
  `"Small": {"modelID": "Small", …}` and `"Medium": {"modelID": "Medium", …}`
  (bare names, AD-441 C03 tier picks), fronted by `baseURL:
  https://ai-router.spencerslab.com/v1` (line 232). The old `Fast`/`Smart`
  picks still sit at lines 472-481 (client-side catalog only; no litellm
  row answers them).

**Exact literal the values.yaml pins should carry** — house form is
`openai:<model_name>` (provider:model split; the `openai` provider
honours the entry's `OPENAI_BASE_URL` = the ai-router front). Proven by
the already-landed embedding repin: `EMBEDDING: "openai:qwen3-embedding-0.6b"`
(§3) joins litellm `model_name: qwen3-embedding-0.6b` (`values.yaml:681`,
backend `openai/qwen3-embedding-0.6b`), mechanically graded by
`tests/services/ad-388-c04-embedding.sh` t2
(`emb != f"openai:{name}"` → fail). Tier names are colon-free, so the
split stays clean (the law stated in the C04 comment at §3 lines 713-716
and in `charts/litellm/values.yaml:675-680`).

```yaml
- name: FAST_LLM
  value: "openai:Small"
- name: SMART_LLM
  value: "openai:Medium"
- name: STRATEGIC_LLM
  value: "openai:Medium"
```

## 5. Sibling consumer pins of the same tier aliases

Repo-wide grep for `FAST_LLM|SMART_LLM|STRATEGIC_LLM` and `openai:(Small|Medium|Fast|Smart)`
(non-plan sources only):

| Location | Pin | Status |
|---|---|---|
| `services/dev/prod/values.yaml:707-712` | `openai:qwen3.8-flash-next-tp1` / `openai:swift-qwen4-35b-tp2` ×2 | **The leg-2 target** (§3) |
| `tests/services/ad-388-gptr-mcp.sh:125-127` | same `-radiance-` ids (stale) | **The leg-2 test needle** (§2) |
| `charts/gpt-researcher/values.yaml:87-89` | `openai:Fast` / `openai:Smart` / `openai:Smart` | House spelling precedent (`openai:<tier>`), **but stale vs the current litellm chart**: no `Fast`/`Smart` model_list rows exist since the AD-441 rename (§4). Graded by `charts/gpt-researcher/tests/test_render.py:36-37,213-215` (`FAST_LLM = "openai:Fast"`, …). **Out of leg-2 scope as handed** — flag, don't silently expand. |
| `charts/gpt-researcher/values.yaml:71-86` | comment block naming the AD-382 anchors + AD-437 C20 rider | Historical; its `openai:Fast`/`Smart` retarget rationale pre-dates the Small/Medium rename |
| `.opencode/opencode.jsonc:277-296, 472-481` | `gpu-ai/Small`, `gpu-ai/Medium` (and legacy `Fast`, `Smart`) picks | Client-side roster only; confirms bare-name spelling (§4) |
| `charts/minuspod/values.yaml` (`OPENAI_MODEL: qwen3.8-flash-next-tp2`) | raw served id via `model_group_alias` | Not a tier-alias consumer; graded by `tests/services/ad-437-consumers.sh` AC4 — untouched by leg 2 |

No `openai:Small` / `openai:Medium` occurrence exists anywhere in the repo
yet — leg 2 introduces the first two. `ai-router` consumers generally:
`OPENAI_BASE_URL: https://ai-router.spencerslab.com/v1` in §3 and
`gpu-ai` baseURL (`:232`) only.

## 6. Validation commands available for this change

- **Primary gate**: `bash tests/services/ad-388-gptr-mcp.sh` (or the
  filtered form `… t1 t2`). Requirements, from the script itself:
  `python3` + PyYAML (present: PyYAML 6.0.3), `helm` — discovered via
  `$HELM_BIN`, else `command -v helm`, else `$HOME/.local/bin/helm`
  (**present** at `/home/coder/.local/bin/helm`; not on PATH in a bare
  shell, so export `PATH=$HOME/.local/bin:$PATH` first, per AGENTS.md).
  t1 needs network reach to the OCI registry for `helm dependency
  update` on a `/tmp` copy of `charts/hivetools`; unreachable →
  **skip-with-warning** (exit still passes on other legs), never a
  cluster. No env vars, no cluster access, no credentials needed by any
  leg; the worktree is never written (render fixture lives in the
  mktemp dir). t2 verified green on this branch (see §2).
- **Sibling guard** (untouched by leg 2, still worth a run):
  `bash tests/services/ad-388-c04-embedding.sh` — pure YAML parse of
  `charts/litellm/values.yaml` + `services/dev/prod/values.yaml` +
  `charts/gpt-researcher/values.yaml`; pins `EMBEDDING` join and that
  the backend chart stays untouched.
- **Full-run extras**: t3 = `npx --no-install rulesync generate --check`
  (skip if npx absent); t4 = `tests/renovate/dockerfile-pins.sh` under
  the documented 2026-12-19 baseline filter (skip if node absent).
- **No YAML-lint path exists**: no `.yamllint*` in the repo root, no
  `yamllint` in any `.forgejo/` workflow; YAML sanity is via the
  PyYAML parses inside these scripts (and `helm template` in t1).
  `helm lint`/`helm template` for `charts/litellm` only matter if the
  chart itself changes — it does not in leg 2.
- Companion (not needed for leg 2): `charts/litellm/tests/*.py` run
  per-directory with pytest (helm-guarded tests mass-skip if helm is
  off PATH).

## Open questions for the plan

1. `charts/gpt-researcher/values.yaml:87-89` pins `openai:Fast`/`Smart`
   against a litellm chart that no longer serves those names (§4-5).
   Is that a separate follow-up card, or does leg 2 fold it in? As
   handed, leg 2 is gptr-mcp only — this scout flags, does not expand.
2. The t2 comment at `tests/services/ad-388-gptr-mcp.sh:177-178`
   still describes the old "standard timeout pair" shape. Cosmetic;
   plan may tidy it in the same touch or leave it.
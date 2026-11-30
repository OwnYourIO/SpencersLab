# P2 — Config-vocabulary archaeologist

- 2.x contract (GUIDE.md @ main/2.4.1, §2): "Radiance takes a single YAML file …
  **Pre-2.0 CLI flags are rejected with their YAML equivalent**; use
  `rad-yaml <flags> > radiance.yaml` to convert them." v2.0 GUIDE §4: "Before 2.0 the server
  took these settings as command-line flags **of the same names** (`--max-num-seqs 8` is
  `max-num-seqs: 8`; … `--served-model-name` is the entry's name). Started with such a command
  line, it refuses and prints the equivalent file."
- So the conversion law: same key names, delivered via YAML; scope moves some knobs to sections
  (`memory.gpu-headroom-mib`, `server.host/port`, `scheduler.*`).
- 2.x per-model key table (main GUIDE): `model`, `tp`, `tp-wire` (exact|wht6, gated by
  `tp-wire-min-kb`), `max-model-len`, `max-num-seqs` (default 32 — 1.17-era default was 256 per
  the chart's own comment), `max-num-batched-tokens` (8192), `kv-cache-dtype`
  (bf16|i8|i6r|i4r|fp8), `state-cache-dtype`, `placement` (auto|vram|expert_tiered),
  `host-pool-mib` ("**Total** pinned host RAM … split evenly across ranks" — 2.0 changelog
  changed semantics to per-model-total), `weights-disk-tier`, `vision-tower-placement`,
  `num-speculative-tokens`, `draft-window`, `draft-coupling`, `spec-ngram`/`spec-ngram-max`,
  `prefix-cache-mib`, `checkpoint-interval`, `kv-resident`/`kv-host-tokens`, `rope-scaling`
  (YaRN), `override-chat-template`, `chat-template-kwargs`, `lora…`, `control-vector`,
  `weight-sidecar`, `expert-profile`/`expert-pin-top`, `expert-split`, samplers, debug keys.
  `ngram-placement` + `embedding-placement` are documented YAML keys (v2.0 GUIDE §4 examples;
  DOCKER.md uses `ngram-placement: ram`).
- v1.17.0 GUIDE (tag-pinned, 294 KB): every chart spine/arm flag exists as a CLI flag of the
  same name (--model, --served-model-name, --port, --host, --max-num-seqs, --kv-cache-dtype,
  --tp, --max-model-len, --tp-wire, --host-pool-mib, --gpu-headroom-mib, --kv-resident,
  --prefix-cache-mib, --placement, --ngram-placement (vram|ram|disk, auto default),
  --num-speculative-tokens, --max-num-batched-tokens, --checkpoint-interval);
  `--tensor-parallel` long form does NOT appear in the 1.17 GUIDE (flag is `--tp`).
- Entry naming: 2.x `models.<id>:` — the map key is the served model id; `aliases:` adds ids.
- Server surface unchanged where the repo leans on it: `GET /health` and `GET /metrics`
  (Prometheus) persist (GUIDE §4 endpoints table); api-key optional (`api-key-env`), keyless
  serving remains possible.
- DOCKER.md @ main: image entrypoint is `radiance`, "which reads its settings from a YAML file
  named by --config"; tools incl. `rad-yaml` on PATH; compose fleet = tp{1,2,4}.yaml + paired
  `tp*.radiance.yaml` (placed at /etc/radiance/radiance.yaml), io_uring needs unconfined-ish
  seccomp for the n-gram disk tier (chart already runs seccomp Unconfined).
- Reference 2.x fleet profile (tp2.radiance.yaml): flashnext `tp:2, tp-wire: wht6,
  max-num-seqs: 8, max-model-len: 200000, placement: expert_tiered, host-pool-mib: 16384
  ("16 GiB in all, 8 GiB a rank"), kv-cache-dtype: i8, prefix-cache-mib: 4096,
  num-speculative-tokens: 3, max-num-batched-tokens: 2048` — the same knob family the fn lane
  env carries; the chart's env channels can survive as YAML renderers.

Sources: p2.sources.tsv

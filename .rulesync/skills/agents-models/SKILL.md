---
name: agents-models
description: Model routing contract — tier picks only (gpu-ai/Small, Medium, Large, Experiment), role defaults, launch and confirmation rules, board routing dropdown resolution, the serving-class lane table, discovery-first procedure, and the voice stack. MUST-loaded by the coord variants; never auto-selected.
targets: ["*"]
disable-model-invocation: true
metadata:
  opencode/autoinvoke: "false"
---

# Models for subagents — tier picks, not ids

## Call law

- **Callers name a tier pick, never a served id.** A launcher names
  `gpu-ai/Small`, `gpu-ai/Medium`, `gpu-ai/Large` or `gpu-ai/Experiment`,
  or names nothing and inherits. Only the owner, editing a client
  config, writes an id literal.
- **Blank means inherit.** Pass no `model`; the child inherits the
  session's model and the provider config decides the serving lane.
- **Address the bare pick name against the `gpu-ai` provider** —
  `gpu-ai/<Pick>`. An effort variant rides the pick as a client
  variant, never as a separate pick or an id.
- **Resolution is front-side, never from memory.** The pick is the
  call; the ai-router front's config maps it to its lane or `order`
  group. Fail loud: report a failure, never launch a remembered or
  guessed id and never substitute a "similar" one.
- A model id is a property of a peer, not of the fleet. Never infer a
  sibling's id from a rename observed elsewhere.

> **Site facts, read live.** Hosts named below as
> `<ai-router-front-host>` or `<llama-swap-host>` are site facts, read
> live from the control-card `site-facts:` block via the `boards`
> pointer contract; the `card-runner` plugin defaults are the
> last-resort fallback. No host is hard-coded in this file.

## Tier picks

| Tier pick | What it is |
|---|---|
| `gpu-ai/Small` | `lane:swift-tp1-1m` (`swift-qwen4-35b-tp1`), 1048576 |
| `gpu-ai/Medium` | Four-member `order` failover group: `order: 1` glimmer-q4 (`muse-glimmer-30b-i4r`, 1048576), `order: 2` swift-flash-tp2 (524288), `order: 3` flash-tp2 (`qwen3.8-flash-next-tp2`, 524288), `order: 4` glimmer-spellbreak (`muse-glimmer-30b-spellbreak`, 1048576). Only glimmer-q4 is up (replicas 1); the failover members rest at replicas 0. |
| `gpu-ai/Large` | Placeholder — `openrouter/qwen/qwen3.8-2.4t-a95b`, inert until the owner wires the OpenRouter secret. No window and no `reasoning_effort` byte ships before a probe. |
| `gpu-ai/Experiment` | `order: 1` bare glimmer-q8 (`muse-glimmer-30b-i8`, 1048576) + `order: 2` `openrouter/qwen/qwen3.8-27b` placeholder, likewise inert without the OpenRouter secret. |

Pick Small for speed and full 1M context; pick Medium for depth.
Lane rows (`lane:...`) are router-internal serving slots behind the
front — a client surface is the tier picks only, never a lane row.

### Router surface outside the agent picks (2026-12-30, AD-537 D-P2)

Beside the tier picks the ai-router front serves three rows no agent
may name: the `Small Uncensored` and `Medium Uncensored` groups and
the lane row `lane:swift-spellbreak-tp2-1m`. The lane row and `Small
Uncensored` ride the Spellbreak-adapted Swift serve — wire byte
`swift-qwen4-35b-tp2:spellbreak`, the engine's child-card name for
the PEFT adapter loaded on the `swift-tp2` pod. `Medium Uncensored`
rides the glimmer-spellbreak serve, the same backend as the `Medium`
order-4 seat above. The set is owner/human-facing only by the AD-537
plan decision D-P2: not tier picks, not Model Map or `Model: <role>`
words, no row in the table above, and no `gpu-ai` catalog row — a
launch naming one is an uncataloged pick and fails loud under the
call law. Agent exposure is an owner ruling; the cluster probes that
would inform it have not run — both lanes are parked and the colon
byte has no litellm pass-through proof yet.

## Role defaults

| Role | Default pick |
|---|---|
| `agent-coord` (coord family) | `gpu-ai/Medium` |
| `agent-plan` | `gpu-ai/Medium` (planning lane) |
| Final whole-plan review (`agent-review`, review-full) | `gpu-ai/Medium` (planning lane) |
| `agent-fuser` | `gpu-ai/Medium` (planning lane — its deliverable is a fusion plan) |
| `agent-board` | `gpu-ai/Small` — Easy `Small`, Hard `Medium` |
| `agent-explore`, `agent-research`, `agent-dev`, `agent-review` (review-chunk, review-dependency), `agent-deploy` | Inherit, unless a card dropdown says otherwise (Board routing dropdowns below) |
| `agent-card-reconcile` | Runner lane — the loop frontmatter `model:` literal in `.agents/loops/card-reconcile.md`, owner-gated; agents never edit it |

## Launch rules

- **Blank Model(s) → pass NO `model`.** The child inherits the
  session's model — the resolver is the provider config, not this
  file — and the RESULT line says "inherited" (plus what the session
  record shows).
- **Explicit pick → confirm it through discovery first** (Discovery-first
  procedure below). If resolution cannot be confirmed, fall back to
  inherit and say so — inheritance is the safe shape; a guessed id is
  not.
- **Set the model explicitly on every subagent launch** — the
  coordinator sets the role's pick from Role defaults, unless the
  launch was explicitly asked to pass the coord's own model through
  (inherit) or the user directed otherwise. Kickoff choices
  (`agents-kickoff`) override the defaults for the run. The final
  whole-plan review runs on the planning lane, `gpu-ai/Medium`, not
  the code tier.
- **Provider posture:** `gpu-ai` is the default provider; it
  addresses the ai-router front. `gpu-llama` addresses the
  llama-swap host, keyless — the same id string under the two
  providers means two different fronts, so name the provider with
  the id. `openrouter` is the explicit-choice provider and the
  fallback when the local pick is unavailable or the user asks for a
  hosted model; a run that falls back says so in RESULT instead of
  silently switching.
- **Spawned runs:** a session the reconciler spawns runs on the same
  model the reconciler itself runs on — the spawn takes the runner's
  lane and does not re-resolve the picker mapping. The spawn brief
  states it, and the `boards` spawn contract checks every spawn
  answer's `model` against the brief's value.

## Post-launch confirmation

After each launch, the coordinator reads one field:
`opencode api get /api/session/<child>` → `data.model.id` equals
the pick it launched, or records `inherited`. A model mismatch is
recorded and REPORTED — never silently re-launched on a "known-good"
literal. A step that produced nothing is FAILED, not pending — a
failure to report, never a result to wait on.

## Discovery-first procedure

1. **Ask the catalog.** The authority order is fixed: the live
   provider `/v1/models` probe outranks the declared catalog
   (`opencode models`, `.opencode/opencode.jsonc`) and prose —
   never memory. For an unattended run, the catalog read its grant
   allows is the session record: `GET /api/session/$OPENCODE_SESSION_ID`
   (via `opencode api get`) → `data.model.{providerID,id,variant}` —
   the config layer resolved at spawn, valid for THIS pipeline
   model. An unattended run cannot probe the provider any other
   way — the `opencode models` enumeration and a curl of the
   provider `/v1/models` sit on the owner/interactive legs and are
   outside the unattended shell grant — so for a run the session
   record is the catalog, and only steps that ran are proof.
2. **Check the ceiling (context).** A peers proxy can advertise an
   id its engine refuses — advertising is not serving. Only a step
   that actually ran is proof: the llama-swap peer config
   (`limit`, per-model), the engine's own `n_ctx` line in its
   startup log, or one completed request that actually used the
   room. An unattended run cannot probe the provider for anything
   else — a window is proven only by a step that ran.
3. **Bind:** pick → launch. If resolution cannot be confirmed,
   inherit (pass no `model`) and say so in the RESULT — never
   invent an id, never force a dead pick to stay alive.

`limit.context` is **declared vs resolved**: the table figures are
DECLARED catalog values; the effective window resolves once at
kickoff from the catalog row of the RESOLVED id into
`kickoff.resolved_models.context`, with the drift note — a read that
reports a figure other than the row's declared value is reporting
something else (a default, an injected override, a trained base),
and the two disagreeing is a CONFIG BUG reported in RESULT (a drift
note), not headroom to plan on. The concrete case: the catalog row
declares `limit.context: 524288` while 262144 is only the pack's
**trained** base — the figure a stale or defaulted read returns,
extended to the declared value by the lane's YaRN ×2. Direction,
never to be inverted: the trained base is the smaller figure; the
declared catalog value is the served window. Do NOT hardcode either
number into a caller; read the pair at the session record.

Two `/api/model` traps, one line: `GET /api/model` needs BOTH
`?providerID=` and `?variant=` (missing variant → an empty `[]`
that reads as "not cataloged"), and it reports the model's `limit`
**after** injecting the global `limit.context` — never the
catalog's declared value. (Both legs sit behind owner/interactive
grants.)

## Kickoff picker mapping

This section is the card-less kickoff path only — the question a
plain `pipeline` run asks a human. A board run reads Board routing
dropdowns below instead.

The kickoff's model question is one multi-select over `Qwen Large` /
`Qwen Dense` / `Qwen Flash` / `Local (gpu-ai)`. Size order for
routing (largest → smallest):

1. `qwen/qwen3.8-2.4t-a95b` (Qwen Large)
2. `qwen/qwen3.8-27b` (Qwen Dense)
3. `qwen/qwen3.8-flash` (Qwen Flash)

- One model checked → both tiers. Several checked → largest checked
  = planning tier, smallest checked = code tier, anything between is
  unused.
- `Qwen Dense` checked without `Local` → the hosted dense route
  (picker row 2 above).
- `Qwen Flash` + `Local` checked together → the fleet-default lane,
  `gpu-ai/qwen3.8-flash-next-tp2`. There is no plain-flash local
  route.
- Only `Local` checked, no model → **pass no `model`** and let the
  provider config's peer priority decide.
- NO item checked at all (a blank Model(s) answer) → **inherit for
  both tiers — pass no `model`**. The class table below still
  applies as the class lane for the spawned roles when a `Model Map`
  or `Model: <role>` dropdown lands a class there.

## Board routing dropdowns

The AI-Dev board carries drop-down custom fields whose values route
a run. Their names and option lists are DATA in
`scripts/provision-board.py`'s `CUSTOM_FIELD_SPEC` — cited here,
never duplicated. Which intake input is consulted first is the
`boards` skill's precedence law; what a winning input resolves to
is this section's.

**Precedence.** Model routing: the dropdowns when populated win
first — `Model Map` plus the nine `Model: <role>` cells; else the
checked Model(s) checklist; else no name at all, and the run takes
the inherited session model under the inherit law above. Provider:
the card's `Provider:` label routes the provider; else assume
`Provider: Local` — an unlabeled card is a default, never a
question.

### Word → pick

`Model Map` and every `Model: <role>` cell read the same word
mapping, with the role exceptions noted:

| Word | Pick |
|---|---|
| `Default` / blank | The role's default (Role defaults above); inherit for roles with no default pick |
| `Easy` | `gpu-ai/Small` |
| `Fast` | `gpu-ai/Small` — except `plan` and `review-full`, where it reads as `Default` (planning lane, `gpu-ai/Medium`) |
| `Hard` | `gpu-ai/Medium` |
| `Medium` | `gpu-ai/Medium` |
| `Low` / `High` / `Urgent` / `Interactive` | Pick unchanged — from the `Model Map` lane or the role default. The word rides as an effort variant and sets the serving class (Class-lane model table below) |
| `Skip` | No pick — removes the stage (below) |

**Model Map wins the lane.** A non-`Default` `Model Map` word sets
every role's pick. A per-role cell then rides as an effort variant
/ serving class only — never as a second pick. A `Model Map: Hard`
card whose `Model: review-chunk` cell reads `Urgent` therefore
launches `gpu-ai/Medium` and sends the Urgent word as that call's
effort variant: effort arrives, the pick does not move.

### The nine `Model: <role>` cells

| Cell | Role |
|---|---|
| `Model: coord` | The run's own brain — `gpu-ai/Medium`. Its `Skip` value is a reported no-op (the `boards` Stage map owns that adjudication). |
| `Model: explore` | `agent-explore` (scout) |
| `Model: research` | `agent-research` (commissioned round) |
| `Model: plan` | `agent-plan` — and the final whole-plan review's lane (`gpu-ai/Medium`) |
| `Model: test` | No live agent launches on it; the cell remains for stored cards only |
| `Model: code` | `agent-dev` (the chunk implementer) |
| `Model: review-chunk` | `agent-review` (chunk review) |
| `Model: review-full` | Final whole-plan review — planning lane, `gpu-ai/Medium` |
| `Model: deploy` | `agent-deploy` (deploy fixer under a checked `Deployment` stage) |

**`Skip` routes nothing and removes a stage.** `Skip` has no pick,
no lane and no model: it takes that role's STAGE out of the run,
which outranks a checked `Lifecycle` box, with the removal named in
the claim comment. The precedence lives in the `boards` Stage map —
the single stage authority — cited here, never restated.

## Class-lane model table

The single authority for the serving-class → tier mapping; `boards`
and `agents-kickoff` cite this table, never duplicate it. The class
word arrives from the `Model Map` + `Model: <role>` dropdowns only.

| Class input (dropdown word) | Tier (class) | Model row (ladder rung id — q27 ledger, BYTE-UNCHANGED) | Radiance `body.priority` — live lanes long-context / q435 | q27 ledger rung |
|---|---|---|---|---|
| `Model: <role>` = `Interactive` | 1 Interactive | `qwen3.8-27b-radiance-urgent` | 3 / 2 | 8 |
| `Model: <role>` = `Urgent` | 2 Urgent | `qwen3.8-27b-radiance-urgent` | 3 / 2 | 8 |
| `Model: <role>` = `High` | 3 High | `qwen3.8-27b-radiance-urgent` | 3 / 2 | 8 |
| blank / `Default` (or `Model Map: Default` with no tier word) | 4 Normal (default class) | `qwen3.8-27b-radiance` | 0 / 0 | 4 |
| `Model: <role>` = `Low` | 5 Low | `qwen3.8-27b-radiance-low` | 0 / 0 | 0 |
| background leg — no dropdown intake | background (not a tier) | `qwen3.8-27b-q4` (llama.cpp leg) | n/a | n/a |

The Model-row column carries the ladder RUNG ids — the canonical id
each queue rung is cataloged under — and never picks a run's model
family: model selection is the tier picks above (a board run's
tiers resolve there or inherit), and the ladder decides only where
the request queues on the gpu router (tiers 1–3 urgent, 4 default,
5 low, the llama.cpp background leg). The set-if-undefined floor
sits on `peers.radiance-q27.filters.setParams "priority?" = 4`, so
a client that sends no `priority` lands on the default rung — the
same rung the unset class selects.

Polarity is per-engine, and the value column belongs to the engine
it names: radiance is higher-wins, so the resolved row's
`body.priority` rides the 8/4/0 ladder urgent/default/low, 1:1.
The 1/5/9 numbers are the polarity of the vLLM lane (lower-wins) —
never port those numbers to radiance: urgent would sit near-idle
and low would take the preemption-proof top lane. The fleet-default
peer filter floor (`peers.radiance-long-context` setParams
`"priority?" = 0`) is set-if-undefined: non-priority clients land
in the default class, never outrank it, and a client-sent
`priority` still wins.

On the ai-router path the class is a front-config property, not a
client field: each pick carries its lane's rung in the front's
config (`litellm_params.extra_body: {priority: N}`, same
higher-wins rungs), a client-sent `body.priority` is consumed by
the proxy and not forwarded, and the client-side `body.priority`
trio wording does not apply. The table above stays the law for
the `gpu-llama` provider's picks on the llama-swap path.

## Voice stack — the Radiance fleet on the W7900

Final fleet shape: in the `radiance-swift-tp1` release on host
`gpu-radiance-swift-tp1`, swift is the pinned entry and ASR, embed-4B
and breeze are flex entries; ming is a flex entry on
`gpu-radiance-glimmer-q4-tp2`. Served ids: `qwen3-asr-1.7b`,
`ming3-tts-0.5b`, `breeze-tts-2` and `qwen3-embedding-4b`. LiteLLM
carries the `Listen` / `Speak` / `Embedding` groups beside the
bare rows — `Speak` is ming (`order: 1`) then breeze (`order: 2`),
so a `Speak` call gets ming first and breeze on failover.

**"Transcription" IS the streaming protocol.** Radiance's
`/v1/realtime` with `session.type: "transcription"` is the live,
chunked form: base64 or binary PCM16 mono (24 kHz default, resampled
server-side to the model's 16 kHz) via `input_audio_buffer.append`,
`delta` events while audio arrives, and a `completed` transcript per
committed turn. Whole-file upload is the separate
`POST /v1/audio/transcriptions` route. Never frame the two as
"whole-file vs chunked": in this protocol the chunked form is called
transcription.

**Realtime goes direct to Radiance — bypass the LiteLLM proxy.** The
client is Pipecat's `OpenAIRealtimeSTTService`
(`services/openai/stt.py`), pointed directly at the Radiance host:
`base_url="ws://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1/realtime"`,
`model="qwen3-asr-1.7b"`. The client appends `?intent=transcription`
to the URL; Radiance ignores it. Not `OpenAIRealtimeLLM` (the
conversation form, which expects `response.*` events) and not the
LiteLLM UI mic. Record both turn-detection shapes and decide neither:
client commit — Pipecat's default, `turn_detection: null` / `False`,
the client commits the buffer; or `server_vad` —
`{"type": "server_vad"}`, Radiance pause detection (threshold 0.5 /
500 ms silence defaults) that auto-commits, bracketed by
`input_audio_buffer.speech_started` / `.speech_stopped`.

LiteLLM DOES mount `/v1/realtime` (plus `/openai/v1/realtime`,
`/realtime` and the translations paths) as a key-gated WS in both
pins, 1.114.2 and 1.115.0, and its OpenAI handler forwards client
frames verbatim to the row's `api_base` (`RealTimeStreaming` with no
`provider_config`; only the nested/flat `transcription.model` is
rewritten when `intent=transcription`). Direct stays the
recommendation for the corrected reason: without `?model=`,
`intent=transcription` resolves to `gpt-realtime-whisper`, and
Pipecat sends no `?model=` (only `?intent=transcription`) — a proxy
pass-through would miss the Radiance row. The UI's mic is a
chat-realtime client sending `session.type: "realtime"` (modalities
text+audio, a voice) — the exact rejected shape; its transcriptions
page is file-only batch.

**Pass-through probe outcome: not-yet-run.** One `?model=qwen3-asr-1.7b`
WS through the ai-router front against the running fleet settles
whether the `_arealtime` pre-call gate admits the bare row. From
this workspace the front was reachable but answered 401 / "No api
key passed in" on `/health` and `/v1/models`, and no LiteLLM
virtual key was present (`LITELLM_VIRTUAL_KEY` / `GPU_AI_API_KEY`
unset) — the gate could not be reached, so no outcome is claimed.
Owner command (one-off probe script kept outside the repo, not a
permanent surface):

```sh
LITELLM_VIRTUAL_KEY=<virtual key> python3 /tmp/opencode/ad437-c32-realtime-probe.py
```

It connects to `wss://ai-router.spencerslab.com/v1/realtime?model=qwen3-asr-1.7b`,
sends a GA `session.update` (`session.type: "transcription"`,
`audio.input.format { type: "audio/pcm", rate: 24000 }`), appends
PCM16 audio and commits. Admitted = frames forwarded and
`delta` / `completed` observed; rejected = gate / 1008 / auth error.
Direct stays recommended either way.

**Boot status (2026-12-23).** The fleet booted: swift loaded and
serving (29.44 GiB), embed-4B loaded (4.76 GiB) and ASR loaded and
batch-served (4.80 GiB) — 39.00 GiB of 47.98 GiB resident. Realtime
was rejected on `session.type` with 1 session and 0 turns: a present
value other than `"transcription"` (unlogged — the beta
`transcription_session.update` form skips the check, so the rejected
client was GA-form with a wrong `type`). Ming FAILED on gfx1100
(145 device bands) and is relocated to glimmer-q4-tp2 (gfx1201);
breeze is authored on swift as a receipt probe (predicted
`conv1d` / `conv_t1d` bf16 refuse — its load is still boot-print
gated and unproven).

**Batch goes through LiteLLM.** Call the ai-router front with the
groups or the bare rows: transcriptions via
`POST /v1/audio/transcriptions` and `qwen3-asr-1.7b`; speech via
`POST /v1/audio/speech` and `ming3-tts-0.5b` / `breeze-tts-2`;
embeddings via `POST /v1/embeddings` and `qwen3-embedding-4b`. The
pre-existing `qwen3-embedding-0.6b` row still points at
`gpu-llama-swap` — it is not part of the Radiance fleet, and its
0.6B Radiance pack stays unshipped. WS `/v1/audio/speech/stream`
stays Radiance-direct: no LiteLLM forwarding evidence exists for it.

**Real-audio receipt re-run (owner-run leg — no receipt yet).** With
the owner-side client swap to `OpenAIRealtimeSTTService`, expect in
order: connect → `session.created` (`type: "transcription"`,
`audio.input.format { type: "audio/pcm", rate: 24000 }`) → client
`session.update` → `session.updated` → per append, `delta` events
every ~0.5 s of new audio (settled text; nothing settles in the
first 1.0 s) interleaved with
`radiance.input_audio_transcription.tentative` (unsettled tail) →
on commit, `input_audio_buffer.committed` then
`conversation.item.input_audio_transcription.completed` with
`transcript` + `usage`; with `server_vad`,
`input_audio_buffer.speech_started` / `.speech_stopped` bracket each
utterance and auto-commit. Failure readings: `failed` instead of
`completed` = server-side turn error; zero `delta` / `completed`
with a `session.updated` ack = the client never appended audio; an
`error` with `param: "session.type"` = the chat form again.
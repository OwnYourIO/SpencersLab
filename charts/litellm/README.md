# litellm

LiteLLM front for the gpu cluster, served at `ai-router.spencerslab.com`
(the `gpu-ai` provider).

## Tier surface

`Small`, `Medium`, `Large` and `Experiment` are client-addressable
`model_list` groups. Call them directly as `gpu-ai/Small`,
`gpu-ai/Medium`, `gpu-ai/Large` or `gpu-ai/Experiment`; callers never
write served ids. The 77 agent-based `route:*` rows are removed (AD-441,
dated 2026-12-22) and the tier picks replace them. Every surviving row
is literal and unanchored — no YAML anchor or merge defines a backend,
so a future backend change is a plain row edit in Git.

- Small: `lane:swift-tp1-1m` (`hosted_vllm/swift-qwen4-35b-tp1` on
  `gpu-radiance-swift-tp1`) — 1048576 served.
- Medium: a four-member `order` failover group, unanchored and
  Git-owned, so a future backend change can be made dynamically via
  API/MCP (additive DB deployments of the same name; anything meant to
  persist becomes a Git PR updating this baseline):
  - `order: 1` glimmer-q4 (`muse-glimmer-30b-i4r` on
    `gpu-radiance-glimmer-q4-tp2`, `model_info.id:
    medium-glimmer-q4-tp2`) — 1048576 served, `xhigh` proven live by
    the q4 boot print.
  - `order: 2` swift-flash-tp2 (`swift-flash-tp2` on
    `gpu-radiance-swift-flash-tp2`, `model_info.id:
    medium-swift-flash-tp2`) — 524288.
  - `order: 3` flash-tp2 (`qwen3.8-flash-next-tp2` on
    `gpu-radiance-flash-tp2`, `model_info.id: medium-flash-tp2`) —
    524288. The failover members rest at replicas 0; only glimmer-q4
    is up (q4 replicas 1, q8 replicas 0, AD-441 C02).
  - `order: 4` glimmer-spellbreak (`muse-glimmer-30b-spellbreak` on
    `gpu-radiance-glimmer-spellbreak-tp2`, `model_info.id:
    medium-glimmer-spellbreak-tp2`) — 1048576. AD-519 C07 seats the
    lane's own pack at the tail, so the parked lane is reached only
    after orders 1-3 are cooled and never displaces a live member;
    its model and `api_base` bytes are the `lane:glimmer-spellbreak-tp2-1m`
    row's, verbatim.
- Large: placeholder — `openrouter/qwen/qwen3.8-2.4t-a95b`
  (`model_info.id: large-qwen3.8-2.4t-a95b`), inert until the owner
  wires the OpenRouter secret. It ships no `max_input_tokens` and no
  `reasoning_effort` byte; the window and effort word are added only
  after a probe.
- Experiment: `order: 1` the renamed bare glimmer-q8 row
  (`hosted_vllm/muse-glimmer-30b-i8` on `gpu-radiance-glimmer-q8-tp2`,
  `model_info.id: experiment-glimmer-q8-tp2`) — 1048576; `order: 2`
  a cloud placeholder, `openrouter/qwen/qwen3.8-27b`
  (`model_info.id: experiment-qwen3.8-27b`), inert without the
  OpenRouter secret, likewise windowless and effort-free until probed.

Pick Small for speed and full 1M context; pick Medium for depth.
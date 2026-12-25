# AD-478 C14 — Owner-leg runbook: `~/.config/opencode/opencode.json`

**This run removed nothing.** Every step below is owner-only. An agent
must not run any of them, and the global file must not be edited or
deleted from a pipeline session. Census: see the sibling
`GLOBAL-CONFIG-AUDIT.md` (13 top-level keys, 39 MCP servers, 0 agents
block, `gpu-moe` only with 67 rows, 3 skill paths, 71 permission rows).

## Step 1 — Decide migration (Q11), then migrate if required

Only if the owner's Q11 answer requires the regular fleet in project
config:

1. Copy the 39 `mcp.servers` entries and the repo skill paths
   (`./.agents/skills`, `skills/`) from
   `~/.config/opencode/opencode.json` into `.opencode/opencode.jsonc`
   on a feature branch, in the same `{env:}`/host form the project
   config already uses for its own servers.
2. Read-back: `git diff .opencode/opencode.jsonc` shows only the added
   entries; start a fresh session and confirm a migrated server
   (e.g. `readonly-gpu-kubernetes`) answers; confirm no duplicate
   server name with the machine-local file still present.
3. If Q11 says keep machine-local, stop here — no migration, no edit.

## Step 2 — Remove the retired SDLC agents and the `gpu-moe` provider

1. The live file already has no `agents` block (verified 2026-12-23);
   confirm with `grep '"agents"' ~/.config/opencode/opencode.json`
   returning nothing. If a stale copy reappears (e.g. restored from a
   `.bak`), delete the whole `agents` block.
2. Delete the `providers.gpu-moe` entry (67 rows, dead
   `llama-moe.spencerslab.com` baseURL) and its `disabled_providers`
   entry.
3. Read-back: `python3 -m json.tool` (or a JSONC-aware parse) succeeds
   on the file; `grep -c gpu-moe` returns 0; a fresh session still
   resolves `gpu-ai/*` and `gpu-llama/*` from the project config.

## Step 3 — Delete the global file (only after steps 1–2 read back green)

1. Back it up once outside `~/.config/` if desired
   (`cp ~/.config/opencode/opencode.json ~/opencode.json.final-backup`),
   then `rm ~/.config/opencode/opencode.json`.
2. Read-back: `ls ~/.config/opencode/opencode.json` fails; a fresh
   OpenCode session in this repo starts cleanly on the project config
   alone; the regular MCP fleet is reachable via the migrated entries
   (step 1) or the owner accepts its loss.

## Step 4 — Correct the `AGENTS.md` record

1. Edit `.rulesync/rules/overview.md` (the source, never `AGENTS.md`
   directly): remove/replace the AD-296 machine-local SDLC-fleet
   record and the cf-205 C15 machine-local `gpu-ai` divergence record
   with what steps 1–3 actually left on disk.
2. `rulesync generate`, then `rulesync generate --check` passes;
   `git diff` shows only the intended `overview.md` + generated
   `AGENTS.md` changes.
3. Read-back: `grep -n 'gpu-moe\|SDLC fleet' AGENTS.md` matches only
   dated historical records, if any, and no present-tense claim about
   a file that no longer exists.

## Ordering law

Steps 1–4 in order. Never delete the file (step 3) before the
migration read-back (step 1) and the provider read-back (step 2) are
green, and never edit the record (step 4) before the deletion is
verified. This run removed nothing; the owner owns every step above.

## Step 5 — Re-approve the rotated `renovate-followup` loopFingerprint (AD-478 F04)

1. The base run edited the byte-frozen `.agents/loops/renovate-followup.md`
   loop cite without an explicit owner ruling (AD-479 had Q7; AD-478 did
   not), rotating the sha256 `loopFingerprint`. A fingerprint-mismatched
   task sits `loopApproval: "outdated"` with `enabled` forced false
   until the owner re-approves it.
2. **Owner re-approval leg:** re-approve the rotated loopFingerprint for
   the `renovate-followup` OpenChamber task. No schedule is live — the
   loop ships `enabled: false` with the Q11 placeholder model row — and
   no schedule is claimed live by this runbook. F04 edits no loop file;
   the file is byte-unchanged by F04 (no further edit to the loop file).
3. Only after re-approval: create/enable the task from the loop
   frontmatter (single-scheduler, owner-enforced) and name the runner
   model for the placeholder row. See `FUSION-PARITY.md`.

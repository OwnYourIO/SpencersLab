# Machine-global `opencode` skill — dependency record

AD-478 C13 (Q13(e), Q19: document only, no vendoring). This record is the
repo's whole claim on the skill: a dependency note, not a copy.

## Audit result (read-only, 2026-12-23)

- **Not located as a file.** Read-only search of the machine-global skill
  paths (`~/.config/opencode/skills/`, `~/.agents/skills/`,
  `~/.claude/skills/`, `~/.opencode/skills/`, `~/.config/opencode/{agents,commands}/`)
  found no `opencode/SKILL.md` and no other `opencode` skill file; the
  `skills/` directories present are empty or hold unrelated skills, and
  `~/.agents/skills/` does not exist. The skill instead resolves through
  the host as a virtual/bundled skill: loading `/opencode` reports base
  directory `skill://opencode`, with no filesystem path to read or edit.
- **Name / description (from the host skill catalog):** `name: opencode`;
  description: "Use this skill for any question about OpenCode itself,
  including how OpenCode works, using or configuring it, migrating from
  V1 to V2, troubleshooting it, developing plugins or integrations, using
  the OpenCode SDK, clients, server, or API, and contributing to the
  OpenCode codebase. Also use it for OpenCode agents, commands, skills,
  tools, permissions, MCP servers, providers, models, themes, keybinds,
  formatters, the CLI, TUI, desktop app, and web app." Content is an
  index of OpenCode V2 concepts pointing at <https://opencode.ai/docs/>.
- **Size:** not measurable — no file on disk (virtual/bundled). Do not
  invent a byte count.
- **Fetch / pinned copy:** no. `~/.agents/.skill-lock.json` (v3) pins
  only `find-skills` (vercel-labs/skills); `opencode` has no lock entry,
  no source, and no hash. The machine-global `opencode.json` `skills`
  array names no `opencode` skill directory.
- **Ownership:** machine-global, host-provided, and **not repo-owned**.
  It lives in none of the repo's four skill trees (`.rulesync/skills/`,
  `.opencode/skills/`, `.agents/skills/`, `skills/`) and must never be
  copied into one. No machine-global file was written during this audit.

## Repo consumers (MUST-load `/opencode`)

Five agent sources carry a bare `/opencode` MUST-load line; none of the
five bodies states what the skill is used for beyond that line, so the
uses below are the session-API/config questions each role's other
grants already exercise — recorded as such, not as new duties:

| Agent | Use in practice |
|---|---|
| `agent-board-coord` | OpenCode session/config reference for kickoff naming, session moves and the `opencode api` session reads its coord role performs. |
| `agent-variant-coord` | Same as `agent-board-coord` (the merged flexible coord). |
| `agent-dep-coord` | Same, plus the dep-lane session-archive / worktree-removal cleanup its role contract names. |
| `agent-card-reconcile` | Session-status reads for live/dead run triage and session spawning on ticks. |
| `agent-fuser` | OpenCode run/session reference when comparing parallel runs of one ticket. |

No other repo agent MUST-loads `/opencode`; task agents reach
OpenCode behaviour through their own role skills (e.g. `agents-kickoff`,
`agents-role-coord`), not through this skill.

## Degrade when absent

If `/opencode` cannot be loaded (host without the bundled skill, or a
fresh machine before the host ships it), **do not stall and do not
vendor a copy**: fall back to the `rulesync docs` for rulesync-generated
surfaces and the repo `AGENTS.md` (generated from `.rulesync/rules/`)
for repo conventions, and proceed with the session/API work the role
skill already specifies. A missing `opencode` skill is a degraded
reference, never a gate: record the absence in the RESULT `friction:`
line and continue.

## Owner leg

Updating, re-pinning, or removing the `opencode` skill is an
**owner-only, machine-side leg**: it is host/global state, outside this
repo's commit surface, so no agent edits, deletes, or re-fetches it in
run. Any change to what the skill covers is made by the owner on the
machine (host upgrade or global skill management) and, if the repo
must learn of it, recorded here by a later chunk — never by copying
the skill into the repo.

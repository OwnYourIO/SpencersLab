---
name: cicd-placement-law
description: Use when placing, renaming, or auditing a cicd subskill or any flat-sibling skill home in skills/ or .rulesync/skills/, or when deciding whether a parent/child skill nesting is allowed. Governs the flat renamed-sibling shape and discovery depth.
targets: ["*"]
---

# cicd placement law

Subskills are flat siblings under `skills/` / `.rulesync/skills/` with prefixed
frontmatter names. Nesting is not a home.

That is the whole law. It sanctions the discovery-proven flat
renamed-sibling shape: a parent (`cicd`, `agents`, `boards`) sits beside its subskills as a
top-level directory, each subskill carrying a prefixed frontmatter `name:`
(`cicd-<source>`, `agents-<sub>`, `agents-role-<role>`, `boards-<stage>`) and
loading by that bare leaf name. Discovery is depth-1 only — rulesync emits
only top-level skill directories and silently drops subdirectories inside a
skill directory, and the OpenCode catalog discovers only top-level skills —
so a nested `parent/child` directory is never a loadable skill home; at most
its files ride along as supporting files of the parent. Place every new
subskill as a flat sibling, regenerate with `rulesync generate`, and verify
the load by its bare leaf name with the parent present.

Evidence: AD-478 `DISCOVERY-PROOF.md` (C02 legs, C06 flat-sibling re-shape),
corroborated by the AD-480 C01 probe cross-referenced there.

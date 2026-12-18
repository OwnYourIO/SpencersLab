# HANDOFF-actual-request.md — AD-294 "Renovate Skills" actual request

**Provenance:** pasted by the user in-session 2026-12-18 (the WeKan card description had been
forgotten at kickoff — the card's description is EMPTY and the drafted A+C plan was a guess;
this file is the sanctioned fallback carrier: the coord's edit grant excludes HANDOFF files,
the plan-folder-writing role owns them).

- Card: https://wekan.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/Y7xtatnrrqEYzv24i (AD-294)
- Coord session: https://openchamber--main--spencerslab-claud--thehackmeister-coder.spencerslab.com/?session=ses_d76ca8d9fffem2kDUaL4pMjZlE

---

# Renovate + opencode: Existing Skills, MCP Servers, and What You Still Need to Build

There is no official Renovate/Mend "skill" or Renovate-PR MCP server. You can still assemble a working opencode setup from three community pieces: copy a community Renovate-review SKILL.md into `.opencode/skills/`, add the community **`renovate-mcp`** server (tibuntu) for config work, and add a changelog MCP server (**`release-notes-mcp`** or **`packagetrackdev-mcp`**) or the official **GitHub MCP server** release tools to find release notes. The parts that are missing are a skill dedicated to changelog-hunting, and any MCP server that talks to live Renovate jobs, logs or the Dependency Dashboard. You will have to write the glue skill yourself; a template is below.

## TL;DR
- Skills exist, and opencode loads them unchanged. Several community Renovate-PR skills in Claude Code format (lightdash `renovate-pr`, Marco Lancini's `renovate-review`, CodeForBreakfast `renovate`, d-rk `renovate`, backnotprop `review-renovate`) drop into `.opencode/skills/` or `.claude/skills/`, both of which opencode scans. None comes from Mend or the Renovate maintainers, and none is an opencode-specific plugin.
- Only one Renovate MCP server is real, and it covers config, not PRs. `tibuntu/renovate-mcp` (npm `renovate-mcp`, 19 tools, 7 resources, 5 prompts) reads, validates, lints, dry-runs and writes `renovate.json`. It explicitly "doesn't open PRs". Mend's official MCP server is a SAST/SCA security tool with no Renovate functions. "Renovate AI" (`mcp.renovateai.app`) is a home-renovation app.
- For changelogs, combine Renovate's own rules with a release-notes MCP server. Renovate only embeds notes when it can resolve a `sourceUrl` on a supported forge and has a github.com token. When that fails, a skill should walk this ladder: PR body → `renovatebot.com/diffs` → GitHub Releases (`gh api` or the GitHub MCP `list_releases`/`get_release_by_tag`) → CHANGELOG file → `release-notes-mcp` `changes_between` / packagetrack `package_changes` → web search.

## Key Findings

### 1. Existing Renovate skills (SKILL.md format)
All plain Agent Skills directories; opencode picks them up unchanged. Each embeds repo-specific assumptions (bot login, labels, package manager, dev-stack commands).
- lightdash `renovate-pr` (github.com/lightdash/lightdash .claude/skills/renovate-pr/SKILL.md): picks oldest open Renovate PR, parses its Package/Change/Age/Confidence table, greps usage, checks out branch, runs app, 🟢/🟡/🟠/🔴/⚪ verdict; "Never approve or merge the PR." Best changelog ladder found: GitHub Releases via gh api, then raw CHANGELOG.md, then renovatebot.com/diffs/npm/<pkg>/<old>/<new>, then web search; compare-API source-diff fallback. Strip Lightdash-specifics (bot login, pnpm, PM2, Maple, Chrome DevTools MCP).
- Marco Lancini `renovate-review` (blog.marcolancini.it/2026/blog-automating-security-operations-with-ai-triage-renovate/): read-only risk matrix, High/Medium/Low bumps, [SAFE]/[VERIFY]/[DEAD]/[MIGRATE] verdicts; Context7 MCP for framework breaking changes; parses manifest patch because PR bodies truncate. Frontmatter uses Claude allowed-tools (opencode V2 ignores it — enforce read-only via opencode permissions).
- CodeForBreakfast `renovate` (github.com/CodeForBreakfast/commy .claude/skills/renovate/SKILL.md): triages held minor/major PRs labelled renovate/needs-review, one PR per invocation, lowest-risk first.
- d-rk `renovate` (skillsmp.com / github.com/d-rk/claude-skills): renovate/* branch end-to-end; web search breaking changes. 0 stars, template only.
- backnotprop `review-renovate` (github.com/backnotprop/plannotator .agents/skills/review-renovate): GitHub Actions-only, verifies pinned SHAs against upstream tags via gh api git/ref/tags.
- TerminalSkills/G1Joshi/berlysia renovate skills: config/setup knowledge (Renovate 44.x), mention RENOVATE_GITHUB_COM_TOKEN.
Approaches worth copying: Lancini May 2026 (monthly Actions run, minimumReleaseAge 14 days, deterministic [RENOVATE] PR-title prefixes as trigger filter, autonomous read-only skill posting gh pr comment); alexander-zimmermann/lares #2911 (AI review pilot: 23 SAFE / 14 READ FIRST / 0 DO NOT MERGE over 37 PRs; auto-merge declined); sasamuku review-renovate (minimal gh pr list --author=app/renovate loop). No opencode-specific Renovate plugin/agent/command pack exists.

### 2. Renovate-related MCP servers
- tibuntu/renovate-mcp (npm renovate-mcp; MCP Registry io.github.tibuntu/renovate-mcp): community MIT, v2.2.2 (2026-11-25, bundles Renovate 44.252.8). Linux/macOS, Node 24.22.3+/26.13.1+. Bundles Renovate (~670 packages, 350 MB) — npm install -g, not cold npx. Tools: check_setup, get_version, read_config, suggest_presets, resolve_config, explain_config, resolve_config_diff, test_package_rules, preview_custom_manager, validate_config, lint_config, dry_run, dry_run_diff, annotate_dry_run, explain_dependency, explain_schedule, explain_paths, migrate_config, write_config. Resources renovate://presets{,/namespace}, renovate://preset/{name}, renovate://options, renovate://option/{name}, renovate://managers, renovate://datasources. Prompts: design-renovate-config, debug-package-rule, author-custom-manager, onboard-repo, check-config-after-upgrade. Config design/debugging only; doesn't open PRs; explain_dependency answers "why wasn't X updated?".
- Mend MCP (saas.mend.io/mcp, EU saas-eu): official but SAST/SCA (mend-code-security-assistant, mend-dependencies-assistant); needs Mend account + X-UserEmail/X-UserKey headers. Not Renovate.
- mend-api-docs (api-docs.mend.io/_mcp): hosted docs search, marginal.
- Renovate AI (mcp.renovateai.app): FALSE POSITIVE — home-renovation app.
- Nothing found wraps the Mend Renovate CE/EE self-hosted REST API (jobs, job logs, run job), Developer Portal, or Dependency Dashboard. Underlying APIs exist only self-hosted CE/EE: GET /api/repos/{org}/{repo}/-/jobs/latest, GET /api/job/logs/{jobId}, POST /api/v1/repos/{org}/{repo}/-/jobs/run; enabled via MEND_RNV_API_ENABLED=true + MEND_RNV_API_ENABLE_JOBS=true + server secret; Mend advises not internet-exposing. Hosted Mend: rarkins (renovatebot/renovate Discussion #24161, Aug 2023): "There is no API, and we don't want any programmatic scraping." Dependency Dashboard substitute: it's an ordinary issue — GitHub MCP issues toolset or gh issue view/edit.

### 3. Changelog / release-notes MCP servers (the gap-fillers)
- release-notes-mcp (github.com/arhancanli/release-notes-mcp; npx -y release-notes-mcp): changes_between (breaking/removed/deprecations/security/raised requirements between two versions), release_notes (one version), search_changelog (when an API was added/removed). Ecosystems: npm, PyPI, crates.io, Go, Maven, NuGet (README); Goose link adds RubyGems, Packagist. CHANGELOG-first then GitHub Releases, deps.dev repo mapping; optional GITHUB_TOKEN (anonymous 60 req/h). Author benchmark 2026-09-26 (gpt-5.4-mini, 9 tasks): 9/9, 18,046 input tokens, 4.8 s median vs mcp-server-fetch 6/9, 145,935, 11.4 s. 0 stars, single maintainer, 10 commits — PIN A VERSION.
- packagetrackdev-mcp (github.com/packagetrack-dev/packagetrackdev-mcp): package_changes (notes for every version between since/until), package_versions, search_packages; list_projects/project_report/import_project need API key. PyPI, npm, crates.io, Packagist, NuGet, pub.dev, Go, Maven Central. Python via uv; curl -fsSL https://packagetrack.dev/install.sh | sh. Queries packagetrack.dev backend; Glama shows 5 tools vs README's larger list.
- GitHub MCP server (official) (github.com/github/github-mcp-server; remote https://api.githubcopilot.com/mcp/, repos-only /mcp/x/repos): list_releases, get_latest_release, get_release_by_tag, list_tags, get_tag + CHANGELOG file reads. Most trustworthy; needs owner/repo (Renovate's [source] link gives it).
- Unvetted others: ReleaseScout (releasescout.salesup.workers.dev/mcp), npm-registry-mcp (get_changelog), pypi-query-mcp-server, MShekow/package-version-check-mcp.

### 4. Why Renovate's release notes go missing (what the skill must compensate for)
(docs.renovatebot.com/key-concepts/changelogs/ + config docs)
- Notes found via sourceUrl (datasource response or internal source-urls.json) → GitHub-style Releases + common changelog filenames → filter to PR versions → embed.
- Failure modes: no sourceUrl support; missing source metadata (npm repository field, Docker LABEL); inaccessible repo; unrecognized file/release naming; undetectable version headers (3.1 vs 3.1.0).
- Token: github.com fetches need a token (unauthenticated GraphQL blocked). Non-github.com needs RENOVATE_GITHUB_COM_TOKEN (read-only PAT); GITHUB_COM_TOKEN deprecated but parsed, takes precedence. Without: "Release Notes retrieval for this PR were skipped because no github.com credentials were available." Hosted Bitbucket/Azure DevOps: disabled until token added in Developer Portal.
- Levers: fetchChangeLogs off|branch|pr (default pr, per-packageRules); changelogUrl link-only; custom datasources' changelogContent/changelogUrl. Supported forges: Bitbucket, Bitbucket Server/DC, Forgejo, Gitea, GitHub, GitLab (Azure uncertain).
- Truncation: GitHub PR-body cap 58,000 chars; PR #46613 proposes 50,000; #248 reports cuts at 50,000 ("✂ PR body was truncated to here."); Azure DevOps caps 4,000 (#39426).

## Details: Installing in opencode
- Skills: .opencode/skills/<id>/SKILL.md, ~/.config/opencode/skills/, compat .claude/skills/, ~/.claude/skills/, .agents/skills/, ~/.agents/skills/; extra paths/HTTP catalogs via skills array in opencode.json. Skill ID = directory name. Only description-bearing skills advertised. @skill-id force-loads. V2 ignores license/compatibility/allowed-tools — restrict via permissions. disable-model-invocation: true hides from auto-select.
- MCP servers under mcp in opencode.json (not mcpServers): type local/remote, command array, environment (not env), {env:NAME} secrets. Servers do not inherit shell env — set tokens explicitly.
- Commands: Markdown in .opencode/commands/ ($ARGUMENTS/$1, optional agent/model frontmatter); V2 ignores subtask.

## Recommendations: the custom skills to write
Two skills and one command; keep changelog logic separate so other skills can call it.
A. renovate-changelog SKILL.md — changelog-link hunting. Inputs from the Renovate PR table (package, ecosystem, old→new, [source], [compare]); truncated bodies → manifest diff via gh pr diff. Ladder: PR body Release Notes → resolve source repo (npm view repository.url; pypi.org/pypi/<pkg>/json project_urls; crates.io api repository; Docker LABEL org.opencontainers.image.source; Go module path) → GitHub Releases (get_release_by_tag/list_releases or gh api; tags v<ver>, <ver>, <pkg>@<ver> monorepos) → changelog file at new tag (CHANGELOG/HISTORY/CHANGES/NEWS/RELEASES.md; packages/<pkg>/CHANGELOG.md monorepos) → release-notes-mcp changes_between / packagetrack package_changes → diffs (renovatebot.com/diffs/npm/<pkg>/<old>/<new>; gh api compare) → web search. Output: links, breaking/removed/deprecated/security items with version tags, or "no notes found" with failed rungs + likely Renovate cause. Never invent notes.
B. renovate-config SKILL.md — driving the renovate MCP. Trigger: renovate.json edits, "why didn't Renovate update X", presets, custom managers, schedules. Workflow: check_setup(repoPath) → read_config → resolve/explain_config; "why not updated?": dry_run (or logPath) → explain_dependency → annotate_dry_run; edits: suggest_presets → validate_config + lint_config → dry_run configContent → write_config only after user confirms. Changelog checks: fetchChangeLogs not off (test_package_rules; renovate://option/fetchChangeLogs); changelogUrl rules for never-resolving deps; RENOVATE_GITHUB_COM_TOKEN on non-GitHub platforms.
C. .opencode/commands/renovate-triage.md — one-PR read-only command. PR number in $1 else oldest gh pr list --author app/renovate; load @renovate-changelog, grep usage, Lancini tiers, lightdash verdict; deny gh pr merge via permissions; "Never approve or merge the PR."

## Caveats
- Community-maintained, low popularity (release-notes-mcp 0 stars/0 forks/10 commits single maintainer; tibuntu 14 stars/2 forks/662 commits; d-rk 0 stars). Pin versions; read SKILL.md/source before granting shell or merge permissions.
- tibuntu shells out to bundled Renovate CLI (~350 MB); dry_run against remotes needs platform tokens; no Windows; secondhand unconfirmed v3.0 serve HTTP mode.
- release-notes-mcp benchmark self-published.
- opencode V2 config keys changed (permissions array; subtask ignored) — check opencode.ai/docs for the release.
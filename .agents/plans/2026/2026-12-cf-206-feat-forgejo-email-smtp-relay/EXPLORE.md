# EXPLORE.md — AD-206 "Add email support to Forgejo via smtp-relay" (re-grounded 2026-12-17)

Scouted by `agent-explore`, fresh Exploration-stage run 2026-12-17. This file **supersedes** the 2026-12-11 EXPLORE.md of the same name (2026-12-17 re-verification of the 2026-12-11 draft): every load-bearing fact in it was re-verified this run (repo reads at HEAD `6cf979e2d` + live `readonly-infra-kubernetes` probes + upstream Forgejo v17.0 docs read), and all of it **still holds**. Drift since Dec 11 is listed in §9. Read-only run: nothing mutated, no claims beyond what is cited. Paths are repo-relative unless noted.

## 0. Headline (read this first)

1. **Forgejo IS managed by this repo** and its infra mailer block **already exists** — `custom-values/infra/prod-values.yaml:88-92` (`ENABLED: true`, `SMTP_ADDR: "smtp-relay-mail"`, `FROM: "git@spencerslab.com"`, `PROTOCOL: "smtp"`), shipped in the original infra deploy (commit `76e0fdac8`, 2026-10-22) under the human ruling A6 (`.agents/plans/2026/2026-10-feat-forgejo-infra-and-runner/DECISIONS.md:29`).
2. **That block is broken as written**: it sets `PROTOCOL: "smtp"` but **no `SMTP_PORT`**. Forgejo 17 infers port **25** from `PROTOCOL=smtp` (upstream source + cheat-sheet, §4), while the `smtp-relay-mail` Service exposes **only 587** (live-re-verified 2026-12-17, §3). Forgejo therefore dials `smtp-relay-mail:25` → nothing listens → **mail cannot be delivered as configured**. The fix is `SMTP_PORT: "587"` plus a PROTOCOL decision (§5), then the test-email validation the card asks for.
3. **The card's config keys are wrong for the deployed version.** Forgejo 17's section is **`[mailer]`**, NOT `[email.sender]`; the keys are `SMTP_ADDR`/`SMTP_PORT`/`FROM`/`USER`/`PASSWD`/`PROTOCOL`, NOT `SMTP_HOST`/`SMTP_FROM`/`SMTP_FROM_ADDRESS` (cheat-sheet re-verified 2026-12-17, §4). The existing repo config already uses the correct `gitea.config.mailer.*` shape.
4. **No new secret is needed.** The relay requires **no client SMTP auth** (no `smtpd_*` keys in its live ConfigMap; every in-repo consumer connects credential-less, §3). The card's "wire the SMTP credentials through ExternalSecret + Bitwarden" premise does not hold for the Forgejo side — the only SMTP credentials in the lab (Bitwarden item `876515bc-b0d6-43df-b9fa-b0dd000a601e`, "smtp") are the relay→mailcow upstream hop, already wired by `charts/smtp-relay`. Record this explicitly in the run's report so it is not read as a skipped step.
5. **A complete plan and chunk C01 already exist in this folder** from the interrupted 2026-12-11 run (`2026-12-11-feat-forgejo-email-smtp-relay.md`, `DECISIONS.md` with six plan decisions, `chunks/C01.md`; `STATE.json` `plan_status: draft`, C01 pending, `coord_session: ses_d97b99bccffeD7OFp87ggEn1lE`). The prior run died after planning, before test/dev. The plan's scope matches everything re-grounded here — **the coordinator should resume from the plan gate (approve/adjust the existing plan), not replan from scratch.**

So the real scope is: **add `SMTP_PORT: "587"` to the infra mailer block, settle PROTOCOL, optionally `ENABLE_NOTIFY_MAIL` for watcher mail, and validate with a test email** — not a new integration, not a new chart, not a new ExternalSecret.

## 1. Forgejo deployment in this repo (re-verified)

- **Chart**: `charts/forgejo/` — wrapper around the **official Forgejo OCI chart** (`oci://code.forgejo.org/forgejo-helm`; dependency `forgejo` chart **`17.3.4`**, `charts/forgejo/Chart.yaml:12-14` + `Chart.lock`). Chart version 2026.12.3 (`charts/forgejo/Chart.yaml:5`). The OCI dep is bumped manually — renovate cannot track OCI registries (the in-file NOTE, lines 8-11). Caveat: `Chart.yaml:6` `appVersion: 15.0.9` is **stale metadata**; the real server version is the image pin below.
- **Live server version**: `code.forgejo.org/forgejo/forgejo:17.0.2-rootless` (deployment pod image + 3 init containers, probe Q-1 today). The chart pins `image.tag: "17.0.2"` (`charts/forgejo/values.yaml:47`, owner ruling 2026-12-08, major jump 15.0.10→17.0.2; the chart auto-appends `-rootless`). **This is the version whose config surface must be matched** — §4.
- **Live pod**: `infra-forgejo-5bf8bbdd9c-lw8sg`, namespace `default`, infra cluster (probe Q-1). Same pod name as the Dec 11 probe — the instance has not restarted since (deployment revision 10, probe Q-4).
- **Config surface**: `gitea.config.<section>` in values renders into the `<fullname>-inline-config` Secret → `app.ini` via the chart's `init-app-ini` init container (environment-to-ini). Per-instance identity (APP_NAME, DOMAIN/ROOT_URL, **mailer**, admin email) rides `custom-values/<cluster>/prod-values.yaml` under the `forgejo:` app key and deep-merges over the chart's neutral defaults (`charts/forgejo/values.yaml:5-8`). The mailer is **per-instance** and lives only in custom-values.
- **Config rollout**: the live Deployment's pod template carries `checksum/config` (and `checksum/oauth_0`) annotations (probe Q-4) — the chart hashes the inline-config Secret into the pod template, so a mailer values change **triggers a rolling restart on ArgoCD sync automatically**. No manual restart leg needed at deploy time.
- **Config-injection law** (`charts/forgejo/values.yaml:188-194`): `gitea.additionalConfigFromEnvs` is the chart's one static env surface and **a slice that overrides it replaces the whole list** (helm merges maps, replaces lists) — no custom-values file may ever carry that key. New mailer config must ride `gitea.config.mailer.*` (the proven path), never envs.
- **Service umbrella**: `services/infra/prod/values.yaml` — `charts.forgejo: {namespace: default, ServerSideApply: "true"}` (lines 33-35); ingress `git`/`forgejo` → `infra-forgejo-http:3000` (lines 101-106). ArgoCD release name `infra-forgejo` (tracking-id `infra-forgejo:apps/Deployment:default/infra-forgejo`, probe Q-4). SSH via Gateway API `gitssh` listener, port 22222 (`gitSshPort`, line 126).
- **The two instances**: dev (`dev-forgejo`, `git.scifi.farm`) and infra (`infra-forgejo`, `git.spencerslab.com`). **The card is infra-only** ("Services ticked: infra"). The dev instance has **no mailer block and no smtp-relay** (re-verified today: `grep` for `SMTP|mailer|ENABLE_NOTIFY` over `charts/forgejo/values.yaml` + `custom-values/dev/prod-values.yaml` hits only a comment; no smtp-relay on dev — user decision 2026-10-12, `services/dev/prod/values.yaml:8-10`). Do not touch dev.

## 2. The current mailer config (the thing to fix)

`custom-values/infra/prod-values.yaml:88-92` (inside `forgejo.forgejo.gitea.config`):

```yaml
        mailer:
          ENABLED: true
          SMTP_ADDR: "smtp-relay-mail"
          FROM: "git@spencerslab.com"
          PROTOCOL: "smtp"
```

- Added by commit `76e0fdac8` ("feat(infra): deploy infra forgejo + hub routing…"), still the only commit touching `mailer` in this file (`git log -S "SMTP_ADDR"` → `76e0fdac8` only, re-run today).
- Ruled by human A6, 2026-10-21: "Mailer = **enabled via smtp-relay-mail** (FROM git@spencerslab.com). Rejected: off (dev parity)." (`.agents/plans/2026/2026-10-feat-forgejo-infra-and-runner/DECISIONS.md:29`).
- The original plan's post-sync verification ("a test issue triggers a mailer event through smtp-relay") has **no positive evidence of ever having run**, and today's log probe again shows **zero mail activity on either side** (§7) — consistent with mail never having been delivered.
- **Missing key**: no `SMTP_PORT`. This is the bug (§4). Also no `[service] ENABLE_NOTIFY_MAIL` anywhere on the forgejo path (chart `service:` block at `charts/forgejo/values.yaml:107-109` sets only `DISABLE_REGISTRATION`/`ALLOW_ONLY_EXTERNAL_REGISTRATION`), so watcher/push/event mail is off even once the port is fixed (§4).

## 3. smtp-relay — located (live-re-verified 2026-12-17)

- **Chart**: `charts/smtp-relay/` — wrapper around the **bokysan docker-postfix** chart (dependency `mail` **`5.2.1`**, `repository: https://bokysan.github.io/docker-postfix/`, `charts/smtp-relay/Chart.yaml:5-8`; chart version 2026.12.2).
- **Service name**: `fullnameOverride: smtp-relay-mail` (`charts/smtp-relay/values.yaml:7-8`) → in-cluster SMTP service **`smtp-relay-mail`**, deliberately release-name-free so every consumer can hardcode it.
- **Cluster / namespace**: deployed on **infra** (`services/infra/prod/values.yaml:61-65`, namespace `default`) and also on monitoring, home, media, grow, gpu, proxy-local. **NOT on dev.** Infra's Forgejo and infra's relay share cluster **and** namespace `default`.
- **Port**: **587 only**. Live Service `smtp-relay-mail` (probe Q-1): `ClusterIP 10.43.242.80`, single port `{name: smtp, port: 587, protocol: TCP, targetPort: smtp}`; labels `helm.sh/chart: mail-5.2.1`. Endpoints: `10.42.0.149:587` (pod `smtp-relay-mail-0`, probe Q-2). The relay container declares exactly one port, `587/smtp` (image `ghcr.io/bokysan/postfix:5.2.1`, probe Q-2). **No port 25 is exposed by the Service.**
- **Auth — client side: NONE.** The live ConfigMap `smtp-relay-mail` (ns `default`, probe Q-2) carries exactly `TZ`, `message_size_limit: 26214400`, `smtp_sasl_auth_enable: yes`, `smtp_sasl_security_options: noanonymous`, `smtp_tls_security_level: encrypt` — **all postfix OUTBOUND (relay→upstream) settings; no `smtpd_*` keys at all** (no `smtpd_sasl_auth_enable`, no `smtpd_tls_*`). In-cluster clients connect unauthenticated. Corroborated by every in-repo consumer connecting credential-less: Grafana `GF_SMTP_HOST: "smtp-relay-mail:587"` (`services/monitoring/prod/templates/secret-grafana-sso.yaml:21`), Coder `CODER_EMAIL_SMARTHOST: "smtp-relay-mail:587"` (`services/gpu/prod/templates/secrets-coder.yaml:26`), karakeep `SMTP_HOST: smtp-relay-mail` / `SMTP_PORT: "587"` / `SMTP_SECURE: "false"` (`services/home/prod/templates/secret-karakeep.yaml:20-23`), wekan `MAIL_URL: smtp://smtp-relay-mail/?ignoreTLS=true` (`services/home/prod/templates/secret-wekan-sso.yaml:24`), rallly (`charts/rallly/templates/secret-rallly.yaml:32-37`: HOST/PORT 587, `SMTP_USER` set, no password), paperless (`PAPERLESS_EMAIL_HOST: "smtp-relay-mail"`, `services/home/prod/templates/paperless-secrets.yaml:36`).
- **Where the relay's own credentials live**: Bitwarden LOGIN item `876515bc-b0d6-43df-b9fa-b0dd000a601e` ("smtp"), wired as `smtp-relay.bitwardenIds.smtp-secret` in each cluster's custom-values (`custom-values/infra/prod-values.yaml:30-32`) and consumed by `charts/smtp-relay` via `existingSecret: smtp-secret` (`charts/smtp-relay/values.yaml:24`) through `charts/smtp-relay/templates/secret-smtp.yaml` (keys RELAYHOST / RELAYHOST_USERNAME / RELAYHOST_PASSWORD). This is the **relay→upstream mail host** hop, already deployed — **not** a Forgejo-side secret. Upstream mail host: `mail.spencerslab.com` (mailcow; cf-147 EXPLORE §2.3).

## 4. Forgejo 17 mailer config keys — authoritative (re-verified 2026-12-17)

Verified against the official **Forgejo v17.0 Configuration Cheat Sheet** (forgejo.org/docs/v17.0/admin/config-cheat-sheet/, "Mailer (`mailer`)" + "Service (`service`)" sections — fetched this run) and the source snippet recorded in the Dec 11 pass (`modules/setting/mailer.go`, codeberg branch `forgejo`). Deployed version 17.0.2.

- **Section is `[mailer]`** — NOT `[email.sender]` (legacy Gitea name; Forgejo 17 does not read it). The chart value path is `gitea.config.mailer.*`.
- **Keys** (cheat-sheet): `ENABLED` (default false), `PROTOCOL` (`smtp` | `smtps` | `smtp+starttls` | `smtp+unix` | `sendmail` | `dummy`), `SMTP_ADDR`, `SMTP_PORT`, `USER`, `PASSWD` (+ `PASSWD_URI`), `ENABLE_HELO`, `HELO_HOSTNAME`, `FORCE_TRUST_SERVER_CERT`, `USE_CLIENT_CERT`/`CLIENT_CERT_FILE`/`CLIENT_KEY_FILE`, `FROM` (RFC 5322 — bare address or `"Name <addr>"`; defaults to USER), `ENVELOPE_FROM`, `SUBJECT_PREFIX`, `SEND_AS_PLAIN_TEXT`, sendmail keys.
- **The card's key names do not exist here**: no `SMTP_HOST` (it's `SMTP_ADDR`), no `SMTP_FROM`/`SMTP_FROM_ADDRESS` (it's a single `FROM`).
- **SMTP_PORT inference — the bug** (source snippet from the Dec 11 pass, consistent with the cheat-sheet's port table `25: insecure SMTP / 465: SMTPS / 587: StartTLS`): with `PROTOCOL: "smtp"` and empty `SMTP_PORT`, `MailService.SMTPPort = "25"`. The relay Service exposes only 587 (§3) → dial `smtp-relay-mail:25` → connection refused. **Mail cannot be delivered as configured.** (`PROTOCOL=smtp` to a non-loopback host additionally logs an insecure-protocol warning — non-fatal.)
- **Auth (cheat-sheet, verbatim)**: "authentication is only supported when the SMTP server communication is encrypted with TLS (this can be via STARTTLS) or the SMTP host is localhost." Irrelevant here — the relay needs no client auth (§3), so no `USER`/`PASSWD` at all.
- **Notification gating** (cheat-sheet `[service]`): `ENABLE_NOTIFY_MAIL` **defaults false** — "send e-mail to watchers of a repository when something happens, like creating issues. Requires Mailer to be enabled." Account mail (invitations, password resets) flows whenever `[mailer] ENABLED`; **push/event/watcher mail — which the card explicitly lists — additionally needs `[service] ENABLE_NOTIFY_MAIL: true`**. `REGISTER_EMAIL_CONFIRM` (also default false, requires Mailer) is irrelevant here: registration is OIDC-only (`ALLOW_ONLY_EXTERNAL_REGISTRATION: true`, `charts/forgejo/values.yaml:107-109`) with auto-registration.
- `[email.incoming]` (IMAP inbound) exists but is out of scope — the card asks only for outgoing.

## 5. The fix shape (for the plan — not executed here)

Minimal, one file: `custom-values/infra/prod-values.yaml` mailer block (exactly what the existing `chunks/C01.md` says):

- **Add `SMTP_PORT: "587"`** (mandatory — without it the port is 25 and delivery fails).
- **PROTOCOL decision** (plan-time, arbiter = the test email):
  - `PROTOCOL: "smtp"` + `SMTP_PORT: "587"` → plaintext SMTP on 587. Matches karakeep (`SMTP_SECURE: "false"`) and wekan (`ignoreTLS=true`); the relay has no `smtpd_tls_*`/`smtpd_sasl_*` (§3), so plaintext-on-587 is the likely-working shape. **Grounded default recommendation; the existing plan takes this.**
  - `PROTOCOL: "smtp+starttls"` (infers 587) → STARTTLS on 587. Matches Grafana/Coder usage, but only works if the bokysan master.cf actually offers STARTTLS on the submission port — unverified from the readable ConfigMap (master.cf ships in the image, not the ConfigMap). If chosen, `FORCE_TRUST_SERVER_CERT: true` is likely needed (self-signed relay cert). The Dec 11 DECISIONS defer this flip to deploy stage if plaintext fails.
- **`ENABLE_NOTIFY_MAIL: true` under `gitea.config.service`** in the infra slice (map deep-merges over the chart's `service:` block — verified by the planning session's render, `chunks/C01.md` criterion 3). Needed for the card's "push/event notifications".
- **No chart change, no new template, no new ExternalSecret, no new Bitwarden item** — the mailer is per-instance values, and the relay needs no client credential.
- Rollout: `checksum/config` (§1) makes ArgoCD sync roll the pod automatically; the mailer then lives in `app.ini` after `init-app-ini` re-runs.

## 6. Secrets wiring pattern (for reference — none needed here)

The repo pattern, in case anything ever needs a Forgejo-side secret:
- Chart declares `bitwardenIds.<name>: OVERRIDE_VIA_CUSTOM_VALUES` (`charts/forgejo/values.yaml:17-36` — five keys: `forgejo`, `forgejo-admin`, `forgejo-pg`, `forgejo-sso`, `forgejo-s3`).
- Real UUID lands in `custom-values/<cluster>/prod-values.yaml` under `forgejo.bitwardenIds.<name>` (infra block at lines 51-64: item names `infra-forgejo`, `infra-forgejo-admin`, `infra-forgejo-pg`, `infra-forgejo-s3`, `infra-forgejo-sso`).
- An ExternalSecret template in `charts/forgejo/templates/` (`secret-forgejo.yaml`, `secret-forgejo-admin.yaml`, `secret-forgejo-db.yaml`, `secret-forgejo-s3.yaml`, `secret-forgejo-lfs-shape.yaml`) reads from the Bitwarden SecretStore and renders a Secret; `additionalConfigFromEnvs` wires secret values into app.ini via `secretKeyRef` (the DB password and SECRET_KEY legs are the worked examples, `charts/forgejo/values.yaml:166-179`).
- **For AD-206 this whole path is a no-op** — there is no Forgejo-side SMTP credential to wire (§3/§4). The card's ExternalSecret/Bitwarden requirement is satisfied vacuously; say so in the run's report.

## 7. Reachability (live-re-verified 2026-12-17)

- **Same cluster, same namespace**: `infra-forgejo` and `smtp-relay-mail` both in infra cluster, ns `default` (probes Q-1/Q-2). In-cluster DNS `smtp-relay-mail` (or `smtp-relay-mail.default.svc.cluster.local`) resolves via CoreDNS — the same naming other consumers use.
- **No NetworkPolicy blocks it**: the 13 NetworkPolicies in ns `default` today (probe Q-3) select only the argocd suite pods, `bitwarden-cli`, and `mcp-global-forgejo` (toolhive MCP proxy — added since Dec 11). None selects the forgejo or relay pods → forgejo→`smtp-relay-mail:587` is unimpeded.
- **No mail traffic on either side** (probe Q-3): last 500 lines of the forgejo pod — healthz/API/git traffic, zero mail/smtp lines, zero mailer errors; last 200 lines of the relay pod — zero `postfix/smtp` or `connect from` lines. Consistent with the port-25 defect having silently prevented every send.
- **The only barrier is the port** (§4): 25 vs 587. Fix the port and the path is open.

## 8. MCP / cluster ids and call shapes (re-verified this run)

| Server | Use |
|---|---|
| `readonly-infra-kubernetes` | infra cluster, ns `default`: `infra-forgejo-*` Deployment/Pod, `pg-forgejo-1`, `smtp-relay-mail-0` + Service/Endpoints/ConfigMap, NetworkPolicies |

Verified call shapes (Code Mode `execute`; flat namespace access, e.g. `tools["readonly-infra-kubernetes"]`):

```js
await k.pods_list_in_namespace({ namespace: "default", limit: 100 });      // flattened items: {Name, Namespace, ...}
await k.pods_get({ name: "smtp-relay-mail-0", namespace: "default" });     // full manifest incl. containers[].ports/image
await k.pods_get({ name: "infra-forgejo-5bf8bbdd9c-lw8sg", namespace: "default" });
await k.resources_get({ apiVersion: "v1", kind: "Service", name: "smtp-relay-mail", namespace: "default" });
await k.resources_get({ apiVersion: "v1", kind: "Endpoints", name: "smtp-relay-mail", namespace: "default" });
await k.resources_get({ apiVersion: "v1", kind: "ConfigMap", name: "smtp-relay-mail", namespace: "default" });
await k.resources_get({ apiVersion: "apps/v1", kind: "Deployment", name: "infra-forgejo", namespace: "default" }); // spec.template checksums
await k.resources_list({ apiVersion: "networking.k8s.io/v1", kind: "NetworkPolicy", namespace: "default" }); // flattened items: {Name, "Pod-Selector", Labels}
await k.pods_log({ name: "<pod>", namespace: "default", tail: 500 });
```

RBAC walls (unchanged, re-confirmed by non-attempt): `Secrets` get/list **denied** — the rendered `infra-forgejo-inline-config` app.ini is NOT readable via MCP, so the port-25 conclusion rests on the values file + Forgejo source, not on reading app.ini; no pod exec at any tier (AGENTS.md) — an in-pod `nc`/`swaks` probe of `smtp-relay-mail:587`, or a mailcow-side delivery check, is a **human-run leg** if ever needed.

## 9. Drift since the 2026-12-11 exploration (all benign)

- `git log --since=2026-12-10 -- charts/forgejo custom-values/infra services/infra charts/smtp-relay`: chart version bumps only (`charts/forgejo → 2026.12.3`, `charts/smtp-relay → 2026.12.2` + Chart.lock heal), `mail` chart dep 5.2.1 (live labels already show it), `forgejo-helm` dep 17.3.4 (#231), and **`7bf255875` #251 "dep(infra): point infra chart sources at the Forgejo registry"** — flipped `services/infra/prod` chart sources/annotations to `https://git.spencerslab.com/api/packages/curatedforest/helm` and pinned `external-secrets-bitwarden: 2026.12.2`. It **added the two `forgejo-mcp-*-token` lines at the top of `custom-values/infra/prod-values.yaml`, shifting the mailer block from lines 81-85 to 88-92** (the Dec 11 DECISIONS/plans citing 81-85 are stale only in line numbers). The `forgejo:` and `smtp-relay:` app entries themselves stay unpinned internal charts. #251's message also records: **`infra-forgejo` is OutOfSync pre-existing (cf-122 SSA-era delta) — do not attribute that to this ticket's change.**
- New NetworkPolicy `global-forgejo-mcp-proxy` in ns `default` — selects only toolhive MCP pods; irrelevant to mail (probe Q-3).
- No config values affecting mail changed anywhere on the forgejo or relay path.

## 10. Gotchas for the pipeline (beyond the fix itself)

- **custom-values is loaded by ArgoCD via cluster-registration secret annotations** (`values.repo` / `services.infra.customValuesUrls`, see #251's instance-side leg note) — a `custom-values/` change deploys like any other value file, no chart bump needed. `charts/forgejo` untouched ⇒ no CI chart bump, no `version:` edit (never hand-bump versions).
- **Helm at `~/.local/bin`** — `export PATH=$HOME/.local/bin:$PATH` before suite renders; the OCI forgejo dependency build runs on a **copy under /tmp/opencode** (repo convention, `charts/**/charts` gitignored; `tests/services/infra-forgejo.sh` is the exemplar with its skip-on-unreachable-registry degrade law).
- Render leg for the proof needs the five `bitwardenIds.forgejo*` keys + `domain` supplied via `--set` (top-level `--set` is legitimate for chart-root keys) — `tests/services/infra-forgejo.sh` t5 already extracts the infra/dev `forgejo:` block this way; `chunks/C01.md` spells the exact assertions.
- Do NOT touch dev: no smtp-relay on dev (user decision 2026-10-12), card is infra-only. `tests/services/infra-forgejo.sh` includes a dev-parity leg — keep it passing.
- The `-pr` run class ends in a PR; validation of actual delivery (test email + relay/forgejo log check + mailcow receipt) is necessarily **post-merge/post-sync** — a deploy-watch stage, matching the plan's "Post-deploy validation".

## 11. Probes run (all read-only, this run 2026-12-17)

- Repo: `git status` (branch `cf-206-feat-forgejo-email-smtp-relay` clean vs main except the untracked ticket folder), `git log` for `76e0fdac8` / `-S SMTP_ADDR` / `--since=2026-12-10` per-area; reads of `charts/forgejo/{Chart.yaml,values.yaml}`, `charts/smtp-relay/{Chart.yaml,values.yaml,templates/secret-smtp.yaml}`, `services/infra/prod/values.yaml`, `custom-values/infra/prod-values.yaml`, `chunks/C01.md`, plan + DECISIONS + STATE + FRICTION of the prior run.
- Q-1 `readonly-infra-kubernetes` pods@default → `infra-forgejo-5bf8bbdd9c-lw8sg`, `pg-forgejo-1`, the relay pod `smtp-relay-mail-0`; Service `smtp-relay-mail` → ClusterIP 10.43.242.80, port 587 only, `mail-5.2.1` labels.
- Q-2 Endpoints → `10.42.0.149:587`; ConfigMap → outbound-only postfix keys, **no `smtpd_*`**; relay pod image `ghcr.io/bokysan/postfix:5.2.1`, single containerPort 587; forgejo pod images `code.forgejo.org/forgejo/forgejo:17.0.2-rootless` (main + 3 init), ports 2222/3000.
- Q-3 NetworkPolicy list@default → 13 policies, none selecting forgejo/relay pods. Logs: forgejo tail 500 → no mail lines; relay tail 200 → no postfix traffic.
- Q-4 Deployment `infra-forgejo` → revision 10, pod annotations `checksum/config`, `checksum/oauth_0`; release object name `infra-forgejo`.
- Upstream: forgejo.org **v17.0** Configuration Cheat Sheet (Mailer, Service, Admin sections) fetched and checked today.

## 12. Open questions (hand-up)

1. **PROTOCOL on 587** — plaintext `smtp` vs `smtp+starttls`: only the image's master.cf (not the readable ConfigMap) says whether the submission port advertises STARTTLS. The existing plan/DECISIONS already ruled: ship plaintext + `SMTP_PORT: "587"`, flip to `smtp+starttls` (+ `FORCE_TRUST_SERVER_CERT: true` if the cert is untrusted) only if the deploy-stage test email fails. Needs research: **no** — one test email settles it.
2. **Push/event notifications scope** — the card names them, so `ENABLE_NOTIFY_MAIL: true` belongs in the change (already in the plan's C01). Confirm at plan approval; no unknowns block it.
3. **Test-email mechanics at deploy stage** — no pod exec, so the validation leg is: trigger a mail event app-side (e.g. add a watcher/invite a user, or password-reset flow) and read forgejo + relay logs via `readonly-infra-kubernetes`; actual mailbox receipt at mailcow is the human's eye. Flag in the run's report which evidence was reachable.

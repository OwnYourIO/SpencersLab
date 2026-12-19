# PLAN: Forgejo email support via smtp-relay (infra)
feature: 2026/2026-12-cf-206-feat-forgejo-email-smtp-relay
card: `CARD.yaml` — BOARD RUN (AD-206, id `cZgg84FM42JmhrbEv`, AI-Dev board). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze.

> **Status — FINAL, awaiting approval.** Re-verified against HEAD `6cf979e2d` on 2026-12-17 (plan finalize pass, resumed after the 2026-12-11 run died at this gate). Every line citation below was re-read on the current tree; the two facts that moved since Dec 11 are corrected in place and logged in `DECISIONS.md`. `STATE.json` keeps `plan_status: "draft"` — approval is the owner's act, taken in the batched round over the Open questions section.

## Goal

Forgejo's infra mailer block already exists (`custom-values/infra/prod-values.yaml:88-92`) but is broken as written — it sets `PROTOCOL: "smtp"` with no `SMTP_PORT`, so Forgejo 17 infers port **25** while the `smtp-relay-mail` Service exposes **only 587** (live re-verified 2026-12-17, `EXPLORE.md` §3), and no mail has ever been delivered. This plan fixes the port, enables push/event watcher notifications, and validates end-to-end with a test email — a one-file config change plus a focused test, not a new integration.

## Out of scope

- **The dev Forgejo instance** (`dev-forgejo`, `git.scifi.farm`) — no smtp-relay exists on dev (user decision 2026-10-12) and the card is infra-only ("Services ticked: infra"). Re-verified 2026-12-17: no `mailer` key in `custom-values/dev/prod-values.yaml`. Do not touch `custom-values/dev/`.
- **New ExternalSecret / Bitwarden item** — the relay requires **no client SMTP auth** (no `smtpd_*` keys in its live ConfigMap; every in-repo consumer connects credential-less). The card's "wire the SMTP credentials through ExternalSecret + Bitwarden" premise is **vacuous** for the Forgejo side; the only SMTP credentials in the lab (Bitwarden `876515bc-…`) are the relay→mailcow SASL hop, already wired by `charts/smtp-relay`. Record this explicitly in the run's report so it is not read as a skipped step.
- **Rebuilding the mail stack** — this is one integration (Forgejo → smtp-relay), not a mail-stack rebuild. The smtp-relay chart, its relay→mailcow hop, and mailcow are untouched.
- **Any chart change** — the fix rides `custom-values/infra/prod-values.yaml` (per-instance values); `charts/forgejo/` and `charts/smtp-relay/` are unchanged, so no CI chart bump and no `version:`/`Chart.lock` edit (never hand-bump versions).
- **Two pre-existing reds on this branch's path** (Open question 5): the `services/proxy-local/prod/Chart.lock` skew that blocks `infra-forgejo.sh` t1, and `forgejo-lfs.sh` t11's fork-base blast-radius clause. Neither is this ticket's file and neither is healed here.

## Commands

The change is in `custom-values/infra/prod-values.yaml` (per-instance values), **not** a chart — but the forgejo chart is what renders that config into the `infra-forgejo-inline-config` Secret → `app.ini` (via the subchart's `init-app-ini` / environment-to-ini), so the render is the real validation.

**Env prep (new since Dec 11, both legs measured 2026-12-17):**

```bash
export PATH=$HOME/.local/bin:$PATH                                                   # helm lives here; without it the helm legs silently skip
helm repo add curatedforest https://git.spencerslab.com/api/packages/curatedforest/helm   # the infra umbrella's `samba` dep sources there since #251
```

Without the repo entry, `helm dependency build` of `services/infra/prod` dies at `no repository definition for https://…/curatedforest/helm` — a hard FAIL (not a skip) in the suites' error classifier. Vendored chart tarballs are not committed, so dependency builds + renders run on COPIES under `/tmp/opencode` (repo convention: `charts/**/charts` is gitignored).

- test: `bash tests/services/forgejo-mailer.sh` — NEW (this chunk): renders `charts/forgejo` with the infra custom-values `forgejo:` block and asserts the mailer/service config reaches the inline-config Secret (see `chunks/C01.md`). **Unaffected by umbrella lock skew** — it dependency-builds only `charts/forgejo` (OCI dep, verified reachable: `helm dependency build` → `forgejo:17.3.4` pulled, 2026-12-17).
- test: `bash tests/services/infra-forgejo.sh` — REGRESSION, **baseline-relative**: this suite is RED at pristine HEAD `6cf979e2d` at t1, exit 1 before any leg runs, because `services/proxy-local/prod/Chart.yaml` pins external-dns `1.24.0` (renovate `0b36e51f9`) while its `Chart.lock` still records `1.23.0` → `the lock file (Chart.lock) is out of sync`. Receipt: `/tmp/opencode/cf-206-infra-forgejo-baseline2.log`. **Dev must re-measure this baseline BEFORE the change**; the passing shape for this ticket is *identical to baseline* (red only at t1 on the lock skew). The substance of t6 (trio greps, sentinel 1:1) — the legs our change could actually disturb — is covered by the two greps below, which run regardless. Do NOT heal the lock in this chunk (Open question 5).
- lint: `helm lint charts/forgejo` — passes in place (0 failed; the `missing these dependencies: forgejo` WARNING is the un-vendored OCI dep, expected) and on the `/tmp` copy with deps built.
- render: `helm template infra-forgejo <copy-of-charts/forgejo> -f <extracted infra forgejo: block> --set bitwardenIds.forgejo=u --set bitwardenIds.forgejo-admin=u --set bitwardenIds.forgejo-pg=u --set bitwardenIds.forgejo-sso=u --set bitwardenIds.forgejo-s3=u --set domain=spencerslab.com` — the config-render proof (the new test performs this; the exact extraction shape is `infra-forgejo.sh` t5's `forgejo:`-block dump). Two shapes matter: the **release name must be `infra-forgejo`** (that is the ArgoCD release name; without it the Secret renders as `forgejo-inline-config`), and the ini body lands under **`stringData`**, one `KEY=value` line per ini key.
- grep (service trio, regression): `grep -nE 'forgejo' services/infra/prod/values.yaml services/proxy-local/prod/values.yaml` — trio legs verified present at HEAD 2026-12-17: `charts.forgejo` at `services/infra/prod/values.yaml:33-35`, `ingress.subdomains.git`/`.forgejo` → `infra-forgejo-http:3000` at lines 101-106, `proxy.subdomains.git`/`.forgejo` → `target: infra` in `services/proxy-local/prod/values.yaml:121-130`. Untouched by this change.
- grep (secrets 1:1, vacuous here): every `OVERRIDE_VIA_CUSTOM_VALUES` in `charts/forgejo/values.yaml:17-36` (five keys: `forgejo`, `forgejo-admin`, `forgejo-pg`, `forgejo-sso`, `forgejo-s3`) matched 1:1 by `custom-values/infra/prod-values.yaml:51-64` — verified at HEAD. This change adds **no** sentinel and **no** `bitwardenIds` key (the relay needs no client auth), so the 1:1 match is undisturbed; `tests/services/infra-forgejo.sh` t6 pins the exact five-key set.

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Wire Forgejo mailer to smtp-relay (`SMTP_PORT` + `ENABLE_NOTIFY_MAIL`) + test | S | 1 | [] | — (single file + one test; no interface to precede) |

## Wave order

1. C01

One chunk. The change is a single-file config edit plus one focused test; there is no interface to land first and no consumer to follow. The **test-email validation is a deploy-stage activity** (it requires the change to be synced by ArgoCD first), not a code chunk — see "Post-deploy validation" below.

## Post-deploy validation (deploy stage — Human in the Loop)

The card's deliverable "a validated test email" cannot run until ArgoCD syncs the change, so it is a deploy-stage step, not a code chunk. The Lifecycle ticks `Deployment` and `HITL` ticks `Final Review` + `Deployment`, so this leg is owner-visible.

0. Note the rollout is automatic: the live Deployment's pod template carries `checksum/config` (`EXPLORE.md` §1, probe Q-4), so the inline-config change re-hashes and rolls `infra-forgejo` on sync — no manual restart leg. And `infra-forgejo` is **already OutOfSync pre-existing** (cf-122 SSA-era delta, recorded in #251's message): do not attribute that diff to this change.
1. Confirm ArgoCD synced `infra-forgejo` and the `infra-forgejo-inline-config` Secret now carries `SMTP_PORT=587` (readable only by a human — MCP `Secrets` get/list is denied; the port-25 conclusion rests on the values file + Forgejo source, not on reading app.ini).
2. Trigger a Forgejo mailer event (admin UI test email, or an action that sends notification mail: invite a user / password reset; watcher mail needs the new `ENABLE_NOTIFY_MAIL`). No pod exec at any tier, so an in-pod `nc`/`swaks` probe is a human-run leg.
3. Check Forgejo logs for mailer activity/errors: `readonly-infra-kubernetes` `pods_log` on `infra-forgejo-*` (ns `default`).
4. Check relay logs for a postfix connection: `pods_log` on `smtp-relay-mail-0` (ns `default`).
5. Confirm delivery (mail received at the FROM/recipient) — the mailcow-side receipt is the human's eye. Say in the report which evidence was reachable.

If plaintext-on-587 fails (relay demands STARTTLS), flip `PROTOCOL` to `"smtp+starttls"` (it infers 587) and re-test; add `FORCE_TRUST_SERVER_CERT: true` only if the relay cert is not in the pod's trust store (Open questions 1 and 4).

## Risks / assumptions

- **The relay needs no client auth** (no `smtpd_*` keys; all consumers credential-less) — so no Forgejo-side secret is wired. This is the card's secrets premise being vacuous, not a skipped step.
- **`PROTOCOL` stays `"smtp"`** (plaintext on 587), matching the karakeep (`SMTP_SECURE: "false"`) / wekan (`ignoreTLS=true`) precedent and the relay's lack of `smtpd_tls_*`/`smtpd_sasl_*`. The test email is the arbiter; the fallback is `"smtp+starttls"` (Open question 1).
- **`ENABLE_NOTIFY_MAIL` rides the infra custom-values, not the chart** — the chart's `service:` block (`charts/forgejo/values.yaml:107-109`) is shared by dev+infra; the mailer (and thus watcher mail) is infra-only, so the flag belongs in the per-instance slice. Deep-merge re-proven on the current tree 2026-12-17: `ENABLE_NOTIFY_MAIL=true` lands in the rendered `[service]` **alongside** `ALLOW_ONLY_EXTERNAL_REGISTRATION=true` + `DISABLE_REGISTRATION=false`, and `SMTP_PORT=587` lands in `[mailer]` beside the four existing keys (render receipts in `chunks/C01.md`).
- **Do NOT add `gitea.additionalConfigFromEnvs` to custom-values** — it is the chart's one static env surface and a slice that overrides it replaces the whole list (chart law, `charts/forgejo/values.yaml:188-194`). New mailer config rides `gitea.config.mailer.*` (the proven path).
- **The original "test issue triggers a mailer event" step was never evidenced** (`EXPLORE.md` §2/§7 — today's log probe again shows zero mail traffic on either side) — treat port-25 as the root cause and re-validate end-to-end (Open question 3).
- **`forgejo-lfs.sh` t11 turns red on this branch by construction**: its blast-radius clause diffs the working tree against `merge-base HEAD main` and fails if anything under `services/`, `charts/forgejo-runner/`, `custom-values/infra` or `custom-values/gpu` changed outside its admitted set (`tests/services/forgejo-lfs.sh:94` for `DIFF_BASE`, `:1578-1583` for the clause). Our file is `custom-values/infra/**` and is not admitted. The leg is another ticket's scope tripwire (cf-122) that self-heals once the branch lands (the base then equals the tip). Do not run that suite as a C01 gate and do not edit it here — remedy if a green sweep is wanted is one entry in its `admitted` set naming this ticket (the cf-178 C03 gpu-hop precedent). Open question 5.

## Open questions

Recorded per the batched-question protocol — best guess taken, work continues on it; nothing is asked until this plan is presented.

1. **`PROTOCOL` on 587 — plaintext `"smtp"` vs `"smtp+starttls"`.** Best guess: keep `"smtp"` (the explorer's grounded lean, re-confirmed 2026-12-17 — karakeep/wekan precedent, no `smtpd_tls_*`/`smtpd_sasl_*` on the relay). Impact: if wrong, the test email fails to deliver; flip to `"smtp+starttls"` (infers 587) and re-test. Settled empirically by the deploy-stage test email, not by research.
2. **Push/event watcher mail — add `[service] ENABLE_NOTIFY_MAIL: true`?** Best guess: **yes** (the card lists "push/event notifications"; the v17.0 cheat-sheet records the key defaulting to false and requiring the mailer). Impact: if no, watcher/push mail does not flow, but account mail (invitations, password resets) still works via `[mailer] ENABLED`. Added in C01.
3. **Was the mailer ever validated?** No evidence the original "test issue triggers a mailer event" step ran (`EXPLORE.md` §2), and the relay's live log still shows zero postfix mail traffic (§7, probed again 2026-12-17). Best guess: treat port-25 as the root cause and re-validate end-to-end. Impact: the test email is the first real validation; a failure there is a new finding, not a regression of this change.
4. **`FORCE_TRUST_SERVER_CERT`** — only relevant if `PROTOCOL=smtp+starttls` is chosen and the relay cert is not in the pod's trust store. Best guess: not needed now (plaintext). Impact: only if Open question 1 flips to starttls.
5. **Do the two pre-existing reds get healed inside this ticket?** `infra-forgejo.sh` is blocked at t1 by the `services/proxy-local/prod/Chart.lock` skew (verified healable by one `helm dependency update` in a `/tmp` copy — external-dns 1.24.0 is published), and `forgejo-lfs.sh` t11 reddens on any `custom-values/infra` change. Best guess: **no** — C01's file set stays exactly `custom-values/infra/prod-values.yaml` + `tests/services/forgejo-mailer.sh`; both are reported as follow-up cards (a renovate lock heal, and a t11 admit line) and `infra-forgejo.sh` is judged baseline-relative. Impact: if the owner wants a fully-green `tests/services` sweep on this branch, C01 grows two out-of-scope edits (one dep-lane file, one suite owned by cf-122) and its review blast radius grows with them.

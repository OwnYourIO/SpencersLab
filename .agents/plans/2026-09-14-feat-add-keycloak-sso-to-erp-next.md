# Plan: Add Keycloak OIDC SSO to ERPNext (erp-next) on grow

## Goal

Users can log into ERPNext (`https://erp.spencerslab.com`) with their Keycloak
identity. ERPNext/Frappe acts as an OIDC relying party using the **built-in
Frappe "Social Login Key" DocType** (`Social Login Provider = Custom`) pointed
at the lab Keycloak realm `SpencersLab` — no plugin/custom app required. The
Social Login Key is created/updated **idempotently in-cluster** by an ArgoCD
PostSync Job running `bench execute`, with the Keycloak client secret sourced
from Bitwarden via ExternalSecret. The site `host_name` is set so Frappe builds
`https://` OAuth redirect URIs behind the proxy chain. The existing proxy-local
edge Keycloak forward-auth is **kept** (defense-in-depth, user decision); this
plan adds app-level SSO on top.

Adapted from the provided "Keycloak OIDC/SSO for ERPNext v16 on k3s + ArgoCD"
guide to this repo's wrapper-chart + Bitwarden + ApplicationSet conventions.

## Skills

Code agent must load (fresh session):

- `helm-chart-creation` — wrapper-chart templates, ExternalSecret/Bitwarden
  sentinel + custom-values conventions, validation steps.
- `gitops-workflows` — ArgoCD hook semantics (PostSync, hook-delete-policy),
  automated sync behavior.
- `kubernetes-skill` — Job manifest quality, security contexts, resource
  hygiene.

## MCP Servers

- `readonly-grow-kubernetes` — verify Job/Pod/Secret/ConfigMap/ExternalSecret
  on grow; read the configure-keycloak Job logs.
- `readonly-gpu-kubernetes` — ArgoCD runs on gpu; inspect the `grow-erp-next`
  Application sync/health and hook status if needed.
- `admin-grow-kubernetes` — ONLY if remediation is required (e.g. delete a
  failed hook Job to force re-run); ask the user for explicit confirmation
  first. (No tier grants pod exec — if a `bench` command must be run inside a
  pod, present the exact `kubectl exec` to the user to run.)

## Verified context

Repo recon (all paths read in this worktree):

- `charts/erp-next/` — wrapper chart around `erpnext 8.0.79`
  (`https://helm.erpnext.com`), version 1.0.1. `values.yaml` has top-level
  `bitwardenIds:` sentinels (`erp-next`, `erp-next-db`) and the whole subchart
  config under the `erpnext:` key; `fullnameOverride: erp-next`;
  `erpnext.image.repository/tag = frappe/erpnext:v16.34.2`. `jobs.custom` is
  already consumed by `erp-next-create-site` (the no-xtrace create-site
  replacement), so the Keycloak job MUST be a separate wrapper template, not
  another `jobs.custom`.
- `charts/erp-next/templates/` — `secret-erp-next.yaml` (Administrator creds →
  Secret `erp-next-admin`), `secret-erp-next-db.yaml` (MariaDB root → Secret
  `erp-next-db`), `mariadb-erp-next.yaml`, `pvc-erp-next.yaml` (PVC `erp-next`,
  resource-policy keep). These confirm the one-file-per-ExternalSecret pattern
  to copy for the SSO secret.
- frappe/erpnext chart 8.0.79 pulled to `/tmp/kilo/erpnext-keycloak/erpnext`
  and inspected: `templates/job-custom.yaml` (the `jobs.custom` renderer —
  single job, already used), `job-configure-bench.yaml` (writes
  `common_site_config.json` via `bench set-config`; supports command/args
  override but that is fragile), `deployment-nginx.yaml`
  (`frappeSiteNameHeader: $host`), values defaults
  (`podSecurityContext.supplementalGroups: [1000]`,
  `securityContext.capabilities.add: [CAP_CHOWN]`).
- Frappe v16 `frappe/utils/oauth.py` (fetched, version-16 branch):
  `get_redirect_uri()` returns `frappe.utils.get_url(<relative redirect_url>)`
  → **`conf.host_name` controls the scheme/host of the OAuth redirect_uri**, so
  setting `host_name` to the public https URL is the robust proxy fix.
  `get_oauth2_providers()` builds authorize/token URLs as `base_url + <relative
  path>` when `custom_base_url` is set, and uses `api_endpoint` verbatim when
  it is a full URL → **enter the userinfo endpoint as a full absolute URL**.
  The Custom provider path authenticates via the **userinfo** endpoint
  (`login_via_oauth2` → `get_info_via_oauth`, not id_token). User matching is by
  **lowercased `email` claim**; `user_id_property` (use `sub`) is only stored
  for account linking. New users are created as **Website User** (no desk
  access).
- Keycloak (live `.well-known/openid-configuration` fetch): issuer
  `https://login.spencerslab.com/realms/SpencersLab`; endpoints
  `.../protocol/openid-connect/{auth,token,userinfo,logout}`. Modern `/realms/`
  path (no `/auth` prefix). `charts/keycloakx` sets `http.relativePath: /` and
  `KC_HOSTNAME https://login.{{ .Values.domain }}`; there is **no realm/client
  GitOps automation** — clients are created manually in the admin console.
- Existing SSO pattern `services/home/prod/templates/paperless-secrets.yaml`:
  Bitwarden `<service>-sso` LOGIN item → username=client_id, password=client
  secret, server_url `https://login.{{ .Values.domain }}/realms/<realm>/...`.
  `charts/hivetools/templates/mcpoidcconfig-keycloak.yaml` uses
  `issuer: https://login.{{ .Values.domain }}/realms/{{ .Values.keycloak.realm }}`
  — confirms `.Values.domain` is available in wrapper charts and the realm is
  `SpencersLab`.
- Proxy: `services/proxy-local/prod/values.yaml` `erp: {target: erp-next}` uses
  the default hub chain (crowdsec + Keycloak forward-auth). **Kept unchanged**
  (user decision). Crowdsec-only precedent (`okd`, `paste`) documented but NOT
  used here.
- Custom-values merge: `services/grow/prod/templates/appset.yaml` loads
  `custom-values/grow/prod-values.yaml` (via `services.grow.customValuesUrls`)
  into the base chart; `charts/base/templates/appset-charts.yaml` slices
  `index $.Values <appName>` as each app's values. So the `erp-next:` block in
  custom-values becomes the erp-next app's values and overrides the chart's
  `bitwardenIds` sentinels (proven today by `erp-next` / `erp-next-db`).

Cluster state relied on (from the implemented erp-next plan + readonly MCP):

- grow single node; ERPNext site `erp.spencerslab.com` created by
  `erp-next-create-site`; PVC `erp-next` (RWO local-path) shared by all frappe
  pods/jobs on the single node (RWO allows multi-pod mount on one node).
- Keycloak reachable from grow pods at `https://login.spencerslab.com`
  (same path paperless/home uses for server-to-server OIDC calls).

Render checks performed: the NEW templates were render-validated on a
throwaway copy of charts/erp-next in /tmp (helm lint clean; helm template
exit 0 with domain=spencerslab.com + dummy bitwardenIds): ConfigMap
erp-next-keycloak-script embeds the full script via .Files.Get; Job
erp-next-configure-keycloak renders the PostSync/BeforeHookCreation
annotations, backoffLimit 5, image frappe/erpnext:v16.34.2 (from chart
values), SITE_NAME=erp.spencerslab.com, FRAPPE_PUBLIC_URL,
KEYCLOAK_BASE_URL=https://login.spencerslab.com/realms/SpencersLab,
PYTHONPATH=/scripts, secretKeyRefs to erp-next-sso, PVC erp-next; ExternalSecret
erp-next-sso-secret resolves both remoteRefs; 0 OVERRIDE_ sentinels leaked.
The code agent re-runs these checks against the real chart (commands below).

## Design decisions

1. **Built-in Social Login Key (Custom provider), not a community app.**
   Frappe natively supports Keycloak as an OIDC client; no frappe-oidc-extended
   / custom app needed for login. (Role/group mapping would need
   frappe-oidc-extended later — out of scope.)
2. **Automation = wrapper-chart PostSync Job running `bench execute`** (guide
   Option A), NOT `jobs.custom` (already used by create-site) and NOT the REST
   API (would need bootstrapped API creds). The Job is an ArgoCD
   `PostSync` hook with `hook-delete-policy: BeforeHookCreation`: it runs AFTER
   the main sync (configure + create-site) completes, is deleted/recreated on
   each sync (so Job `spec.template` immutability is a non-issue, unlike the
   plain configure/create-site jobs), and re-applies idempotently.
3. **`host_name` set in the same Job** via `bench --site <site> set-config
   host_name <public-url>` (writes site_config.json). This makes
   `frappe.utils.get_url()` — and therefore the OAuth `redirect_uri` — use
   `https://erp.spencerslab.com` regardless of how the proxy chain forwards
   X-Forwarded-Proto. This is the robust fix the guide and Frappe forum
   recommend for OAuth-behind-proxy.
4. **Keycloak client credentials via ExternalSecret + Bitwarden** (repo
   standard), item `erp-next-sso` (username=client_id, password=client secret),
   mirroring `secret-erp-next.yaml`/`secret-erp-next-db.yaml` and the
   paperless-sso pattern. Target Secret `erp-next-sso`, consumed by the Job.
5. **Realm/host templated from `.Values.domain`** (`login.{{ .Values.domain }}`,
   realm `SpencersLab`) to match hivetools/keycloakx precedent; site/public host
   templated as `erp.{{ .Values.domain }}` and MUST equal the create-site
   `SITE_NAME` (`erp.spencerslab.com`).
6. **Image referenced from chart values**
   (`{{ .Values.erpnext.image.repository }}:{{ .Values.erpnext.image.tag }}`)
   so the Job automatically tracks the deployed frappe/erpnext tag — no
   hard-coded duplicate to drift.
7. **Edge auth kept** (user decision): proxy-local `erp` stays on the default
   crowdsec + Keycloak forward-auth chain. No proxy changes. Consequence:
   Frappe API/mobile token clients remain blocked at the edge (accepted
   trade-off, same as before); users authenticate at the edge then click
   "Login with keycloak" (silent re-auth via the existing Keycloak SSO
   session).
8. **Sign-ups = Allow** (user decision): first Keycloak login auto-creates the
   Frappe user (as Website User). Make it a values knob (`sso.signUp`) so it
   can be tightened to `Deny` later without code changes.
9. **Password login NOT disabled** (break-glass retained). Enforcing SSO-only
   (`disable_user_pass_login`) is a future hardening step, deliberately out of
   scope until a non-SSO recovery path is confirmed.
10. **Script shipped as a real file** (`charts/erp-next/scripts/
    configure_keycloak.py`) embedded into a ConfigMap via `.Files.Get`, keeping
    it lintable and free of Helm templating risk.

## Changes

Ordered; each step names one file. All new templates are gated on
`{{- if .Values.sso.enabled }}`.

### 1. `charts/erp-next/values.yaml` — [MODIFY]

Add the SSO Bitwarden sentinel and an `sso:` config block.

- In the top-level `bitwardenIds:` map, add a third sentinel:
  ```yaml
  bitwardenIds:
    erp-next: OVERRIDE_VIA_CUSTOM_VALUES
    erp-next-db: OVERRIDE_VIA_CUSTOM_VALUES
    erp-next-sso: OVERRIDE_VIA_CUSTOM_VALUES
  ```
- Append the `sso:` block (top-level, sibling of `erpnext:`):
  ```yaml
  # Keycloak OIDC SSO via the built-in Frappe Social Login Key (Custom
  # provider). templates/job-configure-keycloak.yaml (ArgoCD PostSync hook)
  # idempotently creates/updates the Social Login Key and sets the site
  # host_name; client credentials come from the Bitwarden item erp-next-sso
  # via templates/secret-erp-next-sso.yaml.
  sso:
    enabled: true
    # Social Login Key document/provider name. MUST equal the last path
    # segment of the redirect_url and the suffix of the Keycloak client's
    # Valid Redirect URI.
    providerName: keycloak
    # Allow = auto-create a Frappe user on first Keycloak login (created as
    # Website User; promote to System User + assign roles for desk access).
    # Deny = only pre-provisioned Frappe users may log in.
    signUp: Allow
    keycloak:
      realm: SpencersLab
  ```

### 2. `charts/erp-next/scripts/configure_keycloak.py` — [CREATE]

Idempotent helper invoked by `bench execute configure_keycloak.run` (bench has
already initialized the site + DB connection). Full content:

```python
"""Idempotently configure the Frappe Social Login Key for Keycloak OIDC.

Invoked via `bench --site <site> execute configure_keycloak.run` from the
erp-next-configure-keycloak job. bench has already initialized the site and
connected to the database, so frappe is ready to use. All inputs come from
environment variables (see templates/job-configure-keycloak.yaml).
"""
import json
import os

import frappe


def run():
    provider = os.environ.get("PROVIDER_NAME", "keycloak")
    base_url = os.environ["KEYCLOAK_BASE_URL"]
    fields = {
        "social_login_provider": "Custom",
        "provider_name": provider,
        "enable_social_login": 1,
        "custom_base_url": 1,
        "base_url": base_url,
        "authorize_url": "/protocol/openid-connect/auth",
        "access_token_url": "/protocol/openid-connect/token",
        # Last path segment MUST equal the provider/document name.
        "redirect_url": "/api/method/frappe.integrations.oauth2_logins.custom/" + provider,
        # Full absolute userinfo URL: the Custom provider calls userinfo, and
        # an absolute URL avoids base_url concatenation issues.
        "api_endpoint": base_url + "/protocol/openid-connect/userinfo",
        "auth_url_data": json.dumps(
            {"response_type": "code", "scope": "openid email profile"}
        ),
        "user_id_property": "sub",
        "client_id": os.environ["KEYCLOAK_CLIENT_ID"],
        "client_secret": os.environ["KEYCLOAK_CLIENT_SECRET"],
        "sign_ups": os.environ.get("SIGN_UPS", "Allow"),
    }
    if frappe.db.exists("Social Login Key", provider):
        doc = frappe.get_doc("Social Login Key", provider)
        doc.update(fields)
        doc.save()
    else:
        doc = frappe.get_doc({"doctype": "Social Login Key", **fields})
        doc.insert()
    frappe.db.commit()
    print("Social Login Key '%s' configured (base_url=%s)" % (provider, base_url))
```

### 3. `charts/erp-next/templates/configmap-keycloak-script.yaml` — [CREATE]

```yaml
{{- if .Values.sso.enabled }}
# Python helper executed by the erp-next-configure-keycloak job
# (bench execute configure_keycloak.run). Loaded via .Files.Get so the script
# stays a real, lintable .py file; the file must not contain Helm markers.
apiVersion: v1
kind: ConfigMap
metadata:
  name: erp-next-keycloak-script
data:
  configure_keycloak.py: |
{{ .Files.Get "scripts/configure_keycloak.py" | indent 4 }}
{{- end }}
```

### 4. `charts/erp-next/templates/secret-erp-next-sso.yaml` — [CREATE]

```yaml
{{- if .Values.sso.enabled }}
# Keycloak OIDC client credentials for ERPNext from the Bitwarden LOGIN item
# erp-next-sso: username = Keycloak client_id, password = client secret.
# Target Secret erp-next-sso is consumed by the erp-next-configure-keycloak
# job (KEYCLOAK_CLIENT_ID / KEYCLOAK_CLIENT_SECRET).
apiVersion: external-secrets.io/v1
kind: ExternalSecret
metadata:
  name: erp-next-sso-secret
spec:
  refreshInterval: 1h
  target:
    name: erp-next-sso
    creationPolicy: Owner
  data:
    - secretKey: client_id
      sourceRef:
        storeRef:
          name: bitwarden-login
          kind: SecretStore
      remoteRef:
        key: '{{ index .Values "bitwardenIds" "erp-next-sso" }}'
        property: username
        # Boiler plate needed for ArgoCD to not complain about a mismatch.
        conversionStrategy: Default
        decodingStrategy: None
        metadataPolicy: None
    - secretKey: client_secret
      sourceRef:
        storeRef:
          name: bitwarden-login
          kind: SecretStore
      remoteRef:
        key: '{{ index .Values "bitwardenIds" "erp-next-sso" }}'
        property: password
        # Boiler plate needed for ArgoCD to not complain about a mismatch.
        conversionStrategy: Default
        decodingStrategy: None
        metadataPolicy: None
{{- end }}
```

### 5. `charts/erp-next/templates/job-configure-keycloak.yaml` — [CREATE]

```yaml
{{- if .Values.sso.enabled }}
# Idempotently configures Frappe for Keycloak OIDC SSO:
#   1. sets the site host_name so Frappe builds https:// OAuth redirect URIs
#      behind the proxy (get_redirect_uri -> frappe.utils.get_url -> host_name),
#   2. runs the idempotent Social Login Key create/update script.
# ArgoCD PostSync hook: runs AFTER the main sync (configure + create-site) is
# healthy; BeforeHookCreation deletes the previous run so re-syncs are safe and
# Job spec immutability is not a concern. The script is importable because
# PYTHONPATH points at the ConfigMap mount (/scripts).
apiVersion: batch/v1
kind: Job
metadata:
  name: erp-next-configure-keycloak
  annotations:
    argocd.argoproj.io/hook: PostSync
    argocd.argoproj.io/hook-delete-policy: BeforeHookCreation
spec:
  backoffLimit: 5
  template:
    metadata:
      labels:
        app.kubernetes.io/name: erp-next-configure-keycloak
    spec:
      restartPolicy: Never
      securityContext:
        supplementalGroups: [1000]
      initContainers:
        - name: wait-for-site
          image: "{{ .Values.erpnext.image.repository }}:{{ .Values.erpnext.image.tag }}"
          imagePullPolicy: {{ .Values.erpnext.image.pullPolicy }}
          command: ["bash", "-c"]
          args:
            - >
              until [ -f /home/frappe/frappe-bench/sites/${SITE_NAME}/site_config.json ]; do
              echo "Waiting for site ${SITE_NAME} to be created...";
              sleep 5;
              done;
              echo "Site ${SITE_NAME} present.";
          env:
            # MUST match the create-site SITE_NAME (erp.<domain>).
            - name: SITE_NAME
              value: "erp.{{ .Values.domain }}"
          volumeMounts:
            - name: sites-dir
              mountPath: /home/frappe/frappe-bench/sites
      containers:
        - name: configure-keycloak
          image: "{{ .Values.erpnext.image.repository }}:{{ .Values.erpnext.image.tag }}"
          imagePullPolicy: {{ .Values.erpnext.image.pullPolicy }}
          command: ["bash", "-c"]
          args:
            # No `set -x`: would echo the client secret into the logs.
            - >
              cd /home/frappe/frappe-bench &&
              bench --site ${SITE_NAME} set-config host_name ${FRAPPE_PUBLIC_URL} &&
              bench --site ${SITE_NAME} execute configure_keycloak.run
          env:
            - name: SITE_NAME
              value: "erp.{{ .Values.domain }}"
            - name: FRAPPE_PUBLIC_URL
              value: "https://erp.{{ .Values.domain }}"
            - name: KEYCLOAK_BASE_URL
              value: "https://login.{{ .Values.domain }}/realms/{{ .Values.sso.keycloak.realm }}"
            - name: PROVIDER_NAME
              value: "{{ .Values.sso.providerName }}"
            - name: SIGN_UPS
              value: "{{ .Values.sso.signUp }}"
            # Makes /scripts (ConfigMap mount) importable for bench execute.
            - name: PYTHONPATH
              value: "/scripts"
            - name: KEYCLOAK_CLIENT_ID
              valueFrom:
                secretKeyRef:
                  name: erp-next-sso
                  key: client_id
            - name: KEYCLOAK_CLIENT_SECRET
              valueFrom:
                secretKeyRef:
                  name: erp-next-sso
                  key: client_secret
          securityContext:
            capabilities:
              add:
                - CAP_CHOWN
          volumeMounts:
            - name: sites-dir
              mountPath: /home/frappe/frappe-bench/sites
            - name: scripts
              mountPath: /scripts
      volumes:
        - name: sites-dir
          persistentVolumeClaim:
            claimName: erp-next
        - name: scripts
          configMap:
            name: erp-next-keycloak-script
{{- end }}
```

### 6. `custom-values/grow/prod-values.yaml` — [MODIFY]

Add the real UUID under the existing app-scoped `erp-next:` block (value
provided by the user — see prerequisites):

```yaml
erp-next:
  bitwardenIds:
    erp-next: f7b628ec-2544-4c28-a476-b1a501487d99
    erp-next-db: 880ce9a1-ce6b-42f4-bbf0-b4c300308383
    erp-next-sso: <UUID of Bitwarden login item "erp-next-sso">
```

### User prerequisites (outside this repo — do before/with the merge)

- **Create the Keycloak client** in realm `SpencersLab` (admin console
  `https://login.spencerslab.com`, no GitOps automation exists):
  - Client type: OpenID Connect; **Client ID: `erpnext`**.
  - **Client authentication: ON** (confidential → generates a client secret
    under the Credentials tab).
  - Standard flow: Enabled. Direct access grants: off.
  - **Valid redirect URIs:**
    `https://erp.spencerslab.com/api/method/frappe.integrations.oauth2_logins.custom/keycloak`
    (last segment MUST equal the provider name `keycloak`).
  - **Web origins:** `https://erp.spencerslab.com`.
  - Client scopes: ensure `email` and `profile` are assigned as Default (they
    are by default; the `email` claim is required for user matching). No custom
    mappers needed.
- **Create Bitwarden LOGIN item `erp-next-sso`**: username = `erpnext` (the
  client ID), password = the client secret from the Credentials tab. Put its
  UUID into step 6.

## Verification

Pre-merge (Code agent):

1. Python syntax check of the helper:
   ```bash
   python3 -m py_compile charts/erp-next/scripts/configure_keycloak.py
   ```
2. Chart lint + render with resolved sentinels (dummy UUIDs + domain):
   ```bash
   helm lint charts/erp-next
   helm template erp-next charts/erp-next \
     --set domain=spencerslab.com \
     --set bitwardenIds.erp-next=t --set bitwardenIds.erp-next-db=t --set bitwardenIds.erp-next-sso=t \
     > /tmp/erp-next-sso-render.yaml
   ```
   Expect: exit 0; ConfigMap `erp-next-keycloak-script` contains the full
   script; ExternalSecret `erp-next-sso-secret` with `key: t`; Job
   `erp-next-configure-keycloak` with PostSync annotations, `PYTHONPATH=/scripts`,
   secretKeyRefs to `erp-next-sso`, image `frappe/erpnext:v16.34.2`; and **no
   `OVERRIDE_` sentinels** anywhere in the output:
   ```bash
   grep -c "OVERRIDE_" /tmp/erp-next-sso-render.yaml   # expect 0
   ```
3. Confirm `.Files.Get` picked the script up (non-empty ConfigMap):
   ```bash
   grep -A3 "configure_keycloak.py:" /tmp/erp-next-sso-render.yaml
   ```
4. custom-values grep:
   ```bash
   grep -n "erp-next-sso" custom-values/grow/prod-values.yaml
   ```

Post-merge (after user merges to main; ArgoCD syncs automatically):

5. `readonly-gpu-kubernetes`: Application `grow-erp-next` Synced/Healthy; the
   PostSync hook Job ran.
6. `readonly-grow-kubernetes`:
   - ExternalSecret `erp-next-sso-secret` Ready; Secret `erp-next-sso` exists
     (keys client_id, client_secret).
   - ConfigMap `erp-next-keycloak-script` exists.
   - Job `erp-next-configure-keycloak` Complete; its logs show
     `Social Login Key 'keycloak' configured ...` and no traceback.
7. **End-to-end:** browse `https://erp.spencerslab.com` → (edge Keycloak
   forward-auth) → ERPNext login page shows a **"Login with keycloak"** button →
   click → Keycloak (silent re-auth) → back to
   `/api/method/frappe.integrations.oauth2_logins.custom/keycloak` → logged in.
   Confirm the browser's redirect used `https://erp.spencerslab.com/...` (not
   http, not an internal IP). Verify the new user appears in ERPNext Users (as
   Website User).

## Risks & open questions

- **`bench execute` module import (PYTHONPATH).** The plan relies on
  `PYTHONPATH=/scripts` making `configure_keycloak` importable by
  `frappe.get_attr`. If the Job logs show
  `ModuleNotFoundError: No module named 'configure_keycloak'`, fallbacks:
  (a) run the script directly with the bench venv python and explicit
  `frappe.init(site=..., sites_path=...)` + `frappe.connect()` instead of
  `bench execute`, or (b) `cp /scripts/configure_keycloak.py apps/` and call
  `bench execute configure_keycloak.run` (apps/ is on the bench path). Diagnose
  via the Job logs (`readonly-grow-kubernetes`); no pod exec is available to
  agents.
- **Bitwarden item is a hard gate.** Until `erp-next-sso` exists and its UUID is
  in custom-values, the ExternalSecret stays NotReady, Secret `erp-next-sso` is
  absent, and the hook Pod waits in CreateContainerConfigError; the Application
  will not be fully Healthy. It self-heals on the next sync once the item/UUID
  land.
- **Keycloak client is manual.** No GitOps automation for Keycloak clients in
  this lab; the client must exist (prerequisite) or logins fail with
  `invalid client`/redirect errors.
- **redirect_uri mismatch** if the Keycloak Valid Redirect URI, the
  `providerName`, or the `redirect_url` last segment drift apart — all three
  must be `keycloak` and the public host must be `erp.spencerslab.com`.
- **host_name correctness.** If `host_name` is not applied, the redirect_uri can
  be `http://` or an internal host → Keycloak rejects it. The Job sets it; check
  the Job logs / `site_config.json` if login fails with redirect errors.
- **New Keycloak users are Website Users** (no ERP desk access) until an admin
  promotes them to System User and assigns roles. Expected Frappe behavior with
  `sign_ups = Allow`.
- **Edge forward-auth kept** (user choice): Frappe API/mobile token clients
  still cannot reach ERPNext (blocked by the hub OIDC redirect). Escape hatch
  later: switch `erp` to the crowdsec-only pattern (`okd`/`paste`).
- **Edge forward-auth vs OIDC callback.** The hub forward-auth is a Keycloak
  plugin middleware (`oidc-keycloak`, `AUTH_TOKEN` cookie) that applies to every
  path, including `/api/method/frappe.integrations.oauth2_logins.custom/keycloak`.
  In the normal flow the browser already holds the `AUTH_TOKEN` cookie from edge
  auth, so the callback passes through to Frappe. If the callback is instead
  bounced to Keycloak (cookie missing/expired), the app-level login breaks —
  remediate by excluding the callback path from the edge forward-auth or
  switching `erp` to crowdsec-only. Verify during the end-to-end test.
- **No true-SSO auto-redirect:** users still see the Frappe login page and click
  "Login with keycloak" (Frappe does not auto-bounce out of the box).
- **No RP-initiated logout:** Frappe logout clears only the Frappe session; the
  Keycloak SSO session survives (re-clicking "Login with keycloak" silently
  re-authenticates). Out of scope.
- **Hook runs on every sync** (idempotent + lightweight). With
  `automated.selfHeal`, unrelated changes re-run it; that is harmless.
- **id_token not signature-verified:** the Custom-provider flow authenticates
  via the userinfo endpoint over TLS (per guide caveat), not full OIDC id_token
  validation.

{{- /*
gk.hostBase — the cluster-scoped host base: subDomain if set, else
clusterName. Single-sourced law (charts/base/templates/cert-manager-wildcard-cert.yaml:24,
mirrored by charts/hivetools/templates/generic-mcp-ingress.yaml:5-8). Tests
non-empty rather than hasKey because this chart's values ship subDomain: ""
explicitly. Kills the home generic-ingress trap where the fallback is the leg
name, rendering <name>.<name> (AD-538 Scout A OQ4).
*/ -}}
{{- define "gk.hostBase" -}}
{{- $root := .root -}}
{{- if $root.Values.subDomain -}}
{{- $root.Values.subDomain -}}
{{- else -}}
{{- $root.Values.clusterName -}}
{{- end -}}
{{- end -}}

{{- /*
gk.host — full host for a gateway leg (dict: root, name, leg).
clusterBase -> <name>.<subDomain|clusterName>.<domain> (mesh host);
serviceNameHost -> the public <host>.<domain> alias;
else -> <name>.<domain>. Empty domain/clusterName yields no usable host —
leg templates refuse to render a host with an empty part.
*/ -}}
{{- define "gk.host" -}}
{{- $root := .root -}}
{{- $leg := .leg -}}
{{- if $leg.clusterBase -}}
{{- printf "%s.%s.%s" .name (include "gk.hostBase" (dict "root" $root)) $root.Values.domain -}}
{{- else if $leg.serviceNameHost -}}
{{- printf "%s.%s" $leg.serviceNameHost $root.Values.domain -}}
{{- else -}}
{{- printf "%s.%s" .name $root.Values.domain -}}
{{- end -}}
{{- end -}}

{{- /* gk.tlsSecret — cert switch of the generic-ingress law: clusterBase docs
get the cluster wildcard, public docs the apex wildcard. */ -}}
{{- define "gk.tlsSecret" -}}
{{- if .clusterBase -}}cluster-wildcard-cert{{- else -}}wildcard-cert{{- end -}}
{{- end -}}

{{- /* gk.backendName — backend service of a leg, the proxy-ingress default
law: explicit targetService, else the static <name>-service. */ -}}
{{- define "gk.backendName" -}}
{{- $leg := .leg -}}
{{- if $leg.targetService -}}
{{- $leg.targetService -}}
{{- else -}}
{{- printf "%s-service" .name -}}
{{- end -}}
{{- end -}}

{{- /*
gk.sso.validate + gk.sso.chain — the role-keyed SSO enum (R2 §E, AD-538
ruling 4). The enum records which middleware NAMES the chain references; the
objects stay hub-owned, so the proxy-local chain strings render only under
emitHubObjects. role/enum pairs outside the matrix fail loud at render —
schema-side the enum is the union of all roles' values (JSON Schema cannot
cross-reference the top-level role from a nested leg).

Ladder (mirror of services/proxy-local/prod/templates/proxy/proxy-ingress.yaml:25-41):
manual middlewares string wins; else the enum composes
  cluster    none|app-oidc        -> no chain (auth is app-native or absent)
  proxy-local hub-default -> entrypoint,userAuth
              redirect     -> entrypoint,default-redirect-<name>@kubernetescrd,allowListRemote
              none         -> entrypoint
              ip-wall      -> entrypoint,allowListRemote
              app-oidc     -> entrypoint
  proxy-remote inherited          -> no chain (edge posture is inherited-from-hub)
*/ -}}
{{- define "gk.sso.chain" -}}
{{- $root := .root -}}
{{- $leg := .leg -}}
{{- $name := .name -}}
{{- $role := $root.Values.role -}}
{{- $sso := $leg.sso | default "" -}}
{{- if not $sso -}}
{{-   if eq $role "proxy-local" -}}{{- $sso = "hub-default" -}}
{{-   else if eq $role "proxy-remote" -}}{{- $sso = "inherited" -}}
{{-   else -}}{{- $sso = "none" -}}
{{-   end -}}
{{- end -}}
{{- if $leg.middlewares -}}
{{-   if eq $role "proxy-local" -}}
{{-     if not $root.Values.emitHubObjects -}}
{{-       fail (printf "generic-k8s: gateway.%s carries a manual middlewares chain but emitHubObjects is false — the hub umbrella templates already emit this annotation; enabling both double-renders the object" $name) -}}
{{-     end -}}
{{-   end -}}
{{-   $leg.middlewares -}}
{{- else if eq $role "cluster" -}}
{{-   if not (has $sso (list "none" "app-oidc")) -}}
{{-     fail (printf "generic-k8s: gateway.%s.sso %q is not valid for role cluster (allowed: none, app-oidc)" $name $sso) -}}
{{-   end -}}
{{- else if eq $role "proxy-remote" -}}
{{-   if ne $sso "inherited" -}}
{{-     fail (printf "generic-k8s: gateway.%s.sso %q is not valid for role proxy-remote (allowed: inherited — the edge runs no IdP plugins, R2 §C)" $name $sso) -}}
{{-   end -}}
{{- else if eq $role "proxy-local" -}}
{{- else -}}
{{-   fail (printf "generic-k8s: unknown role %q" $role) -}}
{{- end -}}
{{- if and (eq $role "proxy-local") (not $leg.middlewares) -}}
{{-   if $root.Values.emitHubObjects -}}
{{-     $mw := $root.Values.hub.middlewares -}}
{{-     if not $mw.entrypoint -}}
{{-       fail (printf "generic-k8s: emitHubObjects needs hub.middlewares.entrypoint — the chain names must match the hub's live Middleware objects exactly") -}}
{{-     end -}}
{{-     if and (eq $sso "hub-default") (not $mw.userAuth) -}}
{{-       fail (printf "generic-k8s: gateway.%s.sso hub-default needs hub.middlewares.userAuth" $name) -}}
{{-     end -}}
{{-     if and (has $sso (list "redirect" "ip-wall")) (not $mw.allowListRemote) -}}
{{-       fail (printf "generic-k8s: gateway.%s.sso %s needs hub.middlewares.allowListRemote" $name $sso) -}}
{{-     end -}}
{{-     if eq $sso "hub-default" -}}{{ $mw.entrypoint }},{{ $mw.userAuth }}
{{-     else if eq $sso "redirect" -}}{{ $mw.entrypoint }},default-redirect-{{ $name }}@kubernetescrd,{{ $mw.allowListRemote }}
{{-     else if eq $sso "ip-wall" -}}{{ $mw.entrypoint }},{{ $mw.allowListRemote }}
{{-     else if or (eq $sso "none") (eq $sso "app-oidc") -}}{{ $mw.entrypoint }}
{{-     else -}}{{ fail (printf "generic-k8s: gateway.%s.sso %q is not valid for role proxy-local (allowed: hub-default, redirect, none, ip-wall, app-oidc)" $name $sso) -}}
{{-     end -}}
{{-   else if eq $sso "inherited" -}}
{{-     fail (printf "generic-k8s: gateway.%s.sso inherited is proxy-remote posture, not valid for role proxy-local" $name) -}}
{{-   end -}}
{{- end -}}
{{- end -}}

{{- /*
gk.homepage.annotations — the centralized gethomepage.dev/* composer (the
card's "one place" line): input is a leg's homepage block, key semantics
byte-aligned with the three live emitters (EXPLORE D.4: proxy-ingress.yaml:45-107
and the gpu/grow generic-ingress copies). Per-key truthiness; widget headers
and extra scalars fan out to widget.headers.<k> / widget.<k>. Placeholder
values ({{HOMEPAGE_VAR_*}}) pass through untouched — substitution is
homepage-side, reading the env of the Secret gk renders (R1 §C).
Emits annotation lines (no leading indent); call with nindent.
*/ -}}
{{- define "gk.homepage.annotations" -}}
{{- $hp := . -}}
{{- if $hp.homepageEnabled }}
gethomepage.dev/enabled: "{{ $hp.homepageEnabled }}"
{{- end }}
{{- if $hp.homepageGroup }}
gethomepage.dev/group: "{{ $hp.homepageGroup }}"
{{- end }}
{{- if $hp.homepageName }}
gethomepage.dev/name: "{{ $hp.homepageName }}"
{{- end }}
{{- if $hp.homepageDescription }}
gethomepage.dev/description: "{{ $hp.homepageDescription }}"
{{- end }}
{{- if $hp.homepageIcon }}
gethomepage.dev/icon: "{{ $hp.homepageIcon }}"
{{- end }}
{{- if $hp.homepageWeight }}
gethomepage.dev/weight: "{{ $hp.homepageWeight }}"
{{- end }}
{{- if $hp.homepageInstance }}
gethomepage.dev/instance: "{{ $hp.homepageInstance }}"
{{- end }}
{{- if $hp.homepageHref }}
gethomepage.dev/href: "{{ $hp.homepageHref }}"
{{- end }}
{{- if $hp.homepageApp }}
gethomepage.dev/app: "{{ $hp.homepageApp }}"
{{- end }}
{{- if $hp.homepageSiteMonitor }}
gethomepage.dev/siteMonitor: "{{ $hp.homepageSiteMonitor }}"
{{- end }}
{{- if $hp.homepagePing }}
gethomepage.dev/ping: "{{ $hp.homepagePing }}"
{{- end }}
{{- if $hp.homepageStatusStyle }}
gethomepage.dev/statusStyle: "{{ $hp.homepageStatusStyle }}"
{{- end }}
{{- if $hp.homepageExternal }}
gethomepage.dev/external: "{{ $hp.homepageExternal }}"
{{- end }}
{{- if $hp.homepagePodSelector }}
gethomepage.dev/pod-selector: "{{ $hp.homepagePodSelector }}"
{{- end }}
{{- if $hp.homepageWidgetType }}
gethomepage.dev/widget.type: "{{ $hp.homepageWidgetType }}"
{{- end }}
{{- if $hp.homepageWidgetUrl }}
gethomepage.dev/widget.url: "{{ $hp.homepageWidgetUrl }}"
{{- end }}
{{- if $hp.homepageWidgetKey }}
gethomepage.dev/widget.key: "{{ $hp.homepageWidgetKey }}"
{{- end }}
{{- range $k, $v := ($hp.homepageWidgetHeaders | default dict) }}
gethomepage.dev/widget.headers.{{ $k }}: "{{ $v }}"
{{- end }}
{{- range $k, $v := ($hp.homepageWidgetExtra | default dict) }}
gethomepage.dev/widget.{{ $k }}: "{{ $v }}"
{{- end }}
{{- end -}}

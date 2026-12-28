# Questions

Append-only. Never delete entries — re-status them: open → resolved. Written only by the coord; everyone reads this at run start (the FRICTION.md discipline).

Questions = every question the coord considered while triaging it before asking the user — each with its possible answers and the one it picked — recorded regardless of which rung settled it.

- 2026-12-27 · user · Q1 SABnzbd absence — options: torrent-only pilot | install SABnzbd — taken: torrent-only pilot (owner, batched round) · resolved
- 2026-12-27 · user · Q2 qBittorrent URL from a media pod — options: placeholder in ConfigMap | https://torrents.spencerslab.com | https://qbittorrent.spencerslab.com — taken: URL from an env var in a secret/ExternalSecret (owner, batched round) · resolved
- 2026-12-27 · user · Q3 Prometheus ServiceMonitor bearer support — options: assume yes, verify in C04 | no bearer support — taken: assume yes, verify in C04 (owner, batched round) · resolved
- 2026-12-27 · user · Q4 Keycloak client creation ownership — options: owner creates in UI | automate client creation — taken: owner creates in UI (owner, batched round) · resolved
- 2026-12-27 · user · Q5 resource requests/limits — options: 100m/256Mi req, 1 CPU/1Gi lim | 250m/512Mi req, 2 CPU/2Gi lim — taken: 250m/512Mi req, 2 CPU/2Gi lim (owner, batched round) · resolved
- 2026-12-27 · user · Q6 fsGroup / root-start — options: non-root 1000 + fsGroup | root-start PUID/PGID — taken: non-root 1000 + fsGroup (owner, batched round) · resolved
- 2026-12-27 · user · Q7 first-admin secret shape — options: username+password *_FILE only | also preset admin API key — taken: also preset admin API key (owner, batched round) · resolved
- 2026-12-27 · user · Q8 config-file subPath mount / apply-at-start — options: subPath mount, verify in C03 | directory mount — taken: subPath mount, verify in C03 (owner, batched round) · resolved
- 2026-12-27 · user · Q9 public exposure — options: full public trio | mesh-only — taken: mesh-only (owner, batched round) · resolved
- 2026-12-27 · user · Q10 music copy + write gate — options: /data/music-pilot copy, ≥20 albums | use live library directly — taken: use live library directly (owner, batched round) · resolved
- 2026-12-27 · user · Q11 FlareSolverr — options: plain 4.2.2, none | add FlareSolverr now — taken: add FlareSolverr now (owner, batched round) · resolved
- 2026-12-27 · user · Q12 indexers / Prowlarr — options: downloadClient only, Prowlarr in UI | ship indexers in config file — taken: downloadClient only, Prowlarr in UI (owner, batched round) · resolved
- 2026-12-27 · user · Q13 qB credential delivery — options: envFrom ExternalSecret | PUT /api/download-client only — taken: envFrom ExternalSecret (owner, batched round) · resolved
- 2026-12-27 · user · Q14 torrent.enabled interaction — options: leave unset until C06 probe | set torrent.enabled=0 now — taken: set torrent.enabled=0 now (owner, batched round) · resolved
- 2026-12-28 · user · What the three Bitwarden UUIDs must contain and how to get them — options: n/a — taken: answered from the chart ExternalSecret templates (mediarium: username+password; mediarium-api-key: password field = preset admin API key; mediarium-qb: username+password + qBittorrent URL in the URI field); UUID = the Bitwarden item's `id`, read via `bw list items` · resolved
- 2026-12-28 · user · Owner supplied the three UUIDs (mediarium f7b628ec…, mediarium-api-key 5aa1c7f3…, mediarium-qb e32aebd3…) — options: n/a — taken: applied verbatim to custom-values/media/prod-values.yaml, commit 2a3bb24 · resolved
- 2026-12-28 · user · mediarium-qb item username/password unset — options: set username/password on the item before C03 | leave unset — taken: qBittorrent has no auth; get the URL from the URI field (owner, 2026-12-28); username/password unset is intended, C03 read-back must prove the ExternalSecret still syncs · resolved
- 2026-12-28 · user · Supplied mediarium UUID f7b628ec-2544-4c28-a476-b1a501487d99 is the fleet's widely-reused item (mediamanager and many other services) — options: shared item intended | distinct item — taken: shared item intended (owner, 2026-12-28) · resolved
- 2026-12-28 · user · Merge PR #640? — options: merge now | not yet — taken: not merging yet, continue anyway on branch work (owner, 2026-12-28); C03–C06 live checks stay blocked until the merge · resolved
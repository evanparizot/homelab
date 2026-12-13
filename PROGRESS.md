# Progress

Running notes on what we're working on, so each session can pick up where the last left off.
Git history records *what* changed; this file records what's in flight, what's next, and why.
Update it in the same commit as the work it describes.

## In progress

- **Personal website at evan.parizot.dev** (`evanparizot/website` + `static-site/`): live since 2026-12-12 (`a13a6bc`, `d415050`)
  - Website repo rebuilt as an Astro 7 site (home, projects, about; content in `src/data/`), fresh history on `master` (`1b69468`); old Angular code in `legacy-angular` (`d84497f`). `master` is branch-protected (force-push was allowed briefly for the reset, then re-enabled).
  - Content carried over from the 2022 site; needs review (intro still says Amazon, AWS certs expired).
  - Local dev needs Node >= 22.23.4 (nvm default is 26.15.0; run `nvm use default` in shells that still have 22.20.0).
  - Deploy: push to `master` → GitHub Action builds and force-publishes `dist/` to `deploy` → git-sync in `static-site` pulls it every 60s → nginx → Cloudflare tunnel.
  - Branches cleaned 2026-12-12: only `master`, `deploy`, `legacy-angular` remain. Old work branches preserved as tags `legacy/edit-project` and `legacy/pathfinderP2`.
  - GitHub repo homepage setting: change to `https://evan.parizot.dev` (no `gh` CLI here; do it in the web UI).
  - `npm audit`: 4 moderate, all build-time only (astro → svgo → css-select → css-what; not in the served output). Bump Astro once a release with a patched css-what is ≥2 weeks old (7.5.1 was too new on 2026-12-12).
  - Adding a public hostname: `cloudflared tunnel route dns homelab <host>`, add it to `cloudflared/config-map.yaml`, then restart the cloudflared pod (it doesn't reload config on its own).

- **Retire the old evanparizot.com AWS hosting** (user doing it in the AWS console)
  - Done 2026-12-12: `evanparizot.com` added to Cloudflare (nameservers `julio`/`leanna`), apex + `www` proxied to dummy `192.0.2.1`, redirect rule 301 → `https://evan.parizot.dev` + path (query string not preserved; tick the box if wanted). SPF `-all` + DMARC `reject` since the domain sends no mail.
  - AWS to delete: CircleCI IAM user + keys (and CircleCI context `aws-s3-parizot`), 3 CloudFront distributions (site, staging, assets), S3 `evanparizot.com` / `beta.evanparizot.com` / assets bucket, API Gateway `api.evanparizot.com` + Lambda/DynamoDB/logs in us-east-2, ACM certs (us-east-1, us-east-2). Route 53 zone **on or after 2026-12-14** (cached NS). Then check Bills / Tag Editor, optionally close the account.
  - Optional: transfer the registration from Squarespace to Cloudflare Registrar (expires 2027-10-18).
- **parizot.info** (later; some things depend on it)
  - DNS at Squarespace (old Google Domains). Old S3 A records (`@`, `test`) removed 2026-12-12. Leftover CNAMEs `dev`, `dev.evan` point at GCS buckets that no longer exist; safe to delete.
  - Still live: GCS bucket `assets.parizot.info` (publicly listable; its 21 files copied to `C:\Users\Evan\Pictures\parizot-info-assets\`), Google verification CNAME `qjans3ul52wu`, MX/SPF via the "Squarespace Email Forwarding" preset (Squarespace uses Mailgun under the hood, so there's no separate Mailgun account), DKIM `krs._domainkey`.
  - Before dropping the domain: move any accounts using `@parizot.info` addresses; check what in the two Google accounts and Mailgun is still needed.

## Next up

- **Home Assistant devices** (after the hostNetwork change): in Settings → System → Network, limit HA to `eth0` and set the local URL to `http://192.168.1.152:8123` (Google Home fetches TTS audio from it). Add DHCP reservations on the AT&T router for the LIFX bulbs and the Google Home, then add them from the discovered list (LIFX, Google Cast).

- **Home Assistant backups:** none configured (its backup sensors are all unavailable). Set up under Settings → System → Backups; Longhorn replicas don't protect against a corrupted DB or a bad config.
- **Home Assistant panels:** HA only has built-in entities now; once devices are added (`hass_temperature_celsius` etc.), add a Home row to the Homelab overview.

- Add a second SSH key to node1–4 (e.g. from a laptop or phone) so losing the WSL key isn't a lockout.
- `update-nodes.sh --reboot` is untested; first time a node shows reboot-required, try it on one worker (`./scripts/update-nodes.sh --reboot node4`), since the nodes run a vendor Rockchip kernel. unattended-upgrades already installs security updates on its own (no reboots).
- Optional: `sudo tailscale set --accept-dns=false` on node1, so the node's own DNS doesn't depend on Tailscale.
- Deferred (2026-12-12): using Pi-hole as network DNS. It works (`192.168.1.151`), but the AT&T gateway likely can't hand it out via DHCP; options are per-device DNS, Tailscale global nameserver, or Pi-hole as DHCP server.

## Log

Newest first. One entry per commit or working session.

- **2026-12-13** — HA outage after the hostNetwork rollout: the new pod landed on node3, whose cached `:stable` was 2025.4.4 (IfNotPresent doesn't re-pull), and crash-looped on the newer device registry (`NotImplementedError`). Image pinned to `2026.12.2`. Lesson: never use a floating tag for a stateful app; upgrade HA by bumping the tag in Git.

- **2026-12-13** — ArgoCD local account `evan` (`apiKey, login`, `g, evan, role:admin` in `argocd-rbac-cm`); set on the cluster, not in Git. A stray `accounts.alice` was added and removed. `argocd` CLI v2.14.6 installed in WSL. Home Assistant on `hostNetwork` for device discovery; its trusted proxies gained `192.168.1.110/31` and `192.168.1.112/31` (node IPs, since Traefik's requests now arrive SNATed from them; backup `.storage/http.bak-2026-12-13` on its volume).
- **2026-12-12** — Monitoring expansion (`40ba7ae`…`5b75e4f`): disabled k3s-incompatible scrape jobs (3 critical alerts had fired permanently since install); app metrics for ArgoCD, Longhorn, Traefik, cert-manager, cloudflared, MetalLB, sealed-secrets, Home Assistant; blackbox probes for public sites, lab dashboards and Pi-hole DNS; 15 homelab alert rules; Homelab overview + 8 community dashboards; Alertmanager → Discord (test alert delivered). Found and fixed: AT&T gateway strips private-IP DNS answers (CoreDNS now forwards lab.parizot.dev to Cloudflare); HA Deployment switched to Recreate (RWO volume + RollingUpdate risked two instances on one SQLite DB). HA `configuration.yaml` gained a `prometheus:` block (backup at `configuration.yaml.bak-2026-12-12` on its volume).
- **2026-12-12** — evanparizot.com moved to Cloudflare and redirects to evan.parizot.dev; AWS teardown checklist and parizot.info findings recorded under In progress.
- **2026-12-12** — evan.parizot.dev now serves the Astro site via nginx + git-sync. ~10 min outage during cutover: the new Service used a named targetPort (`http`) the old pod didn't define, so traffic to it was dropped until the new pod was ready; the new pod was itself blocked by git's "dubious ownership" check on the root-owned emptyDir (fixed with `--git-config=safe.directory:*`). Lesson: when changing a Service's targetPort, keep it compatible with the old pods until rollout finishes.
- **2026-12-12** — Admin links page live at `https://admin.lab.parizot.dev` (`f59951a`, `admin-page/`).
- **2026-12-12** — ArgoCD switched to annotation-based resource tracking (`argocd-cm`), then every app synced once to write the annotations. All 12 apps Synced/Healthy with no warnings; 63/63 pods running.
- **2026-12-12** — ArgoCD app cleanup (`a0eda0b`, `fccdb4a`): removed `rupert-gpt` (source repo emptied, nothing deployed); `sealed-secrets` chart repo moved to `bitnami.github.io` (same 2.17.2/0.29.0); `metallb` ignores its runtime-injected CRD caBundle; Longhorn UI IP moved into chart values (dropped duplicate `apps/longhorn-ui-service.yaml`) and its `nodePort: null` drift ignored.
- **2026-12-12** — Trusted HTTPS dashboards complete: wildcard `*.lab.parizot.dev` cert on letsencrypt-prod, Traefik routes for argocd, longhorn, pihole, home-assistant, grafana, prometheus, alertmanager. Pi-hole answers DNS (`dns_listeningMode: ALL` + MetalLB shared IP) but isn't used as network DNS yet (deferred).
- **2026-12-12** — SSH password login disabled on node1–4 (one node at a time, key login verified after each). `pihole.lab.parizot.dev/` now redirects to `/admin/`.
- **2026-12-12** — Monitoring live for the first time (`0508909`): kube-prometheus-stack was stuck since it was added (webhook-disable setting at a key the chart ignores + `Replace=true` re-creating leftover hook RBAC). Fixed values, terminated the stuck ArgoCD operation. Grafana/Prometheus/Alertmanager at `*.lab.parizot.dev`; Grafana login from `grafana-admin` SealedSecret (chart default rejected). Tip: after a push, child apps may lag up to 3 min; hard-refresh the specific app to pick it up immediately.
- **2026-12-12** — `homelab` root app OutOfSync fixed: MetalLB IPAddressPool had a `protocol: layer2` field from the old config format; the API server dropped it, so live never matched Git.
- **2026-12-12** — Backed up all 20 sealed-secrets controller keys into KeePass (local copy shredded). Procedure in CLAUDE.md. Home Assistant proxy trust set in its UI; all `*.lab` dashboards except monitoring working.
- **2026-12-12** — Pi-hole admin password moved out of plain text into the `pihole-admin` SealedSecret (`apps/pihole-admin-password.yaml`). The old `"default"` stays in git history but no longer works.
- **2026-12-12** — Tailscale on node1 (host level, v1.106.5) as subnet router for `192.168.1.0/24`; route approved, key expiry disabled. Verified ArgoCD reachable from a phone over Tailscale (self-signed cert warning, which led to the cert-manager work).
- **2026-12-12** — Registered `parizot.dev` on Cloudflare, created tunnel `homelab`, routed `evan.parizot.dev`. Sealed tunnel credentials, filled in cloudflared config, pinned image to `2026.11.2`, added readiness probe. Added `pub-cert.pem` (public sealing cert, safe to commit).
- **2026-12-12** — Set up SSH key login to node1–4 and turingpi (local `~/.ssh/config`, not in repo). Added `scripts/update-nodes.sh` + Makefile targets, `.editorconfig` (spaces only, 2 per level; Makefile keeps tabs), `CLAUDE.md`, this file, and the `/catchup` skill.
- **2025-05-13** — `20dc672` Added sealed-secrets and rupert-gpt. (Earlier history: see `git log`.)

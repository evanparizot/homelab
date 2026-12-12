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
  - Repo homepage setting still `evanparizot.com` (old Angular site still live there): redirect or retire.
  - `npm audit`: 4 moderate, all build-time only (astro → svgo → css-select → css-what; not in the served output). Bump Astro once a release with a patched css-what is ≥2 weeks old (7.5.1 was too new on 2026-12-12).
  - Adding a public hostname: `cloudflared tunnel route dns homelab <host>`, add it to `cloudflared/config-map.yaml`, then restart the cloudflared pod (it doesn't reload config on its own).

## Next up

- Home Assistant image is `:stable`, so every pod restart can upgrade it (it jumped to 2026.12.2 on 2026-12-12). Pin a version.
- Add a second SSH key to node1–4 (e.g. from a laptop or phone) so losing the WSL key isn't a lockout.
- `update-nodes.sh --reboot` is untested; first time a node shows reboot-required, try it on one worker (`./scripts/update-nodes.sh --reboot node4`), since the nodes run a vendor Rockchip kernel. unattended-upgrades already installs security updates on its own (no reboots).
- Optional: `sudo tailscale set --accept-dns=false` on node1, so the node's own DNS doesn't depend on Tailscale.
- Deferred (2026-12-12): using Pi-hole as network DNS. It works (`192.168.1.151`), but the AT&T gateway likely can't hand it out via DHCP; options are per-device DNS, Tailscale global nameserver, or Pi-hole as DHCP server.

## Log

Newest first. One entry per commit or working session.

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

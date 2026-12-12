# Progress

Running notes on what we're working on, so each session can pick up where the last left off.
Git history records *what* changed; this file records what's in flight, what's next, and why.
Update it in the same commit as the work it describes.

## In progress

- **Static site via Cloudflare tunnel** (`apps/cloudflared.yaml`, `cloudflared/`, `apps/static-site.yaml`, `static-site/`)
  - nginx serves a placeholder page in the `static-site` namespace; cloudflared routes `evan.parizot.dev` to it.
  - Tunnel `homelab` (`3cf1ee9d-ef51-409e-9f26-54e9ece6d7b6`) created locally; credentials sealed in `cloudflared/sealed-secret.yaml`.
  - Live as of 2026-12-12 (`61dedae`): cloudflared pod Ready, ArgoCD app Synced/Healthy, `https://evan.parizot.dev` serves the placeholder page.
  - Next: replace the placeholder `index.html` with real content.
  - Adding a public hostname: `cloudflared tunnel route dns homelab <host>`, add it to `cloudflared/config-map.yaml`, then restart the cloudflared pod (it doesn't reload config on its own).
- **Node maintenance script** (`scripts/update-nodes.sh`, `make update-nodes[-reboot]`)
  - First real run 2026-12-12 (no reboots needed): worked end to end. The `--reboot` path (drain/reboot/uncordon/Longhorn wait) is still untested; first time a node shows reboot-required, try it on one worker (`./scripts/update-nodes.sh --reboot node4`), since the nodes run a vendor Rockchip kernel.
  - unattended-upgrades is enabled on all nodes and installs security updates on its own (it doesn't reboot). `landscape-common` being "kept back" is Ubuntu phased updates, not an error.
- **Trusted HTTPS for private dashboards** (`apps/cert-manager.yaml`, `cert-manager/`, `apps/lab-routes.yaml`, `lab-routes/`)
  - Goal: `argocd.lab.parizot.dev`, `longhorn.lab.parizot.dev`, ... with real Let's Encrypt certs, reachable on the LAN and over Tailscale, never public.
  - Done (`20aba3a`): cert-manager v1.21.3, staging + prod ClusterIssuers (Cloudflare DNS-01), wildcard cert `*.lab.parizot.dev` (staging issued in ~4 min), Traefik default TLSStore.
  - Done (Cloudflare dashboard): DNS-only record `*.lab.parizot.dev` A `192.168.1.128` (Traefik).
  - Written, not pushed: cert switched to `letsencrypt-prod`; Traefik IngressRoutes for argocd, longhorn, pihole, home-assistant + http→https redirect.
  - Home Assistant: reverse-proxy trust (X-Forwarded-For, trusted proxy `10.42.0.0/16`) set in its UI on 2026-12-12; `https://home-assistant.lab.parizot.dev` works. Since 2026.12 HA stores HTTP settings in `.storage/http` and ignores the `http:` YAML block.
- **Pi-hole DNS actually working**
  - Done (`0d2537b` + MetalLB controller restart): UDP service shares `.151` with TCP. The restart was needed because MetalLB cached the TCP service's IP from before it had a sharing key.
  - Written, not pushed: `dns_listeningMode: ALL`. Pi-hole v6 defaults to LOCAL and was ignoring every query from the LAN and the cluster, so it has never served DNS.

## Next up

- Optional: `sudo tailscale set --accept-dns=false` on node1, so the node's own DNS doesn't depend on Tailscale.
- Home Assistant image is `:stable`, so every pod restart can upgrade it (it jumped to 2026.12.2 on 2026-12-12). Pin a version.
- Pi-hole isn't the LAN's DNS: clients and nodes use the router (`192.168.1.254`). Once it answers, decide whether to point the router's DHCP DNS at `192.168.1.151` (optionally also as Tailscale's DNS server, for ad-blocking away from home).
- Add a second SSH key to node1–4 (e.g. from a laptop or phone) so losing the WSL key isn't a lockout.

## Log

Newest first. One entry per commit or working session.

- **2026-12-12** — SSH password login disabled on node1–4 (one node at a time, key login verified after each). `pihole.lab.parizot.dev/` now redirects to `/admin/`.
- **2026-12-12** — Monitoring live for the first time (`0508909`): kube-prometheus-stack was stuck since it was added (webhook-disable setting at a key the chart ignores + `Replace=true` re-creating leftover hook RBAC). Fixed values, terminated the stuck ArgoCD operation. Grafana/Prometheus/Alertmanager at `*.lab.parizot.dev`; Grafana login from `grafana-admin` SealedSecret (chart default rejected). Tip: after a push, child apps may lag up to 3 min; hard-refresh the specific app to pick it up immediately.
- **2026-12-12** — `homelab` root app OutOfSync fixed: MetalLB IPAddressPool had a `protocol: layer2` field from the old config format; the API server dropped it, so live never matched Git.
- **2026-12-12** — Backed up all 20 sealed-secrets controller keys into KeePass (local copy shredded). Procedure in CLAUDE.md. Home Assistant proxy trust set in its UI; all `*.lab` dashboards except monitoring working.
- **2026-12-12** — Pi-hole admin password moved out of plain text into the `pihole-admin` SealedSecret (`apps/pihole-admin-password.yaml`). The old `"default"` stays in git history but no longer works.
- **2026-12-12** — Tailscale on node1 (host level, v1.106.5) as subnet router for `192.168.1.0/24`; route approved, key expiry disabled. Verified ArgoCD reachable from a phone over Tailscale (self-signed cert warning, which led to the cert-manager work).
- **2026-12-12** — Registered `parizot.dev` on Cloudflare, created tunnel `homelab`, routed `evan.parizot.dev`. Sealed tunnel credentials, filled in cloudflared config, pinned image to `2026.11.2`, added readiness probe. Added `pub-cert.pem` (public sealing cert, safe to commit).
- **2026-12-12** — Set up SSH key login to node1–4 and turingpi (local `~/.ssh/config`, not in repo). Added `scripts/update-nodes.sh` + Makefile targets, `.editorconfig` (spaces only, 2 per level; Makefile keeps tabs), `CLAUDE.md`, this file, and the `/catchup` skill.
- **2025-05-13** — `20dc672` Added sealed-secrets and rupert-gpt. (Earlier history: see `git log`.)

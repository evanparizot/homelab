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
  - Written and its read-only checks tested; not yet run for real.
  - All four nodes had a reboot pending as of 2026-12-12. Try `./scripts/update-nodes.sh --reboot node4` first (vendor Rockchip kernel).
- **Trusted HTTPS for private dashboards** (`apps/cert-manager.yaml`, `cert-manager/`)
  - Goal: `argocd.lab.parizot.dev`, `longhorn.lab.parizot.dev`, ... with real Let's Encrypt certs, reachable on the LAN and over Tailscale, never public.
  - Phase 1 (written, not pushed): cert-manager v1.21.3, Let's Encrypt staging + prod ClusterIssuers (DNS-01 via Cloudflare), wildcard cert `*.lab.parizot.dev` in kube-system, Traefik default TLSStore serving it.
  - Blocked on: Cloudflare API token (Zone:DNS:Edit + Zone:Zone:Read, parizot.dev only) sealed as `cert-manager/sealed-cloudflare-api-token.yaml`.
  - Then: confirm staging cert issues, switch `wildcard-certificate.yaml` to `letsencrypt-prod`.
  - Phase 2: DNS for `*.lab.parizot.dev` → Traefik `192.168.1.128`, plus an Ingress per dashboard (ArgoCD needs HTTPS-to-backend handling; Home Assistant needs `trusted_proxies`).
  - Also in this batch: Pi-hole UDP DNS fix (MetalLB `allow-shared-ip` so TCP+UDP services share `.151`).

## Next up

- Optional: `sudo tailscale set --accept-dns=false` on node1, so the node's own DNS doesn't depend on Tailscale.
- Fix Longhorn UI docs: it's actually on `192.168.1.140` (per `apps/longhorn-ui-service.yaml` and the cluster); CLAUDE.md/README say `.129`.
- `kube-prometheus-stack` shows Missing in ArgoCD, so Prometheus/Grafana aren't running.
- Pi-hole isn't actually the LAN's DNS: clients and nodes use the router (`192.168.1.254`). After the UDP fix, decide whether to point the router's DHCP DNS at `192.168.1.151`.
- Optional: disable SSH password auth on node1–4 now that key login works.

## Log

Newest first. One entry per commit or working session.

- **2026-12-12** — Tailscale on node1 (host level, v1.106.5) as subnet router for `192.168.1.0/24`; route approved, key expiry disabled. Verified ArgoCD reachable from a phone over Tailscale (self-signed cert warning, which led to the cert-manager work).
- **2026-12-12** — Registered `parizot.dev` on Cloudflare, created tunnel `homelab`, routed `evan.parizot.dev`. Sealed tunnel credentials, filled in cloudflared config, pinned image to `2026.11.2`, added readiness probe. Added `pub-cert.pem` (public sealing cert, safe to commit).
- **2026-12-12** — Set up SSH key login to node1–4 and turingpi (local `~/.ssh/config`, not in repo). Added `scripts/update-nodes.sh` + Makefile targets, `.editorconfig` (spaces only, 2 per level; Makefile keeps tabs), `CLAUDE.md`, this file, and the `/catchup` skill.
- **2025-05-13** — `20dc672` Added sealed-secrets and rupert-gpt. (Earlier history: see `git log`.)

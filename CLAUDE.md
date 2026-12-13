# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

This is an ArgoCD **App of Apps** GitOps repository for a home Kubernetes cluster. Changes pushed to `master` are automatically synced to the cluster by ArgoCD (automated prune + selfHeal enabled on all apps).

## ArgoCD Itself

ArgoCD (v2.14.6) was installed by hand and isn't managed by this repo. Settings changed on the cluster:
- `argocd-cm`: `application.resourceTrackingMethod: annotation` (2026-12-12). Ownership is the `argocd.argoproj.io/tracking-id` annotation, not the `app.kubernetes.io/instance` label, which Helm charts like Longhorn set themselves.
- When triggering a manual sync of `kube-prometheus-stack`, include `ServerSideApply=true`; its CRDs are too large for client-side apply.

## Common Commands

```bash
make deploy    # Apply root-application.yaml to bootstrap ArgoCD app-of-apps
make refresh   # Force a hard refresh of the homelab ArgoCD app
make sync      # Sync the homelab app via argocd CLI
make status    # Show current app status
make all       # Run all of the above in sequence

make update-nodes          # apt upgrade every k3s node, one at a time (no reboots)
make update-nodes-reboot   # same, plus drain/reboot/uncordon nodes that need it
```

## Architecture

**App of Apps pattern:**
- `root-application.yaml` — The single ArgoCD Application applied manually (`make deploy`) that watches the `apps/` directory
- `apps/` — Each YAML here is an ArgoCD `Application` manifest (and sometimes bundled raw K8s resources) that ArgoCD deploys
- Application-specific raw manifests live in their own top-level directories (e.g., `home-assistant/`)

**Infrastructure services in `apps/`:**
| App | Type | Notes |
|---|---|---|
| `metallb` | Helm | Load balancer; IP pool `192.168.1.128-255` |
| `longhorn-system` | Helm | Block storage (storageClass: `longhorn`); UI on `.140` via chart values |
| `sealed-secrets` | Helm | Manages encrypted secrets via `kubeseal` |
| `kube-prometheus-stack` | Helm | Prometheus + Grafana + Alertmanager in `monitoring` ns; Grafana login from a SealedSecret (see Monitoring) |
| `blackbox-exporter` | Helm | Uptime/TLS probes; targets in `monitoring/probes.yaml` |
| `monitoring-config` | Points to `monitoring/` | Scrape targets, probes, alert rules, Alertmanager routing, Homelab dashboard |
| `pihole` | Helm | DNS/ad-blocking; admin password from a SealedSecret |
| `cloudflared` | Raw manifest | Cloudflare tunnel |
| `home-assistant` | Points to `home-assistant/` path | Raw K8s manifests |

**Service IPs (MetalLB):**
- `192.168.1.140` — Longhorn UI
- `192.168.1.130` — ArgoCD UI
- `192.168.1.150` — Pi-hole web
- `192.168.1.151` — Pi-hole DNS
- `192.168.1.152` — Home Assistant
- `192.168.1.128` — Traefik (k3s built-in), serves `*.lab.parizot.dev`

**Private dashboards (HTTPS, wildcard Let's Encrypt cert via cert-manager):** `admin.lab.parizot.dev` (links page for all of these, from `admin-page/`), `argocd.lab.parizot.dev`, `longhorn.lab.parizot.dev`, `pihole.lab.parizot.dev` (redirects to `/admin/`), `home-assistant.lab.parizot.dev`, `grafana.lab.parizot.dev`, `prometheus.lab.parizot.dev`, `alertmanager.lab.parizot.dev`. Routes are Traefik IngressRoutes in `lab-routes/`; `*.lab.parizot.dev` is a DNS-only Cloudflare record pointing at Traefik, so it only works on the LAN or over Tailscale.

**LAN DNS quirk:** the AT&T gateway (`192.168.1.254`) drops DNS answers that point at private IPs (rebinding protection), so `*.lab.parizot.dev` doesn't resolve for anything using the router as its resolver, including the nodes. Inside the cluster, `lab-routes/coredns-lab.yaml` (k3s's `coredns-custom` ConfigMap) forwards `lab.parizot.dev` to Cloudflare instead.

## Monitoring

- **Grafana folders:** *Homelab* (the overview dashboard, generated JSON in `monitoring/dashboards/`), *Community* (grafana.com dashboards listed by ID in `apps/kube-prometheus-stack.yaml`, plus sealed-secrets' own), *General* (the chart's built-ins). Sidecar dashboards are ConfigMaps labeled `grafana_dashboard=1`; the `grafana_folder` annotation picks the folder.
- **What's scraped:** the chart's defaults, plus Longhorn, cert-manager, MetalLB and sealed-secrets (via their chart values), and ArgoCD, Traefik, cloudflared and Home Assistant (`monitoring/scrape-targets.yaml`). Prometheus selects monitors, rules and probes from every namespace (the `*SelectorNilUsesHelmValues: false` values).
- **k3s quirk:** scheduler, controller-manager, kube-proxy and etcd scraping and their rules are disabled; k3s runs them inside one process (and uses SQLite), so they'd show as permanently down.
- **Alerts:** homelab rules in `monitoring/rules.yaml` (SoC temp, root disk, Longhorn, certs, endpoints, ArgoCD, tunnel). Alertmanager's entire config is the `AlertmanagerConfig` in `monitoring/alertmanager-config.yaml`, selected as its global config; it sends to Discord with the webhook from `monitoring/sealed-alertmanager-discord.yaml`. Don't put routing in the chart's `alertmanager.config`: the operator's validator rejects `webhook_url_file` for Discord.
- **Home Assistant metrics:** the `prometheus:` block lives in HA's `configuration.yaml` on its volume (not in Git); Prometheus authenticates with a long-lived HA token (`monitoring/sealed-home-assistant-token.yaml`).
- **Test the alert path:** POST a short-lived alert to Alertmanager (`/api/v2/alerts` inside the alertmanager pod) with `endsAt` a couple of minutes out.

## Remote Access

- **Admin (private): Tailscale.** node1 runs Tailscale at the host level (not in k8s, so it still works when the cluster is broken) as a subnet router advertising `192.168.1.0/24`. Any device on the tailnet reaches the MetalLB IPs above and SSHes to the nodes as if at home. This lives outside Git:
  - `/etc/sysctl.d/99-tailscale.conf` on node1 persists IPv4/IPv6 forwarding.
  - Brought up with `sudo tailscale up --advertise-routes=192.168.1.0/24` (never `--accept-routes` on node1).
  - In the Tailscale admin console: route approved and key expiry disabled for node1.
- **SSH:** node1–4 are key-only (`/etc/ssh/sshd_config.d/00-disable-passwords.conf`, which wins over cloud-init's `50-cloud-init.conf`). The only authorized key is `~/.ssh/id_ed25519` in WSL. If it's lost, recover through the Turing Pi BMC serial console (`turingpi`, which still accepts its root password).
- **Public: Cloudflare tunnel.** `cloudflared/` routes public hostnames under `parizot.dev` (tunnel `homelab`). Never route admin dashboards through it; Longhorn's UI has no auth.

## Secrets

Secrets are managed with Sealed Secrets (`kubeseal`). To create a new sealed secret:

```bash
# 1. Create a plain secret as JSON (dry-run, not applied)
kubectl create secret generic ${NAME} \
  --namespace ${NAMESPACE} \
  --from-literal=key-name='value' \
  --dry-run=client -o json > unsealed.json

# 2. Seal it with the cluster's public cert
kubeseal --cert pub-cert.pem --format yaml < unsealed.json > sealed.yaml

# 3. Commit sealed.yaml — never commit unsealed.json
```

No `kubectl` in WSL? Build the Secret JSON directly and pipe it to `kubeseal`, reading the value with `read -rsp` so it never hits the terminal or shell history (see the commands used for `cert-manager/sealed-cloudflare-api-token.yaml`).

**Controller key backup.** Every SealedSecret in this repo is only decryptable by the controller's private keys (`kube-system`, label `sealedsecrets.bitnami.com/sealed-secrets-key`). The controller adds a key every 30 days and keeps the old ones. `pub-cert.pem` here is the 2026-12-05 key; re-back-up whenever it's refreshed. Backups are highly sensitive: password manager or encrypted storage only, **never this repo**.

```bash
# Back up (all keys)
(umask 077; ssh node1 "sudo k3s kubectl -n kube-system get secret -l sealedsecrets.bitnami.com/sealed-secrets-key -o yaml" > ~/sealed-secrets-keys-$(date +%F).yaml)

# Restore on a rebuilt cluster, then restart the controller so it loads them
kubectl apply -f sealed-secrets-keys-YYYY-MM-DD.yaml
kubectl -n kube-system delete pod -l app.kubernetes.io/name=sealed-secrets
```

## Progress Tracking

`PROGRESS.md` holds what's in flight, what's next, and a dated log. Read it at the start of a session (`/catchup` summarizes it along with git state and all available commands). Whenever you commit work, update `PROGRESS.md` in the same commit: move finished items into the log, and record new blockers or next steps.

## Scripts

Helper scripts live in `scripts/`. Every script starts with a comment block describing what it does and how to use it, because `/catchup` reads that header to list the available commands. Add a Makefile target for any script that's run regularly.

## Formatting

Indent with spaces, never tab characters, in every file (2 spaces per level), as set in `.editorconfig`. The only exception is `Makefile`, which must use real tabs for recipe lines.

## Adding a New Application

1. Create a new ArgoCD `Application` manifest in `apps/<name>.yaml`
2. For Helm-based apps, inline `valuesObject` directly in the manifest
3. For apps with custom manifests, create a directory `<name>/` and point the app's `source.path` there
4. Use `argocd.argoproj.io/sync-wave` annotations to control ordering when dependencies exist
5. Push to `master` — ArgoCD will auto-sync

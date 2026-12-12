# Overview

ArgoCD app-of-apps GitOps repo for a home k3s cluster (Turing Pi). Pushes to `master` sync automatically.

- `CLAUDE.md`: architecture, service IPs, remote access, secrets workflow, conventions.
- `PROGRESS.md`: what's in flight, what's next, and a dated log.

## Dashboards

Private, at home or over Tailscale (trusted wildcard cert):

| Service | URL |
|---|---|
| **Admin links page** | https://admin.lab.parizot.dev |
| ArgoCD | https://argocd.lab.parizot.dev |
| Longhorn | https://longhorn.lab.parizot.dev |
| Pi-hole | https://pihole.lab.parizot.dev |
| Home Assistant | https://home-assistant.lab.parizot.dev |
| Grafana | https://grafana.lab.parizot.dev |
| Prometheus | https://prometheus.lab.parizot.dev |
| Alertmanager | https://alertmanager.lab.parizot.dev |

Public, via Cloudflare tunnel: https://evan.parizot.dev

## Secrets

Sealed with `kubeseal` against `pub-cert.pem`; only the sealed output is committed. See `CLAUDE.md` for the commands and the controller key backup/restore procedure.

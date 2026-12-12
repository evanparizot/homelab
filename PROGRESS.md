# Progress

Running notes on what we're working on, so each session can pick up where the last left off.
Git history records *what* changed; this file records what's in flight, what's next, and why.
Update it in the same commit as the work it describes.

## In progress

- **Static site via Cloudflare tunnel** (`apps/cloudflared.yaml`, `cloudflared/`, `apps/static-site.yaml`, `static-site/`)
  - nginx serves a placeholder page in the `static-site` namespace; cloudflared routes a hostname to it.
  - Blocked on: real `<tunnel-id>` and `<subdomain.yourdomain.com>` in `cloudflared/config-map.yaml`.
  - Blocked on: sealed `cloudflared-credentials` secret (key `credentials.json`) in `cloudflared/`.
  - Cleanup: `static-site` Namespace is defined in the manifest *and* via `CreateNamespace=true`; pin `cloudflare/cloudflared` image instead of `:latest`.
- **Node maintenance script** (`scripts/update-nodes.sh`, `make update-nodes[-reboot]`)
  - Written and its read-only checks tested; not yet run for real.
  - All four nodes had a reboot pending as of 2026-12-12. Try `./scripts/update-nodes.sh --reboot node4` first (vendor Rockchip kernel).

## Next up

- Fix Longhorn UI IP mismatch: `apps/longhorn-ui-service.yaml` uses `192.168.1.140`, docs say `.129`.
- Optional: disable SSH password auth on node1–4 now that key login works.

## Log

Newest first. One entry per commit or working session.

- **2026-12-12** — Set up SSH key login to node1–4 and turingpi (local `~/.ssh/config`, not in repo). Added `scripts/update-nodes.sh` + Makefile targets, `.editorconfig` (spaces only, 2 per level; Makefile keeps tabs), `CLAUDE.md`, this file, and the `/catchup` skill.
- **2025-05-13** — `20dc672` Added sealed-secrets and rupert-gpt. (Earlier history: see `git log`.)

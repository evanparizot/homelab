#!/usr/bin/env bash
# Update Ubuntu packages on the k3s nodes, one node at a time.
#
# Usage:
#   scripts/update-nodes.sh                 # apt upgrade every node, no reboots
#   scripts/update-nodes.sh --reboot        # also drain + reboot nodes that need it
#   scripts/update-nodes.sh node3 node4     # only these nodes
#
# Workers go first and the control plane (node1) goes last. With --reboot,
# a node is drained, rebooted, waited on until Ready, then uncordoned, and the
# script waits for Longhorn volumes to be healthy before touching the next node.
# The turingpi BMC is skipped: it runs Buildroot and is updated by flashing firmware.

set -euo pipefail

CONTROL_PLANE=node1
DEFAULT_NODES=(node2 node3 node4 node1)
SSH=(ssh -o BatchMode=yes -o ConnectTimeout=10)

REBOOT=false
NODES=()
for arg in "$@"; do
  case "$arg" in
    --reboot) REBOOT=true ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
    -*) echo "Unknown option: $arg" >&2; exit 1 ;;
    *) NODES+=("$arg") ;;
  esac
done
[ ${#NODES[@]} -eq 0 ] && NODES=("${DEFAULT_NODES[@]}")

log() { printf '\n\033[1;34m[%s]\033[0m %s\n' "$1" "$2"; }
# ssh joins args into one remote shell string, so quote each one for the remote side.
kctl() { "${SSH[@]}" "$CONTROL_PLANE" "sudo k3s kubectl $(printf '%q ' "$@")"; }

wait_until() { # wait_until <timeout-seconds> <description> <command...>
  local timeout=$1 desc=$2; shift 2
  local start=$SECONDS
  until "$@" >/dev/null 2>&1; do
    if (( SECONDS - start > timeout )); then
      echo "Timed out after ${timeout}s waiting for: $desc" >&2
      return 1
    fi
    sleep 5
  done
}

longhorn_healthy() {
  local states
  states=$(kctl -n longhorn-system get volumes.longhorn.io \
    -o jsonpath='{range .items[*]}{.status.robustness}{"\n"}{end}') || return 1
  # Healthy only if every volume reports healthy (detached volumes report unknown).
  ! grep -qvE '^(healthy|unknown)?$' <<<"$states"
}

upgrade_node() {
  local node=$1
  log "$node" "Upgrading packages"
  "${SSH[@]}" "$node" 'sudo bash -s' <<'EOF' 2>&1 | sed "s/^/  $node | /"
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get -y -q -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold full-upgrade
apt-get -y -q autoremove
EOF
}

node_ready() {
  [ "$(kctl get node "$1" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}')" = True ]
}

needs_reboot() { "${SSH[@]}" "$1" test -f /var/run/reboot-required; }

reboot_node() {
  local node=$1
  log "$node" "Draining"
  if ! kctl drain "$node" --ignore-daemonsets --delete-emptydir-data --timeout=300s; then
    echo "Drain of $node failed; uncordoning and stopping so nothing is forced." >&2
    kctl uncordon "$node" || true
    exit 1
  fi

  log "$node" "Rebooting"
  "${SSH[@]}" "$node" 'sudo systemctl reboot' || true
  wait_until 120 "$node to go down" bash -c "! ${SSH[*]} $node true"
  wait_until 600 "$node to accept SSH" "${SSH[@]}" "$node" true
  wait_until 600 "$node to be Ready" node_ready "$node"

  log "$node" "Uncordoning"
  kctl uncordon "$node"

  log "$node" "Waiting for Longhorn volumes to be healthy"
  if ! wait_until 1800 "Longhorn volumes healthy" longhorn_healthy; then
    echo "Longhorn still degraded; stopping before the next node." >&2
    exit 1
  fi
}

for node in "${NODES[@]}"; do
  upgrade_node "$node"
  if needs_reboot "$node"; then
    if $REBOOT; then
      reboot_node "$node"
    else
      log "$node" "Reboot required (run again with --reboot to handle it)"
    fi
  else
    log "$node" "Up to date, no reboot needed"
  fi
done

log done "All nodes processed: ${NODES[*]}"

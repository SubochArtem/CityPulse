#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

state_dir=.config-hashes
mkdir -p "$state_dir"

hash_dir() {
  local dir=$1
  find "$dir" -type f -print0 | sort -z | xargs -0 sha256sum | sha256sum | cut -d' ' -f1
}

apply_if_changed() {
  local service=$1
  local config_dir=$2
  shift 2

  local current
  current=$(hash_dir "$config_dir")
  local previous
  previous=$(cat "$state_dir/$service" 2>/dev/null || true)

  if [[ "$current" == "$previous" ]]; then
    echo "$service: config unchanged"
    return
  fi

  echo "$service: config changed, applying"
  "$@"
  echo "$current" > "$state_dir/$service"
}

apply_if_changed caddy caddy \
  docker compose exec -T caddy caddy reload --config /etc/caddy/Caddyfile --force
apply_if_changed loki observability/loki \
  docker compose restart loki
apply_if_changed prometheus observability/prometheus \
  docker compose restart prometheus
apply_if_changed alloy observability/alloy \
  docker compose restart alloy
apply_if_changed grafana observability/grafana \
  docker compose restart grafana

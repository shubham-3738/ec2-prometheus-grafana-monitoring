#!/usr/bin/env bash
set -u

check_service() {
  local service="$1"
  if systemctl is-active --quiet "$service"; then
    printf 'OK      %-18s active\n' "$service"
  else
    printf 'FAILED  %-18s not active\n' "$service"
  fi
}

check_http() {
  local name="$1"
  local url="$2"
  local code
  code="$(curl --silent --output /dev/null --write-out '%{http_code}' --max-time 5 "$url" || true)"
  if [[ "$code" =~ ^[23][0-9][0-9]$ ]]; then
    printf 'OK      %-18s HTTP %s\n' "$name" "$code"
  else
    printf 'FAILED  %-18s HTTP %s\n' "$name" "${code:-no response}"
  fi
}

echo "== systemd services =="
check_service node_exporter
check_service prometheus
check_service grafana-server

echo
echo "== local endpoints =="
check_http "Node Exporter" "http://localhost:9100/metrics"
check_http "Prometheus" "http://localhost:9090/-/ready"
check_http "Grafana" "http://localhost:3000/api/health"

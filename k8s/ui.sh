#!/usr/bin/env bash
# Port-forward UIs to localhost on the Ubuntu box (reach them via SSH tunnel).
# History :18080, MinIO console :9001, Grafana :3000. Ctrl-C stops all.
set -euo pipefail
trap 'kill 0' EXIT
kubectl -n spark port-forward svc/spark-history 18080:18080 &
kubectl -n data port-forward svc/minio 9001:9001 &
kubectl -n monitoring port-forward svc/monitoring-grafana 3000:80 &
wait

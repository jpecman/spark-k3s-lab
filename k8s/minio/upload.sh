#!/usr/bin/env bash
# Create buckets and upload taxi data to MinIO.
# Usage: ./upload.sh [data_dir]   (default: ../../taxi_data)
set -euo pipefail

DATA=$(realpath "${1:-$(dirname "$0")/../../taxi_data}")

kubectl -n data port-forward svc/minio 9000:9000 >/dev/null &
PF=$!
trap 'kill $PF' EXIT
sleep 3

docker run --rm --network host -v "$DATA:/data:ro" --entrypoint sh minio/mc -c '
  set -e
  mc alias set local http://127.0.0.1:9000 minio minio123
  mc mb -p local/taxi local/spark-logs
  echo > /tmp/keep && mc cp /tmp/keep local/spark-logs/events/.keep
  for f in /data/yellow_tripdata_*.parquet /data/*/yellow_tripdata_*.parquet; do
    [ -e "$f" ] && mc cp "$f" local/taxi/raw/yellow/
  done
  mc cp /data/taxi_zone_lookup.csv local/taxi/raw/zones/
  mc ls -r local/taxi
'

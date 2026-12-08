#!/usr/bin/env bash
# Build the Spark image and import it into k3s (no registry needed).
set -euo pipefail
cd "$(dirname "$0")/.."
docker build -f spark/Dockerfile -t spark-taxi:latest .
docker save spark-taxi:latest | sudo k3s ctr images import -

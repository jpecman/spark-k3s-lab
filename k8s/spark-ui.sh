#!/usr/bin/env bash
# Port-forward the live Spark UI (:4040) of the running driver.
set -euo pipefail
POD=$(kubectl -n spark get pods -l spark-role=driver --field-selector=status.phase=Running \
  -o jsonpath='{.items[0].metadata.name}')
kubectl -n spark port-forward "pod/$POD" 4040:4040

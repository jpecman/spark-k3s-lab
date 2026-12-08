#!/usr/bin/env bash
# Submit a PySpark job from k8s/jobs/ to k3s in cluster mode.
# Usage: ./submit.sh explore.py [job args...]
# Sizing via env: EXECUTORS=4 EXECUTOR_CORES=2 EXECUTOR_MEMORY=4g
set -euo pipefail

JOB=${1:?usage: submit.sh <job.py> [args...]}
shift

docker run --rm --network host --user root \
  -v "$HOME/.kube/config:/kube/config:ro" -e KUBECONFIG=/kube/config \
  spark-taxi:latest /opt/spark/bin/spark-submit \
  --master k8s://https://127.0.0.1:6443 \
  --deploy-mode cluster \
  --name "${JOB%.py}" \
  --conf spark.driver.cores=1 \
  --conf spark.driver.memory=2g \
  --conf spark.executor.instances="${EXECUTORS:-4}" \
  --conf spark.executor.cores="${EXECUTOR_CORES:-2}" \
  --conf spark.executor.memory="${EXECUTOR_MEMORY:-4g}" \
  --conf spark.executor.memoryOverhead=1g \
  "local:///opt/spark/work-dir/jobs/$JOB" "$@"

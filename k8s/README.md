# Spark on k3s (single Ubuntu box)

Run all commands on the Ubuntu box from `~/spark-k3s-lab/k8s`, unless noted.

## 0. Copy the project (on the Mac)
```bash
rsync -a ~/Source/Projects/spark-k3s-lab/ <ubuntu-host>:~/spark-k3s-lab/
```

## 1. k3s, Helm, k9s
```bash
curl -sfL https://get.k3s.io | sh -
mkdir -p ~/.kube && sudo cat /etc/rancher/k3s/k3s.yaml > ~/.kube/config && chmod 600 ~/.kube/config
echo 'export KUBECONFIG=~/.kube/config' >> ~/.bashrc && source ~/.bashrc
sudo snap install helm --classic
# k9s: https://github.com/derailed/k9s/releases
chmod +x *.sh */*.sh
```

## 2. MinIO + data
```bash
kubectl apply -f minio/minio.yaml
kubectl -n data rollout status deploy/minio
./minio/upload.sh            # buckets taxi, spark-logs; uploads ../taxi_data
```
Layout: `s3a://taxi/raw/yellow/*.parquet`, `s3a://taxi/raw/zones/taxi_zone_lookup.csv`.
More months later: drop files into `taxi_data/` (or a subfolder) and rerun `upload.sh`.

## 3. Spark image, RBAC, History Server
```bash
./spark/build.sh             # rerun after changing jobs/ or spark-defaults.conf
kubectl apply -f spark/rbac.yaml -f spark/history-server.yaml
```

## 4. Run a job (1 driver + 4 executors × 2 cores × 4g)
```bash
./submit.sh explore.py                          # Jan 2024
./submit.sh explore.py 2023-01-01 2025-01-01    # once two years are loaded
kubectl -n spark logs -l spark-role=driver --tail=-1   # job output
kubectl -n spark delete pod -l spark-role=driver       # clean up finished drivers
```

## 5. Grafana (Prometheus + dashboards)
```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm install monitoring prometheus-community/kube-prometheus-stack \
  -n monitoring --create-namespace -f monitoring/values.yaml
```
Login `admin` / `admin`. Pod CPU/memory: dashboard "Kubernetes / Compute Resources / Namespace (Pods)", namespace `spark`.

## 6. UIs over SSH
On the Ubuntu box: `./ui.sh` (and `./spark-ui.sh` while a job runs). On the Mac:
```bash
ssh -N -L 4040:localhost:4040 -L 18080:localhost:18080 \
       -L 9001:localhost:9001 -L 3000:localhost:3000 <ubuntu-host>
```
| UI | URL |
|---|---|
| Spark UI (live job) | http://localhost:4040 |
| History Server | http://localhost:18080 |
| MinIO console (`minio`/`minio123`) | http://localhost:9001 |
| Grafana | http://localhost:3000 |

## Notes
- `spark/Dockerfile` uses `apache/spark:4.0.0-python3`; bump `SPARK_IMAGE` to the newest tag on Docker Hub if you like. The S3A jars are picked to match automatically.
- Credentials are dev-only and hard-coded.
- Next steps: Spark Operator (`SparkApplication`), Spark metrics in Grafana, Airflow.

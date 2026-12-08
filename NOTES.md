# Project notes

## Goal
Practice project for data engineering technologies: PySpark at scale (partitioning, skew, shuffles,
memory), Parquet on S3-compatible storage (MinIO), data sanity checks, Spark on Kubernetes (k3s),
monitoring (Spark UI, History Server, Grafana), and later Spark Operator and Airflow.

## Example data (`taxi_data/`)
Public taxi trip data is used as an example dataset; any similar Parquet data would do.
The folder (and any `*.parquet` / `*.csv`) is git-ignored, so data must be copied or downloaded separately.
- `yellow_tripdata_2024-01.parquet`: 2,964,624 rows, 19 columns.
  Pickup/dropoff locations are `PULocationID` / `DOLocationID` (zone IDs, not coordinates).
  Note: `Airport_fee` is capitalised (matters when unioning other years).
- `taxi_zone_lookup.csv`: ~265 zones (`LocationID`, Borough, Zone, service_zone), broadcast-join dimension.
- `2024/`: empty, for more months later.
- Plan: scale up to ~2 years of yellow (~75M rows, ~1.2 GB) and later possibly FHVHV (~20M rows/month)
  for realistic shuffles/skew.

## Local dev (Mac)
- `flake.nix`: Python 3.14 + pyarrow + PySpark 4.2 + JDK 17. Use `nix develop`.
- `.gitignore`: data files, Python/Spark/Nix artifacts, editor/OS files, `.claude/settings.local.json`.

## Spark on k3s (Ubuntu PC: Ryzen 5 5600G, 12 threads, 32 GB, Docker installed)
Files are prototyped here in `k8s/`, then copied to and run on the Ubuntu box. See `k8s/README.md`.
- Stack: k3s, MinIO (local S3), custom Spark image (apache/spark + hadoop-aws), Spark History Server,
  kube-prometheus-stack (Grafana). Later: Spark Operator, Spark metrics in Grafana, Airflow.
- Sizing: 1 driver (1 core, 2g) + 4 executors (2 cores, 4g + 1g overhead) ≈ 9 cores / 23 GB.
- Access: all UIs ClusterIP, `kubectl port-forward` on Ubuntu + `ssh -L` from the Mac
  (Spark UI 4040, History 18080, MinIO console 9001, Grafana 3000).
- First job `k8s/jobs/explore.py`: sanity checks, cleaning, broadcast join to zones,
  daily aggregate per pickup borough written to `s3a://taxi/curated/daily_borough/` partitioned by month.

## Status (2026-12-08)
- `k8s/` files written, **not yet run or tested**.
- Unverified: `apache/spark:4.0.0-python3` tag; automatic S3A jar version detection in the Dockerfile;
  MinIO community image (`minio/minio:latest`).

## Next steps
1. Copy project to Ubuntu, follow `k8s/README.md`, fix whatever breaks.
2. Add more months of data, extend sanity checks (schema drift across years).
3. Practise tuning: partitioning, skew, shuffle partitions, executor sizing; inspect in History Server.
4. Spark Operator, then Airflow DAG with validation and backfills.

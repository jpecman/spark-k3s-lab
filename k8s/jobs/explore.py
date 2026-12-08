"""Sanity-check yellow taxi trips and build a daily trips/revenue aggregate per borough.

Usage: explore.py [start_date] [end_date]   (pickup range kept, end exclusive)
"""
import sys

from pyspark.sql import SparkSession, functions as F

TRIPS = "s3a://taxi/raw/yellow/"
ZONES = "s3a://taxi/raw/zones/taxi_zone_lookup.csv"
OUT = "s3a://taxi/curated/daily_borough/"

start = sys.argv[1] if len(sys.argv) > 1 else "2024-01-01"
end = sys.argv[2] if len(sys.argv) > 2 else "2024-02-01"

spark = SparkSession.builder.appName("taxi-explore").getOrCreate()

trips = spark.read.parquet(TRIPS)
zones = spark.read.option("header", True).option("inferSchema", True).csv(ZONES)

# 1. Sanity checks on raw data
pickup, dropoff = F.col("tpep_pickup_datetime"), F.col("tpep_dropoff_datetime")
trips.select(
    F.count("*").alias("rows"),
    F.min(pickup).alias("min_pickup"),
    F.max(pickup).alias("max_pickup"),
    F.sum(((pickup < start) | (pickup >= end)).cast("int")).alias("outside_range"),
    F.sum(F.col("passenger_count").isNull().cast("int")).alias("null_passengers"),
    F.sum((F.col("total_amount") < 0).cast("int")).alias("negative_total"),
    F.sum((F.col("trip_distance") <= 0).cast("int")).alias("zero_distance"),
    F.sum((dropoff <= pickup).cast("int")).alias("non_positive_duration"),
).show(vertical=True, truncate=False)

# 2. Clean: keep plausible trips in the requested range
clean = trips.filter(
    (pickup >= start) & (pickup < end)
    & (dropoff > pickup)
    & (F.col("trip_distance") > 0)
    & (F.col("total_amount") >= 0)
)

# 3. Enrich with pickup borough (zones is tiny -> broadcast join, no shuffle of trips)
pu_zones = zones.select(
    F.col("LocationID").alias("PULocationID"),
    F.col("Borough").alias("pu_borough"),
    F.col("Zone").alias("pu_zone"),
)
enriched = clean.join(F.broadcast(pu_zones), "PULocationID", "left")

# 4. Daily aggregate, grain = (pickup_date, pu_borough)
daily = (
    enriched
    .withColumn("pickup_date", F.to_date(pickup))
    .groupBy("pickup_date", "pu_borough")
    .agg(
        F.count("*").alias("trips"),
        F.round(F.sum("total_amount"), 2).alias("revenue"),
        F.round(F.avg("trip_distance"), 2).alias("avg_distance"),
    )
    .withColumn("pickup_month", F.date_format("pickup_date", "yyyy-MM"))
)

daily.write.mode("overwrite").partitionBy("pickup_month").parquet(OUT)

# 5. Quick look
spark.read.parquet(OUT).groupBy("pu_borough").agg(
    F.sum("trips").alias("trips"), F.sum("revenue").alias("revenue")
).orderBy(F.desc("trips")).show(truncate=False)

enriched.groupBy("pu_zone").count().orderBy(F.desc("count")).show(10, truncate=False)

spark.stop()

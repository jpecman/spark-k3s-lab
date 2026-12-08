# Spark image with S3A support and our jobs baked in.
# Build from k8s/:  docker build -f spark/Dockerfile -t spark-taxi:latest .
ARG SPARK_IMAGE=apache/spark:4.0.0-python3
FROM ${SPARK_IMAGE}

USER root

# hadoop-aws must match the Hadoop version bundled with Spark,
# and the AWS SDK bundle must match what that Hadoop version expects.
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends curl; \
    rm -rf /var/lib/apt/lists/*; \
    MVN=https://repo1.maven.org/maven2; \
    HADOOP_VERSION=$(ls /opt/spark/jars | sed -n 's/^hadoop-client-api-\(.*\)\.jar$/\1/p'); \
    AWS_SDK_VERSION=$(curl -fsSL "$MVN/org/apache/hadoop/hadoop-project/$HADOOP_VERSION/hadoop-project-$HADOOP_VERSION.pom" \
      | sed -n 's:.*<aws-java-sdk-v2.version>\(.*\)</aws-java-sdk-v2.version>.*:\1:p'); \
    test -n "$HADOOP_VERSION"; test -n "$AWS_SDK_VERSION"; \
    curl -fsSL -o "/opt/spark/jars/hadoop-aws-$HADOOP_VERSION.jar" \
      "$MVN/org/apache/hadoop/hadoop-aws/$HADOOP_VERSION/hadoop-aws-$HADOOP_VERSION.jar"; \
    curl -fsSL -o "/opt/spark/jars/bundle-$AWS_SDK_VERSION.jar" \
      "$MVN/software/amazon/awssdk/bundle/$AWS_SDK_VERSION/bundle-$AWS_SDK_VERSION.jar"

COPY spark/spark-defaults.conf /opt/spark/conf/spark-defaults.conf
COPY jobs/ /opt/spark/work-dir/jobs/

USER spark

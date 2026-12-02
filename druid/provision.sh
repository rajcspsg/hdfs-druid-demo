#!/usr/bin/env bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

apt-get update

apt-get install -y \
    curl wget tar gzip unzip \
    python3 perl \
    net-tools procps

# --------------------------------
# Install Java 25
# --------------------------------

ARCH=$(dpkg --print-architecture)

case "$ARCH" in
amd64) JDK_ARCH=x64 ;;
arm64) JDK_ARCH=aarch64 ;;
*)
    echo "Unsupported architecture: $ARCH"
    exit 1
    ;;
esac

mkdir -p /opt/java25

curl -fL \
    "https://api.adoptium.net/v3/binary/latest/25/ga/linux/${JDK_ARCH}/jdk/hotspot/normal/eclipse" \
    -o /tmp/jdk25.tar.gz

tar -xzf /tmp/jdk25.tar.gz \
    -C /opt/java25 \
    --strip-components=1

# --------------------------------
# Install Apache Druid 39
# --------------------------------

cd /opt

wget -q \
    https://dlcdn.apache.org/druid/39.0.0/apache-druid-39.0.0-bin.tar.gz

tar -xzf apache-druid-39.0.0-bin.tar.gz

ln -sfn /opt/apache-druid-39.0.0 /opt/druid

# --------------------------------
# Configure remote Hadoop client
# --------------------------------

mkdir -p /opt/druid/conf/druid/_common

cat >/opt/druid/conf/druid/_common/core-site.xml <<'EOF'
<?xml version="1.0"?>
<configuration>
  <property>
    <name>fs.defaultFS</name>
    <value>hdfs://192.168.56.10:9000</value>
  </property>
</configuration>
EOF

cat >/opt/druid/conf/druid/_common/hdfs-site.xml <<'EOF'
<?xml version="1.0"?>
<configuration>

  <property>
    <name>dfs.client.use.datanode.hostname</name>
    <value>true</value>
  </property>

  <property>
    <name>dfs.datanode.hostname</name>
    <value>192.168.56.10</value>
  </property>

</configuration>
EOF

# --------------------------------
# Enable HDFS extension
# --------------------------------

cat >/opt/druid/conf/druid/_common/common.runtime.properties <<'EOF'

druid.extensions.directory=extensions

druid.extensions.loadList=[
  "druid-hdfs-storage"
]

druid.ingestion.hdfs.allowedProtocols=["hdfs"]

# Keep Druid deep storage local for this lab
druid.storage.type=local
druid.storage.storageDirectory=/opt/druid/var/druid/segments

# Local task logs
druid.indexer.logs.type=file
druid.indexer.logs.directory=/opt/druid/var/druid/indexing-logs

EOF

# --------------------------------
# Environment
# --------------------------------

cat >/etc/profile.d/druid.sh <<'EOF'
export JAVA_HOME=/opt/java25
export DRUID_JAVA_HOME=/opt/java25
export DRUID_HOME=/opt/druid
export PATH=$PATH:/opt/druid/bin
EOF

chown -R vagrant:vagrant /opt/apache-druid-39.0.0
chown -R vagrant:vagrant /opt/java25

echo "Druid installation complete"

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

# The start script reads config from conf/druid/single-server/<profile>/_common,
# so apply the settings to every _common directory shipped with Druid.
mapfile -t COMMON_DIRS < <(find /opt/druid/conf/druid -type d -name _common)
COMMON_DIRS+=("/opt/druid/conf/druid/_common")

for dir in "${COMMON_DIRS[@]}"; do
    mkdir -p "$dir"

    cat >"$dir/core-site.xml" <<'EOF'
<?xml version="1.0"?>
<configuration>
  <property>
    <name>fs.defaultFS</name>
    <value>hdfs://192.168.56.10:9000</value>
  </property>
</configuration>
EOF

    cat >"$dir/hdfs-site.xml" <<'EOF'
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

    # Append overrides to the stock file (keeps ZooKeeper/metadata defaults).
    # For duplicate keys the last definition wins.
    if [ -f "$dir/common.runtime.properties" ]; then
        cat >>"$dir/common.runtime.properties" <<'EOF'

# ---- Overrides added by provision.sh ----
druid.host=192.168.56.11
druid.extensions.loadList=["druid-hdfs-storage", "druid-kafka-indexing-service", "druid-datasketches"]
druid.ingestion.hdfs.allowedProtocols=["hdfs"]
EOF
    fi
done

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

# --------------------------------
# Run Druid as a service
# --------------------------------

cat >/etc/systemd/system/druid.service <<'EOF'
[Unit]
Description=Apache Druid (micro-quickstart)
After=network-online.target
Wants=network-online.target

[Service]
User=vagrant
WorkingDirectory=/opt/druid
Environment=JAVA_HOME=/opt/java25
Environment=DRUID_JAVA_HOME=/opt/java25
# Druid's HDFS extension requires the NameNode to be reachable at startup
ExecStartPre=/bin/bash -c 'for i in $(seq 1 60); do (echo > /dev/tcp/192.168.56.10/9000) 2>/dev/null && exit 0; sleep 5; done; exit 1'
ExecStart=/opt/druid/bin/start-micro-quickstart
Restart=on-failure
LimitNOFILE=65536

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now druid.service

echo "Druid installation complete; web console: http://192.168.56.11:8888"

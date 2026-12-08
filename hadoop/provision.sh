#!/usr/bin/env bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

apt-get update
apt-get install -y openjdk-17-jdk curl wget

JAVA_HOME_PATH=$(dirname "$(dirname "$(readlink -f "$(which javac)")")")

cd /opt

if [ ! -d /opt/hadoop-3.5.0 ]; then
    wget -q https://dlcdn.apache.org/hadoop/common/hadoop-3.5.0/hadoop-3.5.0.tar.gz
    tar -xzf hadoop-3.5.0.tar.gz
fi

ln -sfn /opt/hadoop-3.5.0 /opt/hadoop

# Hadoop Java configuration
sed -i '/^export JAVA_HOME=/d' \
    /opt/hadoop/etc/hadoop/hadoop-env.sh

echo "export JAVA_HOME=$JAVA_HOME_PATH" \
    >>/opt/hadoop/etc/hadoop/hadoop-env.sh

# HDFS directories
mkdir -p /home/vagrant/hdfs/name
mkdir -p /home/vagrant/hdfs/data
mkdir -p /home/vagrant/hdfs/tmp

chown -R vagrant:vagrant /home/vagrant/hdfs
chown -R vagrant:vagrant /opt/hadoop-3.5.0

# core-site.xml
cat >/opt/hadoop/etc/hadoop/core-site.xml <<'EOF'
<?xml version="1.0"?>
<configuration>
  <property>
    <name>fs.defaultFS</name>
    <value>hdfs://192.168.56.10:9000</value>
  </property>

  <property>
    <name>hadoop.tmp.dir</name>
    <value>/home/vagrant/hdfs/tmp</value>
  </property>
</configuration>
EOF

# hdfs-site.xml
cat >/opt/hadoop/etc/hadoop/hdfs-site.xml <<'EOF'
<?xml version="1.0"?>
<configuration>

  <property>
    <name>dfs.replication</name>
    <value>1</value>
  </property>

  <property>
    <name>dfs.namenode.name.dir</name>
    <value>file:///home/vagrant/hdfs/name</value>
  </property>

  <property>
    <name>dfs.datanode.data.dir</name>
    <value>file:///home/vagrant/hdfs/data</value>
  </property>

  <property>
    <name>dfs.namenode.rpc-address</name>
    <value>192.168.56.10:9000</value>
  </property>

  <property>
    <name>dfs.namenode.rpc-bind-host</name>
    <value>0.0.0.0</value>
  </property>

  <property>
    <name>dfs.namenode.http-address</name>
    <value>0.0.0.0:9870</value>
  </property>

  <property>
    <name>dfs.datanode.hostname</name>
    <value>192.168.56.10</value>
  </property>

  <property>
    <name>dfs.datanode.address</name>
    <value>0.0.0.0:9866</value>
  </property>

  <property>
    <name>dfs.client.use.datanode.hostname</name>
    <value>true</value>
  </property>

  <property>
    <name>dfs.datanode.use.datanode.hostname</name>
    <value>true</value>
  </property>

  <property>
    <name>dfs.permissions.enabled</name>
    <value>false</value>
  </property>

</configuration>
EOF

# Environment
cat >/etc/profile.d/hadoop.sh <<EOF
export JAVA_HOME=$JAVA_HOME_PATH
export HADOOP_HOME=/opt/hadoop
export HADOOP_CONF_DIR=/opt/hadoop/etc/hadoop
export PATH=\$PATH:/opt/hadoop/bin:/opt/hadoop/sbin
EOF

# Format NameNode only once
if [ ! -f /home/vagrant/hdfs/name/current/VERSION ]; then
    su - vagrant -c \
        "JAVA_HOME=$JAVA_HOME_PATH /opt/hadoop/bin/hdfs namenode -format -force -nonInteractive"
fi

# Run HDFS daemons as systemd services (foreground processes)
for svc in namenode datanode; do
    cat >/etc/systemd/system/hdfs-$svc.service <<EOF
[Unit]
Description=HDFS ${svc}
After=network-online.target
Wants=network-online.target
$( [ "$svc" = datanode ] && echo "After=hdfs-namenode.service" )

[Service]
User=vagrant
Environment=JAVA_HOME=$JAVA_HOME_PATH
Environment=HADOOP_HOME=/opt/hadoop
Environment=HADOOP_CONF_DIR=/opt/hadoop/etc/hadoop
ExecStart=/opt/hadoop/bin/hdfs $svc
Restart=on-failure
LimitNOFILE=65536

[Install]
WantedBy=multi-user.target
EOF
done

systemctl daemon-reload
systemctl enable --now hdfs-namenode.service hdfs-datanode.service

echo "Hadoop installation complete; NameNode UI: http://192.168.56.10:9870"

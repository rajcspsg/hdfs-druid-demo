# hdfs-druid-demo

Two Vagrant (VirtualBox) VMs on Ubuntu 24.04: a single-node **Hadoop/HDFS** and a
single-node **Apache Druid** (micro-quickstart) that is configured to read from HDFS.

| VM     | Private IP      | Software                | RAM / CPUs |
|--------|-----------------|-------------------------|------------|
| hadoop | 192.168.56.10   | Hadoop 3.5.0, OpenJDK 17 | 5 GB / 2   |
| druid  | 192.168.56.11   | Druid 39.0.0, Java 25    | 16 GB / 6  |

## Quick start

```bash
vagrant up            # provisions both VMs (first run downloads Java, Hadoop, Druid)
```

HDFS and Druid run as systemd services (`hdfs-namenode`, `hdfs-datanode`, `druid`) and
start automatically. Give Druid a minute or two after boot; it waits for HDFS first.

## Important URLs

| What                         | URL                                          |
|------------------------------|----------------------------------------------|
| **Druid web console**        | http://192.168.56.11:8888                    |
| Druid Coordinator / Overlord | http://192.168.56.11:8081                    |
| Druid Broker (query API)     | http://192.168.56.11:8082                    |
| Druid Historical             | http://192.168.56.11:8083                    |
| Druid MiddleManager          | http://192.168.56.11:8091                    |
| **HDFS NameNode UI**         | http://192.168.56.10:9870                    |
| HDFS NameNode RPC            | `hdfs://192.168.56.10:9000`                  |

Forwarded to the host (also reachable on `localhost`): 9870 (NameNode UI), 8888 (Druid console),
8090 (Overlord, only if you run it separately). If a host port is busy Vagrant picks another and
prints the mapping.

Health checks:

```bash
curl http://192.168.56.11:8888/status/health     # -> true
curl http://192.168.56.11:8081/status/health
```

## Ingesting the sample data

`data/events.json` is mounted in the hadoop VM at `/vagrant-data`. Copy it into HDFS, then
ingest it from the Druid console (Load data -> HDFS, `hdfs://192.168.56.10:9000/...`):

```bash
vagrant ssh hadoop
/opt/hadoop/bin/hdfs dfs -mkdir -p /demo
/opt/hadoop/bin/hdfs dfs -put /vagrant-data/events.json /demo/
/opt/hadoop/bin/hdfs dfs -ls /demo
```

## Useful commands

```bash
vagrant status
vagrant provision hadoop                         # re-run provisioning
vagrant ssh druid -c "systemctl status druid"
vagrant ssh druid -c "journalctl -u druid -n 50 --no-pager"
vagrant ssh druid -c "ls /opt/druid/log"         # per-service Druid logs
vagrant ssh hadoop -c "systemctl status hdfs-namenode hdfs-datanode"
```

## Troubleshooting

- **Druid console unreachable:** check `systemctl status druid` and `/opt/druid/log/*.log`.
  Druid's HDFS extension needs the NameNode up on `192.168.56.10:9000` at startup.
- **"Port collision" on `vagrant up`:** on recent macOS, Vagrant's built-in port probe gives false
  positives. The `Vagrantfile` overrides it at the top; remove that block once Vagrant fixes it.

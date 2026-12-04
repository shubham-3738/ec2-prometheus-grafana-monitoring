# EC2 Monitoring with Prometheus, Node Exporter and Grafana

A hands-on monitoring lab completed on a fresh Amazon Linux 2023 EC2 instance. This repository documents the actual setup steps, commands, service definitions, validation checks and practice exercises used during the lab.

> This is an independent lab record, not a copy of the instructor's repository.

## Architecture

```text
Browser
  |
  | HTTP :3000
  v
Grafana ----------------------+
  |                           |
  | Prometheus data source    | Dashboard panels
  v                           |
Prometheus :9090 <------------+
  |
  | Scrapes every 15 seconds
  v
Node Exporter :9100
  |
  v
EC2 host metrics (CPU, memory, disk, network, etc.)
```

- **Node Exporter** exposes host metrics on TCP 9100.
- **Prometheus** scrapes and stores metrics on TCP 9090.
- **Grafana** queries Prometheus and visualizes the metrics on TCP 3000.

Prometheus and Node Exporter are on the same EC2 instance in this lab. Therefore, Prometheus scrapes `localhost:9100`.

## Lab environment

| Component | Value |
|---|---|
| Cloud | AWS EC2 |
| Operating system | Amazon Linux 2023 |
| CPU / RAM observed | 2 vCPU / 7.6 GiB RAM |
| Root EBS volume | Expanded from 8 GiB to 60 GiB |
| Node Exporter | 1.10.2 |
| Prometheus | 3.5.3 |
| Grafana | Enterprise package installed from official RPM repository (12.2.1 package was the version targeted in the lab guide) |
| Service manager | systemd |

Check current upstream releases before reusing pinned versions in a future deployment.

## 1. Expand the EC2 root volume

The original root volume was 8 GiB. It was increased to 60 GiB from the AWS EC2 console:

1. EC2 → Instances → select the lab instance.
2. Open **Storage** and select the root EBS volume.
3. Choose **Actions → Modify volume**.
4. Set the size to 60 GiB and confirm.
5. After AWS completes the modification, extend the Linux partition and filesystem.

Inspect the device and mount:

```bash
lsblk
df -h /
findmnt -no FSTYPE /
```

For this instance, the root device was `/dev/nvme0n1`, root partition 1, with XFS:

```bash
sudo growpart /dev/nvme0n1 1
sudo xfs_growfs /
df -h /
```

These commands are specific to the observed device/partition/filesystem. Inspect your own instance before running them.

## 2. Install Node Exporter

Download and extract Node Exporter 1.10.2:

```bash
cd /tmp
wget https://github.com/prometheus/node_exporter/releases/download/v1.10.2/node_exporter-1.10.2.linux-amd64.tar.gz
tar -xzf node_exporter-1.10.2.linux-amd64.tar.gz
```

Create a dedicated account and install the binary:

```bash
sudo useradd --no-create-home --shell /sbin/nologin node_exporter
sudo cp node_exporter-1.10.2.linux-amd64/node_exporter /usr/local/bin/
sudo chown node_exporter:node_exporter /usr/local/bin/node_exporter
```

Install the systemd unit from this repository (after cloning it on the EC2 instance):

```bash
sudo cp systemd/node_exporter.service /etc/systemd/system/node_exporter.service
sudo systemctl daemon-reload
sudo systemctl enable --now node_exporter
```

Verify:

```bash
sudo systemctl status node_exporter --no-pager
curl -s http://localhost:9100/metrics | head
```

Expected: `active (running)` and Prometheus metrics text. A curl error 23 can appear when piping into `head` because head closes the pipe after reading its lines. To avoid that message, save the response to a file:

```bash
curl -s http://localhost:9100/metrics -o /tmp/node-metrics.txt
```

## 3. Install Prometheus

Create a dedicated account and directories:

```bash
sudo useradd --no-create-home --shell /sbin/nologin prometheus
sudo mkdir -p /etc/prometheus /var/lib/prometheus
sudo chown -R prometheus:prometheus /etc/prometheus /var/lib/prometheus
```

Download and extract Prometheus 3.5.3:

```bash
cd /tmp
wget https://github.com/prometheus/prometheus/releases/download/v3.5.3/prometheus-3.5.3.linux-amd64.tar.gz
tar -xzf prometheus-3.5.3.linux-amd64.tar.gz
cd prometheus-3.5.3.linux-amd64
```

Install binaries and console assets:

```bash
sudo cp prometheus promtool /usr/local/bin/
sudo cp -r consoles console_libraries /etc/prometheus/
sudo chown prometheus:prometheus /usr/local/bin/prometheus /usr/local/bin/promtool
sudo chown -R prometheus:prometheus /etc/prometheus /var/lib/prometheus
```

Install this repository's scrape configuration:

```bash
sudo cp configs/prometheus.yml /etc/prometheus/prometheus.yml
sudo chown prometheus:prometheus /etc/prometheus/prometheus.yml
```

Create the service:

```bash
sudo cp systemd/prometheus.service /etc/systemd/system/prometheus.service
sudo systemctl daemon-reload
sudo systemctl enable --now prometheus
```

Validate and verify:

```bash
promtool check config /etc/prometheus/prometheus.yml
sudo systemctl status prometheus --no-pager
curl -s http://localhost:9090/-/ready
```

Expected readiness response: `Prometheus Server is Ready.`

## 4. Install Grafana

The direct Grafana RPM file URL provided in the lab guide returned HTTP 404. The working installation path in this lab was the official Grafana RPM repository.

Add the repository:

```bash
sudo tee /etc/yum.repos.d/grafana.repo > /dev/null <<'EOF'
[grafana]
name=Grafana
baseurl=https://rpm.grafana.com
repo_gpgcheck=1
enabled=1
gpgcheck=1
gpgkey=https://rpm.grafana.com/gpg.key
sslverify=1
EOF
```

Install and start Grafana:

```bash
sudo dnf install -y grafana-enterprise
sudo systemctl daemon-reload
sudo systemctl enable --now grafana-server
```

Verify:

```bash
sudo systemctl status grafana-server --no-pager
curl -I http://localhost:3000
```

Open the web UI:

```text
http://<EC2-PUBLIC-IP>:3000
```

Grafana commonly starts with username `admin` and password `admin`; change the password at first login.

## 5. Configure AWS Security Group

Recommended inbound rules:

| Port | Service | Source |
|---|---|---|
| 22 | SSH | Your current public IP (/32) |
| 3000 | Grafana | Your current public IP (/32) or trusted VPN |
| 9090 | Prometheus UI | Your current public IP (/32), only if direct UI access is needed |
| 9100 | Node Exporter | Do not expose publicly in this same-host design |

Port 9100 does not need an inbound Security Group rule because Prometheus scrapes Node Exporter over localhost. Do not use `0.0.0.0/0` for these management/monitoring ports.

## 6. Add Prometheus as Grafana data source

In Grafana:

1. Sign in.
2. Open **Connections → Data sources**.
3. Select **Add data source → Prometheus**.
4. Set the Prometheus URL to `http://localhost:9090` (Grafana and Prometheus are on the same EC2 host).
5. Click **Save & test**.

If Grafana is moved to another host or container, localhost will point to that Grafana environment; use the reachable private hostname/address of Prometheus instead.

## 7. Import a dashboard

In Grafana:

1. Open **Dashboards → New → Import**.
2. Enter dashboard ID **1860** (Node Exporter Full).
3. Select the Prometheus data source.
4. Import the dashboard.

## 8. Practice exercises

After installation and dashboard setup, work through the practical labs in order:

- [Practice labs](docs/practice-labs.md) — CPU load test and real-time observation in Grafana.
- [PromQL examples](docs/promql.md) — CPU, memory, disk, network, uptime and load average.
- [Troubleshooting](docs/troubleshooting.md) — targets, services, endpoints and data-source checks.
- [Security guidance](SECURITY.md) — AWS Security Group and credential recommendations.

## Quick verification

```bash
sudo systemctl is-active node_exporter prometheus grafana-server
sudo ss -lntp | grep -E ':3000|:9090|:9100'
curl -s http://localhost:9100/metrics -o /dev/null -w 'Node Exporter HTTP %{http_code}\n'
curl -s http://localhost:9090/-/ready
curl -s -o /dev/null -w 'Grafana HTTP %{http_code}\n' http://localhost:3000
```

Run the included helper:

```bash
chmod +x scripts/verify-stack.sh
sudo ./scripts/verify-stack.sh
```

## Repository structure

```text
.
├── README.md
├── SECURITY.md
├── .gitignore
├── configs/
│   └── prometheus.yml
├── docs/
│   ├── practice-labs.md
│   ├── promql.md
│   └── troubleshooting.md
├── scripts/
│   └── verify-stack.sh
└── systemd/
    ├── node_exporter.service
    └── prometheus.service
```

## Notes

- Commands assume a fresh Amazon Linux 2023 x86_64 EC2 instance with internet access and sudo privileges.
- This repository stores reusable configs and documentation, not runtime metrics or secrets.
- Do not commit passwords, API tokens, AWS credentials, private keys or sensitive instance information.
- Prometheus data is stored under `/var/lib/prometheus`; define retention, backups and disk monitoring before production use.
- Production deployments should add appropriate TLS, authentication, access controls, alert routing and storage/retention planning.

# Troubleshooting

## Check service status

```bash
sudo systemctl status node_exporter --no-pager
sudo systemctl status prometheus --no-pager
sudo systemctl status grafana-server --no-pager
```

Or check all three:

```bash
sudo systemctl is-active node_exporter prometheus grafana-server
```

## Inspect logs

```bash
sudo journalctl -u node_exporter -n 100 --no-pager
sudo journalctl -u prometheus -n 100 --no-pager
sudo journalctl -u grafana-server -n 100 --no-pager
```

Follow a service live:

```bash
sudo journalctl -fu prometheus
```

## Check listening ports

```bash
sudo ss -lntp | grep -E ':3000|:9090|:9100'
```

Expected ports: Grafana 3000, Prometheus 9090, Node Exporter 9100.

## Test local endpoints

```bash
curl -s http://localhost:9100/metrics -o /dev/null -w '%{http_code}\n'
curl -s http://localhost:9090/-/ready
curl -I http://localhost:3000
```

## Prometheus target is DOWN

1. Check Node Exporter is active: `sudo systemctl is-active node_exporter`.
2. Test metrics locally: `curl -s http://localhost:9100/metrics | head`.
3. Confirm the target in `/etc/prometheus/prometheus.yml` is `localhost:9100` for this same-host layout.
4. Validate config: `promtool check config /etc/prometheus/prometheus.yml`.
5. Restart Prometheus after a config change: `sudo systemctl restart prometheus`.
6. Inspect targets at `http://localhost:9090/targets` from an authorized network path.

## Grafana cannot connect to Prometheus

For services on the same EC2 host, use `http://localhost:9090` in Grafana's Prometheus data source. If Grafana is in a container or on another host, localhost may point to the wrong network namespace or machine; configure a reachable Prometheus address.

## Grafana not reachable from browser

- Confirm `grafana-server` is active.
- Confirm Grafana is listening on TCP 3000.
- Confirm EC2 Security Group inbound TCP 3000 is restricted to your public IP/VPN.
- Use the instance's current public IPv4 address.
- Check host firewall policy, if configured.

Do not resolve access issues by exposing all ports to the whole internet.

## Grafana direct RPM URL returned 404

The exact RPM asset URL in the training guide returned HTTP 404 during this lab. The successful method was to add the official Grafana RPM repository and install `grafana-enterprise` with `dnf`. See the root README.

## Root volume expanded in AWS, but Linux still shows old size

Inspect:

```bash
lsblk
df -h /
findmnt -no FSTYPE /
```

Then select the correct partition and filesystem expansion procedure. The lab instance used `/dev/nvme0n1p1` with XFS.

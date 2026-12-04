# Practice Labs

This file records the hands-on exercises completed after installing Node Exporter, Prometheus and Grafana. Follow the exercises in order. The tests here are designed for the lab EC2 instance observed with **2 vCPUs and 7.6 GiB RAM**; adjust load and duration for other instance sizes.

## Practice 1 — Confirm targets and dashboard

1. Open the Prometheus targets page: `http://<EC2-PUBLIC-IP>:9090/targets`.
2. Confirm both `prometheus` and `node_exporter` targets are **UP**.
3. In Grafana, confirm the Prometheus data source test succeeds.
4. Import the Node Exporter Full dashboard (ID **1860**) and choose the Prometheus data source.
5. Set the dashboard time range to **Last 5 minutes**.

## Practice 2 — Explore PromQL

Run these queries in Prometheus or Grafana:

### Target health

```promql
up
```

A value of `1` means the scrape succeeded; `0` means the target is not currently being scraped successfully.

### CPU usage percentage

```promql
100 * (1 - avg(rate(node_cpu_seconds_total{mode="idle"}[5m])))
```

This averages idle CPU time across the reported CPU cores and converts it to busy CPU percentage.

### Memory usage percentage

```promql
100 * (1 - node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)
```

### Root filesystem usage percentage

```promql
100 * (1 - node_filesystem_avail_bytes{mountpoint="/",fstype!~"tmpfs|overlay"} / node_filesystem_size_bytes{mountpoint="/",fstype!~"tmpfs|overlay"})
```

### Network receive rate

```promql
rate(node_network_receive_bytes_total[5m])
```

## Practice 3 — Generate a short CPU load and observe it

**Objective:** Create a brief CPU workload and watch the CPU usage panel change in Grafana.

### Before you start

- Confirm Node Exporter and Prometheus are active.
- Open the Node Exporter Full dashboard (ID 1860).
- Set the dashboard time range to **Last 5 minutes**.
- Set auto-refresh to **5 seconds**.
- Close any unnecessary heavy workloads.
- Run only one stress test at a time.

The lab EC2 instance has 2 vCPUs. This exercise runs a single Python busy loop, so CPU utilization may rise to around one core's share (roughly half of total CPU capacity), not necessarily 100%.

### Run the 30-second, single-process test

Run this on the EC2 instance as the normal `ec2-user`; it does not require sudo or an extra package:

```bash
python3 - <<'PY'
import time

print("Starting 30-second CPU test...")
end = time.monotonic() + 30
counter = 0

while time.monotonic() < end:
    counter += 1

print("CPU test completed!")
print("Iterations:", counter)
PY
```

### Observe the result

While the command runs:

1. Watch the CPU utilization panel in Grafana.
2. Observe the increase during the workload.
3. After the command completes, continue watching until utilization returns toward its normal baseline.

### Verify with Prometheus

Use this query for a one-minute rolling view:

```promql
100 * (1 - avg(rate(node_cpu_seconds_total{mode="idle"}[1m])))
```

You can also graph individual CPU cores:

```promql
100 * (1 - rate(node_cpu_seconds_total{mode="idle"}[1m]))
```

### Expected result

- CPU usage should visibly increase while the loop is running.
- Since the instance has 2 vCPUs and the exercise uses one process, the total CPU percentage may peak around 50%, depending on background activity and scrape timing.
- After the 30-second loop ends, the graph should move back toward the idle baseline.

Prometheus samples every 15 seconds in this lab. A short workload may therefore appear as only a few samples. Keep the Grafana time window wide enough to see before, during and after the test.

### Safety notes

- This is a bounded, 30-second test; do not remove the time limit or start multiple loops.
- Do not run CPU, memory and disk stress tests simultaneously.
- Stop the exercise if the instance becomes unresponsive or other services are affected.
- Do not use destructive disk-fill commands on this monitoring instance.

## Next exercises

These are planned follow-on exercises from the instructor's practice material and have not yet been completed in this lab:

1. **Memory monitoring/load:** observe `node_memory_MemAvailable_bytes` and `node_memory_MemTotal_bytes` under a controlled memory workload. Keep substantial RAM free and do not use an 80%+ allocation on the monitoring host.
2. **Disk monitoring:** inspect root filesystem usage with PromQL; avoid filling the 60 GiB root volume.
3. **Exporter-down test:** stop Node Exporter briefly, observe the `up{job="node_exporter"}` series become `0`, then start it again.
4. **Alert rules:** configure and validate instance-down, high-CPU, low-memory and disk-almost-full rules.
5. **Alertmanager:** configure notification routing only after local Prometheus alerts work.

# Useful PromQL Queries

Run these in Prometheus Graph or Grafana panels after the Node Exporter target is healthy.

## Target health

All scrape targets:

```promql
up
```

Node Exporter target:

```promql
up{job="node_exporter"}
```

## CPU utilization

Busy CPU percentage, averaged over CPU cores:

```promql
100 * (1 - avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[5m])))
```

CPU time rate grouped by mode:

```promql
sum by (mode) (rate(node_cpu_seconds_total[5m]))
```

## Memory

Used memory percentage:

```promql
100 * (1 - node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)
```

Available memory in GiB:

```promql
node_memory_MemAvailable_bytes / 1024 / 1024 / 1024
```

## Filesystem

Root filesystem used percentage:

```promql
100 * (1 - node_filesystem_avail_bytes{mountpoint="/",fstype!~"tmpfs|overlay"} / node_filesystem_size_bytes{mountpoint="/",fstype!~"tmpfs|overlay"})
```

Root free space in GiB:

```promql
node_filesystem_avail_bytes{mountpoint="/"} / 1024 / 1024 / 1024
```

## Network

Receive bytes per second:

```promql
rate(node_network_receive_bytes_total[5m])
```

Transmit bytes per second:

```promql
rate(node_network_transmit_bytes_total[5m])
```

## Uptime

```promql
time() - node_boot_time_seconds
```

## Load average

```promql
node_load1
node_load5
node_load15
```

Metric names/labels depend on Node Exporter collectors and version. Explore the available series in Prometheus before building panels.

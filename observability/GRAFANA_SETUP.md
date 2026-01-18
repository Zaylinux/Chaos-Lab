# Grafana Dashboard Setup

## Access Grafana

- URL: http://localhost:3000
- Username: `admin`
- Password: `chaos123`

## Available Dashboards

### Chaos Lab - Simple Overview
A working dashboard with real metrics showing:
- HTTP Request Rate by URI
- P95 Latency
- Service Health (up/down status)
- Container Memory Usage

### Location
Dashboards are located in: `Dashboards > Chaos Lab` folder

## Data Sources

### Prometheus
- URL: http://prometheus:9090
- Status: ✅ Connected
- Scraping metrics from:
  - target-demo (Spring Boot app)
  - cadvisor (container metrics)
  - node-exporter (system metrics)
  - prometheus (self-monitoring)

### Loki (Optional)
- URL: http://loki:3100
- For log aggregation (if logging profile is enabled)

## Metrics Available

### Application Metrics (from target-demo)
- `http_server_requests_seconds_count` - Request counts
- `http_server_requests_seconds_bucket` - Request latency histograms
- `http_server_requests_seconds_sum` - Total request time
- `jvm_*` - JVM metrics (memory, threads, GC)
- `process_*` - Process metrics (CPU, file descriptors)

### Container Metrics (from cAdvisor)
- `container_memory_usage_bytes` - Memory usage
- `container_cpu_usage_seconds_total` - CPU usage
- `container_network_*` - Network metrics
- `container_fs_*` - Filesystem metrics

### System Metrics (from node-exporter)
- `node_cpu_*` - CPU metrics
- `node_memory_*` - Memory metrics
- `node_disk_*` - Disk metrics
- `node_network_*` - Network metrics

## Recording Rules

Prometheus recording rules are configured in `observability/prometheus/rules/chaos-lab-rules.yml`:

- `chaos_lab:http_request_rate` - HTTP request rate per second
- `chaos_lab:http_error_rate` - HTTP error rate (5xx responses)
- `chaos_lab:http_latency_p50` - 50th percentile latency
- `chaos_lab:http_latency_p95` - 95th percentile latency
- `chaos_lab:http_latency_p99` - 99th percentile latency

## Generating Traffic

To see data on the dashboards, generate some traffic:

```bash
./scripts/generate-traffic.sh
```

This will send 150 requests to various endpoints.

## Troubleshooting

### No data showing
1. Check Prometheus targets: http://localhost:9090/targets
2. Verify metrics are being scraped: http://localhost:8080/actuator/prometheus
3. Generate traffic using the script above
4. Wait 30-60 seconds for data to appear

### Dashboard not found
1. Check Grafana logs: `docker logs chaos-lab-grafana`
2. Verify dashboard files exist in `observability/grafana/dashboards/`
3. Restart Grafana: `docker compose restart grafana`

### Datasource not working
1. Check Prometheus is running: `docker compose ps prometheus`
2. Test Prometheus API: `curl http://localhost:9090/api/v1/query?query=up`
3. Check Grafana datasource config in UI: Configuration > Data Sources

## Creating Custom Dashboards

1. Log into Grafana
2. Click "+" > "Dashboard"
3. Add panels with Prometheus queries
4. Use the existing dashboards as examples
5. Export JSON and save to `observability/grafana/dashboards/`

## Example Queries

### Request rate by endpoint
```promql
sum(rate(http_server_requests_seconds_count{job="target-demo"}[1m])) by (uri)
```

### P95 latency
```promql
histogram_quantile(0.95, sum(rate(http_server_requests_seconds_bucket{job="target-demo"}[1m])) by (le))
```

### Error rate
```promql
sum(rate(http_server_requests_seconds_count{job="target-demo",status=~"5.."}[1m])) 
/ 
sum(rate(http_server_requests_seconds_count{job="target-demo"}[1m]))
```

### Container memory usage
```promql
container_memory_usage_bytes{name=~"chaos-lab-.*"}
```

### Service availability
```promql
up{job=~"target-demo|cassandra|hazelcast"}
```

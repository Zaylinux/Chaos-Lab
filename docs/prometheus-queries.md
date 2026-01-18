# Prometheus Queries for Chaos Lab

Basic Prometheus queries for monitoring the chaos engineering lab infrastructure.

## Application Metrics

### HTTP Request Rate
```promql
# Total requests per second
rate(http_server_requests_seconds_count[1m])

# Requests per second by status
rate(http_server_requests_seconds_count{status="200"}[1m])

# Error rate (4xx and 5xx)
rate(http_server_requests_seconds_count{status=~"4..|5.."}[1m])
```

### HTTP Request Duration
```promql
# Average response time
rate(http_server_requests_seconds_sum[1m]) / rate(http_server_requests_seconds_count[1m])

# 95th percentile response time
histogram_quantile(0.95, rate(http_server_requests_seconds_bucket[1m]))

# 99th percentile response time
histogram_quantile(0.99, rate(http_server_requests_seconds_bucket[1m]))
```

### Application Health
```promql
# Application up status
up{job="target-demo"}

# JVM memory usage
jvm_memory_used_bytes / jvm_memory_max_bytes

# JVM heap usage percentage
(jvm_memory_used_bytes{area="heap"} / jvm_memory_max_bytes{area="heap"}) * 100
```

## Cassandra Metrics

### Connection Pool
```promql
# Active connections
cassandra_connection_pool_open_connections

# Connection errors
rate(cassandra_connection_errors_total[1m])

# Connection timeouts
rate(cassandra_connection_timeouts_total[1m])
```

### Query Performance
```promql
# Query rate
rate(cassandra_queries_total[1m])

# Query latency (95th percentile)
histogram_quantile(0.95, rate(cassandra_query_duration_seconds_bucket[1m]))

# Failed queries
rate(cassandra_queries_total{result="error"}[1m])
```

## Hazelcast Metrics

### Cluster Health
```promql
# Cluster members
hazelcast_cluster_members

# Client connections
hazelcast_client_connections

# Partition count
hazelcast_partition_count
```

### Cache Performance
```promql
# Cache hit rate
rate(hazelcast_cache_hits_total[1m]) / (rate(hazelcast_cache_hits_total[1m]) + rate(hazelcast_cache_misses_total[1m]))

# Cache operations per second
rate(hazelcast_cache_operations_total[1m])

# Cache size
hazelcast_cache_size_bytes
```

## System Metrics

### CPU Usage
```promql
# CPU usage percentage
process_cpu_usage * 100

# System CPU usage
system_cpu_usage * 100

# CPU load average
system_load_average_1m
```

### Memory Usage
```promql
# JVM memory used
jvm_memory_used_bytes

# JVM memory committed
jvm_memory_committed_bytes

# Non-heap memory usage
jvm_memory_used_bytes{area="nonheap"}
```

### Garbage Collection
```promql
# GC pause time
rate(jvm_gc_pause_seconds_sum[1m])

# GC count
rate(jvm_gc_pause_seconds_count[1m])

# GC pause duration (95th percentile)
histogram_quantile(0.95, rate(jvm_gc_pause_seconds_bucket[1m]))
```

## Kubernetes Metrics

### Pod Status
```promql
# Running pods
kube_pod_status_phase{phase="Running", namespace="chaos-lab"}

# Pod restarts
rate(kube_pod_container_status_restarts_total{namespace="chaos-lab"}[5m])

# Pod CPU usage
rate(container_cpu_usage_seconds_total{namespace="chaos-lab"}[1m])
```

### Resource Usage
```promql
# Memory usage by pod
container_memory_usage_bytes{namespace="chaos-lab"}

# Network received bytes
rate(container_network_receive_bytes_total{namespace="chaos-lab"}[1m])

# Network transmitted bytes
rate(container_network_transmit_bytes_total{namespace="chaos-lab"}[1m])
```

## Circuit Breaker Metrics

### Circuit Breaker State
```promql
# Circuit breaker state (0=closed, 1=open, 2=half_open)
resilience4j_circuitbreaker_state

# Circuit breaker failure rate
resilience4j_circuitbreaker_failure_rate

# Circuit breaker calls
rate(resilience4j_circuitbreaker_calls_seconds_count[1m])
```

### Circuit Breaker Events
```promql
# Successful calls
rate(resilience4j_circuitbreaker_calls_seconds_count{kind="successful"}[1m])

# Failed calls
rate(resilience4j_circuitbreaker_calls_seconds_count{kind="failed"}[1m])

# Not permitted calls (circuit open)
rate(resilience4j_circuitbreaker_not_permitted_calls_total[1m])
```

## Chaos Engineering Metrics

### Error Rate During Chaos
```promql
# Compare error rate before and after chaos injection
rate(http_server_requests_seconds_count{status=~"5.."}[1m])

# Request latency increase
histogram_quantile(0.95, rate(http_server_requests_seconds_bucket[1m])) 
  - 
histogram_quantile(0.95, rate(http_server_requests_seconds_bucket[5m] offset 10m))
```

### Service Availability
```promql
# Uptime percentage (last hour)
avg_over_time(up{job="target-demo"}[1h]) * 100

# Request success rate
(rate(http_server_requests_seconds_count{status=~"2.."}[1m]) / rate(http_server_requests_seconds_count[1m])) * 100
```

## Alerting Queries

### High Error Rate
```promql
# Alert if error rate > 5%
(rate(http_server_requests_seconds_count{status=~"5.."}[5m]) / rate(http_server_requests_seconds_count[5m])) > 0.05
```

### High Response Time
```promql
# Alert if p95 latency > 1 second
histogram_quantile(0.95, rate(http_server_requests_seconds_bucket[5m])) > 1
```

### Service Down
```promql
# Alert if service is down
up{job="target-demo"} == 0
```

### High Memory Usage
```promql
# Alert if heap usage > 90%
(jvm_memory_used_bytes{area="heap"} / jvm_memory_max_bytes{area="heap"}) > 0.9
```

### Circuit Breaker Open
```promql
# Alert if circuit breaker is open
resilience4j_circuitbreaker_state == 1
```

## Usage Tips

1. **Time Ranges**: Adjust `[1m]`, `[5m]` intervals based on your needs
2. **Rate vs irate**: Use `rate()` for alerts, `irate()` for graphs
3. **Aggregation**: Use `sum()`, `avg()`, `max()`, `min()` to aggregate across instances
4. **Filtering**: Use labels like `{namespace="chaos-lab"}` to filter metrics
5. **Recording Rules**: Create recording rules for frequently used complex queries

## Access Prometheus

```bash
# Port forward to Prometheus
kubectl port-forward svc/prometheus 9090:9090 -n chaos-lab

# Access UI
http://localhost:9090
```

# Chaos Engineering Lab - Complete Setup

## ✅ What's Working

### Infrastructure
- ✅ Docker Compose stack with 7 services
- ✅ Spring Boot target application (target-demo)
- ✅ Cassandra database
- ✅ Hazelcast cache
- ✅ Prometheus metrics collection
- ✅ Grafana dashboards
- ✅ cAdvisor container metrics
- ✅ Node Exporter system metrics

### Chaos Engineering
- ✅ All chaos containers have `tc` utility installed
- ✅ All chaos containers have `NET_ADMIN` capability
- ✅ Container kill experiments working
- ✅ Container pause experiments working
- ✅ Network latency experiments working
- ✅ Packet loss experiments working
- ✅ Bandwidth limiting working
- ✅ Packet corruption working
- ✅ Packet duplication working

### Monitoring
- ✅ Prometheus scraping metrics
- ✅ Grafana dashboards with real data
- ✅ Recording rules for SLIs
- ✅ Application metrics (HTTP requests, latency)
- ✅ Container metrics (CPU, memory)
- ✅ System metrics (node-exporter)

## Quick Start

### 1. Start the Stack
```bash
docker compose up -d
```

### 2. Verify Services
```bash
docker compose ps
```

All services should be healthy:
- target-demo (8080)
- cassandra (9042)
- hazelcast (5701)
- prometheus (9090)
- grafana (3000)
- cadvisor (8081)
- node-exporter (9100)

### 3. Access Services

**Application:**
- Health: http://localhost:8080/actuator/health
- Metrics: http://localhost:8080/actuator/prometheus
- API: http://localhost:8080/api/health

**Monitoring:**
- Prometheus: http://localhost:9090
- Grafana: http://localhost:3000 (admin/chaos123)

### 4. Run Chaos Experiments

```bash
cd chaos/pumba

# Show available experiments
./run-chaos.sh

# Add 300ms latency to Hazelcast
./run-chaos.sh latency chaos-lab-hazelcast 300 60

# Add 10% packet loss to Cassandra
./run-chaos.sh loss chaos-lab-cassandra 10 30

# Kill Hazelcast every 60 seconds
./run-chaos.sh kill chaos-lab-hazelcast 60 300

# Check status
./run-chaos.sh status

# Clean up
./run-chaos.sh cleanup
```

### 5. Generate Traffic

```bash
./scripts/generate-traffic.sh
```

### 6. View Metrics

Open Grafana: http://localhost:3000
- Username: `admin`
- Password: `chaos123`
- Dashboard: "Chaos Lab - Simple Overview"

## Available Chaos Experiments

| Type | Command | Example |
|------|---------|---------|
| Network Latency | `latency <container> <ms> [duration]` | Add 300ms delay |
| Packet Loss | `loss <container> <percent> [duration]` | Drop 10% of packets |
| Bandwidth Limit | `bandwidth <container> <rate> [duration]` | Limit to 1mbit |
| Container Kill | `kill <container> [interval] [duration]` | Kill every 60s |
| Container Pause | `pause <container> <duration>` | Pause for 10s |
| Packet Corruption | `corrupt <container> <percent> [duration]` | Corrupt 5% |
| Packet Duplication | `duplicate <container> <percent> [duration]` | Duplicate 10% |

## Target Containers

All have `chaos=true` label, `tc` utility, and `NET_ADMIN` capability:

- **chaos-lab-target-demo** - Spring Boot application
- **chaos-lab-cassandra** - Cassandra database
- **chaos-lab-hazelcast** - Hazelcast cache

## Example Scenarios

### Scenario 1: Test Cache Latency Impact

```bash
# Terminal 1: Monitor application
watch -n 1 'curl -s http://localhost:8080/api/cache/test | jq .'

# Terminal 2: Add latency
cd chaos/pumba
./run-chaos.sh latency chaos-lab-hazelcast 500 60

# Terminal 3: View in Grafana
open http://localhost:3000
```

### Scenario 2: Test Database Resilience

```bash
# Add packet loss to database
cd chaos/pumba
./run-chaos.sh loss chaos-lab-cassandra 20 120

# Generate traffic
./scripts/generate-traffic.sh

# Monitor in Grafana
open http://localhost:3000
```

### Scenario 3: Test Container Failure Recovery

```bash
# Kill container repeatedly
cd chaos/pumba
./run-chaos.sh kill chaos-lab-hazelcast 60 300

# Watch recovery
watch -n 1 'docker ps --filter name=chaos-lab-hazelcast'

# Monitor application health
watch -n 1 'curl -s http://localhost:8080/actuator/health | jq .'
```

### Scenario 4: Combined Chaos

```bash
cd chaos/pumba

# Add latency to cache
./run-chaos.sh latency chaos-lab-hazelcast 200 &

# Add packet loss to database  
./run-chaos.sh loss chaos-lab-cassandra 10 &

# Generate traffic
../scripts/generate-traffic.sh

# Monitor in Grafana
open http://localhost:3000

# Clean up
./run-chaos.sh cleanup
```

## Monitoring & Observability

### Prometheus Metrics

Available at http://localhost:9090

Key metrics:
- `http_server_requests_seconds_count` - Request counts
- `http_server_requests_seconds_bucket` - Latency histograms
- `container_memory_usage_bytes` - Container memory
- `container_cpu_usage_seconds_total` - Container CPU
- `up` - Service availability

### Grafana Dashboards

Available at http://localhost:3000 (admin/chaos123)

**Chaos Lab - Simple Overview** dashboard shows:
- HTTP Request Rate by URI
- P95 Latency
- Service Health (up/down)
- Container Memory Usage

### Recording Rules

Prometheus recording rules for SLIs:
- `chaos_lab:http_request_rate` - Request rate
- `chaos_lab:http_error_rate` - Error rate
- `chaos_lab:http_latency_p50` - 50th percentile latency
- `chaos_lab:http_latency_p95` - 95th percentile latency
- `chaos_lab:http_latency_p99` - 99th percentile latency

## Safety Features

- ✅ Only containers with `chaos=true` label can be targeted
- ✅ Automatic cleanup on container restart
- ✅ Duration limits on experiments
- ✅ Status checking: `./run-chaos.sh status`
- ✅ Emergency cleanup: `./run-chaos.sh cleanup`
- ✅ Kill switch: `./chaos/pumba/kill-switch.sh`

## Documentation

- [Quick Start](./chaos/QUICK_START.md)
- [Pumba Scripts](./chaos/pumba/README.md)
- [Network Chaos Setup](./chaos/NETWORK_CHAOS_SETUP.md)
- [Grafana Setup](./observability/GRAFANA_SETUP.md)

## Troubleshooting

### Services not starting
```bash
docker compose logs <service-name>
docker compose restart <service-name>
```

### Chaos experiments not working
```bash
# Check tc is installed
docker exec chaos-lab-hazelcast tc -V

# Check NET_ADMIN capability
docker inspect chaos-lab-hazelcast | jq '.[0].HostConfig.CapAdd'

# Check chaos label
docker inspect chaos-lab-hazelcast | jq '.[0].Config.Labels.chaos'
```

### Grafana showing no data
```bash
# Check Prometheus targets
curl http://localhost:9090/api/v1/targets | jq '.data.activeTargets[] | {job: .labels.job, health: .health}'

# Generate traffic
./scripts/generate-traffic.sh

# Wait 30-60 seconds for data to appear
```

### Clean up everything
```bash
# Remove chaos rules
cd chaos/pumba
./run-chaos.sh cleanup

# Restart all services
docker compose restart

# Or full reset
docker compose down
docker compose up -d
```

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     Chaos Engineering Lab                    │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐      │
│  │ Target Demo  │  │  Cassandra   │  │  Hazelcast   │      │
│  │   (8080)     │──│   (9042)     │──│   (5701)     │      │
│  │ chaos=true   │  │ chaos=true   │  │ chaos=true   │      │
│  │ tc + NET_ADM │  │ tc + NET_ADM │  │ tc + NET_ADM │      │
│  └──────────────┘  └──────────────┘  └──────────────┘      │
│         │                  │                  │              │
│         └──────────────────┴──────────────────┘              │
│                            │                                 │
│                    ┌───────▼────────┐                        │
│                    │   Prometheus   │                        │
│                    │     (9090)     │                        │
│                    └───────┬────────┘                        │
│                            │                                 │
│                    ┌───────▼────────┐                        │
│                    │    Grafana     │                        │
│                    │     (3000)     │                        │
│                    └────────────────┘                        │
│                                                               │
│  ┌──────────────┐  ┌──────────────┐                         │
│  │   cAdvisor   │  │Node Exporter │                         │
│  │   (8081)     │  │   (9100)     │                         │
│  └──────────────┘  └──────────────┘                         │
│                                                               │
│  Chaos Tools:                                                │
│  • Pumba (container chaos)                                   │
│  • tc (network chaos)                                        │
│  • run-chaos.sh (unified interface)                          │
│                                                               │
└─────────────────────────────────────────────────────────────┘
```

## Next Steps

1. **Explore Dashboards**: Open Grafana and explore the metrics
2. **Run Experiments**: Try different chaos scenarios
3. **Monitor Impact**: Watch how the application responds
4. **Tune Resilience**: Adjust timeouts, retries, circuit breakers
5. **Create Custom Dashboards**: Add your own metrics and visualizations
6. **Automate Tests**: Create scripts for regular chaos testing

## Success Criteria

✅ All services running and healthy
✅ Metrics flowing to Prometheus
✅ Dashboards showing data in Grafana
✅ Chaos experiments working (kill, pause, latency, loss)
✅ Application recovering from failures
✅ Monitoring showing impact of chaos

## Congratulations! 🎉

Your chaos engineering lab is fully operational and ready for experimentation!

# Chaos Engineering Quick Start

## TL;DR

```bash
cd chaos/pumba

# Add 300ms latency to Hazelcast for 60 seconds
./run-chaos.sh latency chaos-lab-hazelcast 300 60

# Add 10% packet loss to Cassandra for 30 seconds
./run-chaos.sh loss chaos-lab-cassandra 10 30

# Kill Hazelcast every 60 seconds for 5 minutes
./run-chaos.sh kill chaos-lab-hazelcast 60 300

# Check status
./run-chaos.sh status

# Clean up
./run-chaos.sh cleanup
```

## Available Chaos Experiments

| Experiment | Command | Example |
|------------|---------|---------|
| Network Latency | `latency <container> <ms> [duration]` | `./run-chaos.sh latency chaos-lab-hazelcast 300 60` |
| Packet Loss | `loss <container> <percent> [duration]` | `./run-chaos.sh loss chaos-lab-cassandra 10 30` |
| Bandwidth Limit | `bandwidth <container> <rate> [duration]` | `./run-chaos.sh bandwidth chaos-lab-target-demo 1mbit 60` |
| Container Kill | `kill <container> [interval] [duration]` | `./run-chaos.sh kill chaos-lab-hazelcast 60 300` |
| Container Pause | `pause <container> <pause-duration>` | `./run-chaos.sh pause chaos-lab-cassandra 10` |
| Packet Corruption | `corrupt <container> <percent> [duration]` | `./run-chaos.sh corrupt chaos-lab-hazelcast 5 60` |
| Packet Duplication | `duplicate <container> <percent> [duration]` | `./run-chaos.sh duplicate chaos-lab-cassandra 10 60` |

## Target Containers

- `chaos-lab-target-demo` - Spring Boot application
- `chaos-lab-cassandra` - Database
- `chaos-lab-hazelcast` - Cache

## Monitoring

```bash
# Watch application health
watch -n 1 'curl -s http://localhost:8080/actuator/health | jq .'

# Generate traffic
./scripts/generate-traffic.sh

# View metrics in Grafana
open http://localhost:3000
# Login: admin / chaos123
```

## Common Scenarios

### Test Cache Latency Impact
```bash
# Terminal 1: Monitor
watch -n 1 'curl -s http://localhost:8080/api/cache/test | jq .'

# Terminal 2: Add latency
./chaos/pumba/run-chaos.sh latency chaos-lab-hazelcast 500 60
```

### Test Database Resilience
```bash
# Add packet loss
./chaos/pumba/run-chaos.sh loss chaos-lab-cassandra 20 120

# Monitor in Grafana
open http://localhost:3000
```

### Test Container Failure
```bash
# Kill container repeatedly
./chaos/pumba/run-chaos.sh kill chaos-lab-hazelcast 60 300

# Watch recovery
watch -n 1 'docker ps --filter name=chaos-lab-hazelcast'
```

## Safety

- All chaos containers have `chaos=true` label
- Only labeled containers can be targeted
- Use `./run-chaos.sh cleanup` to remove all chaos rules
- Use `./chaos/pumba/kill-switch.sh` for emergency stop

## Full Documentation

- [Pumba Scripts](./pumba/README.md)
- [Network Chaos Setup](./NETWORK_CHAOS_SETUP.md)
- [Grafana Setup](../observability/GRAFANA_SETUP.md)

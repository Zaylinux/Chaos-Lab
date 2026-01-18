# Pumba Chaos Engineering Scripts

This directory contains chaos engineering scripts using Pumba and direct tc commands for Docker-based chaos experiments.

## Quick Start

Use the unified chaos runner:

```bash
cd chaos/pumba

# Show help
./run-chaos.sh

# Add 300ms latency to Hazelcast for 60 seconds
./run-chaos.sh latency chaos-lab-hazelcast 300 60

# Add 10% packet loss to Cassandra for 30 seconds
./run-chaos.sh loss chaos-lab-cassandra 10 30

# Kill Hazelcast every 60 seconds for 5 minutes
./run-chaos.sh kill chaos-lab-hazelcast 60 300

# Check current chaos experiments
./run-chaos.sh status

# Clean up all chaos rules
./run-chaos.sh cleanup

# Run test suite
./run-chaos.sh test
```

## Unified Chaos Runner

The `run-chaos.sh` script provides an easy interface for all chaos experiments:

### Available Experiments

1. **kill** - Kill and restart containers
2. **pause** - Pause and unpause containers
3. **latency** - Add network latency
4. **loss** - Add packet loss
5. **bandwidth** - Limit bandwidth
6. **corrupt** - Corrupt packets
7. **duplicate** - Duplicate packets
8. **status** - Show active experiments
9. **cleanup** - Remove all chaos rules
10. **test** - Run test suite

### Examples

```bash
# Network Latency
./run-chaos.sh latency chaos-lab-hazelcast 200 120

# Packet Loss
./run-chaos.sh loss chaos-lab-cassandra 15 60

# Bandwidth Limit
./run-chaos.sh bandwidth chaos-lab-target-demo 1mbit 90

# Container Kill
./run-chaos.sh kill chaos-lab-hazelcast 60 300

# Container Pause
./run-chaos.sh pause chaos-lab-cassandra 10

# Packet Corruption
./run-chaos.sh corrupt chaos-lab-hazelcast 5 60

# Packet Duplication
./run-chaos.sh duplicate chaos-lab-cassandra 10 60
```

## Individual Scripts

### 1. chaos-runner.sh
Main orchestration script with safety controls (legacy - use run-chaos.sh instead)

### 2. container-kill.sh
Kills and restarts target containers at intervals.

### 3. container-pause.sh
Pauses and unpauses target containers.

### 4. network-latency.sh
Injects network latency (requires tc in container).

### 5. packet-loss.sh
Injects packet loss (requires tc in container).

### 6. bandwidth-limit.sh
Limits network bandwidth (requires tc in container).

### 7. kill-switch.sh
Emergency stop for all chaos experiments.

### 8. test-pumba.sh
Test suite to verify Pumba functionality.

### 9. pumba-wrapper.sh
Helper script to run Pumba commands easily.

### 10. run-chaos.sh
**Recommended** - Unified interface for all chaos experiments.

## Running Pumba Directly

Pumba is run directly from the host using Docker:

```bash
# Container kill
docker run --rm -v /var/run/docker.sock:/var/run/docker.sock \
    gaiaadm/pumba:0.9.0 kill --signal SIGKILL chaos-lab-hazelcast

# Container pause (10 seconds)
docker run --rm -v /var/run/docker.sock:/var/run/docker.sock \
    gaiaadm/pumba:0.9.0 pause --duration 10s chaos-lab-cassandra
```

## Network Chaos with tc

Network chaos uses the `tc` (traffic control) utility directly:

```bash
# Add latency
docker exec -u root chaos-lab-hazelcast \
    tc qdisc add dev eth0 root netem delay 300ms 10ms 20.00

# Add packet loss
docker exec -u root chaos-lab-cassandra \
    tc qdisc add dev eth0 root netem loss 10%

# Remove rules
docker exec -u root <container> tc qdisc del dev eth0 root
```

## Test Results

✅ **Working Experiments:**
- Container Kill: Successfully kills and allows restart
- Container Pause: Successfully pauses/unpauses containers
- Network Latency: Works with tc and NET_ADMIN capability
- Packet Loss: Works with tc and NET_ADMIN capability
- Bandwidth Limit: Works with tc and NET_ADMIN capability
- Packet Corruption: Works with tc and NET_ADMIN capability
- Packet Duplication: Works with tc and NET_ADMIN capability

## Requirements

All chaos containers have:
- ✅ `tc` (traffic control) utility installed
- ✅ `NET_ADMIN` capability for network manipulation
- ✅ `chaos=true` label for safety

## Target Containers

Containers with `chaos=true` label:
- chaos-lab-target-demo
- chaos-lab-cassandra
- chaos-lab-hazelcast

## Safety Features

All scripts include:
- Target validation (chaos=true label required)
- Duration limits
- Kill switch support
- Error handling
- Automatic cleanup

## Monitoring

### Check Active Rules
```bash
./run-chaos.sh status
```

### Monitor Application
```bash
# Watch health endpoint
watch -n 1 'curl -s http://localhost:8080/actuator/health | jq .'

# Generate traffic
./scripts/generate-traffic.sh

# View in Grafana
open http://localhost:3000
```

## Examples

### Scenario 1: Test Cache Resilience

```bash
# Terminal 1: Monitor
watch -n 1 'curl -s http://localhost:8080/api/cache/test | jq .'

# Terminal 2: Apply chaos
./run-chaos.sh latency chaos-lab-hazelcast 500 60
```

### Scenario 2: Test Database Resilience

```bash
# Terminal 1: Generate traffic
while true; do curl -s http://localhost:8080/api/health; sleep 1; done

# Terminal 2: Apply chaos
./run-chaos.sh loss chaos-lab-cassandra 20 120
```

### Scenario 3: Combined Chaos

```bash
# Add latency to cache
./run-chaos.sh latency chaos-lab-hazelcast 200 &

# Add packet loss to database
./run-chaos.sh loss chaos-lab-cassandra 10 &

# Monitor
./scripts/generate-traffic.sh

# Cleanup
./run-chaos.sh cleanup
```

## Troubleshooting

### "Operation not permitted"
Make sure containers have NET_ADMIN capability (already configured).

### "Container does not have chaos=true label"
Only containers with the chaos label can be targeted for safety.

### Cleanup stuck rules
```bash
./run-chaos.sh cleanup
```

### Emergency stop
```bash
./kill-switch.sh
```

## References

- [Pumba GitHub](https://github.com/alexei-led/pumba)
- [tc man page](https://man7.org/linux/man-pages/man8/tc.8.html)
- [netem documentation](https://wiki.linuxfoundation.org/networking/netem)
- [Network Chaos Setup](../NETWORK_CHAOS_SETUP.md)


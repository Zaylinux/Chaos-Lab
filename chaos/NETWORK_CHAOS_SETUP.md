# Network Chaos Setup

All containers with `chaos=true` label now support full network chaos experiments.

## What Was Added

### 1. Traffic Control (tc) Utility
All chaos containers now have the `iproute2` package installed, which provides the `tc` (traffic control) utility needed for network manipulation.

**Containers with tc:**
- `chaos-lab-target-demo` (Spring Boot app)
- `chaos-lab-cassandra` (Database)
- `chaos-lab-hazelcast` (Cache)

### 2. NET_ADMIN Capability
All chaos containers have the `NET_ADMIN` Linux capability, which allows them to modify network settings.

## Available Network Chaos Experiments

### 1. Network Latency
Add delay to network traffic:

```bash
# Add 300ms latency with 10ms jitter
docker exec -u root chaos-lab-hazelcast \
    tc qdisc add dev eth0 root netem delay 300ms 10ms 20.00

# Remove latency
docker exec -u root chaos-lab-hazelcast \
    tc qdisc del dev eth0 root
```

### 2. Packet Loss
Drop a percentage of packets:

```bash
# Add 20% packet loss
docker exec -u root chaos-lab-cassandra \
    tc qdisc add dev eth0 root netem loss 20%

# Remove packet loss
docker exec -u root chaos-lab-cassandra \
    tc qdisc del dev eth0 root
```

### 3. Bandwidth Limiting
Limit network bandwidth:

```bash
# Limit to 1mbps
docker exec -u root chaos-lab-target-demo \
    tc qdisc add dev eth0 root tbf rate 1mbit burst 32kbit latency 400ms

# Remove limit
docker exec -u root chaos-lab-target-demo \
    tc qdisc del dev eth0 root
```

### 4. Network Corruption
Corrupt packets:

```bash
# Corrupt 5% of packets
docker exec -u root chaos-lab-hazelcast \
    tc qdisc add dev eth0 root netem corrupt 5%

# Remove corruption
docker exec -u root chaos-lab-hazelcast \
    tc qdisc del dev eth0 root
```

### 5. Packet Duplication
Duplicate packets:

```bash
# Duplicate 10% of packets
docker exec -u root chaos-lab-cassandra \
    tc qdisc add dev eth0 root netem duplicate 10%

# Remove duplication
docker exec -u root chaos-lab-cassandra \
    tc qdisc del dev eth0 root
```

### 6. Packet Reordering
Reorder packets:

```bash
# Reorder 25% of packets with 50% correlation
docker exec -u root chaos-lab-hazelcast \
    tc qdisc add dev eth0 root netem delay 10ms reorder 25% 50%

# Remove reordering
docker exec -u root chaos-lab-hazelcast \
    tc qdisc del dev eth0 root
```

## Testing Network Chaos

Run the comprehensive test suite:

```bash
cd chaos/pumba
./test-pumba.sh
```

This will test:
- Container kill ✓
- Container pause ✓
- Network latency ✓
- Packet loss ✓

## Example: Testing Application Resilience

### Scenario 1: High Latency to Cache

```bash
# Baseline
time curl -s http://localhost:8080/api/cache/test

# Add 500ms latency to Hazelcast
docker exec -u root chaos-lab-hazelcast \
    tc qdisc add dev eth0 root netem delay 500ms

# Test with latency
time curl -s http://localhost:8080/api/cache/test

# Remove latency
docker exec -u root chaos-lab-hazelcast \
    tc qdisc del dev eth0 root
```

### Scenario 2: Packet Loss to Database

```bash
# Add 30% packet loss to Cassandra
docker exec -u root chaos-lab-cassandra \
    tc qdisc add dev eth0 root netem loss 30%

# Monitor application behavior
watch -n 1 'curl -s http://localhost:8080/actuator/health | jq .'

# Remove packet loss
docker exec -u root chaos-lab-cassandra \
    tc qdisc del dev eth0 root
```

### Scenario 3: Combined Chaos

```bash
# Add latency to Hazelcast
docker exec -u root chaos-lab-hazelcast \
    tc qdisc add dev eth0 root netem delay 200ms

# Add packet loss to Cassandra
docker exec -u root chaos-lab-cassandra \
    tc qdisc add dev eth0 root netem loss 10%

# Test application
./scripts/generate-traffic.sh

# Monitor in Grafana
# Open http://localhost:3000

# Clean up
docker exec -u root chaos-lab-hazelcast tc qdisc del dev eth0 root
docker exec -u root chaos-lab-cassandra tc qdisc del dev eth0 root
```

## Monitoring Network Chaos

### Check Active Rules

```bash
# Check Hazelcast
docker exec -u root chaos-lab-hazelcast tc qdisc show dev eth0

# Check Cassandra
docker exec -u root chaos-lab-cassandra tc qdisc show dev eth0

# Check Target-demo
docker exec -u root chaos-lab-target-demo tc qdisc show dev eth0
```

### View Detailed Statistics

```bash
docker exec -u root chaos-lab-hazelcast tc -s qdisc show dev eth0
```

## Important Notes

### Running as Root
Network manipulation requires root privileges. Always use `-u root` when executing tc commands:

```bash
docker exec -u root <container-name> tc ...
```

### Cleaning Up
Always remove tc rules when done:

```bash
docker exec -u root <container-name> tc qdisc del dev eth0 root
```

### Persistence
tc rules are NOT persistent across container restarts. They will be automatically removed when a container is restarted.

### Safety
- Start with small values (e.g., 100ms latency, 5% loss)
- Monitor application behavior
- Use the kill switch if needed: `./chaos/pumba/kill-switch.sh`
- Always clean up after experiments

## Troubleshooting

### "Operation not permitted"
Make sure you're running as root:
```bash
docker exec -u root <container-name> tc ...
```

### "RTNETLINK answers: File exists"
Rules already exist. Delete them first:
```bash
docker exec -u root <container-name> tc qdisc del dev eth0 root
```

### Container doesn't have tc
Rebuild the container:
```bash
docker compose build <service-name>
docker compose up -d <service-name>
```

### Capability missing
Check if NET_ADMIN is added:
```bash
docker inspect <container-name> | jq '.[0].HostConfig.CapAdd'
```

## Docker Compose Configuration

All chaos containers are configured with:

```yaml
services:
  target-demo:
    cap_add:
      - NET_ADMIN
    # ... other config
```

## Custom Dockerfiles

Each chaos container extends its base image to add tc:

- `apps/target-demo/Dockerfile` - Adds iproute2 to Eclipse Temurin
- `infra/cassandra/Dockerfile` - Adds iproute2 to Cassandra
- `infra/hazelcast/Dockerfile` - Adds iproute2 to Hazelcast

## References

- [tc man page](https://man7.org/linux/man-pages/man8/tc.8.html)
- [netem documentation](https://wiki.linuxfoundation.org/networking/netem)
- [Pumba documentation](https://github.com/alexei-led/pumba)

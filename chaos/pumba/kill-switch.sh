#!/bin/bash

# Emergency Kill Switch for Chaos Experiments
# Immediately stops all active chaos experiments

set -e

KILL_SWITCH_FILE="/tmp/chaos-kill-switch"

echo "=== EMERGENCY KILL SWITCH ACTIVATED ==="

# Create kill switch file
touch "${KILL_SWITCH_FILE}"

# Kill all running pumba processes
echo "Stopping all Pumba processes..."
docker exec chaos-lab-pumba pkill -f pumba || true

# Reset network rules for all chaos-enabled containers
echo "Resetting network rules..."
CHAOS_CONTAINERS=$(docker ps --filter "label=chaos=true" --format "{{.Names}}")

for container in $CHAOS_CONTAINERS; do
    echo "Resetting network rules for $container..."
    # Remove any netem rules
    docker exec "$container" tc qdisc del dev eth0 root 2>/dev/null || true
    echo "Network rules reset for $container"
done

# Unpause any paused containers
echo "Unpausing any paused containers..."
for container in $CHAOS_CONTAINERS; do
    if [[ $(docker inspect "$container" --format '{{.State.Paused}}') == "true" ]]; then
        echo "Unpausing $container..."
        docker unpause "$container"
    fi
done

# Clean up kill switch file
rm -f "${KILL_SWITCH_FILE}"

echo "=== KILL SWITCH COMPLETE - ALL CHAOS EXPERIMENTS STOPPED ==="
echo "System should return to normal operation within 30 seconds"
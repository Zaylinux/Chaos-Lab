#!/bin/bash

# Pumba Network Latency Chaos Experiment
# Injects network latency between target-demo and Cassandra

set -e

DURATION=${1:-300}  # Default 5 minutes
LATENCY=${2:-100}   # Default 100ms latency (as integer)
TARGET_CONTAINER=${3:-chaos-lab-cassandra}

echo "Starting network latency chaos experiment..."
echo "Duration: ${DURATION}s"
echo "Latency: ${LATENCY}ms"
echo "Target: ${TARGET_CONTAINER}"

# Verify target container has chaos=true label
if ! docker inspect ${TARGET_CONTAINER} --format '{{index .Config.Labels "chaos"}}' | grep -q "true"; then
    echo "ERROR: Target container ${TARGET_CONTAINER} does not have chaos=true label"
    exit 1
fi

# Execute Pumba network latency injection
pumba netem \
    --duration ${DURATION}s \
    --interface eth0 \
    delay \
    --time ${LATENCY} \
    --jitter 10 \
    --correlation 25 \
    ${TARGET_CONTAINER}

echo "Network latency chaos experiment completed"
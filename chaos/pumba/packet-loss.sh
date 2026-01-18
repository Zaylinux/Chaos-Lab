#!/bin/bash

# Pumba Packet Loss Chaos Experiment
# Injects packet loss between target-demo and dependencies

set -e

DURATION=${1:-300}     # Default 5 minutes
LOSS_PERCENT=${2:-5}   # Default 5% packet loss
TARGET_CONTAINER=${3:-chaos-lab-cassandra}

echo "Starting packet loss chaos experiment..."
echo "Duration: ${DURATION}s"
echo "Loss Percent: ${LOSS_PERCENT}%"
echo "Target: ${TARGET_CONTAINER}"

# Verify target container has chaos=true label
if ! docker inspect ${TARGET_CONTAINER} --format '{{index .Config.Labels "chaos"}}' | grep -q "true"; then
    echo "ERROR: Target container ${TARGET_CONTAINER} does not have chaos=true label"
    exit 1
fi

# Execute Pumba packet loss injection
pumba netem \
    --duration ${DURATION}s \
    --interface eth0 \
    loss \
    --percent ${LOSS_PERCENT} \
    --correlation 25 \
    ${TARGET_CONTAINER}

echo "Packet loss chaos experiment completed"
#!/bin/bash

# Pumba Container Pause Chaos Experiment
# Pauses and unpauses target containers

set -e

PAUSE_DURATION=${1:-30}  # Default 30 seconds pause
INTERVAL=${2:-120}       # Default 2 minutes between pauses
TOTAL_DURATION=${3:-300} # Default 5 minutes total duration
TARGET_CONTAINER=${4:-chaos-lab-hazelcast}

echo "Starting container pause chaos experiment..."
echo "Pause Duration: ${PAUSE_DURATION}s"
echo "Interval: ${INTERVAL}s"
echo "Total Duration: ${TOTAL_DURATION}s"
echo "Target: ${TARGET_CONTAINER}"

# Verify target container has chaos=true label
if ! docker inspect ${TARGET_CONTAINER} --format '{{index .Config.Labels "chaos"}}' | grep -q "true"; then
    echo "ERROR: Target container ${TARGET_CONTAINER} does not have chaos=true label"
    exit 1
fi

# Execute Pumba container pause with interval
pumba pause \
    --duration ${PAUSE_DURATION}s \
    --interval ${INTERVAL}s \
    --duration ${TOTAL_DURATION}s \
    ${TARGET_CONTAINER}

echo "Container pause chaos experiment completed"
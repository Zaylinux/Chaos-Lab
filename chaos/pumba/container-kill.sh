#!/bin/bash

# Pumba Container Kill Chaos Experiment
# Kills and restarts target containers

set -e

INTERVAL=${1:-60}      # Default 60 seconds between kills
DURATION=${2:-300}     # Default 5 minutes total duration
TARGET_CONTAINER=${3:-chaos-lab-cassandra}

echo "Starting container kill chaos experiment..."
echo "Kill Interval: ${INTERVAL}s"
echo "Total Duration: ${DURATION}s"
echo "Target: ${TARGET_CONTAINER}"

# Verify target container has chaos=true label
if ! docker inspect ${TARGET_CONTAINER} --format '{{index .Config.Labels "chaos"}}' | grep -q "true"; then
    echo "ERROR: Target container ${TARGET_CONTAINER} does not have chaos=true label"
    exit 1
fi

# Execute Pumba container kill with interval
pumba kill \
    --interval ${INTERVAL}s \
    --duration ${DURATION}s \
    --signal SIGKILL \
    ${TARGET_CONTAINER}

echo "Container kill chaos experiment completed"
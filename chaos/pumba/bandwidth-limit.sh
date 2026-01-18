#!/bin/bash

# Pumba Bandwidth Limit Chaos Experiment
# Limits network bandwidth for target containers

set -e

DURATION=${1:-300}     # Default 5 minutes
RATE=${2:-1mbps}       # Default 1 Mbps bandwidth limit
TARGET_CONTAINER=${3:-chaos-lab-cassandra}

echo "Starting bandwidth limit chaos experiment..."
echo "Duration: ${DURATION}s"
echo "Rate Limit: ${RATE}"
echo "Target: ${TARGET_CONTAINER}"

# Verify target container has chaos=true label
if ! docker inspect ${TARGET_CONTAINER} --format '{{index .Config.Labels "chaos"}}' | grep -q "true"; then
    echo "ERROR: Target container ${TARGET_CONTAINER} does not have chaos=true label"
    exit 1
fi

# Execute Pumba bandwidth rate limiting
pumba netem \
    --duration ${DURATION}s \
    --interface eth0 \
    rate \
    --rate ${RATE} \
    --packet-overhead 0 \
    --cell-size 0 \
    --cell-overhead 0 \
    ${TARGET_CONTAINER}

echo "Bandwidth limit chaos experiment completed"
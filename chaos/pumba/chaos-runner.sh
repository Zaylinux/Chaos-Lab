#!/bin/bash

# Pumba Chaos Experiment Runner
# Orchestrates chaos experiments with safety controls

set -e

EXPERIMENT_TYPE=${1:-network-latency}
DURATION=${2:-300}
KILL_SWITCH_FILE="/tmp/chaos-kill-switch"

# Available experiments
AVAILABLE_EXPERIMENTS=("network-latency" "packet-loss" "container-kill" "container-pause" "bandwidth-limit")

# Function to check kill switch
check_kill_switch() {
    if [[ -f "${KILL_SWITCH_FILE}" ]]; then
        echo "Kill switch activated! Stopping all chaos experiments..."
        # Kill all running pumba processes
        pkill -f pumba || true
        # Remove kill switch file
        rm -f "${KILL_SWITCH_FILE}"
        exit 0
    fi
}

# Function to validate experiment type
validate_experiment() {
    local experiment=$1
    for valid_exp in "${AVAILABLE_EXPERIMENTS[@]}"; do
        if [[ "$experiment" == "$valid_exp" ]]; then
            return 0
        fi
    done
    echo "ERROR: Invalid experiment type: $experiment"
    echo "Available experiments: ${AVAILABLE_EXPERIMENTS[*]}"
    exit 1
}

# Function to enforce maximum duration
enforce_max_duration() {
    local max_duration=600  # 10 minutes maximum
    if [[ $DURATION -gt $max_duration ]]; then
        echo "WARNING: Duration $DURATION exceeds maximum $max_duration seconds. Setting to maximum."
        DURATION=$max_duration
    fi
}

# Function to verify target safety
verify_target_safety() {
    local containers=$(docker ps --filter "label=chaos=true" --format "{{.Names}}")
    if [[ -z "$containers" ]]; then
        echo "ERROR: No containers with chaos=true label found"
        exit 1
    fi
    echo "Found chaos-enabled containers: $containers"
}

# Main execution
echo "=== Pumba Chaos Experiment Runner ==="
echo "Experiment: $EXPERIMENT_TYPE"
echo "Duration: ${DURATION}s"

# Validate inputs
validate_experiment "$EXPERIMENT_TYPE"
enforce_max_duration
verify_target_safety

# Set up kill switch monitoring
trap check_kill_switch SIGTERM SIGINT

# Start background kill switch monitor
(
    while true; do
        check_kill_switch
        sleep 5
    done
) &
MONITOR_PID=$!

# Execute the experiment
case $EXPERIMENT_TYPE in
    "network-latency")
        ./network-latency.sh $DURATION
        ;;
    "packet-loss")
        ./packet-loss.sh $DURATION
        ;;
    "container-kill")
        ./container-kill.sh 60 $DURATION
        ;;
    "container-pause")
        ./container-pause.sh 30 120 $DURATION
        ;;
    "bandwidth-limit")
        ./bandwidth-limit.sh $DURATION
        ;;
esac

# Clean up
kill $MONITOR_PID 2>/dev/null || true
echo "Chaos experiment completed successfully"
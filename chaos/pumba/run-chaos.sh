#!/bin/bash

# Unified Chaos Experiment Runner
# Easy-to-use interface for running chaos experiments

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to run Pumba
run_pumba() {
    docker run --rm \
        -v /var/run/docker.sock:/var/run/docker.sock \
        gaiaadm/pumba:0.9.0 \
        "$@"
}

# Function to show usage
show_usage() {
    cat << EOF
Chaos Experiment Runner

Usage: $0 <experiment> [options]

Available Experiments:

  1. kill <container> [interval] [duration]
     Kill and restart a container
     Example: $0 kill chaos-lab-hazelcast 60 300

  2. pause <container> <pause-duration> [total-duration]
     Pause and unpause a container
     Example: $0 pause chaos-lab-cassandra 10 60

  3. latency <container> <delay-ms> [duration]
     Add network latency
     Example: $0 latency chaos-lab-hazelcast 300 60

  4. loss <container> <percent> [duration]
     Add packet loss
     Example: $0 loss chaos-lab-cassandra 10 60

  5. bandwidth <container> <rate> [duration]
     Limit bandwidth (e.g., 1mbit, 100kbit)
     Example: $0 bandwidth chaos-lab-target-demo 1mbit 60

  6. corrupt <container> <percent> [duration]
     Corrupt packets
     Example: $0 corrupt chaos-lab-hazelcast 5 60

  7. duplicate <container> <percent> [duration]
     Duplicate packets
     Example: $0 duplicate chaos-lab-cassandra 10 60

  8. status
     Show current chaos experiments

  9. cleanup
     Remove all network chaos rules

  10. test
      Run the test suite

Options:
  -h, --help    Show this help message

Examples:
  # Kill Hazelcast every 60 seconds for 5 minutes
  $0 kill chaos-lab-hazelcast 60 300

  # Add 200ms latency to Cassandra for 2 minutes
  $0 latency chaos-lab-cassandra 200 120

  # Add 15% packet loss to Hazelcast for 1 minute
  $0 loss chaos-lab-hazelcast 15 60

  # Pause target-demo for 10 seconds
  $0 pause chaos-lab-target-demo 10

EOF
}

# Function to verify container has chaos label
verify_chaos_label() {
    local container=$1
    if ! docker inspect "$container" --format '{{index .Config.Labels "chaos"}}' 2>/dev/null | grep -q "true"; then
        print_error "Container $container does not have chaos=true label"
        exit 1
    fi
}

# Main script
EXPERIMENT=${1:-}

case "$EXPERIMENT" in
    kill)
        CONTAINER=${2:-chaos-lab-hazelcast}
        INTERVAL=${3:-60}
        DURATION=${4:-300}
        
        verify_chaos_label "$CONTAINER"
        print_info "Killing $CONTAINER every ${INTERVAL}s for ${DURATION}s"
        run_pumba kill --interval "${INTERVAL}s" --duration "${DURATION}s" --signal SIGKILL "$CONTAINER"
        ;;
        
    pause)
        CONTAINER=${2:-chaos-lab-cassandra}
        PAUSE_DURATION=${3:-10}
        TOTAL_DURATION=${4:-60}
        
        verify_chaos_label "$CONTAINER"
        print_info "Pausing $CONTAINER for ${PAUSE_DURATION}s (total duration: ${TOTAL_DURATION}s)"
        run_pumba pause --duration "${PAUSE_DURATION}s" "$CONTAINER"
        ;;
        
    latency)
        CONTAINER=${2:-chaos-lab-hazelcast}
        DELAY=${3:-200}
        DURATION=${4:-60}
        
        verify_chaos_label "$CONTAINER"
        print_info "Adding ${DELAY}ms latency to $CONTAINER for ${DURATION}s"
        print_warn "Using direct tc command (Pumba netem has issues)"
        docker exec -u root "$CONTAINER" tc qdisc add dev eth0 root netem delay "${DELAY}ms" 10ms 20.00
        print_info "Latency applied. Sleeping for ${DURATION}s..."
        sleep "$DURATION"
        print_info "Removing latency..."
        docker exec -u root "$CONTAINER" tc qdisc del dev eth0 root 2>/dev/null || true
        print_info "Done!"
        ;;
        
    loss)
        CONTAINER=${2:-chaos-lab-cassandra}
        PERCENT=${3:-10}
        DURATION=${4:-60}
        
        verify_chaos_label "$CONTAINER"
        print_info "Adding ${PERCENT}% packet loss to $CONTAINER for ${DURATION}s"
        docker exec -u root "$CONTAINER" tc qdisc add dev eth0 root netem loss "${PERCENT}%"
        print_info "Packet loss applied. Sleeping for ${DURATION}s..."
        sleep "$DURATION"
        print_info "Removing packet loss..."
        docker exec -u root "$CONTAINER" tc qdisc del dev eth0 root 2>/dev/null || true
        print_info "Done!"
        ;;
        
    bandwidth)
        CONTAINER=${2:-chaos-lab-target-demo}
        RATE=${3:-1mbit}
        DURATION=${4:-60}
        
        verify_chaos_label "$CONTAINER"
        print_info "Limiting bandwidth to $RATE for $CONTAINER for ${DURATION}s"
        docker exec -u root "$CONTAINER" tc qdisc add dev eth0 root tbf rate "$RATE" burst 32kbit latency 400ms
        print_info "Bandwidth limit applied. Sleeping for ${DURATION}s..."
        sleep "$DURATION"
        print_info "Removing bandwidth limit..."
        docker exec -u root "$CONTAINER" tc qdisc del dev eth0 root 2>/dev/null || true
        print_info "Done!"
        ;;
        
    corrupt)
        CONTAINER=${2:-chaos-lab-hazelcast}
        PERCENT=${3:-5}
        DURATION=${4:-60}
        
        verify_chaos_label "$CONTAINER"
        print_info "Corrupting ${PERCENT}% of packets for $CONTAINER for ${DURATION}s"
        docker exec -u root "$CONTAINER" tc qdisc add dev eth0 root netem corrupt "${PERCENT}%"
        print_info "Packet corruption applied. Sleeping for ${DURATION}s..."
        sleep "$DURATION"
        print_info "Removing corruption..."
        docker exec -u root "$CONTAINER" tc qdisc del dev eth0 root 2>/dev/null || true
        print_info "Done!"
        ;;
        
    duplicate)
        CONTAINER=${2:-chaos-lab-cassandra}
        PERCENT=${3:-10}
        DURATION=${4:-60}
        
        verify_chaos_label "$CONTAINER"
        print_info "Duplicating ${PERCENT}% of packets for $CONTAINER for ${DURATION}s"
        docker exec -u root "$CONTAINER" tc qdisc add dev eth0 root netem duplicate "${PERCENT}%"
        print_info "Packet duplication applied. Sleeping for ${DURATION}s..."
        sleep "$DURATION"
        print_info "Removing duplication..."
        docker exec -u root "$CONTAINER" tc qdisc del dev eth0 root 2>/dev/null || true
        print_info "Done!"
        ;;
        
    status)
        print_info "Checking chaos experiment status..."
        echo ""
        for container in chaos-lab-target-demo chaos-lab-cassandra chaos-lab-hazelcast; do
            echo "=== $container ==="
            docker exec -u root "$container" tc qdisc show dev eth0 2>/dev/null || echo "No rules"
            echo ""
        done
        ;;
        
    cleanup)
        print_info "Cleaning up all network chaos rules..."
        for container in chaos-lab-target-demo chaos-lab-cassandra chaos-lab-hazelcast; do
            print_info "Cleaning $container..."
            docker exec -u root "$container" tc qdisc del dev eth0 root 2>/dev/null || true
        done
        print_info "Cleanup complete!"
        ;;
        
    test)
        print_info "Running chaos test suite..."
        "$SCRIPT_DIR/test-pumba.sh"
        ;;
        
    -h|--help|help|"")
        show_usage
        ;;
        
    *)
        print_error "Unknown experiment: $EXPERIMENT"
        echo ""
        show_usage
        exit 1
        ;;
esac

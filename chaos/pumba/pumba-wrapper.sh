#!/bin/bash

# Pumba Wrapper Script
# Makes it easy to run Pumba commands without typing the full docker run command

set -e

# Function to run Pumba
run_pumba() {
    docker run --rm \
        -v /var/run/docker.sock:/var/run/docker.sock \
        gaiaadm/pumba:0.9.0 \
        "$@"
}

# If no arguments, show help
if [ $# -eq 0 ]; then
    run_pumba --help
    exit 0
fi

# Run Pumba with provided arguments
run_pumba "$@"

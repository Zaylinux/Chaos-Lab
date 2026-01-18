#!/bin/bash

# Generate traffic to the target-demo application

echo "Generating traffic to target-demo..."

for i in {1..10000}; do
    curl -s http://localhost:8080/api/health > /dev/null
    curl -s http://localhost:8080/api/cache/test-$i > /dev/null
    curl -s http://localhost:8080/api/cluster/info > /dev/null
    if [ $((i % 10)) -eq 0 ]; then
        echo "Sent $i requests..."
    fi
done

echo "Traffic generation complete! 1000+ requests sent."

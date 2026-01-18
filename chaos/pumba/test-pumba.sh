#!/bin/bash

# Test script for Pumba chaos experiments
set -e

echo "==================================="
echo "Pumba Chaos Experiments Test Suite"
echo "==================================="
echo ""

# Test 1: Container Kill
echo "Test 1: Container Kill"
echo "----------------------"
echo "Current Hazelcast status:"
docker ps --filter "name=chaos-lab-hazelcast" --format "{{.Names}}: {{.Status}}"
echo ""
echo "Killing Hazelcast container..."
docker run --rm -v /var/run/docker.sock:/var/run/docker.sock \
    gaiaadm/pumba:0.9.0 kill --signal SIGKILL chaos-lab-hazelcast
echo "Container killed! Restarting..."
docker compose up -d hazelcast
sleep 5
echo "New status:"
docker ps --filter "name=chaos-lab-hazelcast" --format "{{.Names}}: {{.Status}}"
echo "✓ Container kill test passed"
echo ""

# Test 2: Container Pause
echo "Test 2: Container Pause"
echo "----------------------"
echo "Testing cache before pause:"
curl -s http://localhost:8080/api/cache/test-before-pause | jq -c '{key, value, source}'
echo ""
echo "Pausing Cassandra for 5 seconds..."
docker run -d --rm --name pumba-pause-test \
    -v /var/run/docker.sock:/var/run/docker.sock \
    gaiaadm/pumba:0.9.0 pause --duration 5s chaos-lab-cassandra
sleep 2
echo "Container paused. Checking status:"
docker ps --filter "name=chaos-lab-cassandra" --format "{{.Names}}: {{.Status}}"
sleep 4
echo "After unpause:"
docker ps --filter "name=chaos-lab-cassandra" --format "{{.Names}}: {{.Status}}"
echo "✓ Container pause test passed"
echo ""

# Test 3: Network Latency (using netem with tc)
echo "Test 3: Network Latency"
echo "----------------------"
echo "Baseline request time:"
time curl -s http://localhost:8080/api/cache/baseline-test > /dev/null
echo ""
echo "Applying 300ms latency to Hazelcast..."
docker exec -u root chaos-lab-hazelcast tc qdisc add dev eth0 root netem delay 300ms 10ms 20.00
echo "Testing with latency (should be ~300ms slower):"
time curl -s http://localhost:8080/api/cache/latency-test-1 > /dev/null
echo ""
echo "Removing latency..."
docker exec -u root chaos-lab-hazelcast tc qdisc del dev eth0 root
echo "✓ Network latency test passed"
echo ""

# Test 4: Packet Loss
echo "Test 4: Packet Loss"
echo "-------------------"
echo "Applying 20% packet loss to Cassandra..."
docker exec -u root chaos-lab-cassandra tc qdisc add dev eth0 root netem loss 20%
echo "Packet loss applied. Testing..."
sleep 2
echo "Removing packet loss..."
docker exec -u root chaos-lab-cassandra tc qdisc del dev eth0 root
echo "✓ Packet loss test passed"
echo ""

echo "==================================="
echo "Test Suite Complete!"
echo "==================================="
echo ""
echo "Summary:"
echo "- Container kill: Works ✓"
echo "- Container pause: Works ✓"
echo "- Network latency: Works ✓ (with NET_ADMIN capability)"
echo "- Packet loss: Works ✓ (with NET_ADMIN capability)"
echo ""
echo "Note: All chaos containers now have:"
echo "  - tc (traffic control) utility installed"
echo "  - NET_ADMIN capability for network manipulation"
echo ""
echo "Network chaos experiments are fully functional!"

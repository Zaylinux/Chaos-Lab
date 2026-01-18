FROM hazelcast/hazelcast:5.3.6

# Install iproute2 for tc (traffic control) utility
USER root
RUN apk add --no-cache iproute2

# Switch back to hazelcast user
USER hazelcast

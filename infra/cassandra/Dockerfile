FROM cassandra:4.1

# Install iproute2 for tc (traffic control) utility
USER root
RUN apt-get update && \
    apt-get install -y iproute2 && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Switch back to cassandra user
USER cassandra

# Chaos Engineering Lab

A portable local chaos engineering laboratory that enables controlled fault injection experiments against reactive Spring Boot applications in both Docker Compose and Kubernetes (KIND) environments.

## Overview

The Chaos Engineering Lab provides a complete isolated testing environment for validating application resilience through controlled fault injection. It supports dual deployment modes with comprehensive safety controls, observability, and experiment automation.

### Key Features

- **Dual Deployment Modes**: Docker Compose and Kubernetes (KIND) support
- **Safety First**: Strict isolation, label-based targeting, duration limits, and kill switches
- **Comprehensive Observability**: Prometheus metrics, Grafana dashboards, and optional logging
- **Experiment Catalog**: Predefined chaos scenarios with validation criteria
- **Load Generation**: Automated traffic generation with k6 for realistic testing
- **Spring Boot Integration**: Demo WebFlux application with Cassandra and Hazelcast dependencies

## Architecture

### Docker Compose Mode
```
┌─────────────────────────────────────────────────────────────────┐
│                        Host Machine                              │
│  ┌───────────────────────────────────────────────────────────┐  │
│  │                    lab-network                            │  │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────────┐   │  │
│  │  │target-demo  │  │ cassandra   │  │   hazelcast     │   │  │
│  │  │(WebFlux)    │  │             │  │   (cluster)     │   │  │
│  │  │:8080        │  │:9042        │  │   :5701         │   │  │
│  │  └─────────────┘  └─────────────┘  └─────────────────┘   │  │
│  │         │               │                   │            │  │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────────┐   │  │
│  │  │   pumba     │  │ prometheus  │  │    grafana      │   │  │
│  │  │(chaos tool) │  │:9090        │  │    :3000        │   │  │
│  │  └─────────────┘  └─────────────┘  └─────────────────┘   │  │
│  │         │               │                   │            │  │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────────┐   │  │
│  │  │     k6      │  │   loki      │  │   promtail      │   │  │
│  │  │(load gen)   │  │:3100        │  │                 │   │  │
│  │  └─────────────┘  └─────────────┘  └─────────────────┘   │  │
│  └───────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
```

### KIND (Kubernetes) Mode
```
┌─────────────────────────────────────────────────────────────────┐
│                        Host Machine                              │
│  ┌───────────────────────────────────────────────────────────┐  │
│  │                KIND Cluster                               │  │
│  │  ┌─────────────────────────────────────────────────────┐  │  │
│  │  │              chaos-lab namespace                    │  │  │
│  │  │                                                     │  │  │
│  │  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐ │  │  │
│  │  │  │target-demo  │  │ cassandra   │  │ hazelcast   │ │  │  │
│  │  │  │Deployment   │  │StatefulSet  │  │Deployment   │ │  │  │
│  │  │  └─────────────┘  └─────────────┘  └─────────────┘ │  │  │
│  │  │                                                     │  │  │
│  │  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐ │  │  │
│  │  │  │chaos-mesh   │  │ prometheus  │  │  grafana    │ │  │  │
│  │  │  │CRDs         │  │Deployment   │  │ Deployment  │ │  │  │
│  │  │  └─────────────┘  └─────────────┘  └─────────────┘ │  │  │
│  │  └─────────────────────────────────────────────────────┘  │  │
│  └───────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
```

## Quick Start

### Prerequisites

**For Docker Compose Mode:**
- Docker Engine 20.10+
- Docker Compose 2.0+
- Make (optional, for automation)

**For KIND Mode:**
- Docker Engine 20.10+
- kubectl 1.20+
- KIND 0.11+
- Make (optional, for automation)

### Installation

1. **Clone the repository:**
   ```bash
   git clone <repository-url>
   cd chaos-engineering-lab
   ```

2. **Choose your deployment mode:**

   **Docker Compose Mode (Recommended for getting started):**
   ```bash
   make compose-up
   ```

   **KIND Mode:**
   ```bash
   make kind-up
   ```

3. **Verify the deployment:**
   ```bash
   make smoke-test
   ```

4. **Access the services:**
   - Target Application: http://localhost:8080
   - Grafana Dashboard: http://localhost:3000 (admin/admin)
   - Prometheus: http://localhost:9090

### Running Your First Chaos Experiment

1. **Start baseline load generation:**
   ```bash
   make load-baseline
   ```

2. **Run a network latency experiment:**
   ```bash
   # Docker Compose mode
   make chaos-network-latency

   # KIND mode
   make chaos-network-latency-k8s
   ```

3. **Monitor the results:**
   - Open Grafana at http://localhost:3000
   - Navigate to the "Chaos Experiments" dashboard
   - Observe the impact on application metrics

4. **Clean up:**
   ```bash
   # Docker Compose mode
   make compose-down

   # KIND mode
   make kind-down
   ```

## Repository Structure

```
chaos-engineering-lab/
├── apps/                    # Target applications and demos
│   └── spring-webflux-demo/ # Demo Spring Boot WebFlux application
├── chaos/                   # Chaos experiment definitions and tools
│   ├── experiments/         # Experiment catalog (YAML definitions)
│   ├── pumba/              # Pumba configurations (Docker mode)
│   └── chaos-mesh/         # Chaos Mesh configurations (K8s mode)
├── observability/          # Monitoring and observability stack
│   ├── prometheus/         # Prometheus configuration and rules
│   ├── grafana/           # Grafana dashboards and datasources
│   └── loki/              # Loki logging configuration (optional)
├── infra/                  # Infrastructure as code
│   ├── docker-compose/    # Docker Compose configurations
│   └── kubernetes/        # Kubernetes manifests and KIND configs
├── scripts/               # Automation and utility scripts
│   ├── load-generation/   # k6 load testing scripts
│   ├── validation/        # Experiment validation scripts
│   └── setup/            # Environment setup and cleanup scripts
├── Makefile              # Automation targets
└── README.md            # This file
```

## Available Experiments

The lab includes a catalog of predefined chaos experiments:

1. **Network Latency**: Inject 100ms latency between application and Cassandra
2. **Packet Loss**: Simulate network packet loss to dependencies
3. **Container Restart**: Controlled restart of Cassandra/Hazelcast containers
4. **Application Latency**: Feature flag-based latency injection in the application

Each experiment includes:
- Hypothesis definition
- Blast radius controls
- Duration limits
- Automatic rollback procedures
- Validation criteria

## Safety Features

- **Network Isolation**: All resources run in isolated networks/namespaces
- **Label-based Targeting**: Only resources with `chaos=true` labels are affected
- **Duration Limits**: Maximum 10-minute experiment duration with auto-termination
- **Kill Switch**: Emergency stop functionality for all active experiments
- **Context Validation**: kubectl context verification for KIND mode
- **Dry Run Mode**: Test experiments without actual fault injection

## Observability

### Metrics Collected

- **Application Metrics**: HTTP request rates, latency percentiles, error rates
- **Dependency Metrics**: Cassandra driver metrics, Hazelcast cluster health
- **Infrastructure Metrics**: Container CPU, memory, network utilization

### Dashboards

- **Application Overview**: Key application performance indicators
- **Dependency Health**: Cassandra and Hazelcast monitoring
- **Chaos Experiments**: Before/during/after experiment comparison
- **Infrastructure**: Resource utilization and container health

## Extending the Lab

### Adding Your Own Application

1. Label your containers/pods with `chaos=true`
2. Expose Prometheus metrics at `/metrics` or `/actuator/prometheus`
3. Configure health checks
4. Update the experiment targeting selectors

### Creating Custom Experiments

1. Define experiment YAML in `chaos/experiments/`
2. Add validation criteria and success metrics
3. Test in dry-run mode first
4. Document hypothesis and expected outcomes

## Troubleshooting

### Common Issues

**Port Conflicts:**
- Check if ports 3000, 8080, 9090 are available
- Modify port mappings in docker-compose.yml or Makefile

**Memory Issues:**
- Increase Docker memory limit to 4GB+
- Reduce Cassandra heap size in configuration

**Service Discovery:**
- Verify all containers are on the same network
- Check DNS resolution between services

**KIND Context Issues:**
- Ensure kubectl context is set to kind-*
- Verify KIND cluster is running: `kind get clusters`

### Getting Help

1. Check the logs: `make logs`
2. Verify service health: `make health-check`
3. Review experiment status: `make experiment-status`
4. Reset environment: `make reset`

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all experiments pass validation
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Acknowledgments

- [Chaos Engineering Principles](https://principlesofchaos.org/)
- [Pumba](https://github.com/alexei-led/pumba) - Docker chaos testing
- [Chaos Mesh](https://chaos-mesh.org/) - Kubernetes chaos engineering
- [Spring Boot](https://spring.io/projects/spring-boot) - Application framework
- [Prometheus](https://prometheus.io/) - Monitoring and alerting
- [Grafana](https://grafana.com/) - Visualization and dashboards
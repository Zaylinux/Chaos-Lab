# Design Document: Chaos Engineering Lab

## Overview

The Chaos Engineering Lab is a portable, local development environment that enables controlled fault injection experiments against reactive Spring Boot applications. The lab supports dual deployment modes (Docker Compose and Kubernetes via KIND) with comprehensive safety controls, observability, and experiment automation.

The system provides a complete chaos engineering workflow: deploy target applications with dependencies, inject controlled faults, observe system behavior through metrics and dashboards, and validate resilience hypotheses. All operations are strictly isolated to prevent any impact on host systems or external resources.

## Architecture

### Docker Compose Mode Architecture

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
│                              │                                  │
│  ┌─────────────────────────────────────────────────────────────┐│
│  │              Exposed Ports (Host Access)                   ││
│  │  target-demo:8080  grafana:3000  prometheus:9090          ││
│  └─────────────────────────────────────────────────────────────┘│
└─────────────────────────────────────────────────────────────────┘
```

### KIND (Kubernetes) Mode Architecture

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
│  │  │  │             │  │             │  │             │ │  │  │
│  │  │  └─────────────┘  └─────────────┘  └─────────────┘ │  │  │
│  │  │                                                     │  │  │
│  │  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐ │  │  │
│  │  │  │chaos-mesh   │  │ prometheus  │  │  grafana    │ │  │  │
│  │  │  │CRDs         │  │Deployment   │  │ Deployment  │ │  │  │
│  │  │  │             │  │             │  │             │ │  │  │
│  │  │  └─────────────┘  └─────────────┘  └─────────────┘ │  │  │
│  │  │                                                     │  │  │
│  │  │  ┌─────────────┐  ┌─────────────┐                  │  │  │
│  │  │  │     k6      │  │    loki     │                  │  │  │
│  │  │  │    Job      │  │ Deployment  │                  │  │  │
│  │  │  │             │  │             │                  │  │  │
│  │  │  └─────────────┘  └─────────────┘                  │  │  │
│  │  └─────────────────────────────────────────────────────┘  │  │
│  └───────────────────────────────────────────────────────────┘  │
│                              │                                  │
│  ┌─────────────────────────────────────────────────────────────┐│
│  │              Port Forwards (Host Access)                   ││
│  │  target-demo:8080  grafana:3000  prometheus:9090          ││
│  └─────────────────────────────────────────────────────────────┘│
└─────────────────────────────────────────────────────────────────┘
```

## Components and Interfaces

### Target Application (Spring Boot WebFlux Demo)

**Purpose**: Reactive web service that demonstrates resilience patterns under chaos conditions.

**Key Features**:
- Spring Boot WebFlux with Reactor Netty
- Cassandra integration with configurable connection pools and timeouts
- Hazelcast integration for distributed caching
- Prometheus metrics exposure via Spring Actuator
- Configurable resilience patterns (timeouts, retries, circuit breakers)
- Feature flag support for application-level latency injection

**Interfaces**:
- HTTP API endpoints for load generation
- Prometheus metrics endpoint (`/actuator/prometheus`)
- Health check endpoint (`/actuator/health`)
- Configuration via environment variables

### Chaos Engineering Tools

**Tool Selection Clarification**: Based on research, the Eris project (https://github.com/IBM/eris) is a specification standard for chaos engineering experiments rather than an execution tool. For practical implementation, we will use:

- **Docker Compose Mode**: Pumba - A Docker-native chaos testing tool that supports container lifecycle management and network emulation
- **Kubernetes Mode**: Chaos Mesh - A comprehensive Kubernetes chaos engineering platform with CRD-based experiment definitions

Both tools will implement Eris-compatible experiment specifications where possible to maintain consistency.

**Pumba (Docker Mode)**:
- Container kill, stop, pause, and remove operations
- Network emulation: latency injection, packet loss, bandwidth limiting
- Resource stress testing (CPU, memory, I/O)
- Label-based targeting with `chaos=true` selectors

**Chaos Mesh (Kubernetes Mode)**:
- Pod chaos: kill, failure, stress testing
- Network chaos: partition, delay, loss, duplicate, corrupt
- I/O chaos: delay, errno, mixed
- Time chaos: clock skew
- Kernel chaos: system call failures

### Dependencies

**Cassandra**:
- Single-node deployment for local testing
- Seeded with realistic test data
- Exposed metrics via JMX and custom exporters
- Configurable connection timeouts and retry policies

**Hazelcast**:
- Configurable cluster size (1-3 nodes)
- In-memory data grid with distributed caching
- Cluster health monitoring and metrics
- Network partition tolerance testing

### Observability Stack

**Prometheus**:
- Metrics collection from all components
- Custom recording rules for SLI calculations
- Alert rules for experiment validation
- Data retention optimized for local development

**Grafana**:
- Pre-configured dashboards for chaos experiments
- Real-time visualization of key metrics
- Alert visualization and management
- Export capabilities for experiment reports

**Logging (Optional)**:
- Loki for log aggregation
- Promtail for log collection
- Structured logging from all components

### Load Generation

**k6 Integration**:
- Lightweight, developer-friendly load testing
- JavaScript-based test scenarios
- Built-in metrics and reporting
- Integration with Prometheus for unified observability

**Test Scenarios**:
- Baseline performance measurement
- Chaos experiment load patterns
- Recovery validation testing
- Dependency-specific traffic generation

## Data Models

### Experiment Definition

```yaml
apiVersion: chaos.eris.io/v1
kind: Experiment
metadata:
  name: cassandra-network-latency
  namespace: chaos-lab
spec:
  hypothesis: "Application should maintain <5% error rate during 100ms Cassandra latency"
  duration: "5m"
  selector:
    matchLabels:
      chaos: "true"
      component: "cassandra"
  fault:
    networkChaos:
      action: delay
      delay:
        latency: "100ms"
        correlation: "100"
  validation:
    metrics:
      - name: "error_rate"
        query: "rate(http_requests_total{status=~'5..'}[1m])"
        threshold: "< 0.05"
      - name: "p99_latency"
        query: "histogram_quantile(0.99, http_request_duration_seconds_bucket)"
        threshold: "< 2.0"
```

### Configuration Model

```yaml
lab:
  mode: "compose" # or "kubernetes"
  safety:
    maxDuration: "10m"
    killSwitchEnabled: true
    dryRun: false
  target:
    application: "demo" # or "external"
    replicas: 1
  dependencies:
    cassandra:
      enabled: true
      nodes: 1
    hazelcast:
      enabled: true
      nodes: 2
  observability:
    prometheus: true
    grafana: true
    loki: false
```

### Metrics Schema

**Application Metrics**:
- `http_requests_total{method, status, endpoint}`
- `http_request_duration_seconds{method, endpoint}`
- `cassandra_requests_total{operation, status}`
- `cassandra_request_duration_seconds{operation}`
- `hazelcast_operations_total{operation, status}`
- `hazelcast_cluster_members`

**Infrastructure Metrics**:
- `container_cpu_usage_seconds_total`
- `container_memory_usage_bytes`
- `container_network_receive_bytes_total`
- `container_network_transmit_bytes_total`

## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system—essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

### Property Reflection

After analyzing the prework, I identified several areas where properties can be consolidated:

- **Network isolation properties** (1.1, 4.3) can be combined into a comprehensive isolation property
- **Targeting safety properties** (3.2, 4.2) are redundant and can be merged
- **Metrics collection properties** (5.2, 5.3, 5.4, 5.5) can be consolidated into a comprehensive observability property
- **Experiment execution properties** can be grouped by functionality rather than individual acceptance criteria

### Core Properties

**Property 1: Network Isolation Enforcement**
*For any* deployment mode (Docker Compose or KIND), all lab resources should be isolated within dedicated networks/namespaces with no external connectivity beyond explicitly exposed ports
**Validates: Requirements 1.1, 4.3**

**Property 2: Resource Targeting Safety**
*For any* chaos experiment, only resources explicitly labeled with `chaos=true` should be affected by fault injection operations
**Validates: Requirements 3.2, 4.2, 2.3**

**Property 3: Experiment Duration Limits**
*For any* chaos experiment with a specified duration, the experiment should automatically terminate within the specified time limit plus a small tolerance (e.g., 30 seconds)
**Validates: Requirements 4.1**

**Property 4: Mode Consistency**
*For any* experiment definition, executing the same experiment in both Docker Compose and KIND modes should produce equivalent observable effects on the target application
**Validates: Requirements 1.3**

**Property 5: Metrics Collection Completeness**
*For any* active target application, the observability stack should collect all required metrics categories (latency percentiles, error rates, saturation, dependency-specific metrics) within the configured scrape interval
**Validates: Requirements 5.2, 5.3, 5.4, 5.5**

**Property 6: Kill Switch Effectiveness**
*For any* active chaos experiment, triggering the kill switch should immediately stop all fault injection effects and restore normal system behavior within 30 seconds
**Validates: Requirements 4.4**

**Property 7: Context Safety Validation**
*For any* KIND mode operation, the system should verify that the current kubectl context matches the pattern `kind-*` before executing any Kubernetes operations
**Validates: Requirements 4.5**

**Property 8: Load Generation Coverage**
*For any* load generation scenario, the generated traffic should exercise both Cassandra and Hazelcast code paths as evidenced by non-zero request metrics for both dependencies
**Validates: Requirements 7.4**

**Property 9: Recovery Time Validation**
*For any* chaos experiment, system performance metrics should return to within 10% of baseline values within the specified recovery time after experiment completion
**Validates: Requirements 7.5**

**Property 10: Resource Cleanup Completeness**
*For any* lab deployment, executing the reset/cleanup commands should remove all created resources (containers, volumes, networks, namespaces) leaving no persistent artifacts
**Validates: Requirements 8.5, 10.2**

**Property 11: Configuration Consistency**
*For any* target application configuration change (timeouts, pool sizes, circuit breaker settings), the application should reflect the new configuration values in its behavior and metrics
**Validates: Requirements 2.4**

**Property 12: Data Seeding Repeatability**
*For any* Cassandra deployment, the initial data seeding should produce identical data sets across multiple deployments, enabling consistent experiment baselines
**Validates: Requirements 10.1, 10.4**

## Error Handling

### Safety Mechanisms

**Experiment Timeouts**:
- Maximum experiment duration: 10 minutes (configurable)
- Automatic cleanup on timeout
- Grace period for controlled shutdown

**Resource Protection**:
- Label-based targeting validation
- Namespace/network boundary enforcement
- Host system isolation verification

**Context Validation**:
- kubectl context verification for KIND mode
- Docker daemon connectivity checks
- Resource availability validation

### Failure Recovery

**Partial Failure Handling**:
- Individual component failure isolation
- Graceful degradation of non-critical services
- Automatic retry with exponential backoff

**Experiment Rollback**:
- Automatic state restoration on experiment completion
- Manual rollback commands for emergency situations
- State verification after rollback operations

**Data Protection**:
- Volume backup before destructive operations
- Isolated storage to prevent data corruption
- Recovery procedures for data loss scenarios

## Testing Strategy

### Dual Testing Approach

The testing strategy employs both unit tests and property-based tests as complementary approaches:

**Unit Tests**:
- Specific examples demonstrating correct behavior
- Edge cases and error conditions
- Integration points between components
- Configuration validation scenarios

**Property-Based Tests**:
- Universal properties across all inputs using QuickCheck-style testing
- Minimum 100 iterations per property test
- Each test tagged with: **Feature: chaos-engineering-lab, Property {number}: {property_text}**
- Comprehensive input coverage through randomization

### Property-Based Testing Configuration

**Testing Framework**: We will use **Hypothesis** (Python) for property-based testing due to its excellent support for complex data generation and shrinking capabilities.

**Test Configuration**:
- Minimum 100 iterations per property test
- Custom generators for experiment configurations, network topologies, and load patterns
- Shrinking enabled to find minimal failing examples
- Timeout protection for long-running experiments

**Property Test Examples**:

```python
@given(experiment_duration=st.integers(min_value=30, max_value=600))
def test_experiment_duration_limits(experiment_duration):
    """Feature: chaos-engineering-lab, Property 3: Experiment Duration Limits"""
    start_time = time.time()
    run_chaos_experiment(duration=experiment_duration)
    actual_duration = time.time() - start_time
    assert actual_duration <= experiment_duration + 30  # 30s tolerance

@given(resource_labels=st.dictionaries(st.text(), st.text()))
def test_resource_targeting_safety(resource_labels):
    """Feature: chaos-engineering-lab, Property 2: Resource Targeting Safety"""
    if "chaos" not in resource_labels or resource_labels["chaos"] != "true":
        with pytest.raises(TargetingError):
            target_resource_for_chaos(resource_labels)
```

### Integration Testing

**End-to-End Scenarios**:
- Complete experiment lifecycle testing
- Multi-mode deployment validation
- Observability pipeline verification
- Recovery and cleanup validation

**Performance Validation**:
- Baseline performance establishment
- Chaos impact measurement
- Recovery time verification
- Resource utilization monitoring
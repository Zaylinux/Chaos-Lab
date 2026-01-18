package com.chaoslab.targetdemo.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

import java.time.Duration;
import java.util.List;

@ConfigurationProperties(prefix = "cassandra")
public record CassandraProperties(
    List<String> contactPoints,
    String localDatacenter,
    String keyspace,
    ConnectionProperties connection
) {
    public record ConnectionProperties(
        int poolSize,
        int timeout,
        int retryAttempts
    ) {}
}
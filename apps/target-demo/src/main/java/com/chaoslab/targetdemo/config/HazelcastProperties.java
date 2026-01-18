package com.chaoslab.targetdemo.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

import java.util.List;

@ConfigurationProperties(prefix = "hazelcast")
public record HazelcastProperties(
    String clusterName,
    List<String> members,
    ConnectionProperties connection
) {
    public record ConnectionProperties(
        int timeout,
        int retryAttempts
    ) {}
}
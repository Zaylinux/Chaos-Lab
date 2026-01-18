package com.chaoslab.targetdemo.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties(prefix = "chaos")
public record ChaosProperties(
    LatencyProperties latency
) {
    public record LatencyProperties(
        boolean enabled,
        int minDelay,
        int maxDelay
    ) {}
}
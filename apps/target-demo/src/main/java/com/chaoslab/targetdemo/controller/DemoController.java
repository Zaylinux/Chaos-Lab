package com.chaoslab.targetdemo.controller;

import com.chaoslab.targetdemo.service.CacheService;
import com.chaoslab.targetdemo.service.ChaosService;
import com.chaoslab.targetdemo.service.DataService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import reactor.core.publisher.Mono;

import java.time.LocalDateTime;
import java.util.HashMap;
import java.util.Map;
import java.util.UUID;

@RestController
@RequestMapping("/api")
public class DemoController {

    @Autowired(required = false)
    private DataService dataService;

    @Autowired(required = false)
    private CacheService cacheService;

    @Autowired
    private ChaosService chaosService;

    @GetMapping("/health")
    public Mono<Map<String, Object>> health() {
        Map<String, Object> healthData = Map.of(
            "status", "UP",
            "timestamp", LocalDateTime.now(),
            "service", "target-demo"
        );
        
        // Apply chaos latency to health endpoint
        return chaosService.applyLatency(Mono.just(healthData));
    }

    @GetMapping("/data/{id}")
    public Mono<Map<String, Object>> getData(@PathVariable String id) {
        Mono<Map<String, Object>> dataOperation;
        
        if (dataService != null) {
            dataOperation = dataService.getData(id)
                .map(data -> {
                    Map<String, Object> result = new HashMap<>();
                    result.put("id", data.id());
                    result.put("data", data.data());
                    result.put("timestamp", data.timestamp());
                    result.put("source", "cassandra");
                    return result;
                });
        } else {
            // Fallback when Cassandra is not available
            Map<String, Object> result = new HashMap<>();
            result.put("id", id);
            result.put("data", "placeholder-data");
            result.put("timestamp", LocalDateTime.now());
            result.put("source", "fallback");
            dataOperation = Mono.just(result);
        }
        
        // Apply chaos latency to data endpoint (but not to the Cassandra call itself)
        return chaosService.applyLatency(dataOperation);
    }

    @GetMapping("/cache/{key}")
    public Mono<Map<String, Object>> getCachedData(@PathVariable String key) {
        Mono<Map<String, Object>> cacheOperation;
        
        if (cacheService != null) {
            String defaultValue = "cached-value-" + UUID.randomUUID().toString().substring(0, 8);
            cacheOperation = cacheService.getOrSetCachedValue(key, defaultValue)
                .map(value -> {
                    Map<String, Object> result = new HashMap<>();
                    result.put("key", key);
                    result.put("value", value);
                    result.put("timestamp", LocalDateTime.now());
                    result.put("source", "hazelcast");
                    return result;
                });
        } else {
            // Fallback when Hazelcast is not available
            Map<String, Object> result = new HashMap<>();
            result.put("key", key);
            result.put("value", "placeholder-cached-value");
            result.put("timestamp", LocalDateTime.now());
            result.put("source", "fallback");
            cacheOperation = Mono.just(result);
        }
        
        // Apply chaos latency to cache endpoint (but not to the Hazelcast call itself)
        return chaosService.applyLatency(cacheOperation);
    }

    @GetMapping("/cluster/info")
    public Mono<Map<String, Object>> getClusterInfo() {
        Mono<Map<String, Object>> clusterOperation;
        
        if (cacheService != null) {
            clusterOperation = cacheService.getClusterInfo();
        } else {
            clusterOperation = Mono.just(Map.of(
                "status", "unavailable",
                "message", "Hazelcast not configured"
            ));
        }
        
        // Apply chaos latency to cluster info endpoint
        return chaosService.applyLatency(clusterOperation);
    }

    @GetMapping("/chaos/status")
    public Mono<Map<String, Object>> getChaosStatus() {
        Map<String, Object> chaosStatus = new HashMap<>();
        chaosStatus.put("latencyEnabled", chaosService.isLatencyEnabled());
        chaosStatus.put("latencyConfig", chaosService.getLatencyConfig());
        chaosStatus.put("timestamp", LocalDateTime.now());
        
        // Don't apply latency to the chaos status endpoint itself
        return Mono.just(chaosStatus);
    }
}
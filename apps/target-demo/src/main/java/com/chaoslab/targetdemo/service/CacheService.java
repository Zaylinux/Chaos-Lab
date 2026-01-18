package com.chaoslab.targetdemo.service;

import com.hazelcast.core.HazelcastInstance;
import com.hazelcast.map.IMap;
import io.github.resilience4j.circuitbreaker.annotation.CircuitBreaker;
import io.github.resilience4j.retry.annotation.Retry;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnBean;
import org.springframework.stereotype.Service;
import reactor.core.publisher.Mono;

import java.time.Duration;
import java.time.Instant;
import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.TimeUnit;

@Service
@ConditionalOnBean(HazelcastInstance.class)
public class CacheService {

    private static final Logger logger = LoggerFactory.getLogger(CacheService.class);
    private static final String CACHE_MAP_NAME = "chaos-lab-cache";

    private final HazelcastInstance hazelcastInstance;
    private final IMap<String, CacheEntry> cacheMap;

    public CacheService(HazelcastInstance hazelcastInstance) {
        this.hazelcastInstance = hazelcastInstance;
        this.cacheMap = hazelcastInstance.getMap(CACHE_MAP_NAME);
        
        logger.info("CacheService initialized with map: {}", CACHE_MAP_NAME);
    }

    @CircuitBreaker(name = "hazelcast", fallbackMethod = "getCachedValueFallback")
    @Retry(name = "hazelcast")
    public Mono<String> getCachedValue(String key) {
        logger.debug("Getting cached value for key: {}", key);
        
        return Mono.fromCallable(() -> {
            CacheEntry entry = cacheMap.get(key);
            if (entry != null) {
                logger.debug("Cache hit for key: {}", key);
                return entry.value();
            } else {
                logger.debug("Cache miss for key: {}", key);
                return null;
            }
        })
        .doOnSuccess(value -> logger.debug("Retrieved cached value for key {}: {}", key, value))
        .doOnError(error -> logger.error("Error getting cached value for key: {}", key, error));
    }

    @CircuitBreaker(name = "hazelcast", fallbackMethod = "setCachedValueFallback")
    @Retry(name = "hazelcast")
    public Mono<Void> setCachedValue(String key, String value) {
        logger.debug("Setting cached value for key: {} = {}", key, value);
        
        return Mono.fromRunnable(() -> {
            CacheEntry entry = new CacheEntry(value, Instant.now());
            cacheMap.put(key, entry);
        })
        .then()
        .doOnSuccess(v -> logger.debug("Set cached value for key: {}", key))
        .doOnError(error -> logger.error("Error setting cached value for key: {}", key, error));
    }

    @CircuitBreaker(name = "hazelcast", fallbackMethod = "getOrSetCachedValueFallback")
    @Retry(name = "hazelcast")
    public Mono<String> getOrSetCachedValue(String key, String defaultValue) {
        logger.debug("Getting or setting cached value for key: {}", key);
        
        return getCachedValue(key)
            .switchIfEmpty(
                setCachedValue(key, defaultValue)
                    .then(Mono.just(defaultValue))
            );
    }

    @CircuitBreaker(name = "hazelcast", fallbackMethod = "getClusterInfoFallback")
    public Mono<Map<String, Object>> getClusterInfo() {
        logger.debug("Getting Hazelcast cluster info");
        
        return Mono.fromCallable(() -> {
            var cluster = hazelcastInstance.getCluster();
            var members = cluster.getMembers();
            
            Map<String, Object> result = new HashMap<>();
            result.put("clusterName", hazelcastInstance.getConfig().getClusterName());
            result.put("memberCount", members.size());
            result.put("clientType", "Hazelcast Client");
            result.put("connectedMembers", members.stream()
                .map(member -> member.getAddress().toString())
                .toList());
            result.put("cacheMapSize", cacheMap.size());
            result.put("cacheMapName", CACHE_MAP_NAME);
            return result;
        })
        .doOnSuccess(info -> logger.debug("Retrieved cluster info: {}", info))
        .doOnError(error -> logger.error("Error getting cluster info", error));
    }

    // Fallback methods for circuit breaker
    public Mono<String> getCachedValueFallback(String key, Exception ex) {
        logger.warn("Fallback triggered for getCachedValue({}): {}", key, ex.getMessage());
        return Mono.empty(); // Return empty to indicate cache miss
    }

    public Mono<Void> setCachedValueFallback(String key, String value, Exception ex) {
        logger.warn("Fallback triggered for setCachedValue({}, {}): {}", key, value, ex.getMessage());
        return Mono.empty(); // Silently fail
    }

    public Mono<String> getOrSetCachedValueFallback(String key, String defaultValue, Exception ex) {
        logger.warn("Fallback triggered for getOrSetCachedValue({}, {}): {}", key, defaultValue, ex.getMessage());
        return Mono.just(defaultValue); // Return default value
    }

    public Mono<Map<String, Object>> getClusterInfoFallback(Exception ex) {
        logger.warn("Fallback triggered for getClusterInfo(): {}", ex.getMessage());
        Map<String, Object> result = new HashMap<>();
        result.put("status", "unavailable");
        result.put("error", ex.getMessage());
        return Mono.just(result);
    }

    // Cache entry record
    public record CacheEntry(String value, Instant timestamp) implements java.io.Serializable {}
}
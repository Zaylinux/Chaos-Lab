package com.chaoslab.targetdemo.service;

import com.chaoslab.targetdemo.config.ChaosProperties;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import reactor.core.publisher.Mono;

import java.time.Duration;
import java.util.Random;

@Service
public class ChaosService {

    private static final Logger logger = LoggerFactory.getLogger(ChaosService.class);

    private final ChaosProperties chaosProperties;
    private final Random random = new Random();

    public ChaosService(ChaosProperties chaosProperties) {
        this.chaosProperties = chaosProperties;
        logger.info("ChaosService initialized with latency enabled: {}", chaosProperties.latency().enabled());
    }

    /**
     * Applies artificial latency if chaos latency is enabled.
     * This simulates application-level delays without affecting dependency calls.
     */
    public <T> Mono<T> applyLatency(Mono<T> operation) {
        if (!chaosProperties.latency().enabled()) {
            return operation;
        }

        int delay = calculateRandomDelay();
        logger.debug("Applying chaos latency: {}ms", delay);

        return Mono.delay(Duration.ofMillis(delay))
            .then(operation)
            .doOnSubscribe(subscription -> logger.debug("Chaos latency injection started: {}ms", delay))
            .doOnNext(result -> logger.debug("Chaos latency injection completed: {}ms", delay));
    }

    /**
     * Applies artificial latency if chaos latency is enabled.
     * This version works with synchronous operations.
     */
    public void applyLatencySync() {
        if (!chaosProperties.latency().enabled()) {
            return;
        }

        int delay = calculateRandomDelay();
        logger.debug("Applying synchronous chaos latency: {}ms", delay);

        try {
            Thread.sleep(delay);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            logger.warn("Chaos latency interrupted", e);
        }
    }

    /**
     * Checks if chaos latency is currently enabled.
     */
    public boolean isLatencyEnabled() {
        return chaosProperties.latency().enabled();
    }

    /**
     * Gets the current latency configuration.
     */
    public ChaosProperties.LatencyProperties getLatencyConfig() {
        return chaosProperties.latency();
    }

    private int calculateRandomDelay() {
        int minDelay = chaosProperties.latency().minDelay();
        int maxDelay = chaosProperties.latency().maxDelay();
        
        if (minDelay >= maxDelay) {
            return minDelay;
        }
        
        return minDelay + random.nextInt(maxDelay - minDelay);
    }
}
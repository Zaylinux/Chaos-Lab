package com.chaoslab.targetdemo.repository;

import com.chaoslab.targetdemo.model.DemoData;
import com.datastax.oss.driver.api.core.CqlSession;
import com.datastax.oss.driver.api.core.cql.PreparedStatement;
import com.datastax.oss.driver.api.core.cql.Row;
import io.github.resilience4j.circuitbreaker.annotation.CircuitBreaker;
import io.github.resilience4j.retry.annotation.Retry;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnBean;
import org.springframework.stereotype.Repository;
import reactor.core.publisher.Mono;

import java.time.Instant;
import java.util.concurrent.CompletionStage;

@Repository
@ConditionalOnBean(CqlSession.class)
public class CassandraRepository {

    private static final Logger logger = LoggerFactory.getLogger(CassandraRepository.class);

    private final CqlSession session;
    private final PreparedStatement selectStatement;
    private final PreparedStatement insertStatement;

    public CassandraRepository(CqlSession session) {
        this.session = session;
        
        // Initialize keyspace and table
        initializeSchema();
        
        // Prepare statements
        this.selectStatement = session.prepare(
            "SELECT id, data, timestamp FROM chaoslab.demo_data WHERE id = ?"
        );
        this.insertStatement = session.prepare(
            "INSERT INTO chaoslab.demo_data (id, data, timestamp) VALUES (?, ?, ?)"
        );
    }

    private void initializeSchema() {
        // Create keyspace if not exists
        session.execute(
            "CREATE KEYSPACE IF NOT EXISTS chaoslab " +
            "WITH replication = {'class': 'SimpleStrategy', 'replication_factor': 1}"
        );
        
        // Create table if not exists
        session.execute(
            "CREATE TABLE IF NOT EXISTS chaoslab.demo_data (" +
            "id text PRIMARY KEY, " +
            "data text, " +
            "timestamp timestamp" +
            ")"
        );
        
        logger.info("Cassandra schema initialized");
    }

    @CircuitBreaker(name = "cassandra", fallbackMethod = "findByIdFallback")
    @Retry(name = "cassandra")
    public Mono<DemoData> findById(String id) {
        logger.debug("Finding data by id: {}", id);
        
        CompletionStage<Row> future = session.executeAsync(selectStatement.bind(id))
            .thenApply(resultSet -> resultSet.one());
            
        return Mono.fromCompletionStage(future)
            .map(this::mapRowToDemoData)
            .doOnSuccess(data -> logger.debug("Found data: {}", data))
            .doOnError(error -> logger.error("Error finding data by id: {}", id, error));
    }

    @CircuitBreaker(name = "cassandra", fallbackMethod = "saveFallback")
    @Retry(name = "cassandra")
    public Mono<DemoData> save(DemoData data) {
        logger.debug("Saving data: {}", data);
        
        CompletionStage<Void> future = session.executeAsync(
            insertStatement.bind(data.id(), data.data(), data.timestamp())
        ).thenApply(resultSet -> null);
        
        return Mono.fromCompletionStage(future)
            .thenReturn(data)
            .doOnSuccess(savedData -> logger.debug("Saved data: {}", savedData))
            .doOnError(error -> logger.error("Error saving data: {}", data, error));
    }

    private DemoData mapRowToDemoData(Row row) {
        if (row == null) {
            return null;
        }
        return new DemoData(
            row.getString("id"),
            row.getString("data"),
            row.getInstant("timestamp")
        );
    }

    // Fallback methods for circuit breaker
    public Mono<DemoData> findByIdFallback(String id, Exception ex) {
        logger.warn("Fallback triggered for findById({}): {}", id, ex.getMessage());
        return Mono.just(new DemoData(id, "fallback-data", Instant.now()));
    }

    public Mono<DemoData> saveFallback(DemoData data, Exception ex) {
        logger.warn("Fallback triggered for save({}): {}", data, ex.getMessage());
        return Mono.just(data);
    }
}
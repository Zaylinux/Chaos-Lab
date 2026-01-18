package com.chaoslab.targetdemo.config;

import com.datastax.oss.driver.api.core.CqlSession;
import com.datastax.oss.driver.api.core.CqlSessionBuilder;
import com.datastax.oss.driver.api.core.config.DefaultDriverOption;
import com.datastax.oss.driver.api.core.config.DriverConfigLoader;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.net.InetSocketAddress;
import java.time.Duration;

@Configuration
@EnableConfigurationProperties(CassandraProperties.class)
@ConditionalOnProperty(name = "cassandra.enabled", havingValue = "true", matchIfMissing = true)
public class CassandraConfig {

    @Bean
    public CqlSession cqlSession(CassandraProperties properties) {
        DriverConfigLoader loader = DriverConfigLoader.programmaticBuilder()
            .withDuration(DefaultDriverOption.REQUEST_TIMEOUT, Duration.ofMillis(properties.connection().timeout()))
            .withInt(DefaultDriverOption.CONNECTION_POOL_LOCAL_SIZE, properties.connection().poolSize())
            .withInt(DefaultDriverOption.CONNECTION_POOL_REMOTE_SIZE, properties.connection().poolSize())
            .build();

        CqlSessionBuilder builder = CqlSession.builder()
            .withConfigLoader(loader)
            .withLocalDatacenter(properties.localDatacenter())
            .withKeyspace(properties.keyspace());

        // Add contact points
        for (String contactPoint : properties.contactPoints()) {
            String[] parts = contactPoint.split(":");
            String host = parts[0];
            int port = parts.length > 1 ? Integer.parseInt(parts[1]) : 9042;
            builder.addContactPoint(new InetSocketAddress(host, port));
        }

        return builder.build();
    }
}
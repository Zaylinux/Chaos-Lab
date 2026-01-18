package com.chaoslab.targetdemo.service;

import com.chaoslab.targetdemo.model.DemoData;
import com.chaoslab.targetdemo.repository.CassandraRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnBean;
import org.springframework.stereotype.Service;
import reactor.core.publisher.Mono;

import java.util.UUID;

@Service
@ConditionalOnBean(CassandraRepository.class)
public class DataService {

    private static final Logger logger = LoggerFactory.getLogger(DataService.class);

    private final CassandraRepository cassandraRepository;

    public DataService(CassandraRepository cassandraRepository) {
        this.cassandraRepository = cassandraRepository;
    }

    public Mono<DemoData> getData(String id) {
        logger.debug("Getting data for id: {}", id);
        return cassandraRepository.findById(id)
            .switchIfEmpty(Mono.defer(() -> {
                // Create sample data if not found
                DemoData sampleData = DemoData.create(id, "sample-data-" + UUID.randomUUID().toString().substring(0, 8));
                return cassandraRepository.save(sampleData);
            }));
    }

    public Mono<DemoData> createData(String id, String data) {
        logger.debug("Creating data for id: {} with data: {}", id, data);
        DemoData demoData = DemoData.create(id, data);
        return cassandraRepository.save(demoData);
    }
}
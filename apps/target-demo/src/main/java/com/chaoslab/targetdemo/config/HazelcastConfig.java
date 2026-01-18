package com.chaoslab.targetdemo.config;

import com.hazelcast.client.HazelcastClient;
import com.hazelcast.client.config.ClientConfig;
import com.hazelcast.client.config.ClientNetworkConfig;
import com.hazelcast.core.HazelcastInstance;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
@EnableConfigurationProperties(HazelcastProperties.class)
@ConditionalOnProperty(name = "hazelcast.enabled", havingValue = "true", matchIfMissing = true)
public class HazelcastConfig {

    @Bean
    public HazelcastInstance hazelcastInstance(HazelcastProperties properties) {
        ClientConfig config = new ClientConfig();
        config.setClusterName(properties.clusterName());
        
        ClientNetworkConfig networkConfig = config.getNetworkConfig();
        networkConfig.setConnectionTimeout(properties.connection().timeout());
        
        // Add cluster members
        for (String member : properties.members()) {
            networkConfig.addAddress(member);
        }
        
        return HazelcastClient.newHazelcastClient(config);
    }
}
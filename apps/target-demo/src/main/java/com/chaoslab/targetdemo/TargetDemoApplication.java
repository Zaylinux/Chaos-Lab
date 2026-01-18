package com.chaoslab.targetdemo;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;

@SpringBootApplication
@ConfigurationPropertiesScan
public class TargetDemoApplication {

    public static void main(String[] args) {
        SpringApplication.run(TargetDemoApplication.class, args);
    }
}
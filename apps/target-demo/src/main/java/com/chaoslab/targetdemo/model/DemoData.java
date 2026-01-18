package com.chaoslab.targetdemo.model;

import java.time.Instant;

public record DemoData(
    String id,
    String data,
    Instant timestamp
) {
    public static DemoData create(String id, String data) {
        return new DemoData(id, data, Instant.now());
    }
}
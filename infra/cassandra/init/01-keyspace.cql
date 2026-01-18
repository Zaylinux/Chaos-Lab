-- Create keyspace for chaos lab demo
CREATE KEYSPACE IF NOT EXISTS chaos_lab
WITH REPLICATION = {
  'class': 'SimpleStrategy',
  'replication_factor': 1
};

USE chaos_lab;

-- Create demo table for testing
CREATE TABLE IF NOT EXISTS demo_data (
  id UUID PRIMARY KEY,
  name TEXT,
  value INT,
  created_at TIMESTAMP,
  updated_at TIMESTAMP
);

-- Insert sample data for testing
INSERT INTO demo_data (id, name, value, created_at, updated_at) 
VALUES (uuid(), 'sample-1', 100, toTimestamp(now()), toTimestamp(now()));

INSERT INTO demo_data (id, name, value, created_at, updated_at) 
VALUES (uuid(), 'sample-2', 200, toTimestamp(now()), toTimestamp(now()));

INSERT INTO demo_data (id, name, value, created_at, updated_at) 
VALUES (uuid(), 'sample-3', 300, toTimestamp(now()), toTimestamp(now()));

INSERT INTO demo_data (id, name, value, created_at, updated_at) 
VALUES (uuid(), 'sample-4', 400, toTimestamp(now()), toTimestamp(now()));

INSERT INTO demo_data (id, name, value, created_at, updated_at) 
VALUES (uuid(), 'sample-5', 500, toTimestamp(now()), toTimestamp(now()));
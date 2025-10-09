-- Connect as a superuser/admin to run these commands
-- 1. Create the replication slot/publication for Debezium
SELECT 'init start';

-- Create the table structure and the initial sample data
CREATE TABLE public.customers (
    customer_id VARCHAR(50) NOT NULL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE,
    loyalty_tier VARCHAR(20) DEFAULT 'Bronze',
    updated_at TIMESTAMP WITHOUT TIME ZONE DEFAULT NOW()
);

-- Initial inserts
INSERT INTO public.customers (customer_id, name, email) VALUES
('C001', 'Alice Johnson', 'alice@example.com'),
('C002', 'Bob Smith', 'bob@example.com'),
('C003', 'Charlie Brown', 'charlie@example.com');

-- Grant permissions needed by Debezium/replication
ALTER TABLE public.customers REPLICA IDENTITY FULL;
CREATE PUBLICATION customer_pub FOR TABLE public.customers;

-- This is a placeholder for the actual ClickHouse table setup
-- In a real project, you would run this on ClickHouse Cloud
SELECT 'init complete';

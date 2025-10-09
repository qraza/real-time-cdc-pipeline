-- ####################################################################
-- # 1. DATABASE SETUP
-- # Must be run first to ensure the target schema exists.
-- ####################################################################

CREATE DATABASE IF NOT EXISTS analytical_db;

----------------------------------------------------------------------

-- ####################################################################
-- # 2. KAFKA ENGINE TABLE (The Listener)
-- # Reads raw JSON payloads from the Kafka topic created by Debezium.
-- # Uses 'cdc_customer_events.public.customers' as the topic name.
-- ####################################################################

CREATE TABLE analytical_db.customers_raw_kafka (
    -- The full Debezium JSON payload
    _raw_data String,
    _topic String,
    _partition Int64,
    _offset Int64
)
ENGINE = Kafka()
SETTINGS
    kafka_broker_list = 'kafka:9092',           -- Internal Docker hostname for ClickHouse to connect to
    kafka_topic_list = 'cdc_customer_events.public.customers', -- Final Debezium topic name
    kafka_group_name = 'clickhouse_consumer_group',
    kafka_format = 'JSONAsString',              -- Read the entire payload as a single JSON string
    kafka_skip_broken_messages = 10;

----------------------------------------------------------------------

-- ####################################################################
-- # 3. FINAL ANALYTICAL TABLE
-- # The destination table using ReplacingMergeTree for UPSERT/Deduplication.
-- ####################################################################

CREATE TABLE analytical_db.customers_final (
    customer_id String,
    name String,
    email String,
    loyalty_tier String,
    updated_at DateTime,
    _operation String
)
-- ReplacingMergeTree is essential for CDC; it replaces old rows 
-- with new ones if the primary key (customer_id) is the same.
ENGINE = ReplacingMergeTree(updated_at)
PRIMARY KEY (customer_id)
ORDER BY (customer_id);

----------------------------------------------------------------------

-- ####################################################################
-- # 4. MATERIALIZED VIEW (The Streaming ETL Logic)
-- # Consumes data from the Kafka table, transforms the JSON, and loads 
-- # the result into the final table.
-- ####################################################################

CREATE MATERIALIZED VIEW analytical_db.customers_mv TO analytical_db.customers_final AS
SELECT
    -- Extract customer data from the Debezium 'after' payload (the new state of the row)
    JSONExtractString(JSONExtractString(_raw_data, 'after'), 'customer_id') AS customer_id,
    JSONExtractString(JSONExtractString(_raw_data, 'after'), 'name') AS name,
    JSONExtractString(JSONExtractString(_raw_data, 'after'), 'email') AS email,
    JSONExtractString(JSONExtractString(_raw_data, 'after'), 'loyalty_tier') AS loyalty_tier,

    -- Extract the transaction commit timestamp and convert from milliseconds to DateTime
    toDateTime(JSONExtractInt(_raw_data, 'ts_ms') / 1000) AS updated_at,

    -- Extract the operation type ('c', 'u', or 'd')
    JSONExtractString(_raw_data, 'op') AS _operation

FROM analytical_db.customers_raw_kafka

-- Filter out explicit Deletes ('d') to allow ReplacingMergeTree to manage history
-- or mark records for soft deletion later. For this demo, we simply load 'c' and 'u'.
WHERE _operation != 'd'
;

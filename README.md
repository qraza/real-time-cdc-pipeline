# postgres-cdc-clickhouse

Real-Time Change Data Capture (CDC) Pipeline
This project demonstrates a robust, real-time data ingestion pipeline using industry-standard tools: PostgreSQL (Source) → Debezium (CDC) → Kafka (Transport) → ClickHouse Cloud (Analytical Destination).

This setup is essential for modern analytics, ensuring data is transferred immediately upon change, rather than in slow, nightly batches.

🌟 Skills Demonstrated
Analytics Engineering: Designing an infrastructure that separates transactional and analytical workloads.

Real-Time Data Streams (CDC): Expertise in using Debezium for low-latency data capture.

Stream Processing: Using Apache Kafka as a durable, scalable data backbone.

ClickHouse Expertise: Modeling the destination table using the ReplacingMergeTree engine and Materialized Views to handle UPDATE and DELETE events from the stream.

Infrastructure as Code (IaC): Using Docker Compose and a Makefile for a fully reproducible setup.

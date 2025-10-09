# Define variables
POSTGRES_CONTAINER = postgres
KAFKA_CONNECT_HOST = localhost:8083

.PHONY: all up down connect test cleanup

all: up connect

# Bring up all Docker services
up:
	@echo "--- 🐳 Bringing up infrastructure (Postgres, Kafka, Connect) ---"
	docker compose up -d

# Check the status of all containers
status:
	@echo "--- 🚦 Current container status ---"
	docker compose ps

# Deploy the Debezium connector
connect:
	@echo "--- 🔗 Waiting for Kafka Connect REST API to be ready on ${KAFKA_CONNECT_HOST} ---"
	@bash -c ' \
		for i in {1..20}; do \
			STATUS_CODE=$$(curl -s -o /dev/null -w "%{http_code}" ${KAFKA_CONNECT_HOST}/connectors); \
			if [ "$$STATUS_CODE" = "200" ]; then \
				echo "Kafka Connect is ready!"; \
				exit 0; \
			fi; \
			echo "Waiting for Connect (attempt $$i/20, status: $$STATUS_CODE). Sleeping for 5s..."; \
			sleep 5; \
		done; \
		echo "ERROR: Kafka Connect did not start in time."; \
		exit 1; \
	'
	@echo "--- Deploying Debezium Connector Configuration ---"
	curl -i -X POST -H "Accept:application/json" -H "Content-Type:application/json" ${KAFKA_CONNECT_HOST}/connectors/ -d @connectors/debezium-postgres-config.json

# Test the CDC pipeline by making changes in Postgres
test:
	@echo "--- 🧪 Testing CDC Pipeline: Making changes in Postgres ---"
	@echo "1. Inserting a new customer (C005)..."
	docker exec -it ${POSTGRES_CONTAINER} psql -U cdc_user -d cdc_db -c "INSERT INTO public.customers (customer_id, name, email, loyalty_tier) VALUES ('C005', 'Danielle Evans', 'danielle_evans@example.com', 'Silver');"

	@echo "2. Updating Alice's loyalty tier (C001)..."
	docker exec -it ${POSTGRES_CONTAINER} psql -U cdc_user -d cdc_db -c "UPDATE public.customers SET loyalty_tier = 'Gold', updated_at = NOW() WHERE customer_id = 'C001';"

	@echo "3. Deleting Charlie (C003)..."
	docker exec -it ${POSTGRES_CONTAINER} psql -U cdc_user -d cdc_db -c "DELETE FROM public.customers WHERE customer_id = 'C003';"

	@echo "--- Changes sent to Kafka. Now verify in ClickHouse Cloud! ---"

# Shut down all Docker services
down:
	@echo "--- 🛑 Shutting down infrastructure ---"
	docker compose down

# Full cleanup
cleanup: down
	@echo "--- 🧹 Removing volumes and network for a clean start ---"
	docker compose down -v --rmi all --remove-orphans

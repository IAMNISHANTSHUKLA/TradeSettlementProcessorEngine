#!/bin/bash

echo "Starting Trade Settlement Processor Initialization..."

# Create necessary directories
mkdir -p src/main/avro
mkdir -p src/main/resources/db/changelog/changes
mkdir -p logs
mkdir -p prometheus
mkdir -p grafana/provisioning

# Initialize Docker
echo "Starting Docker containers..."
docker-compose up -d

# Wait for services to be ready
echo "Waiting for services to be ready..."
sleep 30

# Create Kafka topics
echo "Creating Kafka topics..."
docker-compose exec kafka kafka-topics --create --topic trade-events --partitions 3 --replication-factor 1 --bootstrap-server localhost:9092
docker-compose exec kafka kafka-topics --create --topic enriched-trades --partitions 3 --replication-factor 1 --bootstrap-server localhost:9092
docker-compose exec kafka kafka-topics --create --topic risk-validated-trades --partitions 3 --replication-factor 1 --bootstrap-server localhost:9092
docker-compose exec kafka kafka-topics --create --topic settled-trades --partitions 3 --replication-factor 1 --bootstrap-server localhost:9092
docker-compose exec kafka kafka-topics --create --topic trade-events-retry --partitions 3 --replication-factor 1 --bootstrap-server localhost:9092
docker-compose exec kafka kafka-topics --create --topic trade-events-dlq --partitions 1 --replication-factor 1 --bootstrap-server localhost:9092

# Generate Avro classes
echo "Generating Avro classes..."
mvn clean compile

echo "Initialization completed successfully!"
echo "Services running:"
echo "  - PostgresSQL: localhost:5432"
echo "  - Kafka: localhost:9092"
echo "  - Schema Registry: localhost:8081"
echo "  - Jaeger: localhost:16686"
echo "  - Prometheus: localhost:9090"
echo "  - Grafana: localhost:3000"
echo ""
echo "To start the application: mvn spring-boot:run"
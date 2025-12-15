Write-Host "🚀 Starting UBS Trade Settlement Processor..." -ForegroundColor Green
Write-Host "================================================" -ForegroundColor Cyan

# 1. Start Docker Infrastructure
Write-Host "📦 Starting Docker containers..." -ForegroundColor Yellow
docker-compose down
docker-compose up -d

# 2. Wait for services
Write-Host "⏳ Waiting for services to be ready (60 seconds)..." -ForegroundColor Yellow
Start-Sleep -Seconds 60

# 3. Create Kafka topics
Write-Host "📡 Creating Kafka topics..." -ForegroundColor Yellow
docker-compose exec kafka kafka-topics --create --topic trade-events --partitions 3 --replication-factor 1 --bootstrap-server localhost:9092 --if-not-exists 2>$null
docker-compose exec kafka kafka-topics --create --topic enriched-trades --partitions 3 --replication-factor 1 --bootstrap-server localhost:9092 --if-not-exists 2>$null
docker-compose exec kafka kafka-topics --create --topic risk-validated-trades --partitions 3 --replication-factor 1 --bootstrap-server localhost:9092 --if-not-exists 2>$null
docker-compose exec kafka kafka-topics --create --topic settled-trades --partitions 3 --replication-factor 1 --bootstrap-server localhost:9092 --if-not-exists 2>$null
docker-compose exec kafka kafka-topics --create --topic trade-events-retry --partitions 3 --replication-factor 1 --bootstrap-server localhost:9092 --if-not-exists 2>$null
docker-compose exec kafka kafka-topics --create --topic trade-events-dlq --partitions 1 --replication-factor 1 --bootstrap-server localhost:9092 --if-not-exists 2>$null

# 4. Build project
Write-Host "🔨 Building project..." -ForegroundColor Yellow
mvn clean compile -q

# 5. Display status
Write-Host "✅ Everything is ready!" -ForegroundColor Green
Write-Host ""
Write-Host "Services now running:" -ForegroundColor Cyan
Write-Host "   - Application:      http://localhost:8080" -ForegroundColor White
Write-Host "   - Swagger UI:       http://localhost:8080/swagger-ui.html" -ForegroundColor White
Write-Host "   - Health Check:     http://localhost:8080/actuator/health" -ForegroundColor White
Write-Host "   - Jaeger Tracing:   http://localhost:16686" -ForegroundColor White
Write-Host "   - Grafana:          http://localhost:3000 (admin/admin)" -ForegroundColor White
Write-Host "   - Prometheus:       http://localhost:9090" -ForegroundColor White
Write-Host "   - Schema Registry:  http://localhost:8081" -ForegroundColor White
Write-Host ""
Write-Host "📝 To stop everything: docker-compose down" -ForegroundColor Yellow
Write-Host "📝 View logs: docker-compose logs -f" -ForegroundColor Yellow
Write-Host ""
Write-Host "🎯 Now starting the Spring Boot application..." -ForegroundColor Green
Write-Host "================================================" -ForegroundColor Cyan

# 6. Start the Spring Boot app
mvn spring-boot:run
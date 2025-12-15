$passwords = @("mynewpassword", "postgres", "password", "")

foreach ($pwd in $passwords) {
    Write-Host "Testing password: '$pwd'" -ForegroundColor Yellow

    if ($pwd -eq "") {
        $result = docker exec trade-settlement-postgres psql -U postgres -d postgres -c "SELECT 1;" 2>&1
    } else {
        $env:PGPASSWORD = $pwd
        $result = docker exec -e PGPASSWORD=$pwd trade-settlement-postgres psql -U postgres -d postgres -c "SELECT 1;" 2>&1
    }

    if ($result -like "*?column?*") {
        Write-Host "✓ SUCCESS! Password '$pwd' works!" -ForegroundColor Green
        break
    } else {
        Write-Host "✗ Failed" -ForegroundColor Red
    }
}
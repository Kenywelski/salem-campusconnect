param(
    [switch]$Migrate,
    [switch]$Seed,
    [int]$Port = 8000
)

$ErrorActionPreference = 'Stop'
$backendDir = Join-Path (Split-Path $PSScriptRoot -Parent) 'backend'
Push-Location $backendDir

try {
    $phpArgs = @('-d', 'extension=pdo_pgsql', '-d', 'extension=pgsql')

    if ($Migrate) {
        Write-Host 'Running Laravel migrations against Supabase PostgreSQL...'
        & php @phpArgs artisan migrate
    }

    if ($Seed) {
        Write-Host 'Seeding CampusConnect database...'
        & php @phpArgs artisan db:seed
    }

    Write-Host "Starting CampusConnect API on http://127.0.0.1:$Port ..."
    & php @phpArgs artisan serve --host=0.0.0.0 --port=$Port
}
finally {
    Pop-Location
}

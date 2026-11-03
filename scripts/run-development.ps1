param(
    [Parameter(Mandatory)]
    [ValidateSet('Api', 'Flutter', 'Web', 'Configure')]
    [string]$Target
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path $PSScriptRoot -Parent
$apiProject = Join-Path $repoRoot 'Backend/CareNest_API/CareNest_API.csproj'
$profiles = Get-Content (Join-Path $repoRoot 'Backend/CareNest_API/Properties/launchSettings.json') -Raw | ConvertFrom-Json
$apiUrl = $profiles.profiles.http.applicationUrl.TrimEnd('/')
$parsedUrl = [uri]$apiUrl
if (-not $parsedUrl.IsAbsoluteUri -or $parsedUrl.Scheme -notin @('http', 'https')) {
    throw 'The API http launch profile must contain one absolute HTTP(S) URL.'
}

if ($Target -in @('Flutter', 'Configure')) {
    $flutterRoot = Join-Path $repoRoot 'Mobile/carenestapp'
    $configDirectory = Join-Path $flutterRoot '.dart_tool'
    [void][System.IO.Directory]::CreateDirectory($configDirectory)
    $configFile = Join-Path $configDirectory 'carenest-development.json'
    $configJson = @{ API_BASE_URL = "$apiUrl/api" } | ConvertTo-Json
    [System.IO.File]::WriteAllText($configFile, $configJson, [System.Text.UTF8Encoding]::new($false))
    Write-Host "CareNest Development API: $apiUrl/api"
}

switch ($Target) {
    'Configure' {
        Write-Host 'Android Studio: select main.dart (or CareNest Web Development) and Chrome/Edge, then Run.'
        return
    }
    'Api' {
        # Explicit URL also overrides stale local appsettings Urls entries.
        & dotnet run --project $apiProject --launch-profile http --urls $apiUrl
    }
    'Flutter' {
        try {
            $health = Invoke-RestMethod -Uri "$apiUrl/health/db" -TimeoutSec 15
            if ($health.status -ne 'Database connection successful') {
                throw 'Unexpected database health response.'
            }
        } catch {
            throw "Backend or database is not ready at $apiUrl. Run -Target Api first. $($_.Exception.Message)"
        }
        Push-Location $flutterRoot
        try {
            & flutter run -d chrome '--dart-define-from-file=.dart_tool/carenest-development.json'
        } finally { Pop-Location }
    }
    'Web' {
        & dotnet run --project (Join-Path $repoRoot 'UI/CareNest_Web/CareNest_Web.csproj') --launch-profile http --CareNestApi:BaseUrl $apiUrl
    }
}
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

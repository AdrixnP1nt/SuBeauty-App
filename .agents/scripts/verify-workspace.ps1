# Verifica salud del repositorio: estructura y compilacion TypeScript (solo si hay deps instaladas).
$ErrorActionPreference = "Stop"

Write-Host "[verify-workspace] Verificando estructura y repositorio..."
if (-not (Test-Path "PROMPT_ARQUITECTURA.md")) {
    Write-Host "[WARN] Falta PROMPT_ARQUITECTURA.md en la raiz." -ForegroundColor Yellow
}

function Invoke-Tsc($projectDir) {
    $localTsc = Join-Path $projectDir "node_modules\.bin\tsc.cmd"
    if (-not (Test-Path $localTsc)) { $localTsc = Join-Path $projectDir "node_modules\typescript\bin\tsc" }
    if (Test-Path $localTsc) {
        Push-Location $projectDir
        try {
            & $localTsc --noEmit
            if ($LASTEXITCODE -ne 0) {
                Write-Host "[ERROR] Fallo TypeScript en $projectDir." -ForegroundColor Red
                exit 1
            }
        } finally { Pop-Location }
    } else {
        Write-Host "[verify-workspace] node_modules ausente en $projectDir. Omitiendo tsc (ejecutar npm install en la raiz)." -ForegroundColor Yellow
    }
}

$checked = $false
foreach ($app in @("apps/salon-app", "packages/shared")) {
    if (Test-Path (Join-Path $app "tsconfig.json")) {
        Invoke-Tsc $app
        $checked = $true
    }
}
if (-not $checked) {
    Write-Host "[verify-workspace] apps/salon-app aun no inicializado (solo planificacion/configuracion)."
}

Write-Host "[verify-workspace] OK." -ForegroundColor Green
exit 0

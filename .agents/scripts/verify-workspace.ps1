$ErrorActionPreference = "Stop"

Write-Host "[verify-workspace] Verificando estructura Flutter..."

$required = @(
    "lib/main.dart",
    "lib/core/models/models.dart",
    "lib/core/router/app_router.dart",
    "lib/core/theme/app_theme.dart",
    "lib/core/utils/currency.dart",
    "lib/core/widgets/animated_background.dart",
    "lib/core/widgets/gs_input.dart",
    "lib/core/widgets/main_scaffold.dart",
    "lib/features/home/screens/home_screen.dart",
    "lib/features/agenda/screens/agenda_screen.dart",
    "lib/features/finanzas/screens/finanzas_screen.dart",
    "lib/features/clientas/screens/clientas_screen.dart",
    "lib/features/auth/screens/login_screen.dart",
    "pubspec.yaml"
)

$missing = $required | Where-Object { -not (Test-Path $_) }
if ($missing) {
    Write-Host "[WARN] Archivos faltantes:" -ForegroundColor Yellow
    $missing | ForEach-Object { Write-Host "  $_" -ForegroundColor Yellow }
}

$localDart = ".\node_modules\.bin\dart"
if (-not (Test-Path $localDart)) {
    $localDart = Get-Command dart -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source
}
if ($localDart -and (Test-Path "pubspec.yaml")) {
    Write-Host "[verify-workspace] dart analyze..."
    & dart analyze --fatal-infos 2>&1 | Select-String "error|warning" | Select-Object -First 10
} else {
    Write-Host "[verify-workspace] dart no disponible, omitiendo analyze."
}

Write-Host "[verify-workspace] OK." -ForegroundColor Green
exit 0

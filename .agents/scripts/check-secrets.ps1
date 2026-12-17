# Verifica que ninguna clave privada de Supabase este expuesta en apps/ o packages/.
# Matchea solo llaves reales (sb_secret_<8+ chars> o asignaciones de service role key), no menciones en comentarios.
$ErrorActionPreference = "Stop"

$targets = @("apps", "packages") | Where-Object { Test-Path $_ }
if ($targets.Count -eq 0) {
    Write-Host "[check-secrets] Sin carpetas apps/ o packages/ aun. OK."
    exit 0
}

$patterns = @(
    'sb_secret_[A-Za-z0-9_-]{8,}',
    'SUPABASE_SERVICE_ROLE_KEY\s*[:=]\s*["'']?[A-Za-z0-9_-]{10,}'
)

$hits = Get-ChildItem -Path $targets -Recurse -File -ErrorAction SilentlyContinue |
    ForEach-Object { $file = $_; Get-Content -LiteralPath $file.FullName -ErrorAction SilentlyContinue |
        ForEach-Object -Begin { $n = 0 } -Process {
            $n++
            foreach ($p in $patterns) {
                if ($_ -match $p) {
                    [pscustomobject]@{ Path = $file.FullName; LineNumber = $n; Line = $_ }
                }
            }
        } }

if ($hits) {
    Write-Host "[ERROR] Se detecto una clave privada en codigo cliente:" -ForegroundColor Red
    $hits | ForEach-Object { Write-Host ("  {0}:{1} {2}" -f $_.Path, $_.LineNumber, $_.Line) -ForegroundColor Red }
    exit 1
}

Write-Host "[check-secrets] OK - Sin secretos expuestos en el cliente." -ForegroundColor Green
exit 0

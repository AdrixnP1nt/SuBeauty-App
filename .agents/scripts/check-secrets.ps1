$ErrorActionPreference = "Stop"

$targets = @("lib", "apps", "packages") | Where-Object { Test-Path $_ }
if ($targets.Count -eq 0) {
    Write-Host "[check-secrets] Sin carpetas lib/ apps/ o packages/. OK."
    exit 0
}

$patterns = @(
    'sb_secret_[A-Za-z0-9_-]{8,}',
    'SUPABASE_SERVICE_ROLE_KEY\s*[:=]\s*["'']?[A-Za-z0-9_-]{10,}',
    'service_role_key\s*[:=]\s*["'']?[A-Za-z0-9_-]{10,}'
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
    Write-Host "[ERROR] Clave privada detectada en codigo cliente:" -ForegroundColor Red
    $hits | ForEach-Object { Write-Host ("  {0}:{1}" -f $_.Path, $_.LineNumber) -ForegroundColor Red }
    exit 1
}

Write-Host "[check-secrets] OK" -ForegroundColor Green
exit 0

$raiz = Split-Path $PSScriptRoot -Parent
$saida = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid())
& (Join-Path $raiz 'inspector.ps1') -AdbPath (Join-Path $PSScriptRoot 'fake-adb.ps1') -OutDir $saida
$r = Get-Content (Get-ChildItem $saida -Filter *.json).FullName -Raw -Encoding UTF8 | ConvertFrom-Json
Remove-Item $saida -Recurse -Force
if ($r.dados.modelo.valor -ne 'SM-G781B' -or $r.alertas.Count -ne 2 -or $r.dados.selinux.valor -ne 'Enforcing') {
    Write-Host 'FALHOU' -ForegroundColor Red; exit 1
}
Write-Host 'OK' -ForegroundColor Green

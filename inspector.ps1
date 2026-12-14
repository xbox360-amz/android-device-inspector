<#
.SYNOPSIS
  Android Device Inspector: diagnóstico somente leitura via ADB.
.EXAMPLE
  .\inspector.ps1
.EXAMPLE
  .\inspector.ps1 -Serial ABC123 -OutDir C:\temp
#>
[CmdletBinding()]
param(
    [string]$Serial,
    [string]$AdbPath = 'adb',
    [string]$OutDir
)

$ErrorActionPreference = 'Stop'
$Versao = '0.1.0'
if (-not $OutDir) { $OutDir = Join-Path $PSScriptRoot 'reports' }

function Stop-Inspector([string]$Mensagem) {
    Write-Host "ERRO: $Mensagem" -ForegroundColor Red
    exit 1
}

if (-not (Get-Command $AdbPath -ErrorAction SilentlyContinue)) {
    Stop-Inspector 'ADB não encontrado. Instale com: winget install Google.PlatformTools'
}

# Dispositivos conectados
$dispositivos = @(& $AdbPath devices | ForEach-Object {
    if ($_ -match '^(\S+)\s+(device|unauthorized|offline)\b') {
        [pscustomobject]@{ Serial = $Matches[1]; Estado = $Matches[2] }
    }
})

if ($dispositivos.Count -eq 0) { Stop-Inspector 'Nenhum aparelho. Confira o cabo e a depuração USB.' }
if ($Serial) {
    $alvo = $dispositivos | Where-Object { $_.Serial -eq $Serial }
    if (-not $alvo) { Stop-Inspector 'Serial não encontrado em "adb devices".' }
} elseif ($dispositivos.Count -gt 1) {
    Stop-Inspector 'Há mais de um aparelho. Use -Serial.'
} else {
    $alvo = $dispositivos[0]
}
if ($alvo.Estado -ne 'device') {
    Stop-Inspector "Aparelho '$($alvo.Estado)'. Desbloqueie a tela e autorize a depuração USB."
}

# Lê todas as propriedades de uma vez
$props = @{}
& $AdbPath -s $alvo.Serial shell getprop | ForEach-Object {
    if ($_ -match '^\[(.+?)\]: \[(.*)\]\s*$') { $props[$Matches[1]] = $Matches[2] }
}
if ($props.Count -eq 0) { Stop-Inspector 'getprop não retornou nada.' }

$campos = [ordered]@{
    modelo           = 'ro.product.model'
    android          = 'ro.build.version.release'
    patch_seguranca  = 'ro.build.version.security_patch'
    plataforma       = 'ro.board.platform'
    hardware         = 'ro.hardware'
    soc_fabricante   = 'ro.soc.manufacturer'
    soc_modelo       = 'ro.soc.model'
    abi              = 'ro.product.cpu.abi'
    bootloader_lock  = 'ro.boot.flash.locked'
    verified_boot    = 'ro.boot.verifiedbootstate'
    vbmeta_estado    = 'ro.boot.vbmeta.device_state'
    dm_verity        = 'ro.boot.veritymode'
    avb_versao       = 'ro.boot.avb_version'
    treble           = 'ro.treble.enabled'
    slot_ab          = 'ro.boot.slot_suffix'
}

$dados = [ordered]@{}
foreach ($nome in $campos.Keys) {
    $p = $campos[$nome]
    $dados[$nome] = [ordered]@{
        valor   = if ($props[$p]) { $props[$p] } else { $null }
        comando = "adb shell getprop $p"
    }
}
$selinux = "$(& $AdbPath -s $alvo.Serial shell getenforce)".Trim()
$dados['selinux'] = [ordered]@{
    valor   = if ($selinux) { $selinux } else { $null }
    comando = 'adb shell getenforce'
}

# Comparação com referências por modelo
$referencias = @{
    'SM-G781B' = @{ plataforma = 'kona'; soc_modelo = 'SM8250' }
    'SM-G780G' = @{ plataforma = 'kona'; soc_modelo = 'SM8250' }
}
$alertas = @()
$modelo = $dados.modelo.valor
if ($modelo -and $referencias.ContainsKey($modelo)) {
    foreach ($campo in $referencias[$modelo].Keys) {
        $lido = $dados[$campo].valor
        $esperado = $referencias[$modelo][$campo]
        if ($lido -and $lido -ne $esperado) {
            $alertas += "$campo divergente: lido '$lido', referência '$esperado'."
        }
    }
} else {
    $alertas += "Sem perfil de referência para o modelo '$modelo'."
}

$relatorio = [ordered]@{
    versao  = $Versao
    data    = (Get-Date).ToString('s')
    dados   = $dados
    alertas = $alertas
    aviso   = 'Valores declarados pelo sistema. Não provam a integridade do aparelho.'
}

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$arquivo = Join-Path $OutDir ("relatorio-{0:yyyyMMdd-HHmmss}.json" -f (Get-Date))
$relatorio | ConvertTo-Json -Depth 5 | Set-Content -Path $arquivo -Encoding UTF8

$dados.Keys | ForEach-Object {
    [pscustomobject]@{
        Campo = $_
        Valor = if ($dados[$_].valor) { $dados[$_].valor } else { '(indisponível)' }
    }
} | Format-Table -AutoSize | Out-Host

$alertas | ForEach-Object { Write-Host "! $_" -ForegroundColor Yellow }
Write-Host "Relatório salvo em: $arquivo" -ForegroundColor Green

# Servidor dedicado do Arson (Windows): roda o jogo sem tela como anfitrião fixo do mundo online.
# Quando o site publica versão nova (version.json muda), baixa o código, reimporta e reinicia.
# Uso: clique com o botão direito > Executar com o PowerShell (ou: powershell -File servidor-jogo\rodar.ps1)
$ErrorActionPreference = "Continue"
Set-Location (Join-Path $PSScriptRoot "..")
$godot = if ($env:GODOT) { $env:GODOT } else { "C:\Godot\Godot_v4.7.2-stable_win64_console.exe" }
$site = "https://guigatoledo.github.io/arson/version.json"
# perfil separado: o personagem invisível do servidor não mexe nos seus personagens
$env:APPDATA = Join-Path $env:LOCALAPPDATA "ArsonServidor"
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null

function Get-Versao {
    try { (Invoke-WebRequest -UseBasicParsing -TimeoutSec 15 "$site`?t=$([DateTimeOffset]::Now.ToUnixTimeSeconds())").Content.Trim() } catch { "?" }
}

while ($true) {
    git pull --ff-only -q
    & $godot --headless --path godot --import *> $null
    $atual = Get-Versao
    Write-Host "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') iniciando o servidor (site: $atual)"
    $p = Start-Process -FilePath $godot -ArgumentList "--headless", "--path", "godot", "--", "--servidor" -NoNewWindow -PassThru
    while (-not $p.HasExited) {
        Start-Sleep -Seconds 120
        $nova = Get-Versao
        if ($nova -ne "?" -and $atual -ne "?" -and $nova -ne $atual) {
            Write-Host "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') versão nova no site: reiniciando"
            Stop-Process -Id $p.Id -Force
        }
    }
    Write-Host "o servidor parou; recomeça em 5 s"
    Start-Sleep -Seconds 5
}

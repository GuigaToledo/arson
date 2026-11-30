# Instala o Editor de Mapa do Arson neste computador: cria o atalho na Área de Trabalho e no
# Menu Iniciar. Não precisa de administrador. Para desinstalar, apague os dois atalhos.
#   powershell -ExecutionPolicy Bypass -File ferramentas\editor\instalar.ps1 [-Godot <caminho do Godot 4.4.1>]
param([string]$Godot = "")
$ErrorActionPreference = "Stop"
$repo = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$projeto = Join-Path $repo "godot"
if (-not $Godot) { $Godot = Join-Path (Split-Path $repo -Parent) "godot\Godot_v4.4.1-stable_win64.exe" }
if (-not (Test-Path $Godot)) { throw "Não achei o Godot em $Godot. Rode de novo com -Godot <caminho>." }
# o Godot precisa conhecer os arquivos do jogo na primeira abertura
if (-not (Test-Path (Join-Path $projeto ".godot"))) {
    Start-Process -FilePath $Godot -ArgumentList "--headless", "--path", "`"$projeto`"", "--import" -Wait -WindowStyle Hidden
}
$shell = New-Object -ComObject WScript.Shell
$destinos = @([Environment]::GetFolderPath("Desktop"), (Join-Path ([Environment]::GetFolderPath("Programs")) ""))
foreach ($pasta in $destinos) {
    $atalho = $shell.CreateShortcut((Join-Path $pasta "Arson - Editor de Mapa.lnk"))
    $atalho.TargetPath = $Godot
    $atalho.Arguments = "--path `"$projeto`" res://editor/editor.tscn"
    $atalho.WorkingDirectory = $projeto
    $atalho.Description = "Editor de mapa do jogo Arson"
    $atalho.IconLocation = "$Godot,0"
    $atalho.Save()
    Write-Output "Atalho criado em $($atalho.FullName)"
}

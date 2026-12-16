# Publica as mudanças do editor de mapa SEM mexer nos outros arquivos do projeto:
# junta os arquivos do mapa com a versão que está no GitHub, cria o envio num índice separado
# e só depois tenta atualizar a pasta local.
# Códigos de saída: 0 publicado, 2 nada para publicar, 1 erro, 3 conflito.
# $Limite: segundos que cada conversa com o GitHub pode durar antes de ser cancelada.
param([Parameter(Mandatory = $true)][string]$Repo, [string]$Arquivos = "", [int]$Limite = 240)
$ErrorActionPreference = "Continue"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
# atenção: não usar o nome do parâmetro (o PowerShell não diferencia maiúsculas)
$alvos = @("maps/mundo.txt", "predios.json", "cidade.json", "regioes.json", "acampamentos.json", "falas.json", "monstros.json", "quests.json", "saque.json", "ajustes.json", "spawns.json", "ilhas.json", "niveis_zonas.json", "lojas_interior.json", "mochilas.json", "balanceamento.json", "interiores.json", "madeiras.json", "metais.json", "rochas.json", "arvores.json", "categorias.json", "colmeias.json", "continente.json") |
    ForEach-Object { "godot/data/$_" }
# o editor informa o que ele mesmo gravou: nada além disso é enviado
if ($Arquivos -ne "") {
    $pedidos = $Arquivos.Split(";") | ForEach-Object { "godot/data/$_" }
    $alvos = @($alvos | Where-Object { $pedidos -contains $_ })
    if ($alvos.Count -eq 0) { Write-Output "Nenhum arquivo conhecido para publicar: $Arquivos"; exit 1 }
}
$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("arson-publicar-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force $tmp | Out-Null

function Sair([int]$codigo, [string]$msg) {
    Write-Output $msg
    $env:GIT_INDEX_FILE = $null
    Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
    exit $codigo
}
# git que fala com a internet: se ficar parado ou passar do limite, é encerrado (um download
# preso sem conexão já deixou o editor congelado). Devolve o código de saída, ou -1 se estourou.
function GitRede([string]$argumentos) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "git"
    $psi.Arguments = "-C `"$Repo`" -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=60 $argumentos"
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardError = $true
    $p = [System.Diagnostics.Process]::Start($psi)
    $null = $p.StandardError.ReadToEndAsync()
    if (-not $p.WaitForExit($Limite * 1000)) {
        & taskkill /T /F /PID $p.Id 2>$null | Out-Null
        return -1
    }
    return $p.ExitCode
}
function Blob([string]$ref, [string]$f) {
    $h = & git -C $Repo rev-parse --verify --quiet "${ref}:$f"
    if ($h) { return "$h".Trim() }
    return ""
}
# grava um blob num arquivo sem o PowerShell alterar a codificação
function Extrair([string]$hash, [string]$destino) {
    if ($hash -eq "") { [System.IO.File]::WriteAllBytes($destino, @()); return }
    cmd /c "git -C `"$Repo`" cat-file blob $hash > `"$destino`""
}

for ($tentativa = 1; $tentativa -le 3; $tentativa++) {
    # a conexão pode cair no meio: tenta até 3 vezes
    $baixou = $false
    foreach ($vez in 1..3) {
        if ((GitRede "-c fetch.unpackLimit=1 fetch -q origin main") -eq 0) { $baixou = $true; break }
    }
    if (-not $baixou) { Sair 1 "Não consegui falar com o GitHub (a conexão falhou ou demorou demais). Suas mudanças continuam salvas neste computador. Confira a internet e clique em Publicar de novo." }
    $remoto = "$(& git -C $Repo rev-parse origin/main)".Trim()
    $base = "$(& git -C $Repo merge-base HEAD $remoto)".Trim()
    $novos = @{}
    foreach ($f in $alvos) {
        if (-not (Test-Path (Join-Path $Repo $f))) { continue }
        $meu = "$(& git -C $Repo hash-object -w "--path=$f" (Join-Path $Repo $f) 2>$null)".Trim()
        $antes = Blob $base $f
        $deles = Blob $remoto $f
        if ($meu -eq "") { Sair 1 "Não consegui ler o arquivo $f." }
        if ($meu -eq $antes -or $meu -eq $deles) { continue }
        if ($deles -eq $antes) { $novos[$f] = $meu; continue }
        # mudou nos dois lados: junta linha a linha
        Extrair $meu "$tmp\meu"; Extrair $antes "$tmp\base"; Extrair $deles "$tmp\deles"
        & git -C $Repo merge-file -q "$tmp\meu" "$tmp\base" "$tmp\deles" 2>$null
        if ($LASTEXITCODE -ne 0) { Sair 3 "O arquivo $f foi mudado aqui e também por fora, no mesmo trecho. Nada foi enviado e as suas mudanças continuam salvas neste computador. Peça ajuda para juntar." }
        $novos[$f] = "$(& git -C $Repo hash-object -w "$tmp\meu" 2>$null)".Trim()
    }
    if ($novos.Count -eq 0) { Sair 2 "O mapa publicado já está igual ao deste computador." }

    $env:GIT_INDEX_FILE = "$tmp\indice"
    & git -C $Repo read-tree $remoto
    foreach ($f in $novos.Keys) { & git -C $Repo update-index --add --cacheinfo "100644,$($novos[$f]),$f" }
    $arvore = "$(& git -C $Repo write-tree)".Trim()
    $env:GIT_INDEX_FILE = $null
    # nunca dizer que enviou se o resultado é igual ao que já está publicado
    if ($arvore -eq "$(& git -C $Repo rev-parse "${remoto}^{tree}")".Trim()) { Sair 1 "O envio sairia vazio. Nada foi publicado; peça ajuda." }
    [System.IO.File]::WriteAllText("$tmp\msg", "Mapa: mudanças feitas pelo editor`n", (New-Object System.Text.UTF8Encoding($false)))
    $commit = "$(& git -C $Repo commit-tree $arvore -p $remoto -F "$tmp\msg")".Trim()
    if (-not $commit) { Sair 1 "Não consegui preparar o envio (confira o nome e e-mail configurados no git)." }
    if ((GitRede "push -q origin ${commit}:refs/heads/main") -eq 0) { break }
    if ($tentativa -eq 3) { Sair 1 "O GitHub recusou o envio. As mudanças continuam salvas neste computador; tente de novo em alguns minutos." }
}

# atualiza a pasta local (se não der, o envio já foi feito e o mapa local fica igual ao publicado)
$lista = ($novos.Keys | Sort-Object) -join ", "
$ocupado = (Test-Path (Join-Path $Repo ".git\rebase-merge")) -or (Test-Path (Join-Path $Repo ".git\rebase-apply"))
$ramo = "$(& git -C $Repo rev-parse --abbrev-ref HEAD)".Trim()
$emDia = $false
if (-not $ocupado -and $ramo -eq "main") {
    & git -C $Repo merge-base --is-ancestor HEAD $commit
    if ($LASTEXITCODE -eq 0) {
        foreach ($f in $alvos) { if (Blob "HEAD" $f) { & git -C $Repo checkout -q HEAD -- $f 2>$null } }
        & git -C $Repo merge -q --ff-only --autostash $commit 2>$null | Out-Null
        $emDia = ($LASTEXITCODE -eq 0)
    }
}
if (-not $emDia) { foreach ($f in $novos.Keys) { & git -C $Repo checkout -q $commit -- $f 2>$null } }
$extra = ""
if (-not $emDia) { $extra = "`nA pasta do projeto ficou um pouco para trás (isso não afeta o mapa)." }
Sair 0 "Mapa enviado: $lista.`nO site e o app atualizam em alguns minutos.$extra`nCOMMIT $commit"

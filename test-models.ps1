# Test Models - Clean Output
# OpenCode test for Arson project

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  🤖 Agent Test - Clean Output" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

function Test-OpenAI {
    param($baseURL, $apiKey, $model, $name)
    
    $headers = @{ "Authorization" = "Bearer $apiKey"; "Content-Type" = "application/json" }
    $body = @{
        model = $model
        messages = @(@{ role = "user"; content = "OK" })
        max_tokens = 5
        stream = $false
    } | ConvertTo-Json -Depth 4
    
    try {
        $resp = Invoke-RestMethod -Uri "$baseURL/chat/completions" -Method Post -Headers $headers -Body $body -TimeoutSec 30
        $content = $resp.choices[0].message.content.Trim()
        Write-Host "[✓] $name" -ForegroundColor Green -NoNewline
        Write-Host " (`$$($resp.usage?.total_tokens??0)` tokens)"
        return $true
    } catch {
        Write-Host "[✗] $name - $($_.Exception.Message)" -ForegroundColor Red
        return $false
    }
}

Write-Host "Testando modelos..." -ForegroundColor Yellow
Write-Host ""

# Ollama local
Test-OpenAI "http://127.0.0.1:11434/v1" "none" "qwen3:8b" "Ollama (qwen3:8b)"

# FreeLLMAPI - usando chave do seu config
Test-OpenAI "http://127.0.0.1:31415/v1" "freellmapi-4f0487097672b5a6758adce816d589dda9aa37e807aba6aa" "auto" "FreeLLMAPI (auto)"

# Big Pickle (OpenCode Zen) - endpoint público
try {
    $headers = @{ "Authorization" = "Bearer sk-opencode-zen-1"; "Content-Type" = "application/json" }
    $body = @{ model = "big-pickle"; messages = @(@{ role = "user"; content = "OK" }); stream = $false } | ConvertTo-Json -Depth 4
    $resp = Invoke-RestMethod -Uri "https://opencode.ai/zen/v1/chat/completions" -Method Post -Headers $headers -Body $body -TimeoutSec 30
    if ($resp.choices) {
        Write-Host "[✓] OpenCode Zen (big-pickle)" -ForegroundColor Green
    }
} catch { Write-Host "[✗] OpenCode Zen (big-pickle) - $($_.Exception.Message)" -ForegroundColor Red }

Write-Host ""
Write-Host "Próximos passos:" -ForegroundColor Yellow
Write-Host "  /models - Escolher modelo no OpenCode" -ForegroundColor Gray
Write-Host "  /compact - Limpar histórico antigo" -ForegroundColor Gray
Write-Host "  /clear - Limpar contexto atual" -ForegroundColor Gray
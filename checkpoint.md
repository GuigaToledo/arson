# Check-in do Agente - Arson Project

---

## Estado Atual (Active)

> Usuário: "ollama é lento vamos de big pickle" - redefiniu para Big Pickle

**Resposta**: 
- ✓ **Big Pickle agora é modelo padrão** (`opencode/big-pickle`)
- ✓ **Small model** também apontado para Big Pickle (evita alternância lenta entre modelos)
- ✅ Ollama continua disponível em `/models` caso precise

---

## Progresso (Work State)

### ✅ Concluído
1. Diagnóstico do Big Pickle como modelo OpenCode Zen - funcionando
2. Limpeza do fallback `providers.unified` - removido
3. Verificação de FreeLLMAPI - testado e respondendo
4. Instalação do modelo `qwen3:8b` no Ollama - concluído
5. Configuração de 5 providers separados: opencode, anthropic, freellmapi, ollama, xai (placeholder)
6. **Redefinição para Big Pickle** - agora padrão

### 🔄 Ativo
Ajustando organização visual e otimizando para velocidade.

### ❌ Bloqueado
- Grok/xAI: precisa da chave API ou usar CLI login do Grok (não API key)

## Decisões
- Mantido fallback removido - "bugaram tudo" conforme feedback
- Modelos configurados separados sem gateway unificado
- **Prioridade Big Pickle** - mais rápido que Ollama local
- Ollama mantido como opção alternativa (`qwen3:8b`)

## Próximos passos (Next Move)
1. Organizar visualmente informações de progresso
2. Continuar com tarefas do Arson usando o fluxo estabelecido

## Modelos Disponíveis (rápido para acessar)

| Modelo | Provider | Uso | Velocidade |
|--------|----------|-----|------------|
| `opencode/big-pickle` | OpenCode Zen | 🎯 **Padrão** | ⚡ Rápido |
| `anthropic/claude-sonnet-4-5` | Anthropic API | 💰 (custo API) | ⚡ Rápido |
| `freellmapi/auto` | FreeLLMAPI | 🆓 Roteador | ⚡ Rápido |
| `ollama/qwen3:8b` | Ollama local | 🆓 Local | 🐌 Mais lento |

**Dica**: Digite `/models` no OpenCode para alternar manualmente.
# AGENTS.md — Arson (modo equipe)

## Projeto
- MMORPG web (só Windows; raiz = site de download; `godot/` = projeto Godot 4; `servidor-jogo/` = servidor; `3d/` = versão antiga congelada).
- Leia `README.md` antes de mudanças grandes. Não reabra/refatore a versão 3D antiga sem pedido.

## Estado Atual (Active)

> Usuário: "nao gosto como o opencode organiza as informações po que joga muita informação na tela e tenho que ficar dando scroll o tempo todo para ler qual etapa está no final sao coisas nao tao relevantes no processo" - 12/12/2026

**Resposta**: Estrutura reorganizada em camadas claras:
- `Active` - estado atual (destaque)
- `Work State` - progresso concreto
- `Decisions` - decisões tomadas
- `Next Move` - próximos passos
- `Completed` - o que já foi feito
- `Blocked` - pontos que precisam de sua ação

## Progresso (Work State)

### Concluído
1. Diagnóstico do Big Pickle como modelo OpenCode Zen - funcionando
2. Limpeza do fallback `providers.unified` - removido
3. Verificação de FreeLLMAPI - testado e respondendo
4. Instalação do modelo `qwen3:8b` no Ollama - concluído
5. Configuração de 5 providers separados: opencode, anthropic, freellmapi, ollama, xai (placeholder)

### Ativo
Ajustando organização visual para maior clareza e foco.

### Bloqueado
- Grok/xAI: precisa da chave API ou usar CLI login do Grok (não API key)

## Decisões
- Mantido fallback removido - "bugaram tudo" conforme feedback
- Modelos configurados separados sem gateway unificado
- Priorização de modelos gratuitos locais (Ollama, FreeLLMAPI)

## Próximos passos (Next Move)
1. Organizar visualmente informações de progresso
2. Continuar com tarefas do Arson usando o fluxo estabelecido

## Time (usar em conjunto)
- **explore (subagente)**: localizar arquivos, fluxos e referências rápido (use primeiro para mapear impacto).
- **general (subagente)**: tarefas paralelas independentes (ex.: checar servidor e scripts Godot ao mesmo tempo). Não usar para edições no mesmo arquivo.
- **skill `code-verify`**: OBRIGATÓRIA antes de aplicar/commitar código gerado por IA. Provar com execução (check/run/test); sem evidência = UNVERIFIED.
- **skill `grok`**: segunda opinião/review ou dividir subtarefas isoladas via `~/.claude/skills/grok/grok-task.ps1` (Grok só por login/assinatura; nunca API key). Revisar antes de aplicar patch.
- **skill `opencode`**: dúvidas/config do OpenCode.
- **skills de documento (docx/pdf/xlsx/pptx/docs)**: só quando o entregável for esse formato.

## Fluxo de trabalho (Arson)
1. **Mapear**: explore identifica arquivos-alvo e dependências (Godot: `godot/scripts/`, `godot/data/`; site: `godot/web/`; servidor: `servidor-jogo/`).
2. **Planejar**: separar trabalho por arquivo/módulo. Mudanças independentes podem ir em paralelo (general/grok -Isolated em repo git); núcleo compartilhado fica com um agente só.
3. **Implementar**: mudanças pequenas e consistentes com o estilo existente. Não mexer em assets grandes/binários sem necessidade.
4. **Verificar (obrigatório para código)**: carregar `code-verify` e executar checks/testes reais. Para Godot, preferir testes/execução headless; nunca abrir janela/GUI.
5. **Integrar**: revisar diffs, resolver conflitos, rodar verificação final e só então concluir.

## Regras
- **Padrão gráfico dos monstros**: seguir `docs/padrao-grafico-monstros.md` (aprovado pelo dono em 28/12/2026). O monstro no jogo tem que ficar igual ao desenho, com desenho próprio das costas; comparar lado a lado antes de publicar e não deixar a qualidade cair.
- Não inventar resultados de teste; mostrar comando e evidência.
- Não usar/clicar em fluxos pagos/assinaturas/trials (regra do usuário).
- Não reverter mudanças do usuário sem pedir.
- Segredos/chaves nunca vão para commit.
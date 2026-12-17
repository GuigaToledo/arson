# Log de trabalho (OpenCode e Claude)
> Acrescente entradas no fim. Nunca apague. Formato em `docs/opencode-continuar.md`.

## 2026-12-17 — Claude Code (Sonnet 5.5) — resumo até aqui (nada feito pelo OpenCode ainda)
- Frente B (Grande Sábio): Fase 1 publicada (c2f4073); análise 1x por tipo e painel menor (ccf1a18). Fases 2 a 6: NÃO iniciadas.
- Frente A (Grimório): etapas 1 a 5 publicadas (8030434, a5c15e8, ccf1a18/6449dc9, f3b2d95). Etapas 6 a 9: NÃO iniciadas.
- Verificado: carga headless do projeto sem SCRIPT ERROR; `--teste-primordial` PRIM OK (reescrito para a regra por pilar); `--teste-gm` GM OK; `--teste-autoluz` falha só em "ascensao" (antiga).
- NÃO verificado: nada foi visto na tela; a progressão real (subir nível de elemento jogando), o painel do Grande Sábio e o HUD espiral nunca foram abertos em janela. `--teste-magias` não imprime OK/FALHOU (só checei ausência de erro).
- Pontos para o Claude revisar depois: (1) `elem_level`/`nivel_el` e a regra antiga como ponto de partida; (2) `prim_liberada` (central/Cataclismo contam as primordiais por pilar mesmo sem a magia existir); (3) `FUS_REQ[5]=31` e o escudo fundido bloqueado (`fus:3`); (4) texto "NOVO ELEMENTO" agora vem de `_ganho_el`.
- Commit: f3b2d95

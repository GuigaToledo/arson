# Andamento da noite de 24/12/2026 (para retomar se parar no meio)

**Para continuar, basta dizer:** "continue o andamento da noite". As ordens completas estão em `docs/ordens-dono-2026-12-24.md`.
Regras: sem perguntas, sem prévias, testar, publicar em levas, nada que gere custo.

## Onde estou agora

Primordiais 277 a 332 (etapa 5). Regras em `game/necro_golpes3.gd`, desenho em `world/necro_magias3_fx.gd`, peças em `ferramentas/sprites3d/necro_pecas2.py`.

## Etapas

- [x] 0. v0.26.59 publicada (magias 40 a 68, mira dos chefes).
- [x] 1. (cancelada) O dono mandou medir o dano só no fim (etapa 8), com todos os combos.
- [x] 2. Peças 3D infernais (Blender).
- [x] 3. Magias 72, 76, 80, 84, 88, 92, 96 — v0.26.60.
- [x] 4. Magias 100, 104, 108, 112, 116, 120 — v0.26.61.
- [ ] 5. Primordiais 277, 291, 305, 318, 332: idem.
- [ ] 6. Montaria dragão esqueleto (mesmo nível da magia de voar do Arcanista: 359).
- [ ] 7. Primordiais 345 (Julgamento, trocou de lugar com a montaria), 373, 386: idem.
- [ ] 8. Medir os combos com todas as magias e invocações fortes contra o chefe final (`omega_o_fim`) e ajustar os números para chegar perto do Arcanista. Ferramenta pronta: `--teste-dano --voc=necromancer --nivel=500` (`scripts/world/teste_dano.gd`). Primeira medida sem equipamento: Arcanista 500 = 8,4 milhões por segundo.
- [ ] 9. Ordens do documento: itens por classe a cada 25 níveis e wiki; Grande Sábio; fazendas; menus; abertura.

## Decisões tomadas sozinho

- Montaria no 359 (o mesmo nível de Voar do Arcanista) e Julgamento das Almas no 345: os dois trocaram de lugar.

## Diário

- 24/12, início: v0.26.59 no ar; ordens copiadas do documento; começou a medição de dano.
- 24/12, manhã: v0.26.60 com as magias 72 a 96. Quadros por segundo em tela cheia: 47 a 94 (parado: 103).
- 24/12, manhã: o instalador da v0.26.60 falhou no GitHub (o Godot 4.4 dele não aceita somar listas em constante). Corrigido na v0.26.61, que traz as magias 72 a 120. Antes de publicar, rodar os testes também no 4.4.1 de `E:\\Claude Jobs\\godot`.

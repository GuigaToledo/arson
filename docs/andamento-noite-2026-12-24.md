# Andamento da noite de 24/12/2026 (para retomar se parar no meio)

**Para continuar, basta dizer:** "continue o andamento da noite". As ordens completas estão em `docs/ordens-dono-2026-12-24.md`.
Regras: sem perguntas, sem prévias, testar, publicar em levas, nada que gere custo.

## Onde estou agora

Medir os combos e ajustar o dano do Necromancer (etapa 8).

## Etapas

- [x] 0. v0.26.59 publicada (magias 40 a 68, mira dos chefes).
- [x] 1. (cancelada) O dono mandou medir o dano só no fim (etapa 8), com todos os combos.
- [x] 2. Peças 3D infernais (Blender).
- [x] 3. Magias 72, 76, 80, 84, 88, 92, 96 — v0.26.60.
- [x] 4. Magias 100, 104, 108, 112, 116, 120 — v0.26.61.
- [x] 5. Primordiais 277, 291, 305, 318, 332 — v0.26.62.
- [x] 6. Montaria dragão esqueleto (mesmo nível da magia de voar do Arcanista: 359) — v0.26.63.
- [x] 7. Primordiais 345 (Julgamento, trocou de lugar com a montaria), 373, 386 — v0.26.63.
- [ ] 8. Medir os combos com todas as magias e invocações fortes contra o chefe final (`omega_o_fim`) e ajustar os números para chegar perto do Arcanista. Ferramenta pronta: `--teste-dano --voc=necromancer --nivel=500` (`scripts/world/teste_dano.gd`). Primeira medida sem equipamento: Arcanista 500 = 8,4 milhões por segundo.
- [ ] 9. Ordens do documento: itens por classe a cada 25 níveis e wiki; Grande Sábio; fazendas; menus; abertura.

## Decisões tomadas sozinho

- Montaria no 359 (o mesmo nível de Voar do Arcanista) e Julgamento das Almas no 345: os dois trocaram de lugar.

## Diário

- 24/12, início: v0.26.59 no ar; ordens copiadas do documento; começou a medição de dano.
- 24/12, manhã: v0.26.60 com as magias 72 a 96. Quadros por segundo em tela cheia: 47 a 94 (parado: 103).
- 24/12, manhã: o instalador da v0.26.60 falhou no GitHub (o Godot 4.4 dele não aceita somar listas em constante). Corrigido na v0.26.61, que traz as magias 72 a 120. Antes de publicar, rodar os testes também no 4.4.1 de `E:\\Claude Jobs\\godot`.
- 24/12, manhã: v0.26.62 com as primordiais 277 a 332 (regras em `game/necro_prim.gd`, desenho em `world/necro_prim_fx.gd`, teste em `world/teste_necro5.gd`). Faltam 345 Julgamento, 359 dragão, 373 Fusão e 386 Trono; as folhas 3D já estão renderizadas.
- 24/12: v0.26.63 com Julgamento, dragão montado (`world/dragao_voador.gd`), Fusão (`game/colosso.gd`) e Trono (regras em `game/necro_prim.gd`, desenho em `world/necro_prim2_fx.gd`, teste em `world/teste_necro6.gd`). Todas as magias do Necromancer existem; o colosso ainda não aparece para o amigo no jogo em rede.

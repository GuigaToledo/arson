# Cálculo da diferença de nível (curva contínua) — Arson

Estado: **no jogo desde a v0.19.155** (`Rules.nivel_dano_recebido`, `nivel_dano_causado`, `nivel_xp`). Substitui o degrau antigo de `rules.gd` (diferença ≥ 5 → dano x2,
XP x1,5; ≥ 10 → dano x5, XP x2). Tabela completa de −60 a +100 em `curva_diferenca_de_nivel.csv`.

## Funções (d = nível do monstro − nível do jogador)
- **Dano recebido** `f_in(d)`: para d ≤ 0, `max(0,5; 1 + 0,02 d)`; para d > 0, `min(4; 1 + 0,07 × d^1,1)`.
- **Dano causado pelo jogador** `f_out(d)`: 1 para d ≤ 0; para d > 0, `max(0,25; 1 / (1 + 0,035 d))` (monstro muito acima resiste mais).
- **XP** `f_xp(d)`: 0 para d < −30; sobe linear de 0 a 1 entre −30 e −10; 1 até +4; bônus pequeno até **1,24** em +10 e depois
  **cai** 0,06 por nível até o piso de 0,4 (acima de +10 o XP bônus some: não compensa caçar o que não se vence).

Parâmetros expostos: a_in=0,07, b_in=1,1, teto_in=4; c_out=0,035, piso_out=0,25; xp_cinza=−30, xp_cheio=−10, xp_pico_d=10, xp_pico=1,24,
queda=0,06, piso_xp=0,4.

## Tabela
| Dif. (monstro − jogador) | Dano recebido (x) | Dano causado (x) | XP (x) | Cor/aviso | Antes: dano / XP |
|---|---|---|---|---|---|
| -40 | 0.50 | 1.00 | 0.00 | cinza (sem XP) | 1 / 1 |
| -30 | 0.50 | 1.00 | 0.00 | cinza (sem XP) | 1 / 1 |
| -20 | 0.60 | 1.00 | 0.50 | verde claro | 1 / 1 |
| -10 | 0.80 | 1.00 | 1.00 | verde | 1 / 1 |
| -5 | 0.90 | 1.00 | 1.00 | verde | 1 / 1 |
| 0 | 1.00 | 1.00 | 1.00 | verde | 1 / 1 |
| 2 | 1.15 | 0.93 | 1.00 | verde | 1 / 1 |
| 4 | 1.32 | 0.88 | 1.00 | verde | 1 / 1 |
| 5 | 1.41 | 0.85 | 1.04 | amarelo | 2 / 1.5 |
| 7 | 1.60 | 0.80 | 1.12 | amarelo | 2 / 1.5 |
| 9 | 1.78 | 0.76 | 1.20 | amarelo | 2 / 1.5 |
| 10 | 1.88 | 0.74 | 1.24 | laranja | 5 / 2 |
| 12 | 2.08 | 0.70 | 1.12 | laranja | 5 / 2 |
| 15 | 2.38 | 0.66 | 0.94 | laranja | 5 / 2 |
| 20 | 2.89 | 0.59 | 0.64 | vermelho | 5 / 2 |
| 30 | 3.95 | 0.49 | 0.40 | vermelho | 5 / 2 |
| 50 | 4.00 | 0.36 | 0.40 | caveira (inviável) | 5 / 2 |
| 100 | 4.00 | 0.25 | 0.40 | caveira (inviável) | 5 / 2 |

## Por que contínua
- Não há mais "penhasco" em +5 e +10: cada nível a mais soma dano de forma suave.
- O bônus máximo de XP (+24%) fica em +10 e depois diminui: o jogador não ganha mais caçando monstros que não vence.
- Monstros muito abaixo (−10 ou menos) rendem cada vez menos XP e somem do XP em −30, reduzindo a exploração de monstros fracos
  (ver economia).
- A curva de dano causado impede que um personagem muito abaixo derrube um monstro muito acima só com dano alto de magia: o
  cenário de regressão (nível 110, ML 150 contra monstro 250) fica com dano ×0.25 e o monstro dá ×4.00 (+140 níveis).

## Pontos a decidir pelo desenvolvedor
- Teto do dano recebido (4) e piso do dano causado (0,25): mais alto = mais hardcore.
- Se a viabilidade também depende da cor/aviso mostrada (hoje 3 cores) — sugerido 6 faixas acima.
- Migração: não afeta saves (só regras de combate).

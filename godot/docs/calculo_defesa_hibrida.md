# Cálculo da defesa híbrida (nível 1 a 500) — Arson

Estado: **no jogo desde a v0.19.155** (`data/balanceamento.json`, `scripts/game/balanceamento.gd`). Valores gerados por
script a partir das fórmulas confirmadas em `docs/auditoria_balanceamento.md` (jogador solo, classe padrão,
conjunto do próprio nível, golpe médio = ataque do monstro × 0,875). Defesa do equipamento total = 1,17 × (14 + 0,8 L)
(soma das frações DEFESA de `item_curva.gd`); vida do jogador = 100 + 10(L−1) + 1,10 × (30 + 6L).

## Problema do modelo atual
`n / (1 + 0,04 × Defesa)` não tem teto, e depois vem `− 0,6 × defesa do equipamento` (subtração fixa) e a divisão
pela defesa da classe. Com Defesa = nível, o golpe do mesmo nível cai ao mínimo de 1 em todos os níveis.

## Modelo híbrido proposto
Entrada: `raw` = dano do golpe do monstro já sorteado, vezes a curva de diferença de nível (ver
`calculo_diferenca_de_nivel.md`).

1. **Pontos de defesa do jogador** `A = defesa_equip + kA × nível_da_habilidade_Defesa`
2. **Constante de referência do atacante** `K = kK × defesa_equip_de_referência(nível do monstro)`, em que a defesa de
   referência é `1,17 × (14 + 0,8 × nível_do_monstro)`. Monstro mais forte torna a mesma defesa menos eficaz.
3. **Parte proporcional** `m = min(m_max, A / (A + K))`; o golpe vira `raw × (1 − m)`.
4. **Parte fixa pequena** subtrai `kFlat × defesa_equip` (só do equipamento; a habilidade não entra).
5. **Piso**: o golpe nunca fica abaixo de `piso × raw` (e nunca abaixo de 1). Isso mantém todo golpe perigoso.
6. Depois disso valem escudo, buff (×0,8) e divisão pela defesa da classe, como hoje (a classe padrão vale 1,0).

### Parâmetros escolhidos (todos expostos em arquivo de dados na implementação futura)
| Parâmetro | Valor | Efeito |
|---|---|---|
| kA | 1.5 | cada nível de Defesa vale 1.5 pontos de defesa |
| kK | 3.5 | com equipamento do nível do monstro e Defesa 0, a parte proporcional mitiga ≈ 22% |
| m_max | 0.7 | teto de mitigação proporcional (70%) |
| kFlat | 0.1 | parte fixa = 10% da defesa do equipamento |
| piso | 0.1 | 10% do golpe sempre passa |

## Resultado: monstro do mesmo nível
| Nível | Vida | Golpe médio (mesmo nível) | Atual: Defesa=nível | Atual: Defesa 0 | Híbrido: Defesa=nível | Híbrido: Defesa 0 | Redução total híbrido (Def=nível / Def 0) | Golpes p/ morrer: atual / híbrido (Def=nível) |
|---|---|---|---|---|---|---|---|---|
| 1 | 140 | 7 | 1 | 1 | 4 | 4 | 44% / 44% | 140 / 35 |
| 10 | 289 | 16 | 1 | 1 | 8 | 10 | 49% / 37% | 289 / 37 |
| 30 | 621 | 35 | 1 | 9 | 18 | 23 | 49% / 34% | 621 / 35 |
| 50 | 953 | 54 | 1 | 17 | 27 | 36 | 50% / 34% | 953 / 36 |
| 80 | 1451 | 83 | 1 | 29 | 41 | 56 | 51% / 33% | 1451 / 36 |
| 110 | 1949 | 112 | 1 | 41 | 55 | 75 | 51% / 33% | 1949 / 36 |
| 150 | 2613 | 151 | 1 | 57 | 73 | 101 | 51% / 33% | 2613 / 36 |
| 200 | 3443 | 199 | 1 | 77 | 96 | 134 | 52% / 33% | 3443 / 36 |
| 250 | 4273 | 247 | 1 | 97 | 119 | 167 | 52% / 32% | 4273 / 36 |
| 350 | 5933 | 343 | 1 | 137 | 165 | 232 | 52% / 32% | 5933 / 36 |
| 500 | 8423 | 487 | 1 | 197 | 234 | 331 | 52% / 32% | 8423 / 36 |

Leitura: com equipamento do nível e Defesa = nível, o híbrido reduz o golpe do mesmo nível em cerca de 50%; com Defesa 0, em cerca de 30%.
Quem investe em Defesa sobrevive bem mais, mas **nunca fica invulnerável** (piso de 10% do golpe). Todos os parâmetros podem ser trocados sem mexer no código depois da implementação.

## Resultado: monstro acima do nível (junto da curva de diferença de nível)
| Jogador | Monstro | Atual (x1/x2/x5, Defesa=nível): dano por golpe | Híbrido + curva: dano por golpe | Golpes p/ morrer: atual / híbrido |
|---|---|---|---|---|
| 110 | 110 | 1 | 55 | 1949 / 36 |
| 110 | 120 | 42 | 128 | 47 / 16 |
| 110 | 140 | 59 | 347 | 34 / 6 |
| 110 | 180 | 95 | 487 | 21 / 5 |
| 110 | 250 | 157 | 733 | 13 / 3 |
| 250 | 250 | 1 | 119 | 4273 / 36 |
| 250 | 300 | 1 | 712 | 4273 / 7 |
| 250 | 400 | 28 | 1049 | 153 / 5 |
| 500 | 500 | 1 | 234 | 8423 / 36 |
| 500 | 550 | 1 | 1239 | 8423 / 7 |

Leitura: o golpe de um monstro muito acima do nível dói de verdade (a curva sobe de forma contínua até x4), e a
defesa ajuda sem anular. Os números dependem do ataque base do monstro; no continente o ataque ainda é multiplicado
por `1 + max(0, l−10)/110` (não incluído aqui).

## Riscos e pontos a validar no jogo (com o Laboratório do Game Master)
- Defesa do equipamento e Defesa da habilidade pesam de modo diferente: ajustar kA depois de medir o ritmo real de subida da habilidade (`30 × l^1,5`, Defesa `10 × l^1,5`).
- Armas de dano percentual (Gênese, Dízimo) e dano de status ignoram esta fórmula hoje; decidir se passam por ela.
- O escudo (`shield_hp`) absorve depois da mitigação; manter assim.
- Migração: a fórmula nova só muda o dano recebido; não mexe em saves.

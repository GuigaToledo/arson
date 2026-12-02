# Auditoria de balanceamento — Arson (fase 0 e 1, 02/12/2026)

Estado: **somente diagnóstico**. Nenhuma fórmula do jogo foi alterada. Os números abaixo vêm das fórmulas
lidas no código (arquivos citados) aplicadas por um script de planilha; não foram medidos dentro do jogo.
Arquivos gerados: `progressao_nivel_1_800.csv` (projeção com as fórmulas atuais, 1 a 800) e
`balanceamento_monstros.csv` (93 monstros: valores atuais x o que a curva do nível prevê).

## Fórmulas confirmadas no código

| Item | Fórmula | Arquivo |
|---|---|---|
| XP acumulado para o nível L | `120 * (L-1)^2,5` | `scripts/game/rules.gd` `xp_to_reach` |
| Vida do monstro de nível l | `30 + 22l + 1,1l²` | `rules.gd` `mon_hp` |
| Ataque do monstro | `7 + 1,1l`; no continente `× (1 + max(0, l-10)/110)` | `rules.gd` `mon_atk`, `zona_atk` |
| XP do monstro | `10 + 4l + 0,6l²`; `/ (1 + max(0, l-90)/320)` | `rules.gd` `mon_xp`, `zona_xp` |
| Defesa do monstro ao mudar de nível | `nível × clamp(def/nível_base, 0,08, 0,28)` | `scripts/game/monster.gd` `em_nivel` |
| Dano de um golpe | `max(1, round(poder × U(0,75; 1,0) − defesa))` | `rules.gd` `roll` |
| Diferença de nível monstro−jogador | 5 a 9: dano ×2, XP ×1,5; 10 ou mais: dano ×5, XP ×2 | `rules.gd` `danger*` |
| Dano recebido pelo jogador | `n / (1 + 0,04 × nível_da_habilidade_Defesa)` (× 0,8 com buff), depois `− 0,6 × defesa_do_equipamento`, depois `/ defesa_da_classe`, mínimo 1 em cada passo | `scripts/character/player.gd` `take_damage` |
| Vida / mana do jogador | `100 + 10(L−1) + equip` / `100 + 15(L−1) + equip`; regeneração de mana 4/s, de vida 1/s | `scripts/game/ajustes.gd` (padrões da classe) |
| Poder de magia | `(base + perL × ML) × (1 + 0,02 ML) × multiplicadores` | `player.gd` `spell_power` |
| Habilidades (pontos para subir) | `30 × l^1,5` (Defesa `10 × l^1,5`) | `rules.gd` `skill_need` |
| Equipamento nível L | defesa `14 + 0,8L`, vida `30 + 6L`, mana `30 + 4L`, magia `12 + 0,5L`, arma `10 + 1,2L`, elemento `4 + 0,2L` | `scripts/equipment/item_curva.gd` |

Confirmação de nomes citados na especificação: `rules.gd`, `player.gd`, `spells.gd`, `spellbook.gd`,
`primordiais.gd`, `item_curva.gd`, `item_series.gd`, `ranking.gd`, `aneis.gd`, `amuletos.gd`, `monstros.json`,
`niveis_zonas.json`, `quests.json`, `mochilas.json`, `saque.json`, `loot.gd`, `lojas.gd`, `comida.gd`,
`ajustes.gd` existem. **`boss_golpes.gd` e `boss_phases.gd` existem em `scripts/game/`.** O comando de teste
`--teste-ficha` existe (`island.gd`), assim como `--teste-melhores`, `--teste-npc` e `--teste-primordial`.

## Achados (com números)

Premissas do script: jogador solo de classe padrão, equipado com o conjunto do próprio nível, ML = nível,
magia de alvo único (tier 1) em sequência, monstro com defesa média `0,15 × nível`, ataque do monstro a cada
1,5 s. **Essas premissas subestimam o dano real do jogador** (não entram o nível elemental, bônus de
equipamento, combos, melhorias, summons nem buffs): o relato do desenvolvedor é que um personagem 110 com ML 150
derruba um monstro 250 em 2 a 3 s, enquanto o script dá ~31 s só com a magia básica. A direção do problema
está confirmada; o valor exato precisa ser medido no jogo com o simulador (fase 12 do plano).

1. **Defesa vira "invulnerabilidade" com a habilidade Defesa.** Com a habilidade Defesa no mesmo nível do
   personagem, o golpe de um monstro do mesmo nível cai para o **mínimo de 1 de dano** em todos os níveis testados
   (1, 10, 30, 50, 110, 250, 500, 800). Causa: divisão `1 + 0,04 × Defesa` sem limite + subtração fixa de 60% da
   defesa do equipamento + divisão pela defesa da classe. Sem a habilidade (Defesa 0), o mesmo monstro mata em
   17 s no nível 110 e em 3 s no 800.
2. **A única ameaça passa a ser o multiplicador x5 por diferença de nível.** Com Defesa = nível, um monstro 110
   níveis acima (250 contra 110) ainda dá 760 de dano por golpe contra 1.949 de vida: o jogador morre em ~4 s, e
   fica em ~11 s com 30 níveis de diferença e ~16 s com 10. Entre +5 e +9 níveis o dano (x2) é quase irrelevante.
   O degrau x1 → x2 → x5 é descontínuo (nível +4: dano 1; nível +10: dano ×5).
3. **Dano do jogador e vida do monstro andam juntos, o perigo não.** Tempo para matar um monstro do mesmo nível
   fica estável entre 7 e 14 s do nível 30 ao 800. O tempo para morrer sem defesa cai de 209 s (nível 1) para 3 s
   (nível 800): o ataque do monstro cresce quase com o quadrado do nível (`zona_atk`), a vida do jogador cresce
   linear (10/nível + equipamento).
4. **Mana nunca limita.** Em todos os níveis testados a mana dura de 78 s a 1.738 s de magia contínua sem
   regeneração extra; a regeneração base (4/s) quase cobre o gasto de 13,3/s da magia tier 1. Não há escolha de
   recursos.
5. **Extrapolação para 800: o ritmo de XP fica plano.** XP acumulado no 800 ≈ 2,17 bilhões (6,8 milhões por nível); o XP médio por monstro sobe junto, então o número de monstros para subir um nível fica quase constante (47 no nível 110 e 250; 57 no 800, coluna `Monstros_para_subir` do CSV). Ou seja: a curva atual não cria um "grind" crescente; quem sobe de nível rápido ou devagar depende só da velocidade de matar (item 3), e como o tempo para matar é estável (7 a 14 s) o jogador leva ~10 min por nível em qualquer faixa. Isso precisa ser revisto junto com as metas de tempo por faixa (fase 4 do plano).
6. **Itens de nível maior sempre vencem.** `item_curva.gd` dá atributos estritamente crescentes com o nível;
   somado ao "Equipar melhores" por maior nível, atributos especiais (elemento, velocidade) deixam de entrar na
   escolha.
7. **Magias percentuais.** Gênese (10%/s por 5 s) e Dízimo (5%/s) são limitadas só pelo tempo; contra chefes
   precisam de teto por categoria (`monstros.json` tem o campo `chefe`). Ruptura Temporal dobra o dano a cada
   passo na lava. Ainda **não** foram medidas dentro do jogo.

## Monstros (93, em `balanceamento_monstros.csv`)

Cada linha traz os valores atuais, o que a curva do nível prevê (vida, ataque, XP) e a razão entre os dois. A
coluna `Observacao` marca os que saem de 0,5x–2,5x da curva de vida, 0,5x–1,6x de ataque ou 0,4x–2,5x de XP. As
colunas de valores **recomendados** ainda não foram preenchidas: dependem da escolha do modelo de combate
(abaixo). Categorias hoje: boneco, comum, chefe e dragão (derivadas de `chefe` e `body`); elite, mini-chefe e
monstro forte não existem como campo e precisam ser definidos.

## Decisões que preciso do desenvolvedor antes de alterar o jogo

1. **Defesa:** preferir (a) mitigação proporcional com teto (por exemplo `d/(d+K)` com K crescente por nível,
   máximo 75%), (b) híbrido (subtração menor + proporção) ou (c) manter a subtração e limitar a divisão da
   habilidade Defesa. O script de simulação (fase 12) compara os três antes de implementar.
2. **Diferença de nível:** trocar o degrau x2/x5 por uma curva contínua (por exemplo `1 + a × max(0, d)^b`, com
   teto) e reduzir o bônus de XP por monstro superior para o jogador não se incentivar a caçar o que não vence.
3. **Teto 800:** estender as 25 séries/mochilas/zonas do 250 para 800 (≈ 80 conjuntos, um a cada 10 níveis) ou
   usar degraus maiores depois do 250.
4. **Migração de saves:** o XP é absoluto. Uma nova curva exige conversão por nível+fração (modelo de
   `convert_xp_v1`) com backup e versão de migração.

## Próximos passos (nenhum feito ainda)

simulador headless de combate com sementes fixas (fase 12), cenário de regressão 110 ML150 × monstro 250,
categorias elite/mini-chefe, tabelas de magias, equipamentos, conjuntos, anéis/amuletos e economia, arquivo
central `scripts/game/balanceamento.gd`, migração de saves e testes.

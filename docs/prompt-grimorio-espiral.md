# Prompt: Grimório dos Cinco Pilares (sistema de magias + HUD em espiral)

> Como usar: abra o projeto Arson no VS Code, abra o chat do Claude Code e cole **tudo abaixo da linha**.
> Referência visual e de regras do desenho: `docs/hud-magias-espiral.html` (abrir no navegador; clique nas runas, use os botões de nível e "Falar com o rei").

---

## Objetivo

Reformular o sistema de magias do Arson e criar o HUD "Grimório dos Cinco Pilares": cinco árvores de magia em espiral que convergem para o Cataclismo Primordial no centro. O personagem passa a ser só **"Mago"** (classe única, novas classes virão depois), pode seguir **qualquer elemento** e cada elemento tem seu **próprio nível mágico**, que só sobe usando magias daquele elemento.

## Como trabalhar

1. Leia `AGENTS.md`, `README.md`, `docs/magias.md` e abra `docs/hud-magias-espiral.html` antes de qualquer mudança.
2. **Etapa 1, só levantamento, sem editar nada.** Mapeie tudo que depende do modelo atual (2 elementos por classe, nível mágico único `magia`) e me entregue um relatório com: arquivos afetados agrupados (dados de magias, regras de nível, summon, primordiais, HUD, itens, editor, salvamento, balanceamento), o que muda em cada grupo, risco (baixo, médio, alto), dependências e uma ordem de implementação em etapas pequenas e testáveis. Todas as decisões de design abaixo estão fechadas: confirme só se o código atual contradiz alguma. **Pare e espere minha aprovação.**
3. Depois, implemente por etapas, verificando cada uma com a skill `code-verify` (executar de verdade; para Godot, só execução headless, nunca abrir janela/GUI).
4. Não invente resultados de teste. Não mexa em `3d/`. Não reverta mudanças minhas. Segredos nunca vão para commit.
5. Todo número novo (dano, mana, recarga, níveis de liberação) é estimativa: marque como "a validar no balanceamento".

## Estado atual do código (já verificado)

- `godot/scripts/game/spellbook.gd`: 8 elementos (fogo, lava, água, gelo, vento, raio, terra, natureza) com 6 magias cada, mais a Luz com 8. `CLASS_ELEMENTS` fixa 2 elementos por classe. Tem também `FUSOES` (escudo fundido, mistura 7 e 8) e `SUMMON_FUSION`.
- `godot/scripts/game/primordiais.gd`: 10 primordiais por classe, liberadas por nível mágico 61 a 106 (`NIVEIS`, `ORDEM`, `CLASSE`, `LUZ`, `DADOS`).
- `godot/scripts/character/player_p2.gd`: `elem_level`, `magic_level`, `skill_gain` (hoje há um único nível `magia`; o segundo elemento desperta no 31), `spell_req`, `_announce_spells`.
- `godot/scripts/character/player_p1.gd`: `STEP = 5`, `FUS_REQ`, `BARRA`.
- Outros pontos prováveis: `game/spells.gd`, `game/prim_ctl*.gd`, `game/summon_p1.gd`, `ui/hud_p1.gd`, `equipment/item_series.gd`, `equipment/ranking.gd`, `godot/editor/*`, `godot/docs/balanceamento_magias.csv`.
- Atenção: `godot/docs/balanceamento_magias.csv` tem erros e nomes divergentes do código. A fonte da verdade são `spellbook.gd` e `primordiais.gd`.

## Decisões fechadas

### Pilares e evolução
- 5 pilares: **Fogo, Água, Vento, Natureza, Luz**.
- Evolução dos 4 elementais: Fogo → Lava, Água → Gelo, Vento → Raio, Natureza → Terra. A Luz não evolui.
- Cada elemento tem nível próprio e **só sobe usando magia daquele elemento**. O mago pode começar com a magia base de qualquer pilar. **Sem limite** de pilares ativos.
- A evolução desperta quando a base chega ao **nível 31** e começa do **nível 1 próprio**, como hoje.

### Ordem de cada espiral (da borda para o centro)
1. 6 magias do elemento base.
2. 6 magias do elemento evoluído (só nos 4 elementais).
3. **Mistura 7 e 8** (alvo único e área) entre os dois elementos do próprio pilar, ex. Cometa de Magma e Erupção (`FUSOES[...][1]` e `[2]`). Eram em `FUS_REQ` 26 e 30 do segundo elemento. A Luz não tem.
4. **Summon fundido**, o último da árvore: Fogo → Titã de Magma, Água → Colosso Glacial, Vento → Avatar da Tempestade, Natureza/Terra → Guardião Ancestral. Os dois summons separados continuam existindo e o jogador escolhe entre usar os 2 ou fundir. A Luz não tem summon fundido (a árvore dela termina nas 8 magias).
5. **3 primordiais do pilar**, uma por marco. Liberar o summon fundido (ou, na Luz, completar as 8 magias) **abre o caminho**, mas as primordiais só liberam depois de **falar com o rei** (promoção a Mago Primordial, nível 60). A promoção é **uma só para o personagem inteiro**, vale para todos os pilares. Marcos: nível da magia base do pilar em **71, 81, 91** (Luz: **76, 86, 96**), como hoje.
6. **1 magia central do pilar**, que abre quando as 3 primordiais dele estão liberadas.
7. No centro de todos os pilares: **Cataclismo Primordial**, a magia mais forte, que abre quando as 5 centrais estão liberadas.

### Removido
- O **escudo fundido** (`FUSOES[...][0]`, `FUS_REQ[3]` e tudo que depender dele). O escudo mágico normal (magia 3 de cada elemento) continua.
- A escolha de classe por elemento (`CLASS_ELEMENTS`, parâmetro `classe` nos cálculos). Mantenha a estrutura extensível para classes futuras.

### Primordiais de cada pilar
| Pilar | Primordiais |
|---|---|
| Fogo | Marca da Ruína, Ruptura Temporal, Ascensão Primordial |
| Vento | Colapso Primordial, Caos Original, Aceleração Ancestral |
| Natureza / Terra | Singularidade, Lei da Matéria, Gênese |
| Água | Eco da Eternidade, Transposição, Dízimo da Morte |
| Luz | Refração Infinita, Domínio da Morte, Silêncio Absoluto |

### Magias centrais
| Pilar | Magia central |
|---|---|
| Fogo | **Lança Solar** (nova) |
| Água | Fenda Dimensional |
| Vento | Voar |
| Natureza / Terra | Escudo Primordial |
| Luz | **Renascimento Primordial** (nova) |
| Centro (as 5 centrais liberadas) | **Cataclismo Primordial** |

Mudança de organização: antes, Fenda, Escudo, Voar e Cataclismo eram primordiais comuns liberadas por nível (61, 66, 101, 106). Agora estão distribuídas como centrais.

### Duas magias novas (números a validar)
- **Lança Solar** (Fogo, linha): canaliza por 5 s um feixe solar que varre o campo à frente, atravessa os inimigos, ignora escudos e deixa o chão em chamas por mais 5 s. Mana 160, recarga 60 s, dano 60 + 10 por nível (abaixo do Cataclismo, que é 70 + 12).
- **Renascimento Primordial** (Luz, grupo): reanima todos os aliados caídos com 50% da vida, cura o grupo em 30% da vida máxima, remove debuffs e dá 3 s de invulnerabilidade a todos. Mana 200, recarga 180 s, cura 40 + 8 por nível.

### Itens, jogadores e balanceamento
- Os itens continuam por elemento, e agora é possível **misturar elementos em armas e armaduras** (cajado, livro, conjuntos). Ajuste `item_series.gd` e `ranking.gd`.
- **Resetar todos os personagens salvos** para o novo modelo. Isso apaga progresso: faça **backup completo dos salvamentos antes** e só execute o reset quando eu mandar, nunca como efeito colateral de outra etapa.
- Não se preocupe agora com o custo de dominar vários pilares. O dono do jogo faz o nerf quando achar necessário.

## O HUD (o que construir no Godot)

- Espiral de 5 braços convergindo para o centro, estilo místico com runas, como no protótipo.
- Cada runa mostra o estado (liberada ou bloqueada). Ao selecionar, mostra nome, tipo, descrição, requisito e, nas primordiais, mana e recarga.
- Nível e barra de XP por elemento (base e evolução separados). A evolução aparece "dormente" até despertar.
- Formas: círculo (ataque, controle, área, mistura), hexágono (escudo, magia 3), losango (invocação e summon fundido), círculo pontilhado (primordial), anel duplo no centro (Cataclismo).
- O braço acende conforme as magias são liberadas. O centro acende como "Convergência" quando o Cataclismo abre.
- Valores do protótipo ainda provisórios: mistura 7 e 8 pedem nível 26 e 30 do segundo elemento; o summon fundido pede nível 31 do segundo elemento.

## Entrega da Etapa 1
Relatório de levantamento (item 2 de "Como trabalhar") com a ordem de implementação proposta. Não edite nenhum arquivo do jogo nesta etapa.

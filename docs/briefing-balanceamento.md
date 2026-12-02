# Briefing de balanceamento — Arson (RPG 2.5D isométrico em Godot 4.4.1)

Repositório: https://github.com/GuigaToledo/arson (branch `main`). Todo o jogo está em `godot/`.
Os números abaixo foram tirados do código real (não de memória). Confira nos arquivos citados.

## O que eu preciso receber (5 entregas)

1. **Diagnóstico matemático das fórmulas atuais**: onde as curvas ficam desproporcionais (vida, dano, defesa, XP, ouro, tempo para matar, tempo para morrer) por faixa de nível.
2. **Tabela de balanceamento dos monstros existentes** (`godot/data/monstros.json`, 93 tipos): para cada um, nível-alvo, vida, ataque, defesa, XP, ouro, velocidade, mira (`aggro`), alcance, e o que mudar. Em CSV ou tabela markdown.
3. **Curva de progressão do nível 1 ao 800** (hoje o teto prático é o 250): XP por nível, tempo esperado por nível, vida/mana/dano do jogador e do monstro de referência, e pontos de transição entre ilha, continente e dragões.
4. **Balanceamento de magias, equipamentos e conjuntos**: custo de mana, recarga, dano base e por nível mágico de cada tipo de magia; atributos por espaço e por nível; os 25 conjuntos por nível (10 a 250, estender até 800); raridades (comum, raro, épico); chefes; anéis e amuletos por nível.
5. **Prompt de implementação para o Claude Code**, baseado no código real: arquivo por arquivo, o que alterar, como migrar saves e como testar.

## Regras e fórmulas atuais (resumo)

### Experiência e nível — `godot/scripts/game/rules.gd`
- XP acumulado para chegar ao nível L: `120 * (L-1)^2.5` (1→2: 120; 10→11: ~8.800; 30→31: ~48.000; nível 250 ≈ 1,2e8).
- Monstro por nível l (usado em `data/monstros.json` e no mapa):
  - vida `30 + 22*l + 1,1*l²`
  - ataque `7 + 1,1*l`; no continente: `zona_atk(l) = mon_atk(l) * (1 + max(0, l-10)/110)`
  - XP `10 + 4*l + 0,6*l²`; `zona_xp(l) = mon_xp(l) / (1 + max(0, l-90)/320)`
- Diferença de nível monstro − jogador: 5 a 9 = laranja (dano x2, XP x1,5); 10 ou mais = vermelho (dano x5, XP x2).
- Dano de golpe: `max(1, round(poder * aleatório(0,75 a 1,0) - defesa_do_alvo))`. **A defesa SUBTRAI valor fixo** (não é percentual).
- Elementos: fraqueza do monstro x1,4; resistência x0,55 (`ELEM_FRACO`, `ELEM_RESISTE`).
- Habilidades: pontos para subir o nível l de uma habilidade: `30 * l^1,5` (Defesa: `10 * l^1,5`).
- Nível máximo dos monstros pela distância da vila: 5 até 14 tiles; depois +1 a cada 3,5 tiles (`level_cap`). Faixas por região do continente em `data/niveis_zonas.json`.
- XP e ouro de um monstro são divididos por igual entre todos os jogadores online (grupo automático); as quedas são sorteadas.

### Jogador — `godot/scripts/character/player.gd`
- Vida e mana: `vida_base + vida_nivel*(nível-1) + equipamento` (valores por classe em `godot/data/ajustes.json`/`scripts/game/ajustes.gd`; o arquivo está vazio por padrão, então valem os padrões do código).
- Velocidade: base 120 (andar) e 210 (correr) x bônus de equipamento x classe x `(1 + 0,01*(nível-1))`.
- Poder de uma magia (`spell_power`): `(base + perL*nível_mágico) * (1 + 0,02*nível_mágico) * multiplicadores` x melhorias (+12% por melhoria acima de 1, até +48%) x bônus do equipamento x ajustes da classe e do elemento x buff (1,25).
- Ataque básico: `(9 + 1,3*nível_do_elemento + ataque_do_equipamento) * dano_da_classe * (1 + 0,02*nível_do_elemento)`, recarga 1,2 s.
- Magias primordiais (Mago Primordial, nível 60): 10 magias abertas no nível mágico 61 a 106 (`scripts/game/primordiais.gd`).
- Jogo atual vai até o nível 250 (25 conjuntos de equipamento, um a cada 10 níveis; 25 mochilas).

### Magias — `godot/scripts/game/spells.gd` e `spellbook.gd`
Tipos por posição (tier) em cada elemento: mana, recarga em segundos, base, por nível mágico (perL), alcance:
- tier 1 (ataque em alvo; no Raio é o Chain Lightning): mana 12, recarga 0,9, base 26, perL 4, alcance 7 (Chain Lightning: 8)
- tier 2 (controle em área): mana 30, recarga 7, base 14, perL 2, alcance 7, raio 2
- tier 3 (escudo): mana 35, recarga 8, base 40, perL 8, duração 60
- tier 4 (cone ou linha): mana 30, recarga 3, base 30, perL 4,5, alcance 7 ou 4,5
- tier 5 (invocação): mana 80, recarga 20
- tier 6 (área): mana 65, recarga 6, base 46, perL 6, alcance 8, raio 2,3
- Fusões (nível 31 do elemento base): escudo 50/8 s; alvo único 45/4 s (base 70, perL 9); área 100/10 s (base 75, perL 9); invocação 120/30 s.
- Luz: cura 25 mana/1,5 s (base 45, perL 6) e outras; bênçãos de 60 a 120 mana com recargas de 90 a 300 s.

### Equipamentos — `godot/scripts/equipment/item_curva.gd`, `item_series.gd`
Para o nível L de um item, totais por atributo repartidos por espaço (frações no arquivo):
- defesa `14 + 0,8*L`; vida `30 + 6*L`; mana `30 + 4*L`; bônus de magia `(12 + 0,5*L)`; ataque da arma `10 + 1,2*L`; dano de elemento `(4 + 0,2*L)`; velocidade das botas `min(18, 4 + L/15)`.
- Itens especiais valem alguns níveis a mais: chefe e verde +3, únicos +1 a +3, recompensas +2/+4/+6.
- 25 conjuntos por nível (materiais de "Iniciado" a "Divindade Elemental"), 4 classes; bônus de 4 peças: vida = nível, magia `2 + 0,08*nível` por cento.
- Anéis e amuletos por nível: `scripts/equipment/aneis.gd` e `amuletos.gd`. Rank de "Equipar melhores": `scripts/equipment/ranking.gd` (hoje escolhe sempre o item de maior nível).

### Monstros — `godot/data/monstros.json`
Campos: `name`, `regiao`, `hp`, `atk`, `def`, `xp`, `gold [min,max]`, `speed`, `range`, `aspd`, `aggro`, `scale`, `body` (humano, quadrupede, morcego, aranha, dragao, cobra, slime, fantasma), `fraco`/`resiste`, `habilidades`, `chefe`. Chefes e dragões têm fases e golpes em `scripts/game/boss_golpes.gd` e `boss_phases.gd`. Na caverna uivante os de voo são 3x, os quadrúpedes 2x e as aranhas 4x mais rápidos.

### Missões e economia
- Missões da guilda: `data/quests.json` (31 missões "caçar e coletar", recompensa de XP e ouro). Missões de Chefe e mochilas: `data/mochilas.json`.
- Saque e preços: `data/saque.json`, `scripts/game/loot.gd`, lojas em `scripts/game/lojas.gd` (preço de venda de equipamento em `Player.preco_de_venda`).
- Comida e fome: `scripts/game/comida.gd`.

## Restrições
- Não quebrar saves: XP é guardado como número absoluto; qualquer nova curva precisa de conversão de saves (ver `convert_xp_v1` em `rules.gd` como exemplo).
- Tudo que for número deve ficar em dados (`data/*.json`) ou em constantes de um único arquivo de balanceamento, para ajustar sem mexer em lógica.
- O teto de nível hoje é 250 e as séries de equipamento terminam em 250; ir a 800 exige estender `QUANTOS` em `item_series.gd` e `mochilas.gd`, a lista de materiais e as faixas de `niveis_zonas.json`.
- Testes headless existem para quase tudo (`--teste-ficha`, `--teste-melhores`, `--teste-npc`, `--teste-primordial` etc. em `scripts/world/island.gd`); o prompt de implementação deve dizer quais rodar.

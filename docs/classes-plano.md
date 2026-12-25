# Classes do Arson: Arcanista, Druida e Necromancer

Pedido do dono em 23/12/2026. Decisões dele: só o Necromancer invoca; os personagens antigos escolhem a classe ao entrar.

## Divisão (no jogo desde a v0.26.44)

| | Arcanista | Druida | Necromancer (em teste, v0.26.51) |
|---|---|---|---|
| Elementos | Fogo, Lava, Vento, Raio, Luz | Água, Gelo, Natureza, Terra, Luz | Morte, Sangue, Escuridão (sem Luz) |
| Primordiais | Marca da Ruína, Ruptura Temporal, Colapso, Caos, Aceleração | Eco, Transposição, Singularidade, Lei da Matéria, Gênese | Ascensão Primordial, Dízimo da Morte; as outras a definir |
| De Luz | Refração, Domínio da Morte, Silêncio | as mesmas | nenhuma |
| Centrais | Lança Solar, Voar, Renascimento | Fenda, Escudo Primordial, Renascimento | a definir |
| Centro | Cataclismo | Cataclismo | Cataclismo |

O Cataclismo abre com as 3 centrais da classe. Dados em `godot/scripts/game/pilares.gd` (`VOCACOES`); a chave antiga `classe`
continua sendo só o kit (itens, cajado, olhos). Personagem sem `vocacao` é o Mago antigo. Conferência: `--teste-classes`.

## Necromancer: proposta das três árvores (nada feito ainda)

Pedido literal: todos os summons; dois próprios (Ceifador e Lorde Demônio); ressuscitar qualquer monstro derrotado do seu
nível, até 12; escudo de osso e espinhos de osso; árvore de sangue com roubo de vida; sem Luz.

**Invocação (Escuridão):** Levantar os Mortos, os 8 elementais e golems, as 4 fundidas, Ceifador, Ascensão Primordial, Lorde Demônio.

**Morte:** Espinhos de Osso, Escudo de Osso e magias a definir com o dono. Ideias: Lança de Osso, Prisão de Costelas,
Explosão de Cadáver, Praga.

**Sangue:** a cura da classe. Ideias: Sangria (rouba vida), Transfusão (dá vida ao exército), Pacto de Sangue (troca vida por
dano), Maré Rubra (roubo em área).

Regras a confirmar no Levantar os Mortos:
- o corpo fica no chão alguns segundos e pode ser levantado se o nível do monstro for até o seu;
- cada morto-vivo mantém o corpo e os golpes do monstro, com cor de morto e parte da força;
- chefes: não podem, ou ocupam várias das 12 vagas;
- os 12 contam à parte dos elementais ou no mesmo limite.

Cuidados técnicos: 12 aliados com IA e corpo de monstro pesam em multidão (medir antes de fechar o número); hoje o limite é 2
invocações (`MAX_SUMMONS`) e a rede só mostra poucas; o monstro precisa trocar de lado sem dar recompensa de novo.

## Necromancer: escolhas do dono (2026-12-23)

1a Mãos da Cova; 2a Corpo de sombra; 3b Coletor de Almas; 4b Rei do Abismo; 5a chefes podem ser levantados.
- **Ceifador:** quem ele mata enche a lanterna; cheia, solta as almas de uma vez e elas viram aliados, até 10 extras, que andam com ele.
  Se o Ceifador morrer, os convertidos somem.
- **Invocações:** todas ao mesmo tempo, numa magia de 12 níveis, uma por nível, nesta ordem: Ceifador, Natureza, Água, Vento, Fogo,
  Terra, Gelo, Raio, Lava, chefe 1, chefe 2, Lorde Demônio. Monstro comum anda com o Ceifador e não entra na conta.
- A confirmar: a leitura é 12 da lista + 10 do Ceifador = 22 aliados. Medir desempenho antes. As 4 invocações fundidas ficaram fora da lista.

Prévia de Levantar os Mortos (1a + 2a + 5a): `prompts/previa-necromancer-isometrico.html`, aprovada em 23/12/2026 (sem brilho nos olhos por enquanto) e no jogo na v0.26.47, pelo painel do mestre (`game/morto_vivo.gd`, `world/cova_fx.gd`). Peças em `prompts/rascunho-necromancer/`;
mãos: `ferramentas/sprites3d/maos_osso.py`; posição dos olhos em cada quadro: `ferramentas/tripo/sprites_tripo.py ... --olhos`.

Ceifador: prévia em `prompts/previa-ceifador-isometrico.html`; no jogo na v0.26.48, pelo painel do mestre (`game/ceifador.gd`, `game/alma_ceifada.gd`,
`world/ceifador_fx.gd`, teste `--teste-ceifador`). Folhas: `ferramentas/sprites3d/ceifador*.py` (no máximo 2 Blenders ao mesmo tempo).

### Regras de todas as invocações (dono, 2026-12-23; valem também para o Arcanista e o Druida)

- Velocidade: a do jogador naquele momento (correndo, andando, com bônus ou lentidão). Nível: sempre o do jogador.
- Alvo das invocações do jogador (o Ceifador é uma delas): o monstro mais perto de cada uma, uma em cada; com menos monstros na tela
  do que invocações, todas batem juntas no mais perto. O alvo que o jogador mira deixou de mandar nelas (só vale no modo passivo).
- Almas do Ceifador: cada uma num monstro da tela; sobrando almas, repartem-se por igual; com um só, todas nele; sem nenhum, ficam em volta do Ceifador.
- Força das almas: vida e defesa do monstro morto; ataque de uma invocação comum do jogador, de 25% menos a 30% mais conforme o monstro
  (v0.26.49, aprovado: o ataque dos monstros quase não feria). Tudo vezes 50% no nível 1 da magia, subindo por igual até 100% no 12.
- A lanterna só solta com 10 almas de quem o Ceifador matou; se já houver aliados, os mais antigos dão lugar aos novos (escolha minha, a confirmar).

Classe liberada para teste na v0.26.51 (`Pilares.VOCACOES.necromancer`, `game/necromante.gd`, teste `--teste-necro`, com `--so-espiral`):
- `necro:mortos` (nível 4) e `necro:chamado` (12 níveis; os níveis 10 e 11 são vagas de chefe para Levantar os Mortos, o 12 é o Rei do Abismo).
- Limite: 10 comuns, contando as almas do Ceifador, 2 chefes e 10 invocações. Medido com 23 aliados em combate (um possuído pelo Rei), no zoom mais longe: 87 fps.
- Desde a v0.26.53 o ataque e a cura são Lança de Osso e Gole de Sangue (antes, Bola de Fogo e Cura Maior). Itens ainda são os de Fogo e o kit do Mago do Fogo. Na espiral, as magias que não existem aparecem "em breve".
- Falta na rede: os outros jogadores só veem duas invocações elementais; Ceifador, Rei e sombras não aparecem para eles.

Rei do Abismo: no jogo na v0.26.50, pelo painel do mestre (`game/rei_abismo.gd`, `game/chefe_possuido.gd`, `world/rei_fx.gd`, teste `--teste-rei`,
com `--so-poderes`, `--so-direcoes` e `--so-desempenho`). Folhas: `ferramentas/sprites3d/rei_jogo.py`. Regras aprovadas:
- Possui um chefe por vez, com 50% da força dele no nível 1 da magia até 100% no 12. Cura só abaixo de metade da vida. Magia negra só com 3 ou mais perto.
- Todo dominado, levantado ou invocado mantém as próprias magias e poderes (`gm/aliado.gd`). Ficaram de fora: chamar ajudantes e o voo dos dragões.
- Jogador e invocações ficam sempre de frente para o alvo (`Actor._encara`).
- Campo de testes no canto do mapa: `WorldMap.CAMPO`.

## Progressão por nível do personagem (aprovada; no jogo desde a v0.26.46: `scripts/game/progressao.gd`)

Pedido: todos começam com ataque e cura básicos; o nível do personagem abre tudo; primeiro todas no nível 1, depois todas no 2, até o 5;
só então as primordiais; 100% no nível 400. O nível mágico passa a só aumentar dano e cura de todas as magias.

Ajuste do dono: magias mais espaçadas e todas completas até o 250; primordiais espalhadas do 250 ao 400; promoção a Primordial no 250,
obrigatória para usar o teleporte das ilhas.

Magia nova a cada 4 níveis (posição p, 0 a 31: nível 4(p-1)), até o 120. Depois duas magias melhoram juntas a cada 2 níveis:
nível n (2 a 5) em 122 + 32(n-2) + 2*(p//2). Fases: 4-120 todas no 1; 122-152 no 2; 154-184 no 3; 186-216 no 4; 218-248 no 5.
Primordiais (nascem completas), as duas classes: 250, 264, 277, 291, 305, 318, 332, 345, 359, 373, 386 e 400 (Cataclismo). O Dízimo da Morte passou do Druida para o Necromancer.

| Nível | Arcanista | Druida | Necromancer (nomes provisórios) |
|---|---|---|---|
| 1 | Bola de Fogo | Jato d'Água | Lança de Osso |
| 1 | Cura Maior | Cura Maior | Gole de Sangue |
| 4 | Lâmina de Vento | Espinho | Levantar os Mortos |
| 8 | Escudo de Chamas | Casca de Árvore | Escudo de Osso |
| 12 | Sopro de Chamas | Onda | Espinhos de Osso |
| 16 | Rajada | Raízes | Garras da Sombra |
| 20 | Corrente de Luz | Corrente de Luz | Sangria |
| 24 | Marca Ardente | Maré Sufocante | Medo |
| 28 | Vendaval | Trepadeiras | Lança de Sangue |
| 32 | Chuva de Fogo | Dilúvio | Mago Esqueleto (até a v0.26.88: Explosão de Cadáver) |
| 36 | Círculo Sagrado | Círculo Sagrado | Transfusão |
| 40 | Chain Lightning | Estilhaço de Gelo | Revoada de Corvos |
| 44 | Escudo de Vento | Escudo d'Água | Casulo de Sangue |
| 48 | Projétil de Lava | Pedrada | Praga |
| 52 | Paralisia | Congelar | Correntes do Abismo |
| 56 | Tornado | Espinhos Demoníacos | Crânios em Chamas |
| 60 | Bênção | Bênção | Pacto de Sangue |
| 64 | Poça de Lava | Caixão de Areia | Cegueira |
| 68 | Corrente Elétrica | Rajada Glacial | Prisão de Costelas |
| 72 | Escudo de Lava | Escudo de Areia | Manto da Noite |
| 76 | Rio de Lava | Gládio de Rocha | Hemorragia |
| 80 | Espírito de Luz | Espírito de Luz | Marca Rubra |
| 84 | Escudo Elétrico | Armadura de Gelo | Muralha de Ossos |
| 88 | Tempestade de Raios | Nevasca | Maré Rubra |
| 92 | Meteoro | Palmas da Terra | Olho do Vazio |
| 96 | Aura de Bravura | Aura de Bravura | Fome das Trevas |
| 100 | Cometa de Magma | Lança de Granizo | Toque da Decomposição |
| 104 | Lança da Tempestade | Estaca de Espinhos | Cemitério |
| 108 | Retorno da Luz | Retorno da Luz | Banquete Carmesim |
| 112 | Erupção | Tempestade de Granizo | Ceifa Rubra |
| 116 | Furacão Elétrico | Floresta Petrificada | Procissão dos Mortos |
| 120 | Ascensão | Ascensão | Noite Eterna |

No jogo desde a v0.26.53: Lança de Osso, Gole de Sangue e Levantar os Mortos. Desde a v0.26.56 também valem Escudo de Osso (8), Espinhos de Osso (12), Garras da Sombra (16), Sangria (20), Medo (24), Lança de Sangue (28), Explosão de Cadáver (32) e Transfusão (36). Desde a v0.26.59 valem também as dos níveis 40 a 68 ; desde a v0.26.61, todas até o nível 120; desde a v0.26.62, as primordiais 277 a 332; desde a v0.26.63, as 345 a 386 (falta só medir o dano). Magia que abre entra sozinha no primeiro espaço vazio da barra (todas as classes).

Escolhas do dono para 40 a 68 (24/12/2026): 40b revoada de corvos, 44a casulo de cristal de sangue, 48a enxame que pula, 52b correntes que ligam os inimigos e repartem o dano, 56 crânios em chamas que saem do cajado, perseguem o alvo mais próximo e explodem com pequeno dano em área, 60 a+b (força para todos e vida repartida com as invocações), 64b cúpula de escuridão circular com bordas que somem aos poucos, 68b costelas que saem do próprio alvo; morto preso vira servo.

Grupo (24/12/2026): o Necromancer guarda sempre os monstros de maior nível e descarta os mais fracos; todo dano de invocação ou captura conta no DPS.

Mira dos chefes (24/12/2026): voltam para o jogador a cada 10 s; só trocam o jogador por uma invocação se ele passar de 8,5 quadrados, distância maior que a do rasante do dragão.

Chamado do Necromancer (fora da tabela): níveis 10, 30, 50, 70, 90, 110, 130, 150, 170, 190, 210 e 230.

**Mudança do dono em 24/12/2026.** Os oito summons de elemento e as fusões voltaram para as outras classes (até 2 de pé, como antes):

- Arcanista: Fogo no 30, Vento no 60, Lava no 90, Raio no 120, fusão do fogo no 170 e fusão do vento no 210.
- Druida: Natureza no 30, Água no 60, Terra no 90, Gelo no 120, fusão da natureza no 170 e fusão da água no 210.
- Necromancer: no lugar deles, cada nível do Chamado sobe o Ceifador e o tamanho do grupo de mortos (almas e levantados juntos): 2 antes do Ceifador, depois 4, 6, 8, 10, 12, 13, 15, 16 e 18. Chefes no 190 e no 210, Rei no 230. No total, 22, como antes.
- Barra de magias: 54 casas (6 a mais, à direita das fileiras de cima), porque Arcanista e Druida têm 50 magias.

## Cataclismo Primordial: 1a + 2a (Céu Partido com golpe final)

(A ideia dos planetas, Colisão de Mundos, foi recusada em 2026-12-23.)
O céu racha como vidro e se abre num rasgo com os dois elementos da classe em guerra. Cada onda abre mais o rasgo e as rachaduras do chão;
as lanças de vidro que caem são os meteoros. Aos 6 s os elementos viram uma esfera só, que cai: silêncio curto e mega explosão.
Prévia em `prompts/previa-cataclismo-isometrico.html`; fontes em `prompts/rascunho-cataclismo/`. No jogo: ondas de 0,15 do poder, 36 lanças de 1,28 e golpe final de 0,8; tudo preso ao lugar do lançamento.

- **Arcanista:** um mundo de magma rachado contra um gigante de tempestade cheio de raios.
- **Druida:** um mundo de oceano congelado contra um mundo vivo de rocha e raízes.
- **Necromancer:** uma Lua de Sangue contra uma Lua Morta de ossos, num céu de escuridão que engole a luz.

## Ordem sugerida

1. (feito, v0.26.45) Céu Partido do Arcanista e do Druida no jogo; o do Necromancer está pronto nos shaders `cata_*` (classe 2), à espera da classe.
2. Necromancer: Levantar os Mortos e a árvore de invocação.
3. Morte, depois Sangue, cada uma com ideias, prévia e aprovação.
4. Ceifador e Lorde Demônio em 3D, seleção liberada e Cataclismo dele.

## Meta de dano para a próxima leva do Necromancer (nível 72 em diante)

Pedido do dono em 24/12/2026, para a leva seguinte à dos níveis 40 a 68.

- Medido por ele no chefe final: Necromancer nível 1000 com cerca de 1 milhão de DPS (meia hora batendo); Arcanista nível 500 com cerca de 80 milhões.
- As próximas magias precisam dar **bastante dano** e **bastante buff nas invocações**, para chegar perto do Arcanista.
- Antes de propor as ideias: medir os dois no mesmo chefe e achar por que o dano das invocações não acompanha.

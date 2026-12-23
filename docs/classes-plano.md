# Classes do Arson: Arcanista, Druida e Necromancer

Pedido do dono em 23/12/2026. Decisões dele: só o Necromancer invoca; os personagens antigos escolhem a classe ao entrar.

## Divisão (no jogo desde a v0.26.44)

| | Arcanista | Druida | Necromancer (em breve) |
|---|---|---|---|
| Elementos | Fogo, Lava, Vento, Raio, Luz | Água, Gelo, Natureza, Terra, Luz | Morte, Sangue, Escuridão (sem Luz) |
| Primordiais | Marca da Ruína, Ruptura Temporal, Colapso, Caos, Aceleração | Eco, Transposição, Dízimo, Singularidade, Lei da Matéria, Gênese | a definir; recebe Ascensão Primordial |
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

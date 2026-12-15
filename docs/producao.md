# Arson: produção de equipamentos (Etapa 0, plano)

Plano **aprovado em 14/12/2026**, com as decisões da seção 15. Os números podem ser ajustados durante os testes.

## 1. O que o código mostra e muda o pedido

| Achado | O que significa |
|---|---|
| Os 50 conjuntos por nível usam hoje a **mesma armadura de guerra** (elmo, peitoral, manoplas, grevas, botas de ferro). A lista `METAL` em `item_series.gd` não é mais usada. | Não existe peça de tecido nos 50 conjuntos. Para haver alfaiataria, preciso criar uma **linha de tecido** (os desenhos de capuz, manto, luvas, calça, sandália e capa já existem no jogo). |
| O mundo de hoje tem 172.800 tiles (principal 240×360 + ilhas 240×360). | 600×600 = 360.000 tiles: 2,1 vezes o total e 4,2 vezes o mapa principal. |
| Na abertura o jogo usa 1,8 GB de memória de imagens: cenário (275 MB), invocações (400 MB) e peças vestidas (430 MB). Os 997 monstros somam só 29 MB, e o desenho de cada tipo já carrega só de perto. | O tamanho do mapa quase não pesa na memória. **Não é preciso** criar os monstros por região (a etapa 1a foi descartada após a medição). |
| `extra.pck` tem 97,6 MB e o GitHub recusa arquivos acima de 100 MB. | Folhas de animação novas não cabem sem um terceiro pacote. Isso pesa na escolha das animações (seção 14). |
| O progresso é salvo no aparelho de cada jogador, não no servidor. | Trapaça com relógio dá para dificultar, mas quem editar o arquivo de save consegue burlar. |

## 2. Profissões

| Profissão | Faz | Ferramenta |
|---|---|---|
| Mineração | minério | picareta |
| Ferraria | lingote (forja) e armadura de metal (bigorna) | martelo |
| Joalheria | anel, colar, joia de foco da varinha | kit de joalheiro |
| Lenhador | madeira | machado |
| Marcenaria | varinha | (bancada) |
| Criação de aranhas | teia | magia de captura |
| Alfaiataria | tecido e peça de pano | tesoura de corte |
| Cultivo | papiro | (mão) |
| Encadernação | fibras, folhas, livro e escrita | pilão, pena e tinta |

Cada profissão vai do nível 1 ao 500 e sobe separada. Um item ou recurso de nível N pede nível N na profissão.

- **XP por ação:** `8 + N` (N é o nível do item ou recurso usado).
- **XP para subir do nível n:** `(8 + n) × (7,2 + 0,144 × n)`. São cerca de 7 ações no começo e 79 no fim.
- **Do 1 ao 500:** cerca de 21.600 ações por profissão, perto de 24 horas a 4 s por ação.
- **Elementos por nível:** 1 no nível 1, mais 1 a cada 50, até os 8 no nível 350.

## 3. Metais

| Metal | Raridade | Conjuntos (nível) | Onde minerar | Nível de mineração | XP | Tempo / volta |
|---|---|---|---|---|---|---|
| Cobre | comum | 10–20 | Vila dos Slimes, Floresta dos Goblins | 1 | 18 | 3 s / 1 min |
| Ferro | comum | 30–60 | Planícies Orc, Colinas dos Ogros e Gigantes, Penhascos | 30 | 38 | 3,5 s / 2 min |
| Prata | incomum | 70–80 | Brejo, Labirinto | 70 | 78 | 4 s / 3 min |
| Mithril | incomum | 90–110 | Campos Vulcânicos, Tundra | 90 | 98 | 4 s / 3 min |
| Adamante | raro | 120–140 | Dragão de Pedra, Vermelho e Verde | 120 | 128 | 4,5 s / 4 min |
| Obsidiana | raro | 150–170 | Abismo Negro, Bosque Carmesim, Geleira | 150 | 158 | 4,5 s / 4 min |
| Dracônio | muito raro | 180–220 | Floresta Assombrada, Picos Gelados, Caldeira | 180 | 188 | 5 s / 5 min |
| Aço Ancestral | muito raro | 230–240 | Covil do Ancião, Ilha do Vendaval | 230 | 238 | 5 s / 6 min |
| Ecoíta | épico | 250–290 | Ilha dos Ecos | 250 | 258 | 5 s / 6 min |
| Cronita | épico | 300–340 | Ilha dos Cristais do Tempo | 300 | 308 | 5,5 s / 7 min |
| Umbrita | épico | 350–390 | Sombras Etéreas | 350 | 358 | 5,5 s / 7 min |
| Glacita | lendário | 400–440 | Gelo Eterno | 400 | 408 | 6 s / 8 min |
| Caosita | lendário | 450–490 | Caos Primordial | 450 | 458 | 6 s / 8 min |
| Ferro do Fim | lendário | 500 | Cidadela | 500 | 508 | 6 s / 10 min |

Cada rocha é um trabalho de **30 segundos**, rende de **1 a 10 minérios** e tem 12% de chance de soltar uma **gema**; depois se esgota. Há um botão de **mineração sem parar**. (A coluna "tempo" acima não vale mais.)

**Metais de joia:** cobre (conjuntos 10–60), prata (70–80), ouro (90–240, rochas nas cavernas e no vulcão) e platina (250–500, nas ilhas).

**Lingote:** 3 minérios (4 a partir de Dracônio), na forja.

**Armadura na bigorna:** capacete 3 lingotes, peitoral 6, ombreiras 3, manoplas 2, grevas 4, botas 2. São 20 lingotes por conjunto.

### Como os 50 conjuntos usam os metais

Cada conjunto continua com o nome, a cor e o enfeite de hoje. Ele é feito do **metal da faixa** mais um **acabamento**, que é um saque comum dos monstros daquele nível (pele, presa, osso, pena, cristal). Assim 14 metais cobrem os 50 conjuntos sem criar 50 minérios, e o saque ganha uso além de vender.

## 4. Árvores raras

| Árvore | Nível de corte | Onde | XP | Volta |
|---|---|---|---|---|
| Salgueiro | 1 | Vila dos Slimes, Floresta dos Goblins | 18 | 3 min |
| Teca | 30 | Selva, Planícies Orc | 38 | 4 min |
| Ébano | 70 | Labirinto, Bosque Sombrio | 78 | 5 min |
| Cinzaviva | 90 | Campos Vulcânicos | 98 | 5 min |
| Pinho de Gelo | 120 | Tundra, Geleira | 128 | 6 min |
| Sangueira | 150 | Bosque Carmesim | 158 | 6 min |
| Assombro | 180 | Floresta Assombrada | 188 | 7 min |
| Ancião | 230 | Covil do Ancião, Vendaval | 238 | 8 min |
| Raiz-Eco | 250 | Ecos | 258 | 8 min |
| Cronomadeira | 300 | Cristais do Tempo | 308 | 9 min |
| Umbral | 350 | Sombras Etéreas | 358 | 9 min |
| Cristalina | 400 | Gelo Eterno | 408 | 10 min |
| Caótica | 450 | Caos Primordial | 458 | 10 min |
| Árvore do Fim | 500 | Cidadela | 508 | 12 min |

Cada árvore dá de 3 a 5 toras. **Varinha:** 3 toras da faixa + 1 joia de foco (1 lingote do metal de joia + 1 gema), feitas na marcenaria.

## 5. Mapa

Desenho com as áreas numeradas e suas coordenadas: [producao-mapa.png](producao-mapa.png). Ele usa o seu modelo (`prompts/mapa-arson-final.svg`) na proporção 2 pontos = 1 tile.

- **Centro:** cidade no tile (300, 312), com as fazendas em volta, em área segura.
- **Caminho:** a estrada sai pelo leste e segue a ordem de nível: 1 → 2 → 3 → 4 → 5 → 6 → 7 → 8 → 9 → 10 → 11 → 12 → 13 → 14 → 15 → 16 → 17 → 18 → 19 → 20 → 21 → 22 → 23 → 24 → 25 → 26.
- **Cordilheira:** fecha a região inicial. A Fortaleza do Lorde (13), a Tundra (15) e os três dragões (16, 17 e 18) ficam atrás dela e só se alcançam dando a volta pela estrada.
- **Só por teleporte:** 27, 28, 31 e 32 (ilhas) e 29 e 30 (vales fechados), nesta ordem: 27 → 28 → 29 → 30 → 31 → 32.
- **Aviso de perigo:** ao entrar numa área com nível mínimo 15 acima do seu, aparece um aviso na tela.
- **Em cada área:** os monstros e chefes de hoje, as rochas e árvores da faixa e um ponto de viagem liberado na primeira visita.

**Prévia do terreno gerado** (600×600, ainda não usada pelo jogo): [producao-mundo.png](producao-mundo.png), feita por `ferramentas/gerar_mundo.py`. A cidade murada de hoje é copiada inteira (48×81 tiles), com o centro em (290, 334); as montanhas e a água não deixam colocá-la exatamente em (300, 300).

**Desempenho.** O que cresce com o mapa são o chão, o cenário e as paredes (não os monstros nem as imagens). Plano:

1. montar o chão e o cenário só perto do jogador (os campos do sul já fazem isso hoje);
2. medir antes e depois: tempo de abrir, memória e FPS no PC, na web e no celular;
3. converter posições de casas, spawns, portões, caminhos e acampamentos.

## 6. Magia de captura

- **Quem aprende:** todas as classes, como magia de Luz **Laço de Captura**, no nível 20. Corvin, o Escriba, entrega a primeira missão.
- **Atordoar antes:** vale qualquer controle que o jogo já tem (atordoar, congelar, paralisar ou prender). Fogo/Lava usa a magia da Lava.
- **Chance:** 35% + 1% por nível de Criação acima do nível da aranha + até 20% conforme a vida que falta. Máximo de 90%. Errou, a aranha se solta e o controle acaba.
- **Limite:** o número de vagas da fazenda. Chefes (Rainha Aracnídea) não são capturados.

## 7. Fazenda de aranhas

- **Onde:** lado oeste da cidade, perto do tile (278, 298), dentro da área segura.
- **Vagas:** 4 no começo, +1 a cada 25 níveis de Criação, até 24.
- **Comida: abelhas.** Em árvores sorteadas pelo mapa aparecem colmeias. O jogador captura a colmeia e a leva ao criadouro. A colmeia solta abelhas, as aranhas as caçam para comer, e **sem abelha não há teia**.
- **Colmeias:** 1 vaga para cada 4 aranhas. Cada colmeia alimenta 4 aranhas; com o jogo fechado as abelhas continuam por até 8 horas. Colmeias de faixas mais altas ficam em árvores de áreas mais perigosas.
- **Produção:** cada aranha faz 1 teia a cada 20 min (faixa 1) até 60 min (faixa 450+). O jogador colhe tocando no ninho.
- **Jogo fechado:** conta até **8 horas** e para.
- **Relógio:** o jogo usa a hora do site (o cabeçalho `Date` de `version.json`, que funciona na web, no PC e no celular) e guarda a maior hora já vista. Relógio voltado para trás não dá nada. Sem internet, só conta o tempo com o jogo aberto.

## 8. Tecidos

| Tecido | Criação / Alfaiataria | Aranha | Onde capturar |
|---|---|---|---|
| Linho de Aranha | 1 | Aranha Jovem | ilha inicial e campos |
| Seda | 30 | Aranha Gigante | floresta |
| Seda Grossa | 70 | Aranha Cavernosa | morros e cavernas |
| Veludo Sombrio | 120 | Tecelã Rochosa (nova cor) | Dragão de Pedra |
| Brocado Rubro | 150 | Aranha Rubra (nova cor) | Bosque Carmesim |
| Seda Espectral | 180 | Aranha Espectral (nova cor) | Floresta Assombrada |
| Tecido Temporal | 250 | Aranha do Eco (nova cor) | ilhas 250–349 |
| Manto de Sombras | 350 | Aranha Sombria (nova cor) | Sombras Etéreas |
| Seda Glacial | 400 | Aranha Gélida (nova cor) | Gelo Eterno |
| Trama do Caos | 450 | Aranha do Caos (nova cor) | Caos e Cidadela |

**Tear:** 2 teias = 1 tecido. **Mesa de corte:** capuz 2 tecidos, manto 4, luvas 1, calça 3, sandálias 1, capa 2 (13 tecidos, ou 26 teias, por conjunto).

Tear e mesa de corte ficam na tecelagem de Joana e Mara. As aranhas novas usam os modelos atuais em outras cores (sem custo).

**Tecido × metal:** proposta: a peça de pano dá mais mana e dano de magia; a de metal, mais defesa e vida; a soma fica igual. As duas contam para o mesmo conjunto.

## 9. Papiro e livros

- **Onde:** lado sul da cidade, perto dos tiles (282, 335) e (321, 336).
- **Canteiros:** 6 no começo, +1 a cada 25 níveis de Cultivo, até 24.
- **Crescimento:** 30 min (faixa 1) até 3 h (faixa 450+). Com o jogo fechado cresce até **12 horas** (mesma regra de relógio).
- **Tipos:** 10, nas mesmas faixas dos tecidos (Papiro do Brejo, Dourado, Rubro, Espectral, Temporal, das Sombras, Glacial, do Caos...). A semente é comprada com Corvin.
- **Passos:** colher → pilão (3 papiros = 2 fibras) → prensa (2 fibras = 1 folha) → montar (8 folhas + 1 couro) → encantar na pedra rúnica → escrever. Ficam na biblioteca.

## 10. Escrita dos encantamentos

Cada página escrita fortalece um dos **8 tipos de magia** que o jogo já tem: alvo único, controle, escudo, cone ou linha, invocação, área, mistura de alvo único e mistura em área. As magias de Luz entram como um nono tipo, "cura e bênção".

- **Efeito:** +6% de força naquele tipo (dano, cura, escudo ou vida da invocação).
- **Quantas cabem:** 1 página no nível 1 de Encadernação, mais 1 a cada 100, até 4.
- **Repetir:** no máximo 2 páginas do mesmo tipo.

## 11. Gemas

| Gema | Raridade | Cai de monstros de nível | Bônus no anel ou colar |
|---|---|---|---|
| Quartzo | comum | 1+ | +2% de vida |
| Ametista | comum | 30+ | +3% de mana |
| Topázio | incomum | 70+ | +3% de defesa |
| Safira | incomum | 120+ | +4% de mana |
| Esmeralda | raro | 180+ | +5% de vida |
| Rubi | muito raro | 250+ | +5% de dano de magia |
| Diamante | épico | 350+ | +6% de defesa e vida |
| Coração do Fim | lendário | 450+ | +8% de dano de magia |

**Chance de cair:** nas rochas (12% por trabalho) e nos chefes (35%). Monstros comuns não soltam gema. Vem a melhor que o nível da rocha ou do chefe permite, com 25% de chance de uma acima. Anel tem 1 encaixe; colar tem 2.

## 12. Runas e vários elementos

**Fragmentos:** monstro com elemento solta o do próprio elemento; sem elemento, um sorteado. Comum 4% (1 fragmento), elite 25% (1 a 3), chefe 100% (5 a 15, conforme o nível).

| Tamanho | Feita de | Fragmentos | Bônus (sobre o dano do elemento do item) |
|---|---|---|---|
| Pequena | 4 fragmentos | 4 | +5% |
| Média | 4 pequenas | 16 | +10% |
| Grande | 4 médias | 64 | +16% |
| Gigante | 4 grandes | 256 | +24% |

**Graus, para ter runas para todos os conjuntos:** há 10 graus, um a cada 50 níveis (grau I: conjuntos 10–50; grau X: 460–500). O fragmento sai no grau do monstro, cada grau tem os quatro tamanhos, e um item aceita runas até o grau do seu conjunto. Cada grau soma +3% ao bônus do tamanho. Assim não é preciso juntar quantidades impossíveis (seguir multiplicando por 4 para dar um tamanho a cada conjunto passaria de bilhões).

Ritmo estimado: uns 45 fragmentos por hora de luta; uma gigante leva perto de 6 horas.

**Vários elementos:** cada runa só aumenta o próprio elemento, então os bônus não se multiplicam entre si. Em armadura, roupa e joia, a runa dá **resistência** ao elemento (até 3% por peça, teto de 60% no total).

**Fora da classe:** o mago pode gravar qualquer elemento e ganha **dano e resistência**. No futuro entram mais classes e a escolha de outros elementos, até os magos virarem uma coisa só; o código não deve amarrar elemento a classe na parte de runas.

**Pedras rúnicas:** 8, uma por elemento, num anel em volta da cidade, a uns 25 tiles do centro.

## 13. Preços e quedas

### Ferramentas (Borin) e bancada

| Item | Ouro |
|---|---|
| Picareta, machado | 100 cada |
| Martelo | 150 |
| Tesoura de corte | 120 |
| Pilão | 60 |
| Pena e tinta | 80 |
| Kit de joalheiro | 800 |
| Bancada de joalheiro para casa | 5.000 |

As casas custam hoje de 1.500 a 6.000.

### Queda de equipamento: hoje e proposta

| Equipamento | Comum hoje | Elite hoje | Chefe hoje | Proposta (só chefe) |
|---|---|---|---|---|
| Peça do conjunto por nível | 2,2% | 16% | 100% | 40% |
| Anel | 1,2% | 8% | 50% | 15% |
| Amuleto | 1% | 6% | 50% | 15% |
| Peça de conjunto especial | — | 4% | 35% | 20% |
| Item avulso | 10% (golem 35%) | 25% | item próprio 30% | 15% |

Hoje os baús de acampamento dão 1 item sempre (mais 30% de conjunto especial), as missões dão 1 escolha a cada 4 e as lojas vendem equipamento.

- Comuns, elites e baús passam a dar **materiais**.
- **Lojas** vendem itens até o nível 250, com o preço subindo conforme o nível.
- **Missões** dão só arma ou escudo do nível que o jogador alcançou.

### Comércio entre jogadores

Materiais podem ser trocados e vendidos entre jogadores. Leilão de itens e materiais: no ar na versão 0.22.0 (`scripts/net/leilao_casa.gd`).

Cada queda só muda quando a produção correspondente já estiver funcionando.

## 14. Animações

**Decidido:** usar as poses de ataque e de conjuração que já existem, com a ferramenta desenhada em 2,5D por código na mão (como o `comer_fx.gd`). É a primeira versão, para testar; depois se avalia melhorar.

## 15. Decisões (14/12/2026)

1. **Todos os personagens voltam ao nível 1.** Como não dá para desfazer, o reset entra junto com o mapa novo (etapa 1b), e o save antigo é guardado em uma cópia no aparelho.
2. Linha de tecido nos 50 conjuntos: **sim**.
3. Elemento fora da classe: **dano e resistência**; depois mais classes e escolha de elementos.
4. Runas: **o bastante para todos os conjuntos** (graus da seção 12).
5. **Itens também são resetados.** Entendido como: equipamento, bolsa, saque, ouro, baú da casa e casas compradas. Ficam o nome e a classe.
6. **Aranhas comem abelhas**, de colmeias capturadas em árvores.
7. Lojas vendem até o nível 250, com preço crescente; missões dão só arma ou escudo do nível alcançado.
8. Animações: poses atuais e ferramenta em 2,5D por código.
9. **24 horas** por profissão até o nível 500.
10. Materiais trocados e vendidos entre jogadores; leilão: no ar na versão 0.22.0.

## Andamento

- **Etapa 1 (mapa novo): no ar na versão 0.20.0** (14/12/2026). Mapa 600×600, áreas, monstros por nível, portal de viagem, teleportes em sequência, aviso de perigo, reset de personagens e sala de rede nova.
- **Etapa 2 (minérios e picareta): no ar na versão 0.20.1.** 16 minérios (os 14 do plano, mais ouro e platina para joias), 244 rochas, nível de mineração. Cada jogador tem as suas rochas (não são divididas no multiplayer).
- **Etapa 3 (forja, bigorna e armaduras): no ar na versão 0.20.2.** Acabamento de cada faixa em `scripts/game/ferraria.gd`. As quedas de armadura ainda não mudaram (etapa 9).
- **Etapa 4 (gemas, joalheria e bancada na casa): no ar na versão 0.20.3.** Os anéis e amuletos que ainda caem de monstros continuam como antes (etapa 9).
- **Etapa 5 (árvores raras, machado e marcenaria): no ar na versão 0.20.5.** Mesmo trabalho de 30 s da mineração, com 1 a 10 toras, sem gema. A joia de foco é feita na joalheria.
- **Etapa 6 (runas e elementos): no ar na versão 0.20.7.** 8 pedras em volta das muralhas; a runa fica escrita no id do item. Escolhas feitas na implementação, fáceis de mudar:
  - aceitam runa o cajado e as armaduras de conjunto, os anéis e os amuletos (livros e tecidos entram nas etapas 7 e 8);
  - no cajado, runa de elemento da classe soma o bônus inteiro nas magias dele; a de fora soma 1/6 em todas as magias e dá resistência;
  - resistência por peça: 1% (pequena e média), 2% (grande), 3% (gigante), até 60% por elemento, contra monstros daquele elemento (fogo, água e terra são os que existem hoje).
- **Etapa 7 (captura, criadouro, tear e corte): no ar na versão 0.20.8.** Escolhas feitas na implementação:
  - o Laço de Captura é uma magia com botão próprio (tecla C), que aparece com uma aranha controlada ou colmeia perto; não ocupa a barra de magias;
  - cada colmeia sustenta 4 aranhas da faixa dela ou abaixo; a capa continua sendo a peça de capa dos conjuntos, agora também costurada;
  - o tempo com o jogo fechado usa a hora do site; sem internet só conta o tempo com o jogo aberto;
  - no pano, metade da defesa e da vida vira mana, e o bônus de magia sobe 50%.
- **Etapa 8 (papiro e livros): no ar na versão 0.20.9.** Plantação ao sul das muralhas (6 canteiros, +1 a cada 25 níveis de Cultivo); a mesa de encadernação fica na biblioteca de Corvin. Colheita de 3 papiros por canteiro; o couro do livro é Pele de Lobo; cada página custa 2 folhas.
- **Etapas 8, 9 e 10 (papiro e livros, quedas, animações): no ar na versão 0.21.0.** Decisões tomadas na implementação: tempo de trabalho (lingote 5 s, item 1 s por nível); minério e madeira saem aos poucos; o "sem parar" é salvo no personagem; quedas só de chefe (peça de conjunto 40%, anel e amuleto 15%, conjunto especial 20%, item próprio 15%); lojas até o conjunto 25; missões oferecem cajado e livro do nível.
- **Mapa clicável e X nas janelas: no ar na versão 0.21.1.** O caminho até o ponto usa o mesmo chão que o "sem parar" (A*), e se o personagem emperra num obstáculo que o mapa não mostra ele marca o ponto e refaz o caminho.
- Medido no PC: abre em 19,5 s (antes cerca de 22 s), 11,5 mil nós (antes 25 mil). Falta medir na web e no celular.

## Ordem das etapas

1. mapa novo (desenho aprovado, depois ligar ao jogo e o reset) · 2. minérios · 3. forja e armaduras · 4. gemas, joalheria e bancada na casa · 5. árvores e marcenaria · 6. runas e elementos · 7. captura, fazenda de aranhas, tear e corte · 8. papiro e livros · 9. quedas · 10. animações e acabamento.

Cada etapa termina jogável, testada em headless com perfil separado, com commit e push. Nada pago é usado.

- **Leilão e NPCs de ofício: no ar na versão 0.23.0.** Zaira (papel e livros), Corvin (escrita e encantamento de livros), Tobias (serraria, corpo da varinha de madeira) e Aveline (junta o corpo com a pedra, encanta e vende varinhas até o nível 50). Corpo de metal: bigorna do Borin.

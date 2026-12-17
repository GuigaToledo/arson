# Arson: produção de armaduras, joias, varinhas, tecidos e livros

Quero que o **centro do jogo passe a ser produzir os equipamentos**, no jogo Arson (Godot 4, pasta `godot/`). Inspiração: mineração e ofícios do RuneScape e a fusão de gemas do Diablo.

**Sua tarefa agora é só a Etapa 0 (planejamento). Não altere código. Ao terminar, espere eu aprovar.**

## Antes de começar
- Leia `README.md`, `AGENTS.md` e `docs/magias.md`.
- Confira se a `main` local está alinhada com `origin/main`. Se não estiver, mostre a diferença e espere eu decidir. Não faça reset nem rebase sem eu aprovar.

## O que já existe (confira no código antes de usar)
- `scripts/equipment/item_series.gd`: 50 conjuntos, um a cada 10 níveis (10 a 500), 4 classes, montados pelo id. Inclui o cajado e a lista `MATERIAIS`.
- `scripts/equipment/aneis.gd` e `amuletos.gd`: joias por nível. `item_curva.gd`: curva de atributos. `item_sets.gd`: conjuntos especiais.
- `scripts/game/spellbook.gd`: 8 elementos (Fogo, Lava, Água, Gelo, Vento, Raio, Terra, Natureza), mais a Luz, e as fusões.
- `scripts/game/lojas.gd`: Borin, o Ferreiro. `scripts/game/loot.gd` e `data/saque.json`: quedas.
- `data/interiores.json`, chave `ferraria`: já tem forja, bigorna e mesa de trabalho.
- `scripts/game/house_store.gd`: casas do jogador.
- `scripts/game/comer_fx.gd`: exemplo de efeito animado feito por código.

## Escopo
Todos os equipamentos: **metais, joias, varinhas** (no jogo, os cajados), **tecidos e livros**. Deixe o sistema de receitas preparado para novas profissões.

## O mundo: 600×600 com a cidade no centro
Para ter espaço para tudo isso, o mundo passa a ter **600×600 tiles** no total, com a **cidade no centro** e tudo organizado ao redor dela. Pode refazer o mapa inteiro, expandindo o continente atual. Não há continente novo.
- Hoje o mapa principal e o das Ilhas do Fim têm 240 de largura por 360 de altura cada, lado a lado, e a cidade fica perto da borda oeste. Confirme no código.
- Siga o modelo em `prompts/mapa-arson-final.svg`, no estilo de um mapa de fantasia desenhado: continente irregular com biomas misturados, lagos, rios e cadeias de montanhas, sem forma geométrica. Detalhe a disposição em um desenho antes de mover qualquer coisa. Fazendas e criações ficam em volta da cidade, em área segura.
- **Progressão conectada:** uma estrada principal liga as áreas em ordem de nível, e em geral quanto mais longe mais forte. Mas o mundo é aberto: quem sair da estrada ou for na direção errada pode encontrar monstros bem mais fortes. Avise o jogador na entrada dessas áreas.
- **Cordilheira:** montanhas fecham a passagem da região inicial para o Pântano do Dragão Verde, os Picos do Dragão Vermelho, as Montanhas do Dragão de Pedra, a Tundra Gelada e a Fortaleza do Lorde, para ninguém chegar de cara às áreas de nível alto. Da cidade, a saída para as áreas de nível 1 a 30 é livre.
- **Áreas 250+:** algumas são ilhas no mar e outras são vales no continente fechados por cadeias de montanhas (Sombras Etéreas e Gelo Eterno). Todas abrem só por teleporte, para ninguém chegar antes da hora.
- **Ilhas do Fim:** áreas separadas, ligadas só por teleporte, nesta ordem: Ecos Antigos (250–299), Cristais do Tempo (300–349), Etérea das Sombras (350–399), Pétrea do Gelo Eterno (400–449), Caos Primordial (450–499) e Cidadela do Fim dos Tempos (500).
- **Progressão:** o primeiro teleporte só aparece depois que o jogador mata o Dragão do Vendaval (nível 250). Cada teleporte seguinte só aparece depois que ele derrota o chefe da ilha anterior. A liberação fica salva por personagem, e os teleportes já liberados continuam acessíveis pela cidade. Hoje existe um portal na cidade (`portal_cidade` em `data/ilhas.json`): ele passa a seguir essa regra.
- **Pontos de viagem:** cada área visitada libera um ponto para onde o jogador pode se teleportar a partir da cidade.
- Árvores raras e rochas de minério ficam espalhadas pelas áreas, cada uma com as do nível dos monstros dali.
- São 360 mil tiles, cerca de 4 vezes o mapa principal de hoje: o carregamento em partes é obrigatório, para não pesar na web e no celular. Meça memória, tempo de carregamento e FPS antes e depois.
- Como as coordenadas vão mudar, converta saves, casas, spawns, portões, caminhos e posições dos dados, e teste com um save antigo.

## Elementos por nível
Vale para **varinhas, livros, roupas, armaduras e joias**: começa com **1 elemento** e ganha mais 1 a cada **50 níveis de confecção** (nível 50 = 2, nível 100 = 3, até os 8 elementos no nível 350). Vale o nível da profissão que fabrica o item: cada profissão evolui separada. Os elementos são escolhidos na hora da confecção ou do encantamento.

## 1. Metais e armaduras
**minerar rocha → minério bruto → forja → lingote → bigorna → armadura de metal**
- Vários metais, organizados por raridade, suficientes para armaduras de metal em todas as faixas de nível até 500. Metais mais raros em áreas mais perigosas. Inclua metais para joias.
- Rochas pelo mapa (cavernas, montanhas, vulcão) que se esgotam e voltam depois de um tempo. Exige picareta. Nível de mineração e XP.
- A forja transforma minério em lingote. A bigorna, com martelo, faz as armaduras.

## 2. Joias
**lingote + gema → bancada de joalheiro → anel ou colar**
- Gemas preciosas caem de monstros e bosses, em raridades diferentes, e são encaixadas em anéis, colares e outras joias, dando bônus.
- Bancada própria, com kit de joalheiro (alicate e cinzel).
- Posso comprar essa bancada e colocá-la dentro da minha casa.

## 3. Varinhas
**cortar árvore rara → madeira → marcenaria → varinha + joia → encantamento na pedra rúnica**
- Árvores raras específicas para cada faixa de nível, espalhadas pelo mapa, que voltam depois de um tempo. Exige machado. Nível de corte e XP.
- Marcenaria na cidade, onde a madeira vira varinha.
- Uma joia feita na joalheria é necessária para finalizar a varinha.
- Pedras rúnicas em pontos do mapa perto da cidade encantam a varinha com um elemento. Pode haver uma pedra para cada um dos 8 elementos.
- **Runas de elemento, como as gemas do Diablo:** 4 fragmentos = 1 runa pequena; 4 pequenas = 1 média; 4 médias = 1 grande; 4 grandes = 1 gigante; e assim por diante, sempre dentro do mesmo elemento. Quanto maior a runa, mais forte o encantamento.
- Com mais de um elemento, a varinha soma os bônus, conforme a regra de "Elementos por nível".

## 4. Tecidos mágicos
**fazenda de aranhas → teia → tear → tecido → mesa de corte → peça → encantamento na pedra rúnica**
- Uma fazenda ao redor da cidade onde o jogador cria aranhas. Com o tempo elas deixam teias, e o jogador as colhe.
- As aranhas são capturadas com uma **magia nova de captura de monstros**: primeiro o jogador atordoa a aranha, depois a captura.
- Tipos de aranha e de teia por faixa de nível, para haver tecidos para todos os conjuntos até 500.
- O tear transforma teia em tecido. Na mesa de corte o tecido é cortado e ganha a forma da peça.
- A peça pronta é encantada na pedra rúnica, com o mesmo sistema de runas de elemento das varinhas.

## 5. Livros mágicos
**plantar papiro → colher → moer e separar as fibras → folhas → montar o livro → encantar na pedra rúnica → escrever os encantamentos**
- O jogador planta papiro, que leva um tempo para crescer, e depois colhe.
- O papiro é moído e vira fibras, e as fibras viram folhas, seguindo a ideia da produção real do papiro.
- As folhas são unidas para formar o livro.
- O livro é encantado na pedra rúnica, com as mesmas runas de elemento, e depois o jogador escreve nele os encantamentos.
- Na escrita, durante a confecção, o jogador escolhe os tipos de magia do livro entre os que o jogo tem.
- Tipos de papiro por faixa de nível, para haver livros para todos os conjuntos até 500.

## Produção com o jogo fechado
Teias e papiro continuam crescendo com o jogo fechado, **até um limite** (por exemplo, algumas horas de produção). Depois param até o jogador colher. Impeça trapaça com o relógio do aparelho.

## Ferramentas e locais
Picareta, martelo, kit de joalheiro, machado, tesoura de corte, pilão (para moer o papiro) e pena com tinta são comprados com o Borin, com ouro do jogo. Forja, bigorna e bancada de joalheiro ficam dentro da ferraria. Para o tear e a mesa de corte, avalie usar a tecelagem que já existe (Joana e Mara). Para montar e escrever os livros, avalie a biblioteca que já existe (Corvin).

## Quedas
Armaduras de metal, peças de tecido, joias, varinhas e livros passam a cair apenas de bosses, com chance menor que a de hoje. Minérios, madeira, teias, papiro, gemas e fragmentos não entram nessa restrição. Só mude as quedas quando a produção correspondente já estiver funcionando.

## Animações
Uma para minerar, forjar, martelar, fazer joias, cortar árvore, trabalhar na marcenaria, colher teia, tecer, cortar tecido, plantar e colher papiro, moer, montar e escrever o livro, e encantar, cada uma com a ferramenta visível. O personagem é montado em camadas de sprites: antes de criar folhas novas, apresente opções (por exemplo, reaproveitar uma pose e desenhar a ferramenta por código) com o trabalho de cada uma.

## Etapa 0: o que entregar em `docs/producao.md`
- Metais: nome, raridade, faixa de nível, onde minerar, nível de mineração, XP, tempo.
- Quais conjuntos usam cada metal. Hoje só alguns dos 50 materiais têm visual de metal (lista `METAL` em `item_series.gd`): proponha como cobrir o resto.
- Árvores: nome, faixa de nível, onde ficam, nível de corte, XP, tempo de volta.
- Mapa: desenho das áreas, faixas de nível, caminho desde a cidade, o que há em cada área e o impacto no desempenho.
- Magia de captura: quem aprende e quando, como atordoar, chance de capturar, limite de aranhas.
- Fazenda de aranhas: posição ao redor da cidade, como se mantém as aranhas, quantas cabem, quanto tempo cada teia leva, qual o limite com o jogo fechado e como impedir trapaça com o relógio.
- Tecidos: nome, faixa de nível, qual aranha, quantas teias por peça.
- Papiro e livros: onde ficam as plantações ao redor da cidade, tempo de crescimento, tipos por faixa de nível, quantas folhas por livro.
- Escrita dos encantamentos: quais tipos de magia podem ser escritos, o que cada um faz no livro e quantos cabem.
- Gemas e fragmentos de runa: quem solta, chance, bônus.
- Tabela das runas: tamanhos, quantidade de fragmentos, bônus de cada um, até onde vai depois da gigante. Considere que uma gigante custa 256 fragmentos.
- Vários elementos no mesmo item: bônus de cada um, custo em runas e equilíbrio (8 elementos em 8 runas gigantes são 2.048 fragmentos). Diga se um mago pode usar elementos fora da classe dele.
- Receitas e preços das ferramentas e da bancada.
- Chance atual de queda de cada tipo de equipamento e a nova chance nos bosses; e se missões, acampamentos, elites e lojas continuam dando equipamento.
- Perguntas que só eu posso decidir.

## Etapas seguintes (só depois de aprovado), uma por vez e jogáveis
1. novo mapa com a cidade no centro, biomas, montanhas, ilhas com teleportes em sequência e desempenho (pergunte o que fazer com quem já passou do nível 250);
2. minérios, picareta e rochas;
3. forja, bigorna e armaduras;
4. gemas, joalheria e bancada na casa;
5. árvores, machado e marcenaria;
6. runas, pedras rúnicas e elementos por nível;
7. magia de captura, fazenda de aranhas, tear e mesa de corte;
8. papiro e livros;
9. mudança nas quedas;
10. animações e acabamento.

## Regras
- Funcionar no computador, na web e no celular, com salvamento e multiplayer (veja `scripts/net/` e `servidor-jogo/`). Saves antigos não podem quebrar.
- Sem pesar o desempenho.
- Testar em headless com o Godot de `C:\Godot` (4.7.2). Rodar testes `--teste-*` com `APPDATA` separado, para não mexer no meu personagem. Mostrar o comando e o resultado.
- Ao terminar cada etapa: commit e push, para eu testar.
- Nada pago: não usar serviços ou gerações que cobrem dinheiro.

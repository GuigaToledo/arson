# Testar as magias novas (para rodar no VS Code)

**Quando rodar:** só depois que todas as levas de magias estiverem prontas. O dono vai pedir.

**Para o agente do VS Code:** leia este arquivo inteiro. Teste cada item no jogo, corrija o que estiver
quebrado e marque o resultado aqui. Não mude o visual aprovado sem pedir: a referência de cada elemento
é a prévia em `prompts/previa-<elemento>-isometrico.html`.

## Como testar

- Godot **4.7.2** (`C:\Claude Jobs\Godot\Godot_v4.7.2-stable_win64_console.exe`), não o 4.4.1.
- Use um `APPDATA` separado, para não mexer no perfil real do jogador.
- Com janela, em tela cheia no monitor 1 (`--fullscreen --screen 0`), com o zoom mais afastado.
- Procure `SCRIPT ERROR` e `SHADER ERROR` no log. Importação headless sem erro **não** compila os shaders.
- Para fotografar um efeito sozinho: script temporário chamado por um argumento `--teste-...` em
  `godot/scripts/world/island_p14.gd`, num ponto sem monstros nem invocações. Apague o script e
  desfaça a mudança no final.
- O `--import` reescreve centenas de arquivos `.import`: desfaça os que não são seus.

## Para todas as magias

- [ ] Magia 1 (projétil), 2 (controle), 3 (escudo), 4 (cone ou linha) e 6 (área) aparecem como na prévia.
- [ ] O círculo rúnico aparece só ao conjurar, alinhado com a direção do mago, e nunca viaja até o alvo.
- [ ] Quem está na frente ou atrás do efeito é desenhado na ordem certa.
- [ ] O escudo some junto com o escudo do jogo e o estouro não causa dano.
- [ ] A magia 5 (invocação) continua a mesma de antes.
- [ ] Magias fundidas, chefes e monstros que usam o mesmo elemento continuam funcionando.
- [ ] Online: o que outro jogador vê. Os escudos novos só aparecem para quem os lançou.
- [ ] FPS: nunca foi medido. Medir com várias magias ao mesmo tempo, em tela cheia e zoom longe.

## Fogo — v0.26.20

Arquivos: `godot/scripts/world/fogo_fx.gd`, `godot/shaders/fogo_*`.

- [ ] Bola, Marca Ardente, Escudo de Chamas, Sopro e Chuva de Fogo.

## Lava — v0.26.21

Arquivos: `godot/scripts/world/lava_fx.gd`, `godot/shaders/lava_*`.
Foi testada com capturas e sem erro de script ou shader.

- [ ] Projétil, Poça, Cúpula, Rio (deve endurecer no fim, sem voltar para trás) e Meteoro.

## Água — v0.26.22

Arquivos: `godot/scripts/world/agua_fx.gd`, `godot/shaders/agua_*`.
Foi testada com capturas e sem erro, mas **Onda e Dilúvio ficaram encobertos** por outros efeitos.

- [ ] Onda: sem círculo depois que a onda passa.
- [ ] Dilúvio: quem está atrás do centro fica atrás da água que cai; quem está na frente, na frente.
- [ ] Jato e Maré Sufocante: o jato passa por cima do monstro; sem coroas de água no impacto.

## Gelo — v0.26.23

Arquivos: `godot/scripts/world/gelo_fx.gd`, `godot/shaders/gelo_*`, `godot/assets/vf/magia/gelo_cristais.png`.
Foi testado com capturas. **Depois do teste o clarão dos estouros foi reduzido** e não foi conferido.

- [ ] Estilhaço, Congelar, Armadura, Rajada Glacial e Nevasca.
- [ ] O clarão dos estouros não esconde o monstro por muito tempo.
- Ficou só na prévia: a neve acumulada na cabeça e nos ombros do monstro.

## Vento — v0.26.24

Arquivos: `godot/scripts/world/vento_fx.gd`, `godot/shaders/vento_*`.
**Nunca foi testado no jogo** (só a importação headless). Começar por aqui.

- [ ] Todos os shaders compilam: `vento_comum.gdshaderinc` foi convertido da prévia por script.
- [ ] Lâmina, Rajada, Escudo, Vendaval e Tornado.
- [ ] Rajada: a esfera cobre o monstro inteiro, inclusive chefes grandes.
- [ ] Vendaval: o último anel, o maior, passa atrás dos alvos.
- [ ] Tom acinzentado e transparente; sem círculos pequenos no chão.
- Ficou só na prévia: os monstros levantados e girando em volta do Tornado.

## Raio — v0.26.25

Arquivos: `godot/scripts/world/raio_fx.gd`, `godot/shaders/raio_*`; o salto do Chain Lightning está em
`godot/scripts/character/player_p3.gd` (`_cadeia`).
**Nunca foi testado no jogo** (só a importação headless). Testar junto com o Vento.

- [ ] Todos os shaders compilam: `raio_comum.gdshaderinc` foi convertido da prévia por script.
- [ ] Chain Lightning, Paralisia, Escudo, Corrente e Tempestade.
- [ ] Chain: os saltos ligam o cajado e os monstros certos, inclusive para outro jogador online.
- [ ] Chain e Paralisia **não** colocam fogo nos monstros; Corrente e Tempestade colocam (só visual).
- [ ] Tempestade: só raios verticais.
- [ ] Desempenho: são os shaders mais pesados até agora. Medir na Tempestade e na Corrente, e ver se há
      travada no primeiro lançamento (compilação).
- Ficou só na prévia: o monstro eletrizado e em brasa (mudança de cor no próprio desenho dele).

## Natureza — v0.26.26 (só a Casca de Árvore)

Arquivos: `godot/scripts/world/casca_fx.gd`, `CharacterVisual.vestir`, `godot/assets/personagens/casca/`.
**Nunca foi testado no jogo.**

- [ ] A armadura aparece quando o escudo de Natureza liga e some quando ele acaba ou o personagem morre.
- [ ] Arma e mão esquerda continuam alinhadas; as outras roupas ficam escondidas, inclusive após trocar equipamento.
- [ ] Coletando (picareta, machado, martelo) volta o corpo normal e depois a armadura retorna.
- [ ] Outro jogador online também vê a armadura.
- As outras magias de Natureza ainda não foram portadas.

## Natureza — v0.26.27 (Espinho, Raízes, Trepadeiras, Espinhos Demoníacos)

Arquivos: `godot/scripts/world/natureza_fx.gd`, `planta_espinho.gd`, `godot/shaders/natureza_*`.
**Nunca foi testado no jogo** (só a importação headless). `natureza_comum.gdshaderinc` foi convertido da prévia
por script e é o mais pesado até agora.

- [ ] Todos os shaders compilam.
- [ ] Espinho: a planta nasce à frente, atira no alvo mais próximo a cada 0,6 s por 60 s; cada disparo causa 1/3
      do dano antigo; a cada 5 disparos prende. Lançar de novo faz a anterior secar.
- [ ] Planta: some ao morrer o personagem e ao trocar de mapa; XP e saque dos abates vão para o dono.
- [ ] Planta online: o outro jogador vê a planta (sem dano duplicado).
- [ ] Balanceamento: conferir se o dano por minuto da planta não ficou alto demais.
- [ ] Raízes, Trepadeiras e Espinhos Demoníacos aparecem nos lugares certos e na ordem certa (frente/atrás).
- [ ] Desempenho e travada no primeiro lançamento.
- Ficou só na prévia: o monstro virando casca de árvore (mudança no próprio desenho dele).

## Terra — v0.26.28 (Pedrada, Caixão de Areia, Escudo de Areia, Gládio de Rocha, Palmas da Terra)

Arquivos: `godot/scripts/world/terra_fx.gd`, `godot/shaders/terra_*`. Os shaders compilam e desenham num
projeto de teste isolado, mas **nunca foram testados no jogo**.

- [ ] Pedrada: dano em 5 batidas junto das pedras; abate no meio das batidas não quebra nada.
- [ ] Caixão: aparece em cada monstro preso e segue o monstro; tamanho bom em monstro grande.
- [ ] Escudo: fica enquanto há escudo, reage ao levar golpe e desfaz quando quebra; o mago continua visível.
- [ ] Gládio: conferir as 8 direções; a espada cai no sentido da linha e o dano vem no corte. Para o fundo da
      tela a espada fica atrás do mago. Ver se a ponta sai da tela com o zoom usado.
- [ ] Palmas: mãos batem junto com o dano (1,07 s); tamanho com área ampliada (variante).
- [ ] Desempenho e travada no primeiro lançamento (as folhas da espada são grandes: 3072x2304).
- [ ] Online: o outro jogador vê as magias, sem dano duplicado.

## Luz (v0.26.29) — prévia: prompts/previa-luz-isometrico.html

- [ ] Cura Maior: chama turquesa envolve e acompanha o mago andando.
- [ ] Bênção: anel de runas nos pés apaga no sentido horário e some em 60 s.
- [ ] Corrente de Luz: a fênix voa de aliado em aliado virada para o lado certo e some no fim.
- [ ] Círculo Sagrado: vitral do tamanho da área de cura (3 quadrados) e fachos caindo.
- [ ] Espírito de Luz: fadinha ao lado da cabeça nas 8 direções, sem passar na frente do mago.
- [ ] Aura de Bravura: aparece em você e nos aliados.
- [ ] Retorno da Luz: devolve o dano dos últimos 6 s, tira veneno e atordoamento, lótus abre e fecha.
- [ ] Retorno da Luz no automático: só entra com veneno, atordoado ou dano alto recente.
- [ ] Ascensão: asas presas às costas parado, andando, correndo e conjurando, nas 8 direções;
      abrem ao ativar e recolhem no fim. Conferir com roupa, capa e escudo equipados.
- [ ] Voar (primordial) continua com as asas antigas.
- [ ] Online: aliado vê cura, lótus, vitral e a abertura da Ascensão (asas e fadinha não vão pela rede).

## Fogo + Lava: Cometa de Magma e Erupção (v0.26.33)

- [ ] Cometa de Magma: a rocha cai no alvo (inclusive andando), o dano vem no impacto e a lava esguicha.
- [ ] Erupção: cometa, vulcão subindo, erupção e sumiço; o dano vem na batida do cometa.
- [ ] Tamanho do vulcão e da nuvem na tela cheia com o zoom mais longe; monstros atrás do cone.
- [ ] Queda de FPS durante a erupção, e com dois vulcões ao mesmo tempo.
- [ ] Online: aliado vê o cometa e o vulcão.

## Água + Gelo: Lança e Tempestade de Granizo (v0.26.34)

- [ ] Lança de Granizo: jato, congelamento, pausa e disparo; o dano vem no impacto (0,6 s), inclusive com o alvo andando.
- [ ] Lança de perto (alvo colado) e de longe: tamanho da lança e do jato.
- [ ] Tempestade de Granizo: alaga, tromba, congela, trinca, explode e solta lanças em 360 graus; o dano vem na explosão (1,3 s).
- [ ] O atraso do dano (era 0,5 s): dá para acertar monstro andando sem frustrar?
- [ ] Monstros atrás e na frente da tromba; tela cheia com o zoom mais longe.
- [ ] Queda de FPS na explosão (28 lanças) e com duas tempestades; engasgo na primeira conjuração.
- [ ] Conjunto Cataclismo e área tripla: a repetição sai na versão leve.
- [ ] Online: aliado vê as duas magias.
- [ ] Estilhaço de Gelo e fim do Escudo d'Água continuam bonitos (brilho e coroa mexidos).

## Vento + Raio: Lança da Tempestade e Furacão Elétrico (v0.26.35)

- [ ] Lança da Tempestade: vento se junta, dispara, túnel, raio; o dano vem com o raio (0,6 s), inclusive com o alvo andando.
- [ ] Lança de perto (alvo colado) e de longe: tamanho da broca e do túnel.
- [ ] Corrente a partir do alvo: salta para os próximos sem repetir; a força agrada? (dano do Chain Lightning do jogador)
- [ ] Variante dupla: duas lanças, cada uma com a sua corrente. Fica forte demais?
- [ ] Furacão Elétrico: nuvem, funil, compressão, silêncio e raio gigante; o dano vem no raio (1,4 s).
- [ ] O atraso do dano do Furacão: dá para acertar monstro andando sem frustrar?
- [ ] Nuvem cobrindo monstros atrás; tela cheia com o zoom mais longe.
- [ ] Queda de FPS no furacão e com dois ao mesmo tempo; engasgo na primeira conjuração.
- [ ] Conjunto Cataclismo e área tripla: a repetição sai na versão leve.
- [ ] Online: aliado vê a lança, a corrente e o furacão.

## Terra + Natureza: Estaca de Espinhos e Floresta Petrificada (v0.26.36)

- [ ] Estaca: mergulho na frente do mago, corrida por baixo da terra, salto por trás e perfuração; o dano vem na perfuração (0,8 s), inclusive com o alvo andando.
- [ ] Estaca com o alvo colado e nas 8 direções: metade da raiz atrás e metade na frente do monstro.
- [ ] Floresta: árvores, galhos agarrando, onda de pedra, rachaduras verdes e estilhaço; o dano vem no estilhaço (1,6 s).
- [ ] O monstro vira estátua e volta ao normal, também se morrer, renascer ou receber duas florestas seguidas (monstro comum, criatura e chefe grande).
- [ ] O atraso do dano da Floresta: dá para acertar monstro andando sem frustrar?
- [ ] Árvores cobrindo jogador e monstros; tela cheia com o zoom mais longe.
- [ ] Queda de FPS com a floresta e com duas ao mesmo tempo; engasgo na primeira conjuração.
- [ ] Conjunto Cataclismo e área tripla: a repetição sai na versão leve (3 árvores).
- [ ] Flores das magias de Natureza (Trepadeiras, planta do Espinho) sem moldura quadrada.
- [ ] Online: aliado vê a raiz e a floresta.

## Primordiais de Fogo: Ruína, Ruptura, Ascensão e Lança Solar (v0.26.37)

- [ ] Marca da Ruína: o olho segue o monstro, abre a cada golpe, o arco mostra o tempo; no fim escurece e o OLHO explode junto com o dano.
- [ ] Ruína: remarcar o mesmo monstro não cria outro olho; morrer, renascer ou trocar de mapa tira o olho e as rachaduras do corpo.
- [ ] Ruína em monstro pequeno, humano, criatura e chefe grande: altura do olho e posição do símbolo no peito.
- [ ] Ruptura Temporal: o relógio cobre a mesma área do efeito, ponteiros no sentido horário, labareda por passo cada vez maior, pés em brasa só dentro da área.
- [ ] Ascensão em cada invocação e nas 8 direções: o espírito fica atrás, repete o golpe e some no fim ou se a invocação morrer.
- [ ] Ascensão: a bola de fogo causa o dano ao chegar (0,3 s), sem erro se o alvo morrer no caminho.
- [ ] Lança Solar: raio sai de dentro do sol (sem círculo mágico), nas 8 direções e andando; a ponta varre a linha que causa dano. Depois o chão queima 5 s.
- [ ] Todas as magias antigas: sem quadrados nem cortes retos nas chamas e na fumaça (o ruído comum mudou).
- [ ] FPS com as quatro ao mesmo tempo, tela cheia e zoom mais longe; engasgo na primeira conjuração.
- [ ] Online: ver o que aparece para o aliado (as primordiais não são sincronizadas hoje).

## Primordiais de Água (v0.26.40)

- [ ] Eco da Eternidade: o reflexo se levanta ao lado do mago, tem o mesmo equipamento, acompanha quem anda e afunda no fim dos 30 s; a repetição sai dele.
- [ ] Transposição: os dois somem dentro das ondas e reaparecem trocados; a coroa estoura no lugar onde o mago chega.
- [ ] Dízimo da Morte: o alvo continua andando com o coração preso pela corrente; a corrente sai do peito em humanoides, quadrúpedes e monstros grandes.
- [ ] Dízimo aos 10 s: monstro comum congela e fica lento, chefe só fica lento, e a vida volta para o mago.
- [ ] Dízimo com o alvo morto antes: o corpo se parte em blocos de gelo e o monstro volta visível quando renasce.
- [ ] Fenda Dimensional: esteira do ponto de partida até a chegada, com o mago escondido no caminho.
- [ ] Marca da Ruína: a cor no corpo do monstro aparece (o tingimento passou a alcançar o sprite).
- [ ] FPS com o reflexo do Eco ativo (desenha um segundo personagem).

## Primordiais de Vento (v0.26.41)

Arquivos: `godot/scripts/world/primordial_vento_fx.gd`, `nuvem_voadora.gd`, `asas.gd`, `godot/shaders/primvento_*`.

- [ ] Colapso Primordial: dragão enrolado acompanha o mago enquanto carrega; fio de vento no chão mostra o alcance; ao soltar, mergulha e o dano sai na batida (1,3 s), no lugar em que foi solto
- [ ] Colapso: morrer ou trocar de mapa durante a carga e durante o mergulho; soltar cedo e soltar com 10 s
- [ ] Caos Original: três efeitos visíveis (direção invertida, anda sem rumo com o corpo distorcido, sem magia); o corpo volta ao normal no fim; esfera na frente e atrás do jogador
- [ ] Aceleração Ancestral: asas nas 8 direções parado, andando, correndo e conjurando; fecham no fim; com a Ascensão da Luz ativa, só as asas dela aparecem
- [ ] Voar: a nuvem chega, o mago senta, 16 direções, cauda e inclinação nas curvas; pousar, ficar sem mana e morrer voando
- [ ] Voar com cada equipamento (saias, capas, livro, escudo), trocar de equipamento no ar, trocar de mapa voando e lançar magias sentado
- [ ] Voar + Aceleração: asas nas costas de quem está sentado
- [ ] Dois jogadores: o outro vê a nuvem e a pose sentada. O dragão, o caos e as asas ainda não aparecem para o outro
- [ ] Desempenho em multidão com o Caos Original ligado

## Primordiais de Natureza (v0.26.42)

Arquivos: `godot/scripts/world/primordial_natureza_fx.gd`, `guardiao_fx.gd`, `godot/shaders/primnat_*`, `godot/assets/personagens/guardiao`.

- [ ] Singularidade: núcleo, pedras subindo, planeta se fechando; o dano sai junto com a explosão (6 s); raízes em quem chega perto e somem no fim ou se o monstro morre
- [ ] Lei da Matéria nas 8 direções: colunas bloqueiam o caminho por 10 s, correntes ligadas entre vizinhas, parede em pé na tela, terreno que impede alguma coluna; monstro encostado faz brilhar
- [ ] Gênese: monstro comum fica preso; chefe anda com as raízes agarradas e perde vida; raízes acompanham quem se move e soltam quem sai da área; cura em você, aliados e invocações
- [ ] Escudo Primordial: placas encaixam nas 8 direções; andando, encaixam de uma vez; armadura em todas as animações, com livro, cajado e escudo na mão, coletando e morrendo
- [ ] Escudo: golpe acende as placas de luz; com menos de 30% aparecem rachaduras; ao quebrar, estoura nas cores dos dois elementos; ao acabar o tempo, vira folhas; o equipamento volta sempre
- [ ] Escudo + Voar (sentado na nuvem), + Aceleração (asas), + Casca de Árvore antes e depois, trocar equipamento e trocar de mapa com ele ligado
- [ ] Dois jogadores: o outro vê a armadura e a quebra. Planeta, colunas e árvore ainda não aparecem para o outro
- [ ] Desempenho em multidão com a Gênese e a Singularidade ligadas

## Primordiais de Luz (v0.26.43)

Arquivos: `godot/scripts/world/primordial_luz_fx.gd`, `godot/shaders/primluz_*`, `godot/assets/vf/magia/primluz_*`, regras em `prim_ctl.gd` e `prim_ctl_p1.gd`.

- [ ] Refração: cada magia solta a leva (ataque, cura, escudo, bênção, invocação, outra primordial); lançar a própria Refração não solta; levas se sobrepõem; sem inimigo a 10 tiles não sai
- [ ] Refração: dano de cada projétil sai na chegada (25%); conferir se o total não ficou forte demais com magias de recarga curta e com Aceleração e Eco ligados
- [ ] Cristais passam na frente e atrás do personagem, acompanham o voo e voltam ao trocar de mapa
- [ ] Domínio da Morte: dano junto com a onda; sombra e corpo sem cor por 12 s; quem morre vira pó (chefe e aranha nocauteada mantêm a queda normal); essência voa e devolve 4% de mana
- [ ] Silêncio: monstro que entra perde a cor e para de conjurar, e volta ao normal ao sair; disparo contra quem está dentro para na beirada; corpo a corpo continua funcionando
- [ ] Renascimento: cura e proteção na hora; aliado caído só levanta quando a pena chega (cerca de 2 s); penas em volta por 3 s
- [ ] Dois jogadores: o aliado levantado vê as chamas em si. Cristais, eclipse, silêncio e fênix ainda não aparecem para o outro
- [ ] Desempenho em multidão com a Refração ligada lançando magias sem parar

## Classes Arcanista e Druida (v0.26.44)

Plano: `docs/classes-plano.md`. Regras em `godot/scripts/game/pilares.gd`; conferência automática: `--teste-classes`.

- [ ] Personagem antigo: a tela de escolha aparece ao clicar em Jogar e também depois da atualização automática; nível, itens e ouro iguais
- [ ] Personagem novo de cada classe: barra inicial com os dois elementos, primeira luta e treino
- [ ] Espiral: três braços, arrastar para a barra, nenhuma magia da outra classe
- [ ] Automação e Grande Sábio sem invocação na barra; importar código de personagem antigo volta para a tela de escolha

## Cataclismo Primordial: Céu Partido (v0.26.45)

- [ ] Arcanista e Druida: o céu racha, abre em quatro ondas e fecha no fim; cores certas de cada classe
- [ ] Os cacos caem e giram sem piscar nem deixar fitas no céu; nenhum quadrado em volta das peças
- [ ] As lanças batem onde o dano aparece; no Druida nascem cristais e raízes, no Arcanista fogo e raio
- [ ] O instante mudo cobre a tela toda (zoom mínimo, tela cheia) e a explosão vem logo depois
- [ ] Golpe final acerta 10 quadrados em volta de onde a magia foi LANÇADA, mesmo se você andou
- [ ] Trocar de mapa ou morrer no meio: a cena some e não sobra dano nem tela escura
- [ ] Equilíbrio: dano total parecido com o de antes; ver se o golpe final está forte ou fraco

## Progressão por nível (v0.26.46)

- [ ] Personagem novo: começa com ataque e cura; magia nova no 4, 8, 12... com aviso na tela
- [ ] Começo do jogo (níveis 1 a 30) não ficou difícil demais com poucas magias
- [ ] Dano entre os níveis 30 e 120: as melhorias só começam no 122; ver se falta força
- [ ] Personagem antigo: nível mágico igual ao maior que tinha; magias acima do nível aparecem trancadas na barra
- [ ] Grimório: "Requer: nível X" e "melhora no seu nível X" certos
- [ ] Regente no 250: título certo da classe; portal só leva às ilhas depois dele
- [ ] Druida sem o Dízimo da Morte

## Necromancer: Levantar os Mortos (v0.26.47, só no modo mestre)

- [ ] Painel do mestre, aba das criaturas: matar um monstro e clicar em "Levantar os mortos"; o corpo certo vai para a cova
- [ ] Sem morto por perto: escolher uma criatura na lista e clicar; ela sobe do chão perto de você
- [ ] A sombra segue, ataca e some aos poucos quando morre; o monstro original renasce normal
- [ ] Chefe: cova maior, mais mãos e um pouco mais devagar
- [ ] Olhos sem brilho em todos os monstros
- [ ] Quatro patas e bichos pequenos (lobo, rato, aranha): cova no tamanho certo
- [ ] Oito sombras de uma vez: sem engasgar

## Necromancer: Ceifador e regras novas das invocações (v0.26.48)

- [ ] Todas as invocações andam na velocidade do personagem: andando, correndo, lento e em nível alto
- [ ] Invocações do Arcanista e do Druida: cada uma no monstro mais perto dela; com um monstro só, as duas nele
- [ ] Modo passivo: só atacam o alvo do jogador ou quem bateu nelas
- [ ] Painel do mestre, aba das criaturas: botão "Ceifador" e o nível da magia (1 a 12) ao lado
- [ ] Ele caça sozinho; a alma de quem ele mata entra na lanterna e aparece "Almas 3/10"
- [ ] Com 10, ergue a lanterna, ela estoura e 10 aliados sobem do chão
- [ ] Aliados: um em cada monstro da tela; um monstro só, todos nele; sem monstros, em volta do Ceifador
- [ ] Nível 1 da magia contra nível 12: diferença de vida e dano dos aliados (v0.26.49: o golpe da alma chega perto do das suas invocações)
- [ ] Dez almas juntas não deixam a luta fácil demais
- [ ] Ceifador morre ou é dispensado: os aliados somem
- [ ] As 8 direções dele no jogo: manto, lanterna acesa no lugar e corte da foice

## Rei do Abismo, dominados com poderes e olhar para o alvo (v0.26.50)

Painel do mestre: Teleporte > "Campo de testes" (solos lado a lado, sem enfeites nem monstros). Zoom mais longe, tela cheia.

- [ ] Botão "Rei do Abismo", com o nível da magia ao lado: portal, subida, asas abrindo, onda no chão
- [ ] Corte de fogo: a meia-lua atravessa vários monstros e deixa o chão queimando
- [ ] Magia negra só com 3 ou mais inimigos perto; mãos de osso seguram e tudo explode
- [ ] Cura por sangue só abaixo de metade da vida; rugido espanta quem não é chefe
- [ ] Chefe morto perto dele é possuído; outro chefe do mesmo nível ou maior troca de lugar com o anterior; some se o Rei cair
- [ ] Chefe possuído usa o golpe especial e as habilidades dele. Monstro levantado, alma do Ceifador e aliado do mestre também
- [ ] Jogador e invocações sempre de frente para o alvo, inclusive andando para trás
- [ ] As 8 direções do Rei, com o fogo preso à lâmina

## Problema em aberto

No teste da Água, efeitos de Fogo e Lava disparavam sozinhos no personagem (um brilho branco grande
apareceu também no teste do Gelo). Origem não identificada: suspeitos são invocação, conjunto de
equipamento ou primordial.

- [ ] Descobrir o que dispara esses efeitos e se isso é esperado.

## Necromancer em teste e quadrados de luz (v0.26.51)

Teste automático: `--teste-necro` (com `--so-espiral` só as telas). Use o campo de testes, com o zoom mais longe.

- [ ] Criar um Necromancer. Nível 1 com Lança de Osso e Gole de Sangue (v0.26.53); Levantar os Mortos no 4; Chamado do Abismo no 10. As oito seguintes estão no jogo desde a v0.26.56 (lista abaixo).
- [ ] Chamado do Abismo: uma invocação nova em 30, 50, 70, 90, 110, 130, 150 e 170; vaga de chefe em 190 e 210; Rei no 230.
- [ ] Levantar os Mortos perto de vários corpos: até 10 comuns, contando as almas do Ceifador; chefe só com vaga.
- [ ] Usar o Chamado com todos de pé dispensa todos. Com a invocação automática ligada, quem cai volta.
- [ ] Espiral: 12 invocações com retrato e as magias "em breve" apagadas; arrastar uma invocação leva o Chamado para a barra.
- [ ] Online: o outro jogador só vê duas invocações elementais (Ceifador, Rei e sombras ainda não aparecem para ele).
- [ ] Chuva, neblina e nuvens passando, de dia e de noite: não pode haver quadrado mais claro ou mais escuro no mapa.
- [ ] Magias lançadas por alguém no canto da tela, começando pelas mais fortes: a borda não pode aparecer reta.

## Próximas levas (ainda não portadas)

Primordiais dos outros pilares. Acrescentar uma seção aqui a cada uma publicada.

## v0.26.52: neblina sem quinas
- Com o tempo em neblina, zoom mais longe: nenhuma quina ou xadrez de claro e escuro; andar e ver se a névoa fica no lugar.
- O mesmo com céu nublado (sombras das nuvens) e olhando o chão liso em dia limpo.
- À noite, perto de um rio de lava: acesa por inteiro, sem uma metade apagada.

## v0.26.53: ataque e cura do Necromancer, magia nova na barra
- Necromancer já criado: as casas de Bola de Fogo e Cura Maior viram Lança de Osso e Gole de Sangue.
- Lança de Osso nas 8 direções e golpe básico (lasca), de dia e de noite, no zoom mais longe.
- Gole de Sangue com inimigo por perto (o sangue vem dele) e sem ninguém (vem do chão). Cura automática ligada também usa.
- Subir de nível com cada classe: a magia nova entra no primeiro espaço vazio; tirar uma da barra e reentrar: ela não volta.
- Barra cheia: aparece um aviso no registro e a magia fica no Grimório.
- Online: o outro jogador vê a lança e o sangue (não testado com dois jogadores).
- v0.26.54: de dia, com céu limpo, andar na neve com itens brilhantes e lançar magias: sem clarão branco em volta. À noite a luz continua.
- v0.26.55: com um amigo online (os dois atualizados), ficar juntos na cidade: ele aparece no lugar certo, com as invocações.

## v0.26.56: oito magias do Necromancer (níveis 8 a 36)

Teste automático: `--teste-necro --so-novas` (uma só: `--parte=escudo`, `espinhos`, `garras`, `sangria`, `medo`, `lanca`, `explosao`, `transfusao`, `direcoes` ou `custo`). Campo de testes, zoom mais longe, de dia e de noite.

- [ ] Escudo de Osso (8): seis crânios giram com ossos; cada golpe quebra um; no fim estouram. Sem a auréola genérica de escudo.
- [ ] Espinhos de Osso (12): o chão racha na direção do alvo e os espinhos crescem; só quem está na linha é erguido e ferido. As 8 direções.
- [ ] Garras da Sombra (16): a sombra se solta, corre, cresce atrás do alvo, corta três vezes e volta. As 8 direções.
- [ ] Sangria (20): o corte abre, o inimigo pinga sangue andando, e seis pulsos voltam curando você.
- [ ] Medo (24): o rosto sobe atrás de você e grita; monstros em volta fogem. Chefe não foge e fica mais fraco aos golpes.
- [ ] Lança de Sangue (28): atravessa a linha e o sangue de cada acerto volta como cura. As 8 direções.
- [ ] Mago Esqueleto (32, v0.26.89, no lugar da Explosão de Cadáver): dois magos lutam de longe, arremessam o próprio crânio em chamas verdes e ganham
  outro no pescoço. A explosão envenena (1% da vida por segundo, vapor verde no corpo); quem morre envenenado estoura e passa o veneno aos vizinhos.
  Monstro que encosta: eles fogem. Mortos: voltam em 10 s. Com os dois de pé, usar de novo dispensa.
- [ ] Transfusão (36): sem invocação ferida, não gasta nada. Com feridas, você perde vida (nunca abaixo de cerca de 10%) e elas se enchem em três pulsos. O automático só usa com a sua vida alta e a delas baixa.
- [ ] Espiral: as oito com ícone, mana e recarga. Magia nova entra no primeiro espaço vazio da barra.
- [ ] Online: o outro jogador vê o desenho (o dano continua no anfitrião). O escudo de osso dele acompanha a vida do escudo.
- [ ] Conjuntos: com 4 peças do Arcanista, Garras e Sangria ricocheteiam em até dois; com 4 do Cataclismo, a Explosão de Cadáver estoura de novo com metade do dano.

## Necromancer: grupo mais forte e DPS — v0.26.57

- [ ] Com dez mortos de pé, matar monstros de nível maior: Levantar os Mortos troca os mais fracos por eles.
- [ ] Corpo de nível igual ou menor fica no chão e aparece "Seu grupo já é mais forte".
- [ ] Ceifador: só guarda almas mais fortes que o grupo; se três aliados caem, solta três almas sem esperar dez.
- [ ] Rei do Abismo: com dois chefes no chão, possui o de maior nível.
- [ ] Contador de DPS: linha "Aliados" sobe só com as invocações batendo.
- [ ] Boneco de treino: aliados só batem nele quando ele é o seu alvo.
- [ ] **Não testado com duas pessoas:** no mundo de um amigo, o fogo e o veneno dos aliados contam no seu DPS.

## Chefes e invocações — v0.26.58

- [ ] Lutar com um chefe: nome e vida aparecem logo abaixo do Grande Sábio. Fugir até ele largar: a barra some.
- [ ] Dois chefes juntos: a barra mostra o que você escolheu como alvo.
- [ ] O chefe ataca as invocações que estiverem mais perto dele, e a barra continua.
- [ ] Invocação morta: a foto embaixo do retrato escurece, conta 10 segundos e ela volta.
- [ ] Antes dos 10 segundos, o Chamado do Abismo não dispensa as outras.
- [ ] **Não testado com duas pessoas:** no mundo de um amigo, a barra aparece quando o chefe mira em você. Lá, os monstros e os chefes ainda não atacam as suas invocações.

## Necromancer: níveis 40 a 68 — v0.26.59

- [ ] Revoada de Corvos (40): só no botão, o automático não usa. Anda 5 quadrados na direção do alvo, fere quem está no caminho; não atravessa água nem parede. No voo nada fere.
- [ ] Casulo de Sangue (44): 3 segundos sem levar dano e sem andar; estilhaça e fere em volta. No automático, sai com menos de 45% da vida.
- [ ] Praga (48): matar o alvo no meio: o enxame pula para dois vizinhos.
- [ ] Correntes do Abismo (52): com vários presos, bater em um fere os outros (25%). O automático só usa com dois ou mais juntos.
- [ ] Crânios em Chamas (56): seis crânios, cada um atrás de um inimigo perto; se ele morre antes, o crânio procura outro.
- [ ] Pacto de Sangue (60): marcas acesas em você e nas invocações; apanhar divide o dano com elas. Elas nunca morrem por essa divisão.
- [ ] Cegueira (64): borda redonda, sem corte quadrado; quem está dentro vaga perdido. Chefe não se perde, só enfraquece.
- [ ] Prisão de Costelas (68): matar o alvo preso: ele levanta como sombra sua.
- [ ] As oito com ícone, na espiral e entrando sozinhas no primeiro espaço vazio da barra.
- [ ] Chefe: com você perto, ele não larga você por uma invocação, nem depois do rasante do dragão. Afaste-se mais de 8 quadrados: vira para a invocação e, 10 segundos depois, volta para você.
- [ ] **Não testado com duas pessoas:** o amigo vê as oito magias.

## Necromancer: níveis 72 a 96 — v0.26.60

- [ ] Manto da Noite (72): asas nas costas de você e das invocações, sem tapar os personagens; +30% de dano e vida de volta a cada golpe.
- [ ] Hemorragia (76): bater no alvo com o ferimento aberto e esperar 8 segundos: estoura nele e em quem está perto. Se ele morrer antes, estoura nos vizinhos.
- [ ] Marca Rubra (80): invocações correm para o marcado; se ele morre, o coração pula para outro.
- [ ] Muralha de Ossos (84): o anel acompanha você, passa por trás e pela frente dos personagens e corta quem encosta.
- [ ] Maré Rubra (88): a onda chega até a borda da tela e a cura vem no fim.
- [ ] Olho do Vazio (92): a pupila acompanha o raio; ele passa por todos os inimigos perto.
- [ ] Fome das Trevas (96): matar vários: as invocações crescem até o limite e voltam ao tamanho normal no fim.
- [ ] As sete com ícone, na espiral e entrando no primeiro espaço vazio da barra.
- [ ] **Não testado com duas pessoas:** o amigo vê as sete magias.

## Necromancer: níveis 100 a 120 — v0.26.61

- [ ] Toque da Decomposição (100): a podridão passa de um inimigo para o outro quando estão encostados (até oito) e tudo dói mais neles.
- [ ] Cemitério (104): esqueletos correm até inimigos diferentes; no fim as lápides afundam.
- [ ] Banquete Carmesim (108): precisa de corpos na tela; vida cheia para você e as invocações.
- [ ] Ceifa Rubra (112): a lâmina passa por trás e pela frente dos personagens; quem está quase morto cai na hora.
- [ ] Procissão dos Mortos (116): nas oito direções; os sulcos acompanham as rodas.
- [ ] Noite Eterna (120): de dia, 18 segundos com olhos nas bordas da tela; de noite, só a sombra aos pés e o bônus até amanhecer.
- [ ] As seis com ícone, na espiral e entrando no primeiro espaço vazio da barra.
- [ ] **Não testado com duas pessoas:** o amigo vê as seis magias.

## Necromancer: primordiais 277 a 332 — v0.26.62

- [ ] Lua de Sangue (277): a lua desce do meio da tela para o canto e não esconde os botões; o vermelho não atrapalha a leitura.
- [ ] Exército Infinito (291): cada invocação ganha a cópia dela, do outro lado do inimigo.
- [ ] Avatar da Morte (305): andando e lançando magia nas oito direções; no fim o corpo volta inteiro.
- [ ] Coração do Abismo (318): a força do grupo sobe a cada batida e some seis segundos depois da última.
- [ ] Eclipse (332): com um chefe grande e com vários monstros.
- [ ] As cinco com ícone, na espiral e entrando sozinhas no automático.
- [ ] **Não testado com duas pessoas:** o amigo vê as cinco.

## Necromancer: primordiais 345 a 386 — v0.26.63

- [ ] Julgamento das Almas (345): com muitos monstros, com corpos no chão e com um chefe grande.
- [ ] Dragão da Cova (359): voar nas oito direções, lançar magia voando, passar por cima de telhados, pousar e trocar de mapa montado.
- [ ] Fusão Profana (373): com o grupo cheio; morrer, trocar de mapa e deixar o tempo acabar: as invocações têm de voltar.
- [ ] Trono do Rei Morto (386): sentar, andar para levantar, e usar com o automático ligado.
- [ ] **Não testado com duas pessoas:** o amigo vê as quatro (o colosso ainda não aparece para o amigo, só a entrada dele).

## Grande Sábio — v0.26.65

- [ ] Com cada classe no automático: ele não fica parado e troca de magia quando o monstro resiste.
- [ ] Vida baixa: usa a cura certa; bênção, aura e espírito voltam sozinhos.
- [ ] Monstro fraco sozinho: não gasta as primordiais nele.

## Lojas, missões e conversas — v0.26.66

- [ ] Comprar e vender em cada loja; clique duplo; busca com a mochila cheia; "Vender por" pede confirmação quando leva equipamento.
- [ ] Elyra: aceitar, "Levar-me até lá", entregar, missão de chefe e recompensas.
- [ ] Leilão e troca com outro jogador de verdade (só testei com um jogador de mentira).

## Fazendas, couro e ofícios — v0.26.67

- [ ] Criadouro e plantação da cidade (fora do portão norte): olhar as aranhas tecendo por um minuto; colher, plantar e colher de novo.
- [ ] Caçar lobos ou ursos, curtir a pele no Curtume (serraria do Tobias), montar um kit e erguer um criadouro longe da cidade; sair do jogo, voltar e conferir que continua lá.
- [ ] Desmontar: o kit volta e as aranhas vão para o outro criadouro.
- [ ] Trabalhar em cada bancada com um conjunto vestido: a ferramenta certa aparece na mão.
- [ ] Minerar e cortar árvore com o "sem parar" ligado.

## Abertura e menu — v0.26.68

- [ ] Primeira vez depois de atualizar: o filme passa inteiro (uns 15 segundos); da segunda vez em diante, só a batida do nome.
- [ ] Pular com tecla e com clique; "Rever a abertura" no menu.
- [ ] Criar personagem, entrar, voltar ao menu e apagar um personagem de teste.

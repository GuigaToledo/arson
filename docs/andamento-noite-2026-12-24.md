# Andamento da noite de 24/12/2026 (para retomar se parar no meio)

**Para continuar, basta dizer:** "continue o andamento da noite". As ordens completas estão em `docs/ordens-dono-2026-12-24.md`.
Regras: sem perguntas, sem prévias, testar, publicar em levas, nada que gere custo.

## Onde estou agora

Ordens do documento (etapa 9): 9f, os conjuntos em 3D. O nível 1 das três classes sai na v0.26.69; os outros 60 estão sendo produzidos em fila.

## Etapas

- [x] 0. v0.26.59 publicada (magias 40 a 68, mira dos chefes).
- [x] 1. (cancelada) O dono mandou medir o dano só no fim (etapa 8), com todos os combos.
- [x] 2. Peças 3D infernais (Blender).
- [x] 3. Magias 72, 76, 80, 84, 88, 92, 96 — v0.26.60.
- [x] 4. Magias 100, 104, 108, 112, 116, 120 — v0.26.61.
- [x] 5. Primordiais 277, 291, 305, 318, 332 — v0.26.62.
- [x] 6. Montaria dragão esqueleto (mesmo nível da magia de voar do Arcanista: 359) — v0.26.63.
- [x] 7. Primordiais 345 (Julgamento, trocou de lugar com a montaria), 373, 386 — v0.26.63.
- [x] 8. (v0.26.64) Medir os combos com todas as magias e invocações fortes contra o chefe final (`omega_o_fim`) e ajustar os números para chegar perto do Arcanista. Ferramenta pronta: `--teste-dano --voc=necromancer --nivel=500` (`scripts/world/teste_dano.gd`). Primeira medida sem equipamento: Arcanista 500 = 8,4 milhões por segundo.
- [ ] 9. Ordens do documento, das mais leves para as mais pesadas (regra escrita no alto dele):
  - [x] 9a. Grande Sábio — v0.26.65.
  - [x] 9b. Lista de todos os itens por classe, a cada 25 níveis, na wiki — v0.26.66.
  - [x] 9c. Menus de venda, missão e diálogo — v0.26.66.
  - [x] 9d. Fazendas, coleta, construção e couro — v0.26.67.
  - [x] 9e. Abertura épica — v0.26.68.
  - [ ] 9f. Criar os conjuntos em 3D, um nível de cada vez, com ícones.

## Decisões tomadas sozinho

- Montaria no 359 (o mesmo nível de Voar do Arcanista) e Julgamento das Almas no 345: os dois trocaram de lugar.
- Couro: 2 peles viram 1 couro, em 10 faixas de nível; a capa dos livros passou a pedir couro (antes era pele de lobo). As peles antigas continuam servindo.
- Kit de criadouro: 12 toras e 4 couros. Kit de plantação: 10 toras e 2 couros. Quantos lugares: 2 no começo, mais um a cada 50 níveis, até 6.
- Os lugares da cidade continuam onde o dono os pôs no editor de mapas; os novos não podem ficar dentro das muralhas.
- Conjuntos: cada um é um arquivo só (`.conj`, uns 5 MB). O de nível 1 vem no jogo; os outros ficam no lançamento `conjuntos` do GitHub e o jogo baixa sozinho quando alguém veste ou guarda uma peça, conferindo o SHA-256. Motivo: o site do GitHub tem limite de 1 GB e já usa 907 MB.
- Conjuntos: só a própria classe veste; personagem novo começa com o conjunto de nível 1; entrou o lugar da mochila no corpo (dá espaços a mais); 4, 8 e 12 peças dão bônus; caem de chefes e acampamentos e o Brann vende.
- Cores dos conjuntos (pedido do dono em 24/12): Necromancer em preto, violeta, vermelho de sangue e osso; Arcanista em fogo, lava, vento, raio e luz; Druida em folha, casca, couro, terra e pedra. O antigo "do Inverno Profundo" virou "da Gruta de Cristal".
- Abertura sem som: o jogo ainda não tem nenhum áudio. As três frases do filme são minhas; trocar em `ui/abertura.gd` (FALAS).

## Diário

- 24/12, início: v0.26.59 no ar; ordens copiadas do documento; começou a medição de dano.
- 24/12, manhã: v0.26.60 com as magias 72 a 96. Quadros por segundo em tela cheia: 47 a 94 (parado: 103).
- 24/12, manhã: o instalador da v0.26.60 falhou no GitHub (o Godot 4.4 dele não aceita somar listas em constante). Corrigido na v0.26.61, que traz as magias 72 a 120. Antes de publicar, rodar os testes também no 4.4.1 de `E:\\Claude Jobs\\godot`.
- 24/12, manhã: v0.26.62 com as primordiais 277 a 332 (regras em `game/necro_prim.gd`, desenho em `world/necro_prim_fx.gd`, teste em `world/teste_necro5.gd`). Faltam 345 Julgamento, 359 dragão, 373 Fusão e 386 Trono; as folhas 3D já estão renderizadas.
- 24/12: v0.26.63 com Julgamento, dragão montado (`world/dragao_voador.gd`), Fusão (`game/colosso.gd`) e Trono (regras em `game/necro_prim.gd`, desenho em `world/necro_prim2_fx.gd`, teste em `world/teste_necro6.gd`). Todas as magias do Necromancer existem; o colosso ainda não aparece para o amigo no jogo em rede.
- 24/12: v0.26.64 com o dano ajustado. Medida de 100 s, relógio fixo, contra o chefe final (`--fixed-fps 30 --headless -- --teste-dano --voc= --nivel= --seg=100 --equip=20`): nível 500 sem equipamento, Necromancer 4,9 mi/s, Arcanista 3,9 mi/s, Druida 1,1 mi/s; com magias 20 vezes mais fortes pelo equipamento, Necromancer 80 mi/s e Arcanista 73 mi/s; nível 1000 sem equipamento, 17,7 contra 14,4 mi/s. **O Druida ficou quatro vezes abaixo dos outros dois**: não mexi, é decisão do dono.
- 24/12: v0.26.65 com o Grande Sábio novo. Quanto cada magia rende está em `godot/data/rendimento.json`, medido por `--teste-rendimento --voc=` e juntado por `ferramentas/junta_rendimento.py` (medir de novo quando mudar uma magia). Teste: `--teste-sabio`. Medida de 100 s no chefe final, nível 500 sem equipamento: Necromancer 9,8 mi/s, Arcanista 8,8 mi/s (era 3,9), Druida 1,7 mi/s.
- 24/12: v0.26.66 com os menus novos. Peças: `UiKit.montar_janela/cabeca/abas/botao/quadro/pergaminho`, `scripts/ui/vitrine.gd`, `retrato_vivo.gd`, `moldura.gd`. Fotos de todas as janelas: `--teste-menus [--so=nome]` em user://menus. A lista mestra dos conjuntos por classe está em `ferramentas/conjuntos_classe.py` (gera `godot/data/conjuntos_classe.json`; `prontos` diz até que nível já existe no jogo).
- 24/12: v0.26.67 com fazendas, plantações, couro e ofícios. Peças: `world/sitio.gd` (desenho e aranhas), `world/sitios.gd` (os lugares extras), `world/construir.gd` (escolher o lugar), `world/oficina.gd` + `oficina_receitas.gd` (estações e vitrines), `game/construcoes.gd` e `game/couro.gd`; modelos em `ferramentas/sprites3d/fazenda_pecas.py`. Teste com fotos: `--teste-fazendas [--so=parte]` em user://fazendas. Limite: o criadouro e a plantação de um jogador não aparecem para os amigos.
- 24/12: v0.26.68 com a abertura. Peças: `ui/abertura.gd` (filme e cena viva), `ui/mostra.gd` (vitrine do menu), `ui/title_screen*.gd` (menu e telas), `shaders/abertura_*.gdshader`; modelos em `ferramentas/sprites3d/abertura_{pecas,rei,folhas}.py`. Teste com fotos: `--teste-abertura` em user://abertura.
- 24/12: v0.26.69 com o conjunto de nível 1 das três classes. Caminho de um conjunto: `ferramentas/conjuntos_classe.py` (nomes e cores) → `ferramentas/sprites3d/conjuntos_producao.sh` (modela, fotografa e empacota) → `conjuntos_subir.sh` (manda para o lançamento `conjuntos`) → `conjuntos_lista.py <nível máximo>` (só o que está em `data/conjuntos_pacotes.json` existe no jogo e na wiki) → publicar. No jogo: `equipment/item_classe.gd`, `conj_arte.gd`, `conj_carteiro.gd`. Teste com fotos: `--teste-vestir [--classe=] [--nivel=] [--saida=pasta]`.
- 24/12, 13h: v0.26.69 no ar com o nível 1. Lançamento `conjuntos` criado no GitHub. Download testado em perfil limpo (`--teste-vestir --so-baixados`). Achado e corrigido: fechar o jogo com uma folha em leitura derrubava o programa (`conj_carteiro.gd`, `_exit_tree`). As fotos passaram de 24 para 14 amostras (sem diferença visível no tamanho do jogo) e o empacotador agora recusa foto vazia ou estragada e manda refazer.
- 24/12, 13h25: v0.26.70 com os níveis 25 e 50.
- 24/12, 14h: v0.26.71 com os níveis 75, 100 e 125. A mochila de casco, pedra e metal brilhava branca em algumas poses: agora toda mochila é fosca (`conj_itens.py`, `mochila()`); Druida 125 e Necromancer 50 serão refeitos com isso e sobem na leva seguinte.
- 24/12, 14h45: v0.26.72 com os níveis 150, 175 e 200. Tirado o círculo mágico da entrada das invocações do Necromancer (`AnimeArt.invocacao`, parâmetro `runa`).
- 24/12, tarde: v0.26.73 com os níveis 225, 250, 275 e 300; botão de recolher as missões (pedido do dono) e fotos de conjunto sem Grande Sábio nem invocações. Necromancer 50 e Druida 125 refeitos (mochila fosca).

## 24/12, tarde: projeto mudou para o SSD
- Pasta nova: `C:\Claude Jobs\arson`. A antiga (`E:\Claude Jobs\arson`) ficou parada, só para conferência, até o dono aprovar o que apagar.
- O histórico do git no computador caiu de cerca de 19 GB para menos de 1 GB (cópia enxuta; o histórico completo continua no GitHub).
- O ramo local antigo `backup/main-local-2026-12-14` foi guardado em `.git/ramo-antigo-2026-12-14.bundle`.
- Os erros da placa de vídeo (nvlddmkm 153/13) vinham de abrir o jogo (4,5 GB) com três Blenders na placa de 6 GB. Agora `conjunto_classe.py` solta a placa quando existe o aviso de pausa (variável `PAUSA`).
- 24/12: v0.26.74 com os níveis 325, 350, 375 e 400, já produzidos no SSD.
- 24/12: v0.26.75 com os níveis 425, 450, 475 e 500 e a terceira fileira da barra de magias (pedido do dono: 36 casas, Ctrl + números). Conjuntos por classe completos (1 a 500).
- 24/12: v0.26.76 com a quarta fileira da barra de magias (pedido do dono: 48 casas, F1 a F10; cabem as 45 do Necromancer).
- 24/12, 19h: v0.26.77 com o servidor próprio (máquina grátis da Oracle, em São Paulo). Peças no jogo: `net/servidor.gd` (o que fica ligado sem tela), `net/servidor_admin.gd` (ordens, equipe, bloqueios, registro), `net/net_guarda.gd` (limites e conferência de tudo o que chega), `net/net_pedidos.gd` (golpes, efeitos, trocas), `net/net_mundo.gd` (monstros de cada jogador), `net/aliados_rede.gd` (invocações), `gm/gm_rede.gd` e `gm/gm_panel_servidor.gd` (equipe). Na máquina: `servidor-jogo/` (guia em LEIAME.md). Servidor de salas (`servidor/src/index.js`) reserva o lugar do oficial. Testes: `--teste-servidor` (um jogo convidado prova tudo) e jogadores de mentira. Medido no computador com 10 jogadores batendo e invocando: 0 quedas, 30 quadros por segundo, 16 a 38 ms de ping.
- Proteções no GitHub (24/12): ninguém apaga nem reescreve o `main`, robôs só com ações do próprio GitHub e com versão travada, cópias de estranhos só rodam robôs com aprovação, avisos de peças com falha e canal privado para relatar falhas.

## 24/12, noite: login, nomes e Top Rank (ramo `conta`)

- Agentes parados no meio, cada um com um commit de "em andamento" (o caminho nem chegou a commitar). Não juntei nem publiquei esses ramos.
- Conta com usuário e senha: a senha não sai do computador (PBKDF2); o servidor guarda outro resumo com sal. Código de recuperação mostrado uma vez. Oito erros travam por 15 minutos. Dá para jogar sem conta.
- Personagens da conta em `user://contas/<usuário>/` (personagem, mapa e baú). Sobe a cada 90 s se mudou, e ao fechar. O mesmo personagem não abre em dois computadores (a trava cai 3 minutos depois da última notícia).
- Quem entra numa conta vazia pode levar os personagens deste computador; os originais ficam, e uma cópia vai para `copia_deste_computador`.
- Nome de personagem único no servidor, também entre as vagas daqui.
- Top Rank: nível, magia, produção (geral e por ofício), maior dano por segundo e maior cura por segundo. Botão na tela inicial e na aba Progresso.
- A identificação do jogador, que fazia três consultas a cada 15 s, agora faz uma (`/pulso`) a cada 60 s.
- Servidor: classe `Contas` (SQLite, migração v2) em `servidor/src/contas.js`. O worker ainda não foi publicado, então as contas ainda não ligam no jogo de verdade. Testes que passaram: `--teste-conta` no Godot 4.4.1 e no 4.7.2 (CONTA OK) e `node servidor/teste_contas.mjs` (CONTAS OK).

## 24/12, 19h30: onde estou agora

- Servidor oficial NO AR desde 19h21 (mundo principal, versão fbb5f92). Provado nele pela internet: entrada, golpes, eventos e ferramentas de GM; 8 jogadores com 22% de um núcleo e uns 280 KB/s; banir com recusa na volta, silenciar, revogar chave, cópia de segurança; reinício com 6 jogadores dentro e todos de volta.
- Chave de administrador do dono guardada no computador dele; vale na próxima entrada no jogo. Atalho "Arson - Servidor" na área de trabalho.
- Agentes, cada um na sua pasta e ramo (`arson-caminho`, `arson-baus`, `arson-aparencia`, `arson-menus`): ainda trabalhando, nada juntado nem publicado.
- Limite do plano quase no fim às 19h30; renova às 22h30.

### Próximo passo: login (ramo `conta`, pasta `arson-servidor`)

O contrato já existe em `godot/scripts/net/conta.gd`; falta o miolo.
1. Cloudflare: classe nova `Contas` (SQLite, migração v2) com contas, sessões, personagens (número de revisão e quem está jogando), cópias antigas, nomes únicos e recordes.
2. A senha não sai do computador: o jogo faz PBKDF2 e o servidor guarda só um resumo com sal. Mínimo de 8 letras, código de recuperação mostrado uma vez, limite de tentativas.
3. Personagens da conta em pasta própria (`user://contas/<usuario>/`): personagem, mapa e baú da casa. Envio a cada 60 a 120 s se mudou, e ao sair. O mesmo personagem não abre em dois computadores.
4. Oferecer levar os personagens deste computador para a conta, com cópia guardada. Continua dando para jogar sem conta.
5. Trocar as três consultas de 15 s de `player_identity.gd` por uma só a cada 60 s (senão 10 jogadores passam do limite grátis).
6. Nomes sem repetir e Top Rank: nível, magia, produção, maior dano e maior cura por segundo.

## 24/12, 23h: v0.26.78, contas e Top Rank

- O primeiro código do login entrou no ramo `conta` às 20h06, feito por outra ferramenta enquanto o limite do Claude estava esgotado. Revisei e corrigi: senha embaralhada 120 mil vezes (eram 2.500); trocar ou recuperar a senha tira quem estava conectado; código de recuperação vale uma vez; 8 erros travam só para quem errou; sessão guardada como resumo; a conta joga em um computador por vez, porque o baú é um só; levar o personagem para a conta move em vez de copiar (não duplica itens); computador novo busca os personagens antes de mostrar a lista; fechar o jogo guarda em até 5 s; cópias antigas de hora em hora (12).
- Provas: `--teste-conta-rede` com o servidor local (dois computadores de mentira, 30 conferências), `--teste-conta` e `--teste-scripts` no 4.7.2 e no 4.4.1, SINAL ok.
- Worker publicado: versão 82002fca (anterior a6bea46f). Na máquina: `arson conta ver|codigo|soltar|voltar|suspender|liberar QUEM`.
- Limite conhecido: o progresso ainda é calculado no computador do jogador; e quem joga sem conta pode usar um nome que já tem dono.
- Junto: olhar para o alvo só parado (`character/actor.gd`, `--teste-olhar`). Invocação abrindo espaço na luta continua de frente (`passinho`).

## 24/12, 23h50: v0.26.79, baús, summons e barra

- Baús (ramo `baus`): `game/posses.gd` é a fonte única de quanto o jogador tem e de como gasta, tudo ou nada. `HouseStore.gravar_com` grava o personagem com um recibo do novo estado do baú e depois o baú; se o jogo fechar no meio, o recibo termina o serviço uma vez só. Ficaram de fora: leilão, troca, presentes, "vender tudo" e comer automático. Prova: `--teste-baus`.
- `--teste-questfim` está desatualizado desde a v0.26.66 (procura o botão "Preciso de um lugar"): falta consertar o teste.
- Summons: `Progressao.INVOCACOES` (outras classes) e `Necromante.GRUPO` (2 antes do Ceifador; 4, 6, 8, 10, 12, 13, 15, 16, 18). Tabela em `docs/classes-plano.md`.
- Barra: 54 casas (`SpellBar.lugar`). As 6 novas são só do mouse e servem bem para as invocações automáticas.

## 25/12, 0h10: v0.26.80, andar sozinho

- Ramo `caminho`: `game/rota.gd` (buscador, fora da linha principal) e `game/caminho.gd` reescrito. Estrada por padrão (fora dela cada passo custa 3x), portal ativo quando poupa 2 s ou mais, corte reto a 28 passos do destino, ilhas pelos portais. Prova: `--teste-rota`.
- Portal do campo ativo agora abre a lista com "Voltar para a cidade" (antes só ia); o buscador usa os 2 mais próximos na volta.
- `spawns.json`: 6 Ciclopes (níveis 32 a 35, perto de 165, 370) e 5 Necromantes (26 e 27, perto de 215, 365). As missões deles não tinham monstro no mapa.
- `--teste-questfim` com os textos atuais. `--teste-mapa` ainda falha só na janela X (já falhava antes).
- `continent_decor.gd`: `solido()` repete o sorteio de `_tile()`; mudar os dois juntos.

## 25/12, 1h: v0.26.81, portais

- Dono: ida pelo portal ativo mais perto da missão, volta pelo mais próximo, e menu do portal da cidade demorando. A demora era a espera de 1 s de `portal.gd` (a lista monta em 40 ms). Agora `ESPERA_LISTA` 0,12 s parado em cima, raio 1,6; de passagem continua 1 s; andando sozinho para outro lugar não abre.
- `rota.gd`: portal do campo direto para outro portal ativo (`direto`); `ESPERA_PORTAL` 0,5. Prova: `--teste-portal`.
- O jogo do dono travou ao se atualizar às 01:22 (Windows: "parou de interagir") e caiu às 23:37 e 23:57 ao fechar. Causa: fechar o motor com o mundo e a rede vivos; o jogo novo só abria depois de o antigo terminar. Agora `AppUpdate.encerrar`: abre o novo, pausa, para o desenho, fecha a conexão e termina o processo em 0,7 s. Prova: `--teste-encerrar`.
- Ordem do dono (25/12): um teste por vez, com janela só em tela cheia no monitor 1; depois da coruja e dos menus, sem agentes.

## 25/12, 1h45: v0.26.82, menus em abas e coruja do Druida

- Menus: paleta e peças em `UiKit`; teclado e controle em `ui/foco.gd`; entrada dividida em `title_conta`, `title_personagens`, `title_criar`. Importar código só no painel de GM. Prova: `--teste-foco`, `--teste-fotomenu`, `--teste-fototitulo`. Controle de Xbox só simulado.
- Coruja: `prim:coruja` (359), `druida_coruja.py`, rede com o campo `"mt"` (versão antiga mostra a nuvem). Prova: `--teste-coruja`. Falta ver com dois jogadores e com os conjuntos vestidos.
- Top Rank: tabela `banidos` no Worker; o servidor do jogo manda a lista inteira ao abrir e a cada mudança (`servidor_admin.gd _avisar_rank`, ordem `banidos` de `/conta/admin`). Conta suspensa também some. Provado no Worker local.

## 25/12, 2h: v0.26.83

- Barra com 56 casas (14 por fileira); poções saíram dela e viraram caixinhas de `fome_medidor.gd` em cima da sede e da fome (`hud_p1.gd _ajustar_fome`).

- v0.26.84: `quests_hud.gd _tipo_seguido` não passava o jogador para `Quests.completa`, então o que estava no baú não contava e ele seguia caçando.
- v0.26.85: `ItemClasse.renovar` troca peças antigas pelas da classe (cópia do save em `<arquivo>.antes_dos_conjuntos`); oficinas fazem conjuntos por classe; bolsa só de chefe; grupo por convite (`game/grupo.gd`, convites guardados por quem hospeda); seguir, perseguir (X) e pausa (Pause) em `player.gd`/`settings.gd`; PvP por `game/alvo_pvp.gd` + `net_pedidos._pvp` (balde de 4%/s, máximo 15%); rede de captura (`game/rede_captura.gd`, desenho por `ferramentas/rede_captura.py`); morador `npc.gd _solto`. Testes novos: --teste-renovar, -morador, -rede, -perseguir, -pvp, -anfitriao.

# Prompt único: otimização do Arson só para PC

Junta o plano antigo (`prompt-gpu-desempenho.md`, já removido; está no histórico do git) com as ideias novas. Registre o progresso somente em `Arson-Checkpoint.md` (arquivo único de progresso).

Para começar, diga ao Claude: "Leia `docs/prompt-otimizacao-pc.md` e siga a partir da Etapa 0."

---

## Objetivo
O jogo trava no processador e a placa fica quase parada. Reestruture, em etapas medidas, o que hoje é desenhado e calculado por código a cada quadro, para a placa fazer o trabalho gráfico e a thread principal ficar livre. A aparência do jogo deve ser mantida.

**Meta (no PC do dono):** 100 fps em jogo normal e pelo menos 60 fps em batalha pesada (40 monstros, combo de todas as magias). É a meta, não uma promessa: se não der, mostre com medidas até onde dá e o que faltaria.

## Decisões do dono (valem para todas as etapas)
1. **Somente instalador do Windows** (app `arsonpc`). O dono decidiu em 19/12/2026 que Web (navegador) e Android saem do projeto: não precisam mais funcionar, ser testados nem publicados, e podem ser limpos (ver Etapa 1B, que define a ordem segura). Não gaste tempo mantendo compatibilidade com eles.
1b. **Renderizador: Vulkan** (decisão do dono, 19/12/2026), ou seja, Forward+ ou Mobile com o driver Vulkan. Não usar Direct3D 12 nem OpenGL como alvo.
2. O jogo continua **2D**. Não converter para 3D e não mexer em `3d/`.
3. **Multithreading liberado pelo dono (19/12/2026), com cuidado:** da última vez que foi tentado (renderização e física em outra thread da engine, via `override.cfg`) o jogo parou de abrir e nunca se descobriu o motivo. Siga a **Etapa 2B** (investigar a causa primeiro; testar só em cópia e com perfil separado; nunca deixar o jogo real sem abrir).
4. **Efeitos de qualidade avançada continuam valendo.** Não invalide nem apague. Se algo for pesado, otimize ou deixe configurável.
5. **Escolhas importantes** (renderizador, remover algo, mudar arquitetura, mudar de linguagem): mostre as opções com prós e contras ANTES de decidir.
6. **Publicação automática:** ao terminar cada etapa verificada, faça commit e push para o GitHub (o site atualiza sozinho). Só publique se a verificação passar com 0 SCRIPT ERROR. Se não passar, corrija ou desfaça e não publique.
7. Não mudar dano, alcance, mana, recarga nem comportamento de combate sem perguntar. Nada pago.

## Ambiente e fatos medidos (confira antes de confiar, podem ter mudado)
- PC: Xeon E5-2697 v3 (núcleo individual lento), GTX 1660 Ti (6 GB), 32 GB de RAM. Projeto em `godot/`, renderizador `gl_compatibility`. Testar com o Godot 4.7.2 de `C:\Godot`.
- 18/12/2026, app aberto: CPU total 15%, placa 14%, mas a thread principal do Arson no limite. RAM do app: ~520 MB.
- 14/12/2026, 40 monstros atacando: ~12 a 16 fps; física ~15 ms por passo (até 3 passos por quadro); renderização no processador ~15 ms; placa ~8 ms. Com a física dos monstros desligada: 63 fps. Cenário vazio: 97 fps.
- Rampa de monstros sem magias (fps): 1: 116; 4: 106; 8: 63; 12: 52; 16: 41; 24: 26; 40: 16. Com combo: 1: 55; 8: ~30; 40: ~12.
- Contagem no código (confirmar): ~80 `func _draw`, ~120 `queue_redraw`, 21 `CPUParticles2D`, 20 `ShaderMaterial`, nenhum `GPUParticles2D`. A cidade tem ~25 mil nós.
- Pontos prováveis: `scripts/world/elem_art.gd`, `anime_art.gd` (visual anime novo, tudo desenhado por código), `spell_art_p*.gd`, `spell_fx.gd`, `magia_fx.gd`, `scripts/game/monster*.gd`, `scripts/character/*`.
- Infra que já existe (reaproveitar, não recriar): `godot/scripts/game/perf.gd` (dormir monstros longe, esconder cenário/luzes longe, LOD de personagem, resolução automática), `Prof` (`ARSONPERF`, `ARSONQ`, `ARSONCENSO` com `--prof`), Modo 60 fps, benchmark `--teste-fps-combate` e `--teste-fps=rampa|rampacombo`.

## O que já foi tentado: NÃO repetir sem evidência nova
Aplicado e publicado: cenário longe escondido, LOD de equipamento, qualidade em 10 níveis, rede 20x/s, varreduras do mapa divididas entre quadros, nomes e botões em lote, Modo 60 fps, física a 30 Hz em batalha com fps < 35 (v0.19.199), dano somado por segundo.

Testado sem ganho fora do ruído (descartado): efeitos adaptativos, IA espaçada (1/2/3), lote de triângulos, pré-alocação, limite de enfeites em luta, colisão monstro×monstro desligada (ganho pequeno), efeitos congelados, esconder visual/nomes/luzes em teste de física. Se quiser retomar algum, traga uma medição nova que justifique.

## Histórico do multithreading (do `changelog.json`)
- v0.19.111 a 0.19.115 (dez/2026): opção "Renderização em outro núcleo" (thread de renderização) e depois "Física em outro núcleo" (física 2D em outra thread), ligadas no app do Windows e com desligamento automático "se o jogo não abrir".
- v0.19.121: "em alguns PCs o jogo fechava ao abrir"; deixou de ligar sozinha.
- v0.19.126: a opção foi removida do menu porque impedia o jogo de abrir; o jogo apaga qualquer sobra dela ao abrir (procure esse código no boot antes de testar de novo, para ele não apagar o teste).
- A causa **não está registrada**. O desligamento automático não bastou. Hipótese a verificar (não é fato): são recursos experimentais da engine e o projeto usa o renderizador `gl_compatibility` (OpenGL), onde a thread de renderização da engine é a menos estável.

## Lições da tentativa anterior de GPU (quebrou o jogo no GitHub)
- `GPUParticlesProcessMaterial` **não existe** no Godot 4. O correto é `ParticleProcessMaterial`.
- Não marque nada como pronto sem rodar o projeto e conferir **0 SCRIPT ERROR / Parse Error**.
- Não edite `project.godot`, `settings.gd`, `prof.gd`, `perf.gd`, `island.gd` nem autoloads/class_name sem necessidade e sem avisar.
- O histórico do que foi descartado está no git (`151f5b9..d061e47`).

## Regras de trabalho
1. Leia `AGENTS.md`, `README.md` e `Arson-Checkpoint.md`. Rode `git status` antes de começar: outro agente pode estar editando; não reverta nem commite trabalho que não é seu.
2. Medir: janela normal no monitor 1 (`--screen 0`), `APPDATA` separado (nunca o perfil real), **avise o dono antes de abrir janelas**. `--headless` não serve para medir desenho nem `--fixed-fps`. Repita cada medida pelo menos 3 vezes (ruído alto) e informe mediana e p90.
3. Verificar: skill `code-verify` obrigatória antes de aplicar/commitar. Rodar os testes de regressão (`--teste-gm`, `--teste-primordial`, `--teste-arte*`, `--teste-espiral`, `--teste-pilares`). Mostrar comando e evidência; sem evidência, é UNVERIFIED.
4. Uma etapa por vez: mudar, verificar, medir antes e depois, comparar capturas de tela da aparência, registrar em `Arson-Checkpoint.md`. Se não houver ganho fora do ruído, **desfazer e dizer**.
5. Commit no padrão do projeto (`v0.19.xxx: ...`) e changelog. Não deixar arquivos soltos (`bench.js`, `teste_*` temporários na raiz ou em `godot/scripts`). Segredos nunca vão para commit.
6. Não invente resultado.

---

## Etapa 0 — Medir e planejar (sem mudar o jogo)
Meça com `--teste-fps-combate` e `--teste-fps=rampa|rampacombo`. Separe o custo por sistema: desenho por código, partículas, luzes, nomes/barras, animação de personagens, cenário, física/IA. Perfile **por dentro** o passo de física dos monstros (é o maior custo medido: ~15 ms × 3 passos).

Entregue uma tabela: o que mais custa, ganho esperado, risco e ordem proposta. Hipótese a confirmar: em batalha o maior custo é física/IA; em jogo normal é desenho por código. **Espere a aprovação da ordem** e depois siga sem parar de etapa em etapa (regra 6 das decisões), parando só nos pontos de escolha.

## Etapa 1 — Migrar para Vulkan (medir primeiro, depois aplicar)
O dono escolheu Vulkan. Falta decidir só o **renderizador**: Forward+ ou Mobile (ambos usam Vulkan; o Mobile tem custo base menor e costuma servir bem em 2D).
1. Numa cópia do projeto, meça o `gl_compatibility` atual contra Forward+ e Mobile com `driver.windows="vulkan"`: fps (mediana e p90), draw calls, tempo de quadro, RAM e memória de vídeo.
2. Confira se shaders (`godot/shaders/`, `post.gdshader`, `ShaderMaterial`), luzes 2D, partículas, `CanvasItem` com `_draw` e o pós-processamento continuam com a **mesma aparência** (capturas lado a lado). Corrija o que quebrar ao migrar (nomes de recursos, filtros, `features` do `project.godot`, que hoje diz "GL Compatibility").
3. Anote se o renderizador muda a estabilidade ou o comportamento do multithreading (Etapa 2B).
4. **Mostre a tabela com as duas opções (Forward+ e Mobile) e espere a escolha**; depois aplique no projeto real, verifique (0 SCRIPT ERROR, abre o app exportado `arsonpc`) e publique. Se algo não renderizar igual e não tiver conserto simples, volte ao `gl_compatibility` e diga.

## Etapa 1B — Limpar Web e Android; só instalador do Windows
O dono quer o projeto só com o instalador do Windows. Isso apaga coisas, então siga esta ordem para ninguém ficar sem jogo:
1. **Levantar** (sem apagar): liste tudo que existe só por Web/Android: presets de export em `godot/export_presets.cfg`, a pasta `godot/web/`, o build web na raiz (`index.html`, `index.js`, `index.wasm`, os `index-*.pck`, `manifest.webmanifest`, etc.), o app Android (`android/` em `E:\Claude Jobs`, cenas `app_inicio` para Android, aviso de atualização do app), os trechos de código com qualidade/modo celular e toque, as regras de GitHub Actions em `.github/` que geram o build web e Android. Mostre a lista ao dono.
2. **Entrega e atualização (decidido pelo dono em 19/12/2026):** a primeira instalação é **baixada pelo site**, e as atualizações continuam **automáticas, do jeito que funcionam hoje** (verificação ao abrir, aviso na tela e botão para atualizar; veja `version.json`, `app_inicio.tscn` e o código do atualizador do `arsonpc`). Não troque o mecanismo: descubra como ele funciona hoje, tire só o que for específico de Android/Web e mantenha o resto. Se achar algo que precise mudar para o Windows, mostre as opções antes.
3. **Primeiro** deixe o instalador do Windows publicado no site, com link de download funcionando (a página inicial do site passa a ser a página de download, com a versão atual). Teste o ciclo completo: baixar e instalar do zero, abrir, receber uma atualização nova automaticamente. Confirme que o dono e os amigos conseguem baixar e jogar.
4. **Só depois** remova o build web e Android do repositório e dos workflows, num commit separado (`v0.19.xxx: remove Web e Android`), para dar para voltar pelo git. Não apague histórico, `3d/` nem o servidor do multiplayer (`servidor-jogo/`, `arson_net.js` só se for usado apenas pelo navegador: confirme antes).
5. Depois da remoção, simplifique o código que existia por causa do celular (modos de qualidade leves, toque, resolução automática para celular), **sem apagar efeitos visuais avançados** e medindo antes e depois. Pergunte antes de remover qualquer coisa que o PC também use.

## Etapa 2 — Física e IA dos monstros (maior custo em batalha)
Proponha e meça cada item separadamente:
- Colisão por camadas e máscaras mais enxutas; colisão monstro×monstro mais barata (já deu ganho pequeno, só se somar com outros).
- Busca de alvo por área (grade espacial) em vez de varrer todos os monstros.
- Monstros longe ou fora da tela pensando e andando com menos frequência (a base já existe em `perf.gd`; veja o que ainda falta).
- Textos de dano e efeitos com reaproveitamento (pool) em vez de criar e destruir.
Não mude dano, alcance nem comportamento de combate.

## Etapa 2B — Multithreading (investigar a falha antes de tentar)
O Xeon tem muitos núcleos lentos e a thread principal está no limite, então vale tentar, mas sem repetir o erro anterior.

1. **Descobrir por que o jogo não abria.** Procure nos logs do app (`file_logging` está ligado; `%APPDATA%\Godot\app_userdata\Arson\logs` e o log do Godot), no histórico do git entre v0.19.111 e v0.19.126 (commits que mexeram em `override.cfg`, `boot.gd` e no menu de gráficos) e no código que apaga a sobra da opção. Relate o que achar. Se não achar a causa, diga isso.
2. **Opções a apresentar ao dono (ele escolhe):**
   - **A) `WorkerThreadPool` nos scripts (recomendada, menos risco):** não muda a engine nem o `override.cfg`, então não afeta a abertura do jogo. Tirar das threads só cálculo puro: busca de alvo, escolha de rota/pathfinding em lote, preparação de chunks e dados dos monstros em arrays; a thread principal só aplica o resultado (mover nós e mexer na física continua na principal). Nada de tocar na árvore de nós fora da principal.
   - **B) Física 2D em outra thread da engine** (`physics/2d/run_on_separate_thread`): exige que nenhum script leia ou mude a física fora do `_physics_process`. Risco alto num projeto com muitos scripts.
   - **C) Thread de renderização da engine:** foi a que impediu a abertura. Só testar depois do experimento de renderizador (Etapa 1), em cópia do projeto, e só se a causa do problema antigo estiver explicada.
3. **Protocolo de segurança para qualquer teste de thread:**
   - Trabalhar numa cópia do projeto e com `APPDATA` separado; nunca no perfil real.
   - Testar a abertura do jogo 5 vezes seguidas e a abertura do app exportado (`arsonpc`), não só o editor.
   - Ter o desligamento automático (se não abrir, volta ao modo normal) **e** um jeito de o dono desligar sem abrir o jogo (ex.: apagar um arquivo ou argumento de linha de comando).
   - Medir antes e depois (mediana e p90, 3 vezes). Sem ganho fora do ruído, desfazer.
   - Não publicar sem a abertura confirmada em teste.

## Etapa 3 — Efeitos de magia: de `_draw` para a placa
Piloto com **uma** magia primeiro, depois as demais. Trocar `_draw` + `queue_redraw` por sprites animados (flipbook em atlas), `MeshInstance2D`/`Sprite2D` com shaders (animação por `TIME` e uniforms) e `GPUParticles2D` com `ParticleProcessMaterial`. Gerar as imagens a partir do próprio desenho atual (renderizar uma vez e salvar) para manter o visual. Alvo principal: `anime_art.gd` (projéteis, áreas, escudos, Luz, cone/linha, invocações e a cena de magia forte).

## Etapa 4 — Auras, escudos, anéis e marcas no chão
Imagem única animada por shader no lugar de desenho por código a cada quadro.

## Etapa 5 — Partículas
Migrar `CPUParticles2D` (21 usos) para `GPUParticles2D`, conferindo que a aparência e o desempenho melhoram no renderizador escolhido. Manter `CPUParticles2D` onde não valer a pena.

## Etapa 6 — Repetições
Muitos objetos iguais (projéteis, fragmentos, gotas, folhas) em `MultiMeshInstance2D`.

## Etapa 7 — Personagens e monstros desenhados por código
Converter em sprite sheets prontas, onde a medição mostrar custo.

## Etapa 8 — Cenário e interface
Níveis de qualidade (vem do plano antigo): o máximo fica igual ao de hoje; os níveis baixos podem reduzir a quantidade de efeitos.

Juntar texturas em atlas, reduzir trocas de material e variedade de shaders, só redesenhar quando o dado mudar (nomes, barras de vida, HUD), e conferir se o mapa pode usar `TileMapLayer` onde hoje há um nó por peça (mostrar opções antes, são ~25 mil nós na cidade). Não processar o que está fora da tela.

## Etapa 9 — Usar a memória (perfil só do app de PC)
Sobra RAM (32 GB; o app usa ~520 MB). Troque trabalho repetido do processador por coisas guardadas, com limite configurável:
- Carregar na abertura ou na tela de carregamento (em segundo plano) texturas, atlas, sprite sheets, shaders e cenas de combate, e aquecer shaders para não engasgar no primeiro uso.
- Guardar resultados recalculados a cada quadro (desenhos prontos, caminhos, buscas, atributos) e atualizar só quando o dado mudar.
- Manter áreas vizinhas do mapa já carregadas.
Meça RAM e memória de vídeo antes e depois: usar mais memória só vale se reduzir tempo de quadro ou engasgos.

## Etapa 10 — Rede (só se a medição mostrar custo)
No servidor (`servidor-jogo/`), mandar a cada jogador só o que está perto dele e só o que mudou. Mostrar as opções antes de mudar o protocolo.

## Etapa 11 — Último recurso
Com os números no `Arson-Checkpoint.md`, se ainda houver gargalo, mostre as opções (C# ou GDExtension nos loops mais pesados) com custo e benefício. Não mude de linguagem sem aprovação.

## Fechamento
Tabela final no `Arson-Checkpoint.md`: antes e depois de cada etapa (fps mediana e p90, draw calls, tempo de física e de renderização, RAM e memória de vídeo), o que foi descartado e o que ficou pendente.

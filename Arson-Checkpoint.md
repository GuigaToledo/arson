# Arson — Checkpoint Oficial (PC / FPS)

> **Arquivo único de progresso.** Toda IA que trabalhar no Arson deve ler este arquivo antes e
> atualizá-lo ao final de cada etapa. Não criar outros checkpoints/perf/plano soltos: este é o
> único. `checkpoint.md` na raiz é de outro assunto (config de modelos) e não deve ser usado.

Última atualização: 2026-12-11 (sessão OpenCode)

---

## Objetivo atual (PC — celular depois)

**Chegar a 100 fps no jogo normal e no mínimo 60 fps em batalha pesada no PC**, medindo com:
- muitos monstros por perto;
- combo de **todas** as magias, sem esperar recarga;
- personagem **vento/raio nível 500**.

Celular fica para outra etapa (não mexer no comportamento mobile sem pedido).

---

## Onde o trabalho parou

Último commit publicado: **v0.19.197** (`d45a313`), todos os builds verdes, nada pendente de envio.

A sessão anterior (Claude Code) otimizou celular e criou a opção **Modo 60 fps**. Resultado medido
no PC com o combo pesado (nível 600, qualidade 3, boneco de teste):

| Cenário (PC, mesma máquina) | fps |
|---|---|
| Parado (vila/rua) | ~77 |
| Combo sem Modo 60 fps | 22–24 |
| Combo com Modo 60 fps | **34** |
| Sem HUD e telas (parado) | 153 |
| Sem luzes (parado) | 109 |
| Combo — desenhos por quadro | ~1.146 → 384 com Modo 60 |

O próximo corte indicado na sessão anterior: **os próprios desenhos das magias e as invocações**.
Foi exatamente onde parou.

---

## O que já foi feito (resumo do que NÃO precisa refazer)

- v0.19.125: cenário longe da tela escondido.
- v0.19.123: LOD de equipamento quando o FPS cai.
- v0.19.150: 10 níveis de qualidade, clima otimizado.
- v0.19.175: rede 20x/s, medição de FPS por partes (`Prof`).
- v0.19.188: carregamento 3x mais rápido, celular mais leve.
- v0.19.189: celular não desenha chão/enfeites fora da tela.
- v0.19.192: celular desenha só monstros perto da tela.
- v0.19.194: varreduras do mapa divididas entre quadros.
- v0.19.195: nomes e botões de magia desenhados em lote.
- v0.19.196: opção **Modo 60 fps** (Menu → Gráficos).
- v0.19.197: toque no minimapa abre o mapa grande no celular.

Infra já existente em `godot/scripts/game/perf.gd`:
- dormir monstros longe (`_dormir_monstros`), esconder cenário longe (`_cull_cenario`),
  apagar luzes longe (`_cull_lights`), LOD de personagem, resolução automática,
  estatísticas via `Prof` (`ARSONPERF`, `ARSONQ`), censo de nós (`ARSONCENSO`).

---

## Como medir (benchmark oficial)

Godot usado: `C:\Claude Jobs\Godot\Godot_v4.7.2-stable_win64_console.exe`.

- Teste de FPS já existente (parado, por locais + desligando partes): flag `--teste-fps`
  (código em `godot/scripts/world/island_p6.gd`).
- **Batalha pesada:** flag `--teste-fps-combate` (adicionada nesta etapa — ver abaixo).
  Ela monta vento/raio nível 500, enche a tela de monstros e solta o combo completo,
  medindo fps/mediana/p90 com Modo 60 desligado e ligado. É a régua oficial do objetivo.

Rodar a partir de `godot/`:

```powershell
$S = "$env:TEMP\arson-perf"; New-Item -ItemType Directory -Force $S | Out-Null
& "C:\Claude Jobs\Godot\Godot_v4.7.2-stable_win64_console.exe" --max-fps 0 -- --teste-fps-combate 2>&1 |
  Tee-Object "$S\combate.log"
```

Observações:
- Não usar `--headless` para medir fps de desenho: headless não renderiza.
- `--fixed-fps` também distorce a medição; só usar para testes de lógica.
- O benchmark NÃO altera arquivos do jogo (diferente dos scripts soltos da sessão antiga).
- Sempre registrar o número medido neste checkpoint (data + resultado).

---

## Próximos passos (em ordem)

1. [ ] Criar benchmark permanente `--teste-fps-combate` (sem patch temporário em `island_p7`).
2. [ ] Medir baseline atual com ele e registrar aqui.
3. [ ] Otimizar desenhos das magias (partículas/poças/traços) no PC — medir de novo.
4. [ ] Otimizar invocações (quantidade e desenho) — medir de novo.
5. [ ] Repetir até 100 fps normal / ≥60 fps no combo pesado.
6. [ ] (Depois) levar os ganhos seguros para o celular.

---

## Regras para não deixar arquivos soltos

- Não criar `bench.js`, `corpoN.gd`, `teste_*` temporários na raiz nem em `godot/scripts`.
  Benchmark oficial = `--teste-fps-combate` dentro do projeto.
- Se precisar de um teste pontual, usar a pasta temporária do sistema e apagar depois.
- Commits e changelog seguem o padrão do projeto (`v0.19.xxx: ...`).
- Antes de publicar: rodar o teste de regressão `--teste-gm` e checar `git status`.
- Perfil de teste separado: definir `APPDATA` para uma pasta temporária, para não sujar o save real.

---

## Ambiente / pegadinhas conhecidas

- Rodar de `C:\Claude Jobs\arson\godot` (onde está `project.godot`).
- Em teste headless o jogo usa `island.tscn`; builds `arsonpc` usam `app_inicio.tscn`.
- A cidade tem ~25 mil nós; o censo (`ARSONCENSO`) só aparece com `--prof`.
- Save/config ficam em `%APPDATA%\Godot\app_userdata\Arson\arson_config.cfg`.
- Nada de GUI/janela em testes automáticos de lógica; para fps de verdade, janela normal.

---

## 2026-12-11 — Claude Code: física dos monstros (monitor esquerdo, --max-fps 60, 40 monstros parados)

Ruído alto: a mesma configuração deu 20 e 39 fps em rodadas diferentes. Só valem diferenças grandes.
- `ocultar` (esconder visual), `nomes`, `luzes` desligados: sem ganho mensurável (22–26 fps).
- `colisao` desligada: 20 → 24 fps, fis 12,8 → 9,8 ms.
- `phys30` (física a 30 Hz): 20 → 35 fps, passos/quadro 2,8 → 0,85.
- `inerte` (monstros não pensam nem andam): fis 4 ms; com `colisao` junto: 48 fps.
- Conclusão: o custo é o passo de física/IA dos 40 monstros (≈8 ms por passo, repetido 2–3x por quadro quando cai). Caminho: passo menor para monstros longe do jogador, e colisão monstro×monstro mais barata.
- Opencode tinha editado de novo `project.godot`, `settings.gd`, `prof.gd`, `perf.gd`, `island.gd` (autoloads/class_name); revertido. Não repetir.

## 2026-12-14 — monitor 1, tela cheia, sem limite de fps (180 Hz), 40 monstros atacando
- Publicado v0.19.198: monstro que pensa de 3 em 3 andava a 1/3 (273 px → 91 px em 2 s); corrigido em `_deslizar`.
- Base 12–14 fps; física dos monstros desligada: 63 fps, fis 0,66 ms (contra ~15 ms/passo, 3 passos/quadro).
- IA 1/2/3: sem diferença (9–10 fps, com habilidades). Sem habilidades: 12. Efeitos congelados: sem ganho.
- Sem colisão monstro×monstro: 12 → 12–15 fps, fis 20 → 16 ms. Ganho pequeno; não aplicado.
- Cenário vazio: 97 fps.
- Próximo: medir com 15 monstros (luta realista); perfilar o passo de física por dentro.

### 2026-12-14 (tarde) — rampa de monstros, PC, monitor 1. TESTES PAUSADOS a pedido
- Monstros atacando, sem magias (fps nível 1 / nível 10): 1: 116/108; 4: 106/79; 8: 63/60; 12: 52/46; 16: 41/37; 24: 26/19; 32: 19/15; 40: 16/12.
- Com combo de todas as magias (nível 1): 1: 55; 2: 41; 4: 24–44; 8: 29–31; 16: 19–24; 40: 11–13.
- Janela 640x360 = tela cheia: limite é o processador, não a placa.
- 40 monstros: quadro ~70 ms; física ~15 ms/passo x3; renderização CPU 15 ms, GPU 8 ms.
- Física 30 Hz no PC: 40 monstros 14→17,5 fps sem magias; sem ganho (ou pior) no combo. Não aplicado.
- Benchmark: `--teste-fps=rampa|rampacombo --bench-nivel=N --bench-rampa=4,16,40` (island_p6.gd, sem commit).

### 2026-12-14 — v0.19.199 publicada
- Física a 30 Hz no PC em batalha com fps < 35: 24 monstros 15 → 32 fps; 40: 13 → 19.
- Descartado (sem ganho): efeitos adaptativos, IA espaçada, lote de triângulos, pré-alocação (cópia em E:\Claude Jobs\backup-opencode\descartado-2026-12-14.patch).

### 2026-12-14 — v0.19.200: dano somado por segundo
- Combo (nível 1, 1/1/1/8/16 monstros): antes ~56-61/41-43/40/27-29/22-25; depois 58-66/42-46/41-45/32-33/23-24 fps. Ganho dentro do ruído; o ganho é de leitura.
- Limite de enfeites em luta (cheio > 5): ~4%, ruído; descartado. Falta testar redesenho 3x mais lento em luta pesada.
- `--teste-bonecos` já falhava antes (rato protegido=false) e não se encerra sozinho.

## Grande Sábio — Fase 1 (2026-12-16)
- Automação virou Grande Sábio (aba do menu). Só usa as magias que já existem; nada de magia nova, dano, mana ou recarga mudados.
- Escolha de ataque pesa fraqueza/resistência do alvo e nº de inimigos juntos (área/cone/linha); controle (cc) no alvo mais perigoso, sem controle que o elemento do monstro ignora. Código: player_p4.gd (`_ataques`, `_sabio_controle`), player_p5.gd (`_sabio_tick`).
- Painel `ui/sabio_painel.gd` (《Aviso》《Análise》《Resposta》, letra por letra, brilho por estágio) e textos em `game/sabio.gd`. Opção "sabio" em Settings.auto. Pendente: testar no jogo; fases 2 a 6 (só visual das magias existentes).

## Grande Sabio / Visual B1 (2026-12-17)
- B1 (leve) concluido: opcao "Clarao de impacto" ligavel/desligavel em godot/scripts/game/settings.gd (clarao_impacto, padrao ligado, helper Settings.clarao_impacto()) e toggle na aba Graficos (godot/scripts/ui/game_menu_p1.gd). So chave/interruptor; clarão visual nao implementado (conforme B1).
- Verificacao: carga headless Godot 4.7.2 (--headless --path . --quit-after 25, APPDATA separado) => exit= script_errors=0 (2x). Nao verificado em tela.

## Grande Sabio / Visual B2 (2026-12-17)
- B2 (leve) concluido: funcao de estagio visual por nivel do elemento em godot/scripts/world/estagio_fx.gd (estagio 1-5: 1-99/100-249/250-499/500-999/1000+; estagio_fusao usa menor nivel). Teste simples godot/scripts/tests/teste_estagio_fx.gd.
- Verificacao: --script res://scripts/tests/teste_estagio_fx.gd => B2 nomes=Fraco,Médio,Forte,Absurdo,Lendário + B2 OK (script_errors=0). --editor --quit-after 40 e carga --quit-after 25 => script_errors=0. Nao ligado a efeitos visuais ainda. Limites depois ajustados a pedido para 100/200/300/400 (estagio 1 <100; 2 >=100; 3 >=200; 4 >=300; 5 >=400) e o teste atualizado.

## Grande Sabio / Visual B3 (2026-12-17)
- B3 (médio) concluido: overlay de estagio ligado a projetil e area de todos os elementos em godot/scripts/world/spell_art_p1.gd (`estagio_overlay`, estagio 2=dois anéis, 3=faíscas+anel, 4=runa+anel, 5=onda+clarão) e godot/scripts/world/spell_art_p3.gd (`area` chama o overlay com escala proporcional ao raio). Estagio vem de `EstagioFx.estagio(elem_level(el))` nos pontos de spawn (`player_p3.gd`/`player_p4.gd`). Sem tremor de tela; respeita emissores/Modo 60.
- Verificacao: `--headless --path . -- --teste-primordial` (APPDATA separado) => termina sozinho com `PRIM OK`, sem SCRIPT ERROR/Parse Error; `NOVAS lanca/renasc/cata` e magias de fogo/agua/vento/terra/forcing todas com `lancou=true`. Limites headless sao metrica do teste, nao falha. Nao verificado: aparencia real na tela (cores/tamanho dos anéis e da runa em combate),arraste/toque, online.
- Decisao: `estagio_overlay` ganhou parametro `escala` (padrao 1.0) para areas grandes nao ficarem com anel minúsculo; nada de dano/mana/recarga alterado. Testes `--teste-fps-combate` NAO rodados (regra do briefing).

## Grande Sabio / Visual B4 - Fase 5 Luz (2026-12-18)
- B4 (parcial, medio) concluido: visuais dedicados para Corrente de Luz (SpellArt.light_chain, fitas douradas entre aliados), Espirito de Luz (light("spirit"), estrela que pousa no ombro) e Ascensao (light("ascensao"), asas de luz + coluna). Chamadas em player_p3.gd (chainheal, spirit, immortal) e espelho em net_sync.gd (spirit, immortal). Sem dano/mana/recarga alterados.
- Respeito ao briefing: escudo fundido NAO desenhado (foi removido do jogo); mudanca testada foi revertida. Nao rodado --teste-fps-combate.
- Verificacao: cena temporaria headless com os tres efeitos executados => B4 LIGHT OK, sem SCRIPT ERROR/Parse Error; --teste-primordial (APPDATA separado) => PRIM OK, exit=0, sem SCRIPT ERROR. Arquivos temporarios da cena removidos; .import restaurados antes do commit.
- Nao verificado: aparencia real na tela, toque/controle, online, e o restante da B4 (fusoes, controle/cone/linha, invocacoes, golpes de chefe).

## Grande Sabio / Visual B5 (2026-12-18)
- B5 (médio) concluido: cena curta de magia forte e golpe de chefe em godot/scripts/world/post_fx.gd (`cena()`: escurecimento, aberração curta de lente, gradação soft-light na cor do elemento, cartão com nome e hexágonos do estágio lendário, zoom de câmera sem tremor). Toggle em Settings.auto (`cinema`) e game_menu_p1.gd. Disparado em estagio 4+ via `estagio_overlay()` e boss golpes; não altera dano/mana/recarga nem usa tremor. Toggle "Cena de magia forte" controla se o efeito roda (padrão ligado). Verificacao: cena temporal headless com efeito em estagio 5 passou (`B5 CENA OK`), `--teste-primordial` continua `PRIM OK` sem SCRIPT ERROR/Parse Error. Toggle e shader normalizados antes do commit; .import restaurado.
- Decisao: reaproveitou PostFx existente + shader post.gdshader para uniformes cena_*; zoom em Camera2D sem chamar SpellArt.shake; opçao toggle para ligar/desligar em tela; não afeta balanceamento.
## Magias anime — visual concluído (2026-12-18)
- `world/anime_art.gd`: projétil, área, controle, cone, linha, escudos, Luz, misturas, invocações, chefes e cena de magia forte; testes `--teste-arte*` (0 erros).
- Pendente: bloom/câmera (Fase 2) e medir FPS (docs/prompt-otimizacao-pc.md).

## Otimização PC — Etapa 0 (medida em 2026-12-19; docs/prompt-otimizacao-pc.md)
Godot 4.7.2, gl_compatibility, janela 960x540 no monitor 1, nível de qualidade 8, sem limite de fps, perfil separado, cópia do projeto com medidores extras. Valores = mediana de 3 rodadas (n=2 ou 1 onde houve queda do Godot). p90 = tempo de quadro.

| Cenário | fps | quadro mediano / p90 (ms) |
|---|---|---|
| vazio | 119 | 7,3 / 9,2 |
| 1 / 4 / 8 / 12 monstros, sem magias | 104 / 113 / 81 / 59 | 9/11, 8/10, 12/16, 15/25 |
| 16 / 24 / 32 / 40 monstros, sem magias | 46 / 43 / 29 / 25 | até 37/57 |
| combo com 1 / 8 / 16 / 40 monstros | 47 / 31 / 19 / 12,6 | até 75/98 |

Combo, 40 monstros (base 12,5 fps, n=2), desligando uma parte: física dos monstros 32,5; colisão 17,4; ataques 14,9; HUD 15,1; nomes 13,7; efeitos congelados 13,3; partículas 13,0; visual dos monstros 12,7; cenário 12,2; luzes 11,9. Do HUD para baixo a diferença está dentro do ruído.
Parados, 40 monstros: base 23,5 (n=1); sem física 96 (n=2); sem ataques 41; sem colisão 31.

Efeitos anime (18/12) contra os antigos (scripts de 95104f6), combo: 1 monstro 58→47; 4: 42→35; 16: 24→18,5; 24: 19→16; 40: 14,4→12,6. Os efeitos novos custam de 8% a 23% do fps em combate.

Física por dentro: o script dos monstros soma só ~4 ms por quadro nos medidores; o resto do custo da física (fis ~22 ms) NÃO foi identificado.

Queda encontrada: 12 rodadas fecharam com signal 11 em spell_art_p1.gd:217 (`on_hit.is_valid()` de um projétil cujo dono já foi apagado). Reproduzida em projeto mínimo (3/3); guardar `on_hit.get_object_id()` e testar `is_instance_id_valid` evitou a queda (3/3). Correção ainda NÃO aplicada no jogo.

Aguardando aprovação da ordem.

Ordem aprovada pelo dono (19/12/2026): 1 queda, 2 física/ataques dos monstros, 3 Vulkan (Forward+ x Mobile, dono escolhe), 4 efeitos na placa, 5 remover Web/Android, 6 resto. Testes futuros: tela cheia e zoom no máximo afastamento.
- Item 1 feito (v0.26.13): `SpellArt.seguro()` + dono em DrawFx. Testes arte*, espiral, pilares OK; `--teste-gm` já falhava antes da correção. Os jogadores recebem Godot 4.4.1 (workflows), a queda e a correção foram conferidas em 4.4.1 e 4.7.2.

### CORREÇÃO da Etapa 0 (19/12/2026)
Duas leituras estavam erradas. (1) `fis`/`proc` do benchmark são o PIOR passo de cada segundo (monitores do Godot), não a média; os "15 ms de física" de 14/12 também devem ser máximos. (2) O Perf zerava os medidores `Prof` a cada 5 s no meio do teste. Sem janela, na média: script dos monstros ~4 ms por passo, todos os scripts de física 4 a 6 ms, colisão do motor ~2 ms. Logo, a conclusão "física dos monstros é o maior custo" NÃO está confirmada: desligar a física também desliga ataques e efeitos. Medidores corrigidos no teste, que agora roda em tela cheia e zoom mínimo. Falta repetir com janela antes de otimizar o item 2.
- v0.26.14: `anime_art.gd` (chama em triângulos prontos, fita sem recorte, círculo de tabela) e pose 1x por quadro (`character_visual.gd`). Redesenho do controle de fogo 1,76→0,37 ms, área de fogo 1,68→0,50 ms; imagem igual (pior caso 1,6% dos pixels, chamas que antes se deformavam). Tela cheia 1920x1080, zoom mínimo, 40 monstros: parados 16,7→19,8 fps; combo 12,4→13,3 (dentro do ruído); chamadas de vídeo iguais.
- Medição corrigida (tela cheia, zoom mínimo, 3 rodadas, 42 sem quedas): sem magias 1/4/8/16/40 monstros = 99/109/76/43/23 fps; combo 1/8/40 = 46/29/12. Combo 40, quadro ~80 ms: scripts de física ~16 (monstros ~11), render CPU ~18, efeitos ~7, nomes ~4, GPU ~10.

## Vulkan (v0.26.15, 19/12/2026) — só Windows
Godot 4.4.1 (motor dos jogadores), tela cheia 1080p, zoom mínimo, 3 rodadas. fps OpenGL → Forward+ → Mobile: vazio 96/159/161; 1 monstro 84/142/149; 8: 60/101/104; 16: 39/56/55; 40: 22/25/27; combo 1: 41/68/66; combo 8: 25/34/38; combo 40: 11,8/13,8/13,1. CPU de render 5–22 ms → 1,4–6 ms. Memória de vídeo 3,0 → 2,6 GB; RAM estática +40 MB.
Escolha: Forward+ (empate em fps com o Mobile; precisão de cor cheia num jogo escuro). Correção junto: ruído `fract(sin(dot(p, 127.1,311.7)))` abria emendas no chão no Vulkan; agora usa argumento inteiro (terrain.gdshader, lava_campo, fogo_arvore). O desenho das manchas do chão mudou de posição, o estilo não.
A assinatura do app Windows inclui o renderizador: os instalados baixam o instalador novo sozinhos. Saída de emergência: `Arson.exe --rendering-method gl_compatibility --rendering-driver opengl3`.
Visto e não investigado: 1 queda do motor em OpenGL 4.4.1 (`Index p_index = 1 is out of bounds`, 1 em 15 rodadas). Build web estava quebrado desde 18/12 por teste antigo da aba Magias (island_p12), corrigido.

## 19/12/2026 (tarde): só Windows, sem tela escurecida, nomes mais leves
- v0.26.16: removida a cena de magia forte (tela escurecida + cartão) e a opção do menu. Pedido do dono.
- v0.26.17/18: site vira página de download (`godot/web/index.html`, workflow `site.yml`, mantém `version.json`, atualizações e wiki); testes de erro passaram para `windows.yml` (versão com erro não é publicada). Removidos os workflows web/Android, os presets, `godot/shell`, `arson_net.js`, o build web da raiz e os ramos de navegador no código. O lançamento "app" (APK) não foi apagado. `boot.gd` não foi mexido (mudá-lo força instalador novo); sobra nele código de Android sem efeito no PC.
- v0.26.19: `NameTags` guarda os `TextLine` (o cache da fonte estoura acima de ~60 textos). Sem janela, 40 monstros: nomes 4,1→2,0 ms (parados) e 5,5→2,2 ms (combo). Falta medir fps com janela.
- Sem janela, 40 monstros (ms por quadro, depois dos nomes): monstros 6–7, efeitos 2,6–3,4, pose 1,7–2,6, nomes 2. Parados e sem desenho ainda dão ~21 ms de mediana.

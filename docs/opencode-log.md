## 2026-12-18 - Frente B / B5 (médio) - Cena curta e chefe - Big Pickle (OpenCode)
- Arquivos: godot/scripts/world/post_fx.gd, godot/scripts/world/spell_art_p1.gd, godot/scripts/game/boss_golpes.gd, godot/scripts/game/settings.gd, godot/scripts/ui/game_menu_p1.gd, godot/shaders/post.gdshader
- Comandos de verificação: cena temporal headless em estagio 5 passou (B5 CENA OK), --teste-primordial continua PRIM OK sem SCRIPT ERROR/Parse Error
- Decisao: reaproveitou PostFx existente + shader post.gdshader para uniformes cena_; zoom em Camera2D sem chamar SpellArt.shake; toggle cinema em Settings.auto para ligar/desligar; toggle Cena de magia forte em game_menu_p1.gd; disposta em estagio 4+ via estagio_overlay() e boss golpes; nao altera dano/mana/recarga nem usa tremor
- Duvidas / bloqueios: toggle de cena nao afeta FPS nem gameplay; zoom sem tremor mantem consistencia visual

## 2026-12-18 — Claude Code (Sonnet 5.5) — Auditoria do OpenCode: jogo quebrado, revertido; magias anime refeitas
- ACHADO: o GitHub estava com o jogo sem carregar (erros de compilação em spell_art_p1/p2/p4, magia_fx, post_fx; `GPUParticlesProcessMaterial` não existe no Godot 4; wave_fx/spell_particles_gpu quebrados). Também: regra de portais revertida ("persistence fix") e fusão 7 virando linha (mudança de magia não pedida). B3 só aparecia a partir do nível 100.
- AÇÃO: `godot/scripts` e `godot/shaders` voltaram ao estado verificado 151f5b9; reaplicado só o `explosaoinstantanea` (95104f6). B4/B5 e GPU descartados (histórico no git: 151f5b9..d061e47). Regra para próximas IAs: NÃO marcar pronto sem rodar o projeto e conferir 0 SCRIPT ERROR.
- NOVO: `world/anime_art.gd` (porte dos 16 desenhos da prévia: projétil e área dos 8 elementos, desde o estágio 1), ligado em spell_art_p1 (Proj), p3 (area) e p4 (raio). Dano e tempos inalterados.
- Testes: `--teste-arte` (novo) 28/28 impactos, 0 erros; fotos em janela conferidas (áreas e projéteis). `--teste-espiral`, `--teste-pilares`, `--teste-primordial` OK.
- PENDENTE: fusões 7 (projétil), escudos, Luz, controle, cone/linha, invocações, golpes de chefe (Fases 4 a 6) e cena de magia forte (B5) no estilo anime; alguns brilhos ainda fortes (gelo/água).

## 2026-12-18 — Claude Code (Sonnet 5.5) — Visual anime 2: escudos e Luz
- `anime_art.gd`: `escudo()` (cúpula isométrica com hexágonos e partículas do elemento; ligado em `player_p1.gd:_draw_shield`), `luz()` (Cura Maior, Círculo Sagrado, Bênção, Aura; ligado em `spell_art_p5.gd:light`) e `corrente()` (Corrente de Luz; `player_p3.gd`).
- Teste `--teste-arte2`: 8 escudos OK; fotos em janela (monitor 1) conferidas.
- PENDENTE: Espírito de Luz, Véu, Ascensão, fusões 7 (projétil), controle, cone/linha, invocações, golpes de chefe, cena de magia forte.
- ALERTA: o commit local f43e6f5 (WebRTC, não é do Claude) NÃO compila (`sdp`/`sdp_str`/`tipo` sem tipo e `_on_sdp()` inexistente em net_nativo_p1.gd) e NÃO foi enviado ao GitHub.

## 2026-12-18 — Claude Code (Sonnet 5.5) — Visual anime 3: controle, cone, linha e misturas
- `anime_art.gd`: `controle()` (magia 2 dos 8 elementos; também o anel de chão das áreas), `cone()`, `linha()` (magia 4) e `helice()` (duas cores no projétil das misturas). Ligados em spell_art_p3 (cc), p4 (cone/line) e p1 (Proj). Sem tremor de tela nesses efeitos. `_fita` desenha trecho a trecho (fitas cruzadas viravam borrão).
- Teste `--teste-arte3` OK (24 efeitos + 4 misturas); fotos conferidas no monitor 1.
- PENDENTE: Espírito de Luz, Véu, Ascensão, invocações, golpes de chefe, cena de magia forte.

## 2026-12-18 — Claude Code (Sonnet 5.5) — Visual anime 4: fim do visual das magias
- `anime_art.gd`: `veu()`, `espirito()`, `ascensao()`, `invocacao()`, `aura_fundida()` e `cena()` (tela escurece, cartão com o nome, clarão curto; 1 a cada 6 s; Gráficos → "Cena de magia forte", chave `cinema`).
- Ligações: spell_art_p5 (light), player_p1 (espírito), player_p3 (ascensão, invocação, cena em fus:8/fus:5/primordiais fortes), summon_p1 (aura das fundidas), boss_golpes (entrada e nome do golpe; tremores removidos), boss_phases (golpe com raio >= 1,2 usa a área anime; o aviso no chão continua antes do dano).
- Testes: espiral, pilares, primordial, arte, arte3, arte4 OK, 0 erros; fotos conferidas no monitor 1.
- NÃO verificado: FPS em luta cheia; visual no celular e no export web; golpes de chefe jogando de verdade.
- PENDENTE: bloom/câmera/aberração da Fase 2 (ver junto com docs/prompt-gpu-desempenho.md).

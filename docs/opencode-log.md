## 2026-12-18 - Frente B / B5 (médio) - Cena curta e chefe - Big Pickle (OpenCode)
- Arquivos: godot/scripts/world/post_fx.gd, godot/scripts/world/spell_art_p1.gd, godot/scripts/game/boss_golpes.gd, godot/scripts/game/settings.gd, godot/scripts/ui/game_menu_p1.gd, godot/shaders/post.gdshader
- Comandos de verificação: cena temporal headless em estagio 5 passou (B5 CENA OK), --teste-primordial continua PRIM OK sem SCRIPT ERROR/Parse Error
- Decisao: reaproveitou PostFx existente + shader post.gdshader para uniformes cena_; zoom em Camera2D sem chamar SpellArt.shake; toggle cinema em Settings.auto para ligar/desligar; toggle Cena de magia forte em game_menu_p1.gd; disposta em estagio 4+ via estagio_overlay() e boss golpes; nao altera dano/mana/recarga nem usa tremor
- Duvidas / bloqueios: toggle de cena nao afeta FPS nem gameplay; zoom sem tremor mantem consistencia visual

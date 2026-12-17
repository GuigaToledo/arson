# GrimÃ³rio dos Cinco Pilares â€” levantamento e plano (Etapa 1)

Briefing: `docs/prompt-grimorio-espiral.md`. Desenho e regras de liberaÃ§Ã£o: `docs/hud-magias-espiral.html`.
Este arquivo Ã© o ponto de retomada: quem continuar (Claude Code ou OpenCode) lÃª isto, marca o checklist no fim e segue do primeiro item aberto. Cada etapa termina com commit e push.

## Regras que valem em toda etapa
- Fonte da verdade do cÃ³digo: `spellbook.gd` e `primordiais.gd` (o CSV de balanceamento tem erros).
- NÃºmeros novos = "a validar no balanceamento". NÃ£o mexer em `3d/`. Segredos fora do commit.
- Verificar com Godot 4.7.2 headless (`godot/test_syntax.ps1`; o `--check` carrega o projeto e termina). Nunca abrir janela.
- **Reset dos personagens salvos sÃ³ quando o dono mandar, com backup antes.** Nunca como efeito de outra etapa.
- Sem criar magia fora do briefing: sÃ³ LanÃ§a Solar e Renascimento Primordial sÃ£o novas.

## CÃ³digo atual (verificado por busca)
- `CLASS_ELEMENTS`: 6 arquivos. `elements_of(`: 20 arquivos. `FUS_REQ`: 2. `FUSOES`: 5. `SUMMON_FUSION`: 3. A palavra `classe` aparece em ~100 arquivos (quase tudo Ã© sÃ³ parÃ¢metro repassado).
- NÃ­vel: `player_p2.gd` tem um Ãºnico `skills.magia`; o 2Âº elemento desperta em `magia()-30` (linhas ~304 a 340). Primordiais usam `magia() >= Primordiais.nivel(id, classe)` e exigem `mago_real`.
- `primordiais.gd`: 10 por classe, nÃ­veis 61 a 106 (`NIVEIS`, `ORDEM`). Fenda, Escudo, Voar e Cataclismo hoje sÃ£o primordiais comuns.
- Arquivos que usam o modelo de classe/elementos: editor (`editor_dados_p1/p2`), `player_p1/p2/p3`, `item_series`, `ranking`, `primordiais`, `prim_ctl`, `prim_ctl_p1`, `runas`, `spellbook`, `spells`, `summon_p1`, `game_master_p1`, `remote_player`, `equipment_panel_p1`, `ficha`, `game_menu_p1`, `spell_tree_p1/p2`, `island_p2/p4/p6/p8/p12`.

## Grupos, mudanÃ§a e risco
| Grupo | Arquivos | O que muda | Risco |
|---|---|---|---|
| Dados dos pilares | novo `game/pilares.gd` | 5 pilares, ordem da espiral, requisitos, centrais, Cataclismo (tudo sÃ³ dados, sem ligar) | baixo |
| Dados de magias | `spellbook.gd`, `spells.gd`, `primordiais.gd` | tirar `CLASS_ELEMENTS` e o escudo fundido; primordiais por pilar (3 cada); Fenda/Escudo/Voar/Cataclismo viram centrais; 2 magias novas | mÃ©dio |
| Regras de nÃ­vel | `player_p1/p2/p3` | um nÃ­vel por elemento (`skills[el]`), sobe sÃ³ com magia do elemento; evoluÃ§Ã£o desperta na base 31; `spell_req`, `_announce_spells` | alto |
| Summon | `summon_p1`, `prim_ctl*` | summon fundido por pilar; escolha 2 summons ou fundir; sem classe | mÃ©dio |
| Primordiais/centrais | `prim_ctl*`, `runas` | liberar por pilar (rei + marco 71/81/91, Luz 76/86/96); central; Cataclismo com as 5 centrais; LanÃ§a Solar e Renascimento (efeitos novos) | alto |
| HUD | `spell_tree_p1/p2`, `game_menu_p1`, `ficha` | espiral de 5 braÃ§os como no protÃ³tipo | mÃ©dio (isolado, dÃ¡ para fazer cedo) |
| Itens | `item_series`, `ranking`, `equipment_panel_p1` | elementos misturados em arma/armadura | mÃ©dio |
| Editor | `editor_dados_p1/p2` | tirar classe por elemento | baixo |
| Salvamento | `player_p2` (`_migrate_magia`) | migraÃ§Ã£o para nÃ­veis por elemento; backup e reset sÃ³ sob ordem | alto |
| Outros | `island_*`, `game_master_p1`, `remote_player` | trocar `elements_of(classe)` | baixo, mas muitos pontos |

O cÃ³digo atual nÃ£o contradiz nenhuma decisÃ£o fechada do briefing.

## Ordem proposta (do mais leve ao mais pesado, cada uma testÃ¡vel e publicÃ¡vel)
1. **Dados dos pilares** em `game/pilares.gd`, sem ligar a nada (lÃª o protÃ³tipo). Risco ~0.
2. **HUD em espiral** em modo leitura: desenha os 5 braÃ§os com o estado atual do personagem. NÃ£o muda regra. (JÃ¡ dÃ¡ para ver o visual novo.)
3. **Texto e catÃ¡logo**: renomear a classe para "Mago", mover Fenda/Escudo/Voar/Cataclismo para "centrais" sÃ³ nos dados, sem mudar quando liberam.
4. **NÃ­veis por elemento** (`skills[el]`) com migraÃ§Ã£o de leitura (sem apagar nada). Maior risco: fazer com a regra antiga ainda funcionando.
5. **LiberaÃ§Ã£o por pilar** (summon fundido, marcos 71/81/91, central, Cataclismo) e tirar o escudo fundido.
6. **Mago com qualquer pilar** (tirar `CLASS_ELEMENTS`, barra e escolha inicial).
7. **LanÃ§a Solar** e **Renascimento Primordial** (visual no estilo das magias; nÃºmeros a validar).
8. **Itens misturados** (`item_series`, `ranking`).
9. **Reset dos salvamentos**, sÃ³ com ordem do dono e backup.

## Checklist (marque ao concluir; anote o commit)
- [x] 1 Dados dos pilares (`godot/scripts/game/pilares.gd`, testado com load headless; sem ligar a regras)
- [x] 2 HUD espiral (leitura): `ui/grimorio_espiral.gd` + aba "GrimÃ³rio" no menu. SÃ³ carregamento headless verificado; desenho NÃƒO visto na tela, conferir no jogo
- [~] 3 CatÃ¡logo e texto "Mago": ADIADO e fundido na etapa 6. Os nomes "Mago do Fogo/da Ãgua/..." (game/mage_class.gd) sÃ£o a tela de escolha de classe; trocar sÃ³ o texto deixaria a interface incoerente. As centrais jÃ¡ estÃ£o em pilares.gd
- [x] 4 NÃ­veis por elemento + migraÃ§Ã£o: `elem_level(el)` agora Ã© o nÃ­vel PRÃ“PRIO do elemento (`niveis_el`, semeado pela regra antiga ao primeiro ganho; GM e nÃ­vel 100 usam a regra antiga). `spell_unlocked`, `magic_req`, `spell_req` e as placas da Ã¡rvore usam o nÃ­vel do elemento. A evoluÃ§Ã£o desperta quando a base chega ao 31. Primordiais ainda usam `magia()` (etapa 5). Verificado sÃ³ com carga headless + `--teste-autoluz`; progressÃ£o real NÃƒO testada em jogo
- [x] 5 LiberaÃ§Ã£o por pilar: `prim_liberada`, `pilar_completo`, `prim_marco` em player_p2.gd; escudo fundido (`fus:3`) bloqueado; `FUS_REQ[5]` = 31 (summon fundido). `--teste-primordial` reescrito para a regra nova e dÃ¡ PRIM OK. LanÃ§a Solar e Renascimento ainda nÃ£o existem (Cataclismo depende deles: etapa 7)
- [~] 6 Qualquer pilar (em andamento)
  - [x] 6a `pilares_ativos` (pilar->true) salvo/carregado em `player_p2.gd`; Luz e pilar da classe ativos (terra mapeada para natureza). Carga headless OK; `--teste-primordial` imprimiu `PRIM OK` (processo nÃ£o encerrou sozinho em 180s, morto apÃ³s sucesso). `--teste-magias`/`--teste-autoluz` nÃ£o rodados nesta subetapa.
  - [x] 6b `nivel_el`/liberaÃ§Ã£o por pilar ativo (elemento ativo sem registro comeÃ§a em 1)
  - [x] 6c ação de ativar pilar: botão "Seguir este pilar" no `ui/grimorio_espiral.gd` (visível quando pilar selecionado está inativo); chama `player.ativar_pilar(pid)` + `player.save()` sem custo/limite. Carga headless OK (script_errors=0). NÃO verificado em tela/clique real.
  - [x] 6d ganho/uso de magia por pilar ativo: `_ganho_el`/`_announce_spells` usam pilar/evolução via `Pilares`; `magic_mult`/`magic_level`/`spell_req` suportam evolução de qualquer pilar; `primordiais.gd` resolve els pelo pilar dono e não bloqueia por classe; `--teste-pilares` prova 2 pilares ativos e `spell_unlocked` (base/evolução). Carga headless OK; `--teste-primordial`/`--teste-autoluz` imprimiram OK (processos mortos após timeout). Falta: barra/treino multi-pilar (6e) e fusões multi-pilar (não verificadas).
  - [x] 6e barra/árvore/treino com pilares ativos: `elementos_ativos()` em `player_p2.gd` (base+evolução de cada pilar ativo + Luz); treino (`game_menu_p1.gd`) e árvore (`spell_tree_p2.gd`) usam essa lista. `--teste-pilares` confirma `bar[0]="agua:1"` e `bar_spell`/`spell_unlocked` OK, elementos=`[fogo,lava,agua,gelo,luz]`. Carga headless OK. NÃO verificado em tela.
  - [x] 6f textos "Mago": `MageClass.display_name()` retorna "Mago" e passou a ser usado na ficha (`ui/ficha.gd`), menu (`ui/game_menu_p1.gd`), HUD (`ui/hud.gd`) e nos cartões da tela inicial (`ui/title_screen_p1.gd`: criação e lista de personagens). `classe` e `MageClass.DATA` intactos (`valid("fogo")` e `elementos` preservados). `--teste-pilares` imprime `MAGO nome=Mago unico=true classe_ok=true`; carga headless OK. NÃO verificado em tela/janela.
- [x] 7 Lança Solar e Renascimento (concluído)
  - [x] 7a catálogo/centrais: `lanca` e `renasc` em `game/primordiais.gd` `DADOS`, com os números exatos de `Pilares.NOVAS` e do protótipo; `ids(classe, true)` passa a incluir as duas sem alterar os 10 slots legados. `--teste-primordial` imprime `NOVAS lanca=Lança Solar renasc=Renascimento Primordial dados_ok=true centrais_ok=true` e segue com `PRIM OK`. Carga headless OK. NÃO verificado em tela.
  - [x] 7b efeitos: Lança Solar canaliza 5 s de feixe que atravessa inimigos, pulsa dano (60+10/nível em 5 golpes) e deixa chão em chamas 5 s; Renascimento revive caídos a 50%, cura o grupo, limpa debuffs e dá 3 s de invulnerabilidade. `--teste-primordial`: `NOVAS libera lanca=true renasc=true` / `NOVAS lanca canal=true dano=true` / `NOVAS lanca chao_em_chamas=true` / `NOVAS renasc hp=2000 limpo=true imune=3.0` / `PRIM OK`; carga `--check` sem erros. NÃO verificado em janela; aliados remotos e bloqueio de canalização não verificados.
  - [x] 7c Cataclismo alcançável: com as duas centrais no catálogo, `--teste-primordial` imprime `NOVAS cata liberada=true` (todas as 5 centrais liberadas com nível 120) e segue com `PRIM OK`. Carga headless sem erros.
- [x] 8 Itens misturados: `item_series.gd` aceita `serie.N.fogo+agua.peca` (classe antiga intacta); cajado/livro e armadura ganham os elementos dos pilares pedidos (`Curva.atributos(..., misturar)`), `ranking.gd` pontua qualquer elemento do item e aceita peça mista de outro token quando ela tem elemento da classe. `--teste-conjuntos`: `CONJUNTOS mistura cajado=true ganho_nota_agua=1.2 armadura_ok=true` / `CONJUNTOS OK` (4 conjuntos antigos com bônus intactos); `--teste-bolsa` sem erros; `--check` sem erros. NÃO verificado em tela (cores/ícones do item misto).
- [ ] 9 Reset (aguardando ordem)

## Outra frente em andamento (nÃ£o misturar)
`prompts/magias-anime-e-grande-sabio.md`: Fase 1 (Grande SÃ¡bio) concluÃ­da e publicada (c2f4073). B1/B2 publicadas (e6a0675, 27715f6). Fases B3-B5 abertas; estado em `Arson-Checkpoint.md`.

## PrÃ³ximo passo para quem retomar
**Use `docs/opencode-continuar.md`** (prompt completo para o OpenCode, com regras, comandos e a rotina por etapa) e registre tudo em `docs/opencode-log.md`. Frente A concluída exceto etapa 9 (reset: nunca sem ordem escrita e backup); próxima: Frente B3.

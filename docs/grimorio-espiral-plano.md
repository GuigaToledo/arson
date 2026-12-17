# Grimório dos Cinco Pilares — levantamento e plano (Etapa 1)

Briefing: `docs/prompt-grimorio-espiral.md`. Desenho e regras de liberação: `docs/hud-magias-espiral.html`.
Este arquivo é o ponto de retomada: quem continuar (Claude Code ou OpenCode) lê isto, marca o checklist no fim e segue do primeiro item aberto. Cada etapa termina com commit e push.

## Regras que valem em toda etapa
- Fonte da verdade do código: `spellbook.gd` e `primordiais.gd` (o CSV de balanceamento tem erros).
- Números novos = "a validar no balanceamento". Não mexer em `3d/`. Segredos fora do commit.
- Verificar com Godot 4.7.2 headless (`godot/test_syntax.ps1`; o `--check` carrega o projeto e termina). Nunca abrir janela.
- **Reset dos personagens salvos só quando o dono mandar, com backup antes.** Nunca como efeito de outra etapa.
- Sem criar magia fora do briefing: só Lança Solar e Renascimento Primordial são novas.

## Código atual (verificado por busca)
- `CLASS_ELEMENTS`: 6 arquivos. `elements_of(`: 20 arquivos. `FUS_REQ`: 2. `FUSOES`: 5. `SUMMON_FUSION`: 3. A palavra `classe` aparece em ~100 arquivos (quase tudo é só parâmetro repassado).
- Nível: `player_p2.gd` tem um único `skills.magia`; o 2º elemento desperta em `magia()-30` (linhas ~304 a 340). Primordiais usam `magia() >= Primordiais.nivel(id, classe)` e exigem `mago_real`.
- `primordiais.gd`: 10 por classe, níveis 61 a 106 (`NIVEIS`, `ORDEM`). Fenda, Escudo, Voar e Cataclismo hoje são primordiais comuns.
- Arquivos que usam o modelo de classe/elementos: editor (`editor_dados_p1/p2`), `player_p1/p2/p3`, `item_series`, `ranking`, `primordiais`, `prim_ctl`, `prim_ctl_p1`, `runas`, `spellbook`, `spells`, `summon_p1`, `game_master_p1`, `remote_player`, `equipment_panel_p1`, `ficha`, `game_menu_p1`, `spell_tree_p1/p2`, `island_p2/p4/p6/p8/p12`.

## Grupos, mudança e risco
| Grupo | Arquivos | O que muda | Risco |
|---|---|---|---|
| Dados dos pilares | novo `game/pilares.gd` | 5 pilares, ordem da espiral, requisitos, centrais, Cataclismo (tudo só dados, sem ligar) | baixo |
| Dados de magias | `spellbook.gd`, `spells.gd`, `primordiais.gd` | tirar `CLASS_ELEMENTS` e o escudo fundido; primordiais por pilar (3 cada); Fenda/Escudo/Voar/Cataclismo viram centrais; 2 magias novas | médio |
| Regras de nível | `player_p1/p2/p3` | um nível por elemento (`skills[el]`), sobe só com magia do elemento; evolução desperta na base 31; `spell_req`, `_announce_spells` | alto |
| Summon | `summon_p1`, `prim_ctl*` | summon fundido por pilar; escolha 2 summons ou fundir; sem classe | médio |
| Primordiais/centrais | `prim_ctl*`, `runas` | liberar por pilar (rei + marco 71/81/91, Luz 76/86/96); central; Cataclismo com as 5 centrais; Lança Solar e Renascimento (efeitos novos) | alto |
| HUD | `spell_tree_p1/p2`, `game_menu_p1`, `ficha` | espiral de 5 braços como no protótipo | médio (isolado, dá para fazer cedo) |
| Itens | `item_series`, `ranking`, `equipment_panel_p1` | elementos misturados em arma/armadura | médio |
| Editor | `editor_dados_p1/p2` | tirar classe por elemento | baixo |
| Salvamento | `player_p2` (`_migrate_magia`) | migração para níveis por elemento; backup e reset só sob ordem | alto |
| Outros | `island_*`, `game_master_p1`, `remote_player` | trocar `elements_of(classe)` | baixo, mas muitos pontos |

O código atual não contradiz nenhuma decisão fechada do briefing.

## Ordem proposta (do mais leve ao mais pesado, cada uma testável e publicável)
1. **Dados dos pilares** em `game/pilares.gd`, sem ligar a nada (lê o protótipo). Risco ~0.
2. **HUD em espiral** em modo leitura: desenha os 5 braços com o estado atual do personagem. Não muda regra. (Já dá para ver o visual novo.)
3. **Texto e catálogo**: renomear a classe para "Mago", mover Fenda/Escudo/Voar/Cataclismo para "centrais" só nos dados, sem mudar quando liberam.
4. **Níveis por elemento** (`skills[el]`) com migração de leitura (sem apagar nada). Maior risco: fazer com a regra antiga ainda funcionando.
5. **Liberação por pilar** (summon fundido, marcos 71/81/91, central, Cataclismo) e tirar o escudo fundido.
6. **Mago com qualquer pilar** (tirar `CLASS_ELEMENTS`, barra e escolha inicial).
7. **Lança Solar** e **Renascimento Primordial** (visual no estilo das magias; números a validar).
8. **Itens misturados** (`item_series`, `ranking`).
9. **Reset dos salvamentos**, só com ordem do dono e backup.

## Checklist (marque ao concluir; anote o commit)
- [x] 1 Dados dos pilares (`godot/scripts/game/pilares.gd`, testado com load headless; sem ligar a regras)
- [x] 2 HUD espiral (leitura): `ui/grimorio_espiral.gd` + aba "Grimório" no menu. Só carregamento headless verificado; desenho NÃO visto na tela, conferir no jogo
- [~] 3 Catálogo e texto "Mago": ADIADO e fundido na etapa 6. Os nomes "Mago do Fogo/da Água/..." (game/mage_class.gd) são a tela de escolha de classe; trocar só o texto deixaria a interface incoerente. As centrais já estão em pilares.gd
- [x] 4 Níveis por elemento + migração: `elem_level(el)` agora é o nível PRÓPRIO do elemento (`niveis_el`, semeado pela regra antiga ao primeiro ganho; GM e nível 100 usam a regra antiga). `spell_unlocked`, `magic_req`, `spell_req` e as placas da árvore usam o nível do elemento. A evolução desperta quando a base chega ao 31. Primordiais ainda usam `magia()` (etapa 5). Verificado só com carga headless + `--teste-autoluz`; progressão real NÃO testada em jogo
- [x] 5 Liberação por pilar: `prim_liberada`, `pilar_completo`, `prim_marco` em player_p2.gd; escudo fundido (`fus:3`) bloqueado; `FUS_REQ[5]` = 31 (summon fundido). `--teste-primordial` reescrito para a regra nova e dá PRIM OK. Lança Solar e Renascimento ainda não existem (Cataclismo depende deles: etapa 7)
- [~] 6 Qualquer pilar (em andamento)
  - [x] 6a `pilares_ativos` (pilar->true) salvo/carregado em `player_p2.gd`; Luz e pilar da classe ativos (terra mapeada para natureza). Carga headless OK; `--teste-primordial` imprimiu `PRIM OK` (processo não encerrou sozinho em 180s, morto após sucesso). `--teste-magias`/`--teste-autoluz` não rodados nesta subetapa.
  - [ ] 6b `nivel_el`/liberação por pilar ativo (elemento ativo sem registro começa em 1)
  - [ ] 6c ação de ativar pilar (botão no Grimório)
  - [ ] 6d ganho/uso de magia por pilar ativo (`_ganho_el`, `_announce_spells`, `Spells._padrao`/`get_spell`)
  - [ ] 6e barra aceita magias de pilares ativos
  - [ ] 6f textos "Mago" (sem apagar parâmetro classe)
- [ ] 7 Lança Solar e Renascimento
- [ ] 8 Itens misturados
- [ ] 9 Reset (aguardando ordem)

## Outra frente em andamento (não misturar)
`prompts/magias-anime-e-grande-sabio.md`: Fase 1 (Grande Sábio) concluída e publicada (c2f4073). B1/B2 publicadas (e6a0675, 27715f6). Fases B3-B5 abertas; estado em `Arson-Checkpoint.md`.

## Próximo passo para quem retomar
**Use `docs/opencode-continuar.md`** (prompt completo para o OpenCode, com regras, comandos e a rotina por etapa) e registre tudo em `docs/opencode-log.md`. Próxima: etapa 6b (nivel_el por pilar ativo) na Frente A; intercalar com B3 quando houver bloco leve.

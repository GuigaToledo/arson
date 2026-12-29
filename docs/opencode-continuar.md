# Prompt de retomada para o OpenCode (Arson)

> Como usar: abra o projeto `C:\Claude Jobs\arson` no OpenCode e cole **tudo abaixo da linha** como primeira mensagem.
> Serve para qualquer modelo: as regras são explícitas, os passos são pequenos e cada um tem prova de que terminou.
> O Claude (Claude Code) vai auditar tudo depois lendo `docs/opencode-log.md`. Por isso o log é obrigatório.

---

## Quem você é e o que vai fazer
Você continua um trabalho já começado no jogo Arson (Godot 4, pasta `godot/`). Há **duas frentes**. Trabalhe **uma etapa por vez**, da mais leve para a mais pesada, e **publique cada etapa no GitHub** antes de começar a próxima. O dono do jogo testa pelo GitHub e não quer perguntas: decida pelo que está escrito aqui e registre a decisão no log.

## Leia primeiro (nesta ordem, sem pular)
1. `AGENTS.md` e `docs/opencode-continuar.md` (este arquivo).
2. `docs/grimorio-espiral-plano.md`: checklist da frente A. **É a fonte de verdade do que já foi feito.**
3. `Arson-Checkpoint.md` (última seção "Grande Sábio"): estado da frente B.
4. `docs/prompt-grimorio-espiral.md`: decisões de design **fechadas** da frente A. Não reabra.
5. `prompts/magias-anime-e-grande-sabio.md`: briefing da frente B.
6. `docs/opencode-log.md` (se existir): o que você ou outro modelo já fez. Continue dele.

Não leia arquivos grandes inteiros: use busca (`grep`) e leia só os trechos que precisa. O dono está com pouco crédito.

## Regras que valem sempre (quebrar qualquer uma é erro grave)
1. **Não invente magias, dano, mana, recarga ou nomes.** Só existem as magias do catálogo (`godot/scripts/game/spellbook.gd`, `primordiais.gd`) mais **duas novas autorizadas**: Lança Solar e Renascimento Primordial (dados em `godot/scripts/game/pilares.gd`, constante `NOVAS`). Todo número novo é "a validar no balanceamento".
2. **Não mude equilíbrio** (dano, mana, recarga) das magias existentes.
3. **Não mexa em `3d/`.** Não reverta mudanças do dono. Segredos nunca vão para commit.
4. **Nunca resete nem apague personagens salvos.** O reset é a etapa 9 e só roda quando o dono mandar escrito. Antes dele, backup.
5. **Nunca abra janela do jogo.** Só execução headless. Nunca clique em nada pago (planos, trials, créditos).
6. **Não marque uma etapa como feita sem prova** (comando + saída). Se não conseguiu verificar, escreva "NÃO VERIFICADO" no log e no checklist.
7. **Uma tentativa de correção por problema.** Se falhar de novo, registre no log como bloqueio e siga para outra etapa. Não fique em laço.
8. **Mudanças pequenas e no estilo do código existente** (GDScript, comentários em português, tabs). Não refatore o que não foi pedido.

## Ambiente (armadilhas conhecidas)
- Windows. Shell: Git Bash ou PowerShell. **Python não está instalado**: não use `python`. Edite arquivos com a ferramenta de edição ou `sed`.
- Godot que vale: `C:\Claude Jobs\Godot\Godot_v4.7.2-stable_win64_console.exe` (não o 4.4.1 que está aberto no editor do dono).
- Os `--teste-*` gravam no perfil real do jogo. **Sempre** rode com `APPDATA` separado:
  ```bash
  cd "C:/Claude Jobs/arson/godot"
  mkdir -p "$TEMP/appdata"
  export APPDATA="$(cygpath -w "$TEMP/appdata")"
  timeout 150 "C:/Claude Jobs/Godot/Godot_v4.7.2-stable_win64_console.exe" --headless --path . -- --teste-NOME > "$TEMP/saida.txt" 2>&1
  grep -c "SCRIPT ERROR\|Parse Error" "$TEMP/saida.txt"   # tem de dar 0
  ```
- Depois de criar um arquivo `.gd` com `class_name` novo, o cache de classes precisa ser refeito antes de testar:
  `timeout 120 "C:/Claude Jobs/Godot/Godot_v4.7.2-stable_win64_console.exe" --headless --editor --quit-after 40 --path .`
- Rodar o Godot 4.7.2 altera ~400 arquivos `.import`. **Isso é ruído**: antes de commitar, restaure com
  `git checkout -- $(git ls-files -m | grep "\.import$")`. Nunca commite `.import`.
- `--headless --script arquivo.gd` falha com "Identifier not found: Boot" ao carregar telas: isso é só do modo script. Para validar sintaxe de verdade, rode o projeto (comando acima) e procure `SCRIPT ERROR`.
- Os diagnósticos do editor "Identifier X not declared" logo depois de criar `class_name` são cache velho, não erro real.
- GDScript: `var x := dicionario.get(...)` dá "Cannot infer type" (Variant). Declare o tipo: `var x: Dictionary = ...`.
- Falha **antiga** conhecida (não é sua): `--teste-autoluz` termina `AUTOLUZ FALHOU` só por faltar "ascensao". Renovadas esperadas: `bencao, aura, espirito`.
- O CI cria commits "build: jogo web (...)" no GitHub sozinho. Por isso o push às vezes é recusado: rode `git pull --rebase` e empurre de novo. Se o rebase reclamar de arquivos `index-*.pck` sem commit, mova-os para fora da pasta (não apague) e repita.
- Se o PC travar e o git disser "not a git repository" ou "index file corrupt": `.git/HEAD` e o índice podem ter virado zeros. Recupere assim: `printf 'ref: refs/heads/main\n' > .git/HEAD`, apague `.git/index` e rode `git reset`. Seus commits continuam em `.git/refs/heads/main`. Não rode `git clean` nem `git reset --hard`.

## Rotina de TODA etapa (siga sempre, na ordem)
1. Leia a descrição da etapa abaixo e busque só os arquivos citados.
2. Faça a mudança mínima.
3. Verifique: (a) projeto carrega sem `SCRIPT ERROR`; (b) o teste indicado na etapa; (c) se a etapa não tem teste, descreva no log como verificou ou escreva "NÃO VERIFICADO".
4. Restaure os `.import`. Atualize o checklist (`docs/grimorio-espiral-plano.md` ou `Arson-Checkpoint.md`) com 1 a 3 linhas: o que mudou, o teste, o que ficou sem verificar.
5. Acrescente uma entrada em `docs/opencode-log.md` (formato abaixo).
6. `git add` **só os arquivos da etapa**, `git commit`, `git pull --rebase`, `git push origin main`. Confirme com `git status -sb` que está "up to date".
7. Só então comece a próxima etapa.

### Formato do `docs/opencode-log.md` (acrescente no fim, nunca apague entradas)
```
## <data> — <frente/etapa> — <modelo que fez, se souber>
- Arquivos: ...
- Comandos de verificação e resultado (cole a linha de saída): ...
- Verificado: sim/não. O que NÃO foi verificado: ...
- Decisões tomadas e por quê: ...
- Dúvidas / bloqueios: ...
- Commit: <hash curto>
```

## FRENTE A — Grimório dos Cinco Pilares (fonte: `docs/grimorio-espiral-plano.md`)
Feitas e publicadas: etapas 1 a 5 (dados dos pilares, HUD espiral só leitura, níveis por elemento, liberação por pilar). Leia o checklist para os detalhes e os commits.

### Etapa 6 — Mago com qualquer pilar (RISCO ALTO, faça com cuidado)
Objetivo: o personagem é só "Mago" e pode seguir qualquer elemento base (Fogo, Água, Vento, Natureza, Luz) ao mesmo tempo, sem limite de pilares. Hoje o código assume 2 elementos por classe (`Spellbook.CLASS_ELEMENTS`, `elements_of(classe)`, `elem_a()`, `elem_b()`, 20 arquivos).
Faça em sub-passos, cada um com commit próprio:
- 6a. Adicione em `player_p2.gd` um conjunto `pilares_ativos` (Dictionary pilar->true), salvo/carregado como `niveis_el` (mesmo padrão). O pilar da classe atual e a Luz começam ativos.
- 6b. `nivel_el(el)`/`elem_level(el)`: um elemento de pilar ativo, sem registro, começa em nível 1 (não use mais "só os 2 da classe"). Elementos de pilar inativo continuam 0.
- 6c. Ativar um pilar novo: uma ação explícita (por enquanto um botão no HUD do Grimório, `ui/grimorio_espiral.gd`, "Seguir este pilar") que adiciona o pilar a `pilares_ativos`. Não custa nada, não tem limite.
- 6d. `_ganho_el` já sobe o elemento usado. Garanta que usar magia de um elemento de pilar ativo funcione para qualquer pilar (hoje `_announce_spells` e `Spells.get_spell(id, classe)` dependem da classe: cheque `Spells._padrao` para ids `"elemento:nivel"` de qualquer elemento).
- 6e. Barra: `Spells.default_bar(classe)` e `bar` aceitam magias de qualquer pilar ativo.
- 6f. Só por último, textos: trocar "Mago do Fogo/da Água/..." (`game/mage_class.gd`, tela de título) por "Mago". Mantenha a estrutura de classe extensível (não apague o parâmetro `classe`).
Teste: `--teste-magias`, `--teste-primordial`, `--teste-autoluz` (esperado: mesmo resultado de antes). Escreva também um teste pequeno `--teste-pilares` (siga o padrão de `--teste-primordial` em `godot/scripts/world/island_p8.gd`) que ative 2 pilares e confira `spell_unlocked`.
Cuidado: personagens antigos têm `niveis_el` vazio e usam a regra antiga (`_elem_level_antigo`). Não quebre isso.

### Etapa 7 — Lança Solar e Renascimento Primordial
Só estas duas magias novas são autorizadas. Dados: `Pilares.NOVAS` (nome, tipo, mana 160/200, recarga 60/180, dano/cura base 60+10/nível e 40+8/nível).
- Lança Solar (Fogo, linha): canaliza 5 s um feixe solar à frente, atravessa inimigos, ignora escudos, deixa o chão em chamas por 5 s.
- Renascimento Primordial (Luz, grupo): reanima aliados caídos com 50% da vida, cura o grupo em 30% da vida máxima, remove debuffs, 3 s de invulnerabilidade.
Onde: adicionar em `game/primordiais.gd` (`DADOS`, e fazer `ids()`/`spell()` conhecerem `lanca` e `renasc` como centrais), efeito em `game/prim_ctl.gd`/`prim_ctl_p1.gd` seguindo o padrão das outras primordiais. Depois disso o Cataclismo (`prim_liberada("prim:cata")`) passa a ser alcançável.
Teste: ampliar `--teste-primordial` para lançar as duas.

### Etapa 8 — Itens com elementos misturados
`godot/scripts/equipment/item_series.gd` e `ranking.gd`: hoje o item é de UM elemento; permitir cajado/livro/conjuntos com elementos de vários pilares sem quebrar os itens existentes. Rode `--teste-conjuntos` e `--teste-bolsa` antes e depois.

### Etapa 9 — Reset dos salvamentos: NÃO FAÇA. Só com ordem escrita do dono e backup.

## FRENTE B — Grande Sábio e visual das magias (fonte: `prompts/magias-anime-e-grande-sabio.md`)
Fase 1 (Grande Sábio) está feita e publicada. Ajustes já aplicados a pedido do dono: análise do monstro **uma vez por tipo** (some depois de matar 1 daquele tipo; `sabio_mortos`), painel 25% menor e quase no topo.
Fases 2 a 6 são **só visual** das magias que já existem. Faça da mais leve para a mais pesada, uma por commit:
- B1 (leve) Opção "Clarão de impacto" ligável/desligável em `game/settings.gd` e na aba Gráficos (`ui/game_menu_p1.gd`), padrão ligado. Não implemente o clarão ainda: só a chave e o interruptor.
- B2 (leve) Função de estágio (1 a 5) pelo nível do elemento (nas fusões, o menor dos dois): Fraco 1-99, Médio 100-249, Forte 250-499, Absurdo 500-999, Lendário 1000+. Coloque em `world/spell_fx.gd` ou arquivo novo `world/estagio_fx.gd`. Só a função e um teste unitário simples.
- B3 (médio) Fase 3: projétil (nível 1) e área (nível 6) de cada um dos 8 elementos, por estágio, em `world/spell_art_p1.gd`/`spell_fx.gd`. Use como referência `prompts/arson-magias-previa.html` (copie a lógica de desenho, adapte ao isométrico 2:1, blend aditivo, `CPUParticles2D`). Respeite `MAX_EMISSORES`/`TETO_EMISSORES` e o Modo 60 fps. **Sem tremor de tela.**
- B4 (médio) Fase 5 (Luz), Fase 4 (fusões e escudos: só os efeitos visuais das fusões existentes; o escudo fundido foi removido do jogo, **não desenhe**), Fase 6 (controle, cone/linha, invocações, golpes de chefe em `game/boss_golpes.gd` mantendo o aviso no chão antes do dano).
- B5 (pesado) Fase 2 completa (cena com tela escurecida, bloom, câmera que aproxima, aberração de cor). Só depois de B3/B4.
Regra de desempenho: **não rode `--teste-fps-combate`**.

## Como o Claude vai auditar (para você deixar tudo verificável)
Quando o crédito voltar, o Claude vai: (1) ler `docs/opencode-log.md`; (2) conferir cada commit com `git show --stat`; (3) rodar `--teste-primordial`, `--teste-magias`, `--teste-autoluz`, `--teste-gm` com `APPDATA` separado; (4) procurar `SCRIPT ERROR`; (5) conferir que nenhum `.import` entrou em commit; (6) conferir que nenhuma magia fora do catálogo foi criada e que dano/mana/recarga existentes não mudaram (`git diff` em `spellbook.gd`, `spells.gd`, `primordiais.gd`). Se algo não estiver no log, ele vai considerar **não feito**.

## Se você for outro modelo continuando no meio
Não recomece. Leia o log, ache a última entrada, confira com `git log --oneline -10` que o commit existe, e siga do primeiro item aberto do checklist. Se o log e o git não baterem, **pare e registre a divergência no log** em vez de adivinhar.

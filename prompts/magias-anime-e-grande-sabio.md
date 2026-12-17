Quero reformar o visual das magias do Arson num estilo anime muito mais elaborado e criar o Grande Sábio, uma evolução da Automação. A ideia veio do meu jogo "Não sou um Slime Malvado", mas aqui o nível gráfico tem que ser bem mais alto. O visual, os símbolos e as frases são próprios do jogo: não copie arte, falas ou sons de nenhum anime ou outro jogo.

## Como trabalhar (importante)
- Faça e aplique tudo direto no código, em sequência, sem me mostrar plano nem pedir aprovação no meio. Eu reviso no final e peço o que mudar.
- Estou com pouco crédito: seja econômico. Não leia arquivos grandes inteiros (use busca e leia só os trechos que precisa), não repita leituras e não faça mais de uma tentativa de correção por problema.
- Não faça teste de desempenho agora (nada de `--teste-fps-combate`). Só confira que os scripts carregam sem erro de sintaxe, de forma barata (por exemplo `godot/test_syntax.ps1` ou carregar os scripts em modo headless). Nada de abrir janela.
- Não faça commit nem push. Deixe tudo no disco para eu testar.
- Ao terminar cada fase, anote em 3 linhas o que foi feito no `Arson-Checkpoint.md` (sem criar arquivos soltos na raiz) e siga para a próxima.
- No fim, me dê uma lista curta do que mudou, onde mexer para ajustar e o que ficou pendente.

## Referências
- Visual: abra `prompts/arson-magias-previa.html` no navegador. É a referência aprovada: 23 cenas em 5 estágios, em alta definição. Copie a lógica de desenho de lá e adapte ao Godot 2D isométrico: chão em losango (meio eixo 90,5 por tile, razão 2:1), blend aditivo (`CanvasItemMaterial` ADD), `DrawFx`, `CPUParticles2D`.
- Código: `Arson-Checkpoint.md`, `AGENTS.md`, `docs/magias.md`, `godot/scripts/game/spells.gd`, `spellbook.gd`, `godot/scripts/world/spell_fx.gd`, `spell_art_p1.gd`, `fx.gd`, `post_fx.gd`, `game/boss_golpes.gd`, `character/player_p5.gd` (Automação), `game/settings.gd` e o painel Automação em `ui/game_menu_p1.gd`.

## Fase 1 — Grande Sábio (faça primeiro)
- A Automação atual vira o Grande Sábio. Mantenha tudo o que ela já faz e o liga/desliga de cada item.
- Respeita sempre mana, recarga e alcance, como qualquer jogador. Se a mana acabar, ele lança o que for possível (a magia mais forte que ainda couber na mana e estiver pronta, ou a mais barata), nunca fica parado sem necessidade e nunca ignora recarga nem mana.
- Escolhe a magia de maior dano para o alvo: elemento, fraqueza e resistência (criaturas de um elemento ignoram os efeitos do mesmo elemento, veja `docs/magias.md`), distância e quantidade de inimigos.
- Sempre inclui um controle (prender, congelar, atordoar ou enraizar) no alvo mais perigoso e usa as curas da Luz quando alguém do grupo estiver ferido.
- Painel no visual das magias: azul escuro translúcido, borda ciano com cantos cortados e detalhes dourados, textos entre 《 》 (Aviso, Análise, Resposta), com o texto aparecendo letra por letra. Pequeno e discreto no combate.
- Análise do monstro: nível, vida, elemento, fraqueza, resistências e perigo.
- Avisos: vida ou mana baixa, golpe de chefe chegando (a área no chão), quest cumprida.
- Guia e perguntas: "O que faço agora?", "Como fico mais forte?", "Onde acho tal monstro?", com os dados do jogo (quests, mapa e progresso).
- Evolui conforme o personagem sobe: mais brilho e novas funções.
- Funciona igual no online, com as mesmas regras do jogador.
- Não lance várias magias ao mesmo tempo ignorando recarga e mana.

## Fase 2 — Motor de efeitos
- Estágio pelo nível do elemento (nas fusões, o menor dos dois): 1 Fraco (1 a 99), 2 Médio (100 a 249), 3 Forte (250 a 499), 4 Absurdo (500 a 999), 5 Lendário (1000 ou mais). Se a curva de nível do jogo pedir outros números, ajuste e anote no checkpoint.
- Estágios: 1 rápido e simples; 2 com círculo mágico e mais camadas; 3 círculo gigante no céu e golpes extras em volta; 4 céu tomado pela cor, ondas de choque e feixes de luz; 5 universo paralelo azul escuro ao fundo (nebulosas, anéis, colmeia de hexágonos em linhas finas) e segunda explosão.
- Cena completa (tela escurecida, cartão com o nome, clarão curto e suave) só nas magias de nível alto e nos golpes de chefe. No combate comum, só o desenho da magia.
- Técnicas da prévia, todas: luz de contorno na cor da magia, luz colorida no chão e piso em losangos acendendo, marcas escuras no chão que ficam depois do golpe, fumaça e poeira em nuvens suaves, raios de luz no impacto, faíscas compridas com rastro, clarão horizontal de lente, câmera que se aproxima no impacto e volta (sem tremer), aberração de cor curta, gradação de cor do elemento (soft-light), vinheta, névoa baixa, silhuetas em primeiro plano e bloom em duas camadas.
- Bloom: use o glow do `WorldEnvironment` ou um passe em `post_fx.gd`. Se não servir no export web ou no celular, use sprites de brilho aditivos como plano B.
- Nada de tremor de tela. O clarão de impacto pode ser desligado nas opções.
- Respeite os limites de emissores que já existem (`MAX_EMISSORES`, `TETO_EMISSORES`) e o Modo 60 fps, que reduz partículas.

## Fase 3 — Elementos (todos juntos)
Para cada um dos 8 elementos, um projétil (nível 1) e uma área (nível 6), como na prévia: Chuva de Fogo, Meteoro, Dilúvio, Nevasca, Tornado, Tempestade de Raios, Terremoto e Chuva de Espinhos.

## Fase 4 — Fusões e escudos
- Misturas dos dois elementos da classe (níveis 7 e 8): Cometa de Magma, Erupção, Lança de Granizo, Tempestade de Granizo, Lança da Tempestade, Furacão Elétrico, Estaca de Espinhos e Floresta Petrificada.
- Escudos (nível 3), cúpula isométrica com hexágonos e partículas do elemento, e os fundidos: Escudo de Magma, Escudo Glacial, Égide da Tempestade e Bastião Vivo.

## Fase 5 — Luz
Cura Maior, Bênção, Corrente de Luz, Círculo Sagrado, Espírito de Luz, Aura de Bravura, Véu de Luz e Ascensão (asas de anjo, uma de cada elemento que o jogador domina), como na prévia.

## Fase 6 — O que não está na prévia (crie direto, no mesmo estilo)
- Controle (nível 2): efeito próprio de prender, congelar, atordoar e enraizar de cada elemento.
- Cone e linha (nível 4) de cada elemento.
- Invocações (nível 5): entrada com círculo mágico; as fundidas (Titã de Magma, Colosso Glacial, Avatar da Tempestade, Guardião Ancestral) ganham aura própria.
- Golpes de chefe em `game/boss_golpes.gd`, com o mesmo visual e mantendo o aviso no chão antes do dano.

## Regras
- Funcionar no PC e no celular, no teclado, no controle e no toque, e no online (todos veem as magias).
- Não mudar equilíbrio de dano, mana nem recarga.
- Mudanças consistentes com o estilo do código existente.

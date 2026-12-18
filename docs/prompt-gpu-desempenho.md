# Prompt: passar o trabalho gráfico do Arson para a placa de vídeo e aliviar o processador

## Objetivo
O jogo trava no processador e a placa fica quase parada. Reestruture, em etapas medidas, o que hoje é desenhado e calculado por código a cada quadro, para que a placa faça o trabalho gráfico e a thread principal fique o mais livre possível. A aparência do jogo deve ser mantida.

**Decisões do dono:** o jogo continua **2D** (não converter para 3D; não mexer em `3d/`). **Não** quero solução baseada em mudar threads ou núcleos (`thread_model`, física em outra thread, `override.cfg`).

## Ambiente e fatos medidos (confira antes de confiar, podem ter mudado)
- PC: Xeon E5-2697 v3 (núcleo individual lento) e GTX 1660 Ti. Jogo jogado pelo app instalado (`arsonpc`); há também export Web e Android, que precisam continuar funcionando.
- Projeto em `godot/`, renderizador `gl_compatibility`. Testar com o Godot 4.7.2 de `C:\Godot`.
- 18/12/2026, app aberto: CPU total 15%, placa 14%, mas a thread principal do Arson no limite.
- 14/12/2026, 40 monstros: cerca de 12 a 16 fps; física ~15 ms por passo (até 3 passos por quadro); renderização no processador ~15 ms; placa ~8 ms; com a física dos monstros desligada, 63 fps; cenário vazio, 97 fps. Detalhes em `Arson-Checkpoint.md`.
- Contagem no código: cerca de 80 `func _draw`, 120 `queue_redraw`, 21 usos de `CPUParticles2D`, 20 de `ShaderMaterial`, nenhum `GPUParticles2D`.
- Pontos prováveis: `scripts/world/elem_art.gd`, `spell_art_p*.gd`, `spell_fx.gd`, `magia_fx.gd`, `scripts/game/monster*.gd`, `scripts/character/*`.

## Como trabalhar
1. Leia `AGENTS.md`, `README.md` e `Arson-Checkpoint.md`. Rode `git status` antes: outro agente pode estar editando; não reverta nem commite trabalho que não é seu.
2. **Etapa 0, só medir e planejar, sem mudar o jogo.** Meça com `--teste-fps-combate` e `--teste-fps=rampa|rampacombo`, com APPDATA separado (nunca o perfil real), janela no monitor 1 (`--screen 0`), e me avise antes de abrir janelas. `--headless` não serve para medir desenho. Separe por sistema o custo de: desenho por código, partículas, luzes, nomes/barras, animação de personagens, cenário, física/IA. Repita cada medida pelo menos 3 vezes (o ruído é alto) e informe a mediana e o p90.
3. Entregue uma tabela do que mais custa, o ganho esperado, o risco e a ordem proposta. **Espere minha aprovação.**
4. Depois, uma etapa por vez: mudar, verificar com a skill `code-verify`, medir antes e depois, mostrar capturas comparando a aparência e registrar em `Arson-Checkpoint.md`. Se não houver ganho fora do ruído, desfaça e diga.
5. Commit por etapa. Antes de publicar versão nova, me pergunte.
6. Não invente resultado. Nada pago (sem assets, serviços ou créditos pagos).

## Mudanças gráficas (CPU → placa), na ordem a confirmar pela medição
1. **Efeitos de magia:** trocar `_draw` + `queue_redraw` por sprites animados (flipbook em atlas), `MeshInstance2D`/`Sprite2D` com shaders (animação por `TIME` e uniforms) e `GPUParticles2D`. Uma magia como piloto primeiro. Gerar as imagens a partir do próprio desenho atual (renderizar uma vez e salvar), para manter o visual.
2. **Auras, escudos, anéis, círculos de conjuração e marcas no chão:** imagem única animada por shader.
3. **Partículas:** migrar `CPUParticles2D` para `GPUParticles2D`, verificando que funciona no renderizador Compatibility, no Web e no Android; manter `CPUParticles2D` onde não funcionar.
4. **Repetições:** muitos objetos iguais (projéteis, fragmentos, gotas, folhas) em `MultiMeshInstance2D`.
5. **Personagens e monstros desenhados por código:** converter em sprite sheets prontas.
6. **Cenário e interface:** juntar texturas em atlas, reduzir trocas de material, só redesenhar quando o dado mudar (nomes, barras de vida, HUD) e não processar o que está fora da tela.
7. **Níveis de qualidade:** manter o máximo igual ao de hoje; os níveis baixos podem reduzir quantidade de efeitos.

## Alívio do processador que a placa não resolve
A física e a IA dos monstros não vão para a placa e são o maior custo em batalha. Proponha e meça separadamente: monstros longe ou fora da tela pensando e andando com menos frequência; colisão entre monstros mais barata; busca de alvo por área em vez de varrer todos; efeitos e textos de dano com reaproveitamento (pool) em vez de criar e destruir. Não mude dano, alcance nem comportamento de combate sem me perguntar.

## Usar a memória (PC com 32 GB de RAM; placa com 6 GB)
O app aberto usava cerca de 520 MB de RAM em 18/12/2026. Sobra memória, então troque trabalho repetido do processador por coisas guardadas:
- Carregar na abertura ou na tela de carregamento (em segundo plano, sem travar) texturas, atlas, sprite sheets, shaders e cenas usadas em combate, e aquecer os shaders para não engasgar no primeiro uso.
- Pool de projéteis, efeitos, textos de dano e monstros: criar antes e reaproveitar.
- Guardar resultados que hoje são recalculados a cada quadro (desenhos prontos, caminhos, buscas, valores de atributos), com atualização só quando o dado mudar.
- Manter as áreas vizinhas do mapa já carregadas.
Faça isso como perfil **só do app de PC** (`arsonpc`), com limite configurável; Web e Android ficam com o perfil econômico. Meça RAM e memória de vídeo antes e depois: usar mais memória só vale se reduzir tempo de quadro ou engasgos.

## Meta
No meu PC: 100 fps em jogo normal e pelo menos 60 fps em batalha pesada (40 monstros, combo). É a meta, não uma promessa: se não for alcançável, mostre com medidas até onde dá e o que faltaria.

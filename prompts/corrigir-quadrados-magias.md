# Corrigir quadrados e falhas visuais nas magias (para o agente do VS Code)

Leia `AGENTS.md` e `README.md` antes. Godot 4.7.2 em `C:\Claude Jobs\Godot\Godot_v4.7.2-stable_win64_console.exe`. Responda ao dono em português.

## O problema
O dono jogou e viu "tudo bugado". Mandou a foto `prompts/bug-quadrado-magia.webp`: perto do personagem "Arson" aparece **um quadrado de uns 420 px, com bordas retas, véu cinza-rosado e uma mancha branca estourada com dois lóbulos**, enquanto o boneco de treino à esquerda mostra gelo e flocos. Ele disse que **há vários quadrados assim, em várias magias**, e pediu para corrigir todos. Ainda não se sabe qual magia gerou o da foto (o dono não disse).

## O que já foi feito (v0.26.30, já publicada)
- Os shaders de **Raio, Vento e Natureza não compilavam**: variáveis locais `t`, `u` e um uniform `fogo` repetiam os globais de `godot/shaders/fogo_comum.gdshaderinc` (`uniform t`, `uniform u`, função `fogo`). Renomeei tudo. O log do jogo (`%APPDATA%\Godot\app_userdata\Arson\logs\godot.log`) tinha 14 mil erros "Parameter version is null".
- Conferi que **os 78 `.gdshader` compilam** e que os 227 scripts carregam. Método: cena temporária na raiz do projeto que carrega todo `res://shaders/**/*.gdshader`, põe um `ColorRect` com `ShaderMaterial` para cada um, espera ~40 quadros e se procura `SHADER ERROR` na saída. O Godot só mostra o primeiro erro por shader: repetir até zerar. Rodar com janela (`--rendering-driver vulkan --windowed --screen 1 --resolution 400x300`) e `APPDATA` separado, **na tela 2** (ordem do dono). `--headless` não compila shader.

## O que foi descartado (não repita)
- Todos os shaders usam `render_mode unshaded, blend_premul_alpha` (exceto post e terrain). A maioria termina com `COLOR = s * borda_quadro(UV)`, que zera a borda do retângulo. Sem `borda_quadro`: `agua_clima`, `agua_jato`, `fogo_anel`, `fogo_esfera`, `fogo_selo`, `lava_clima`, `lava_pico` (conferir cada um).
- Teste com parâmetros padrão: nenhum shader vazou nas bordas.
- Teste chamando as funções reais (`fogo_fx`, `lava_fx`, `agua_fx`, `gelo_fx`, `vento_fx`, `raio_fx`, `natureza_fx`, `terra_fx`, `luz_fx`) numa `SubViewport` transparente 2400x2400, escondendo todos os quadros menos um por vez e medindo os pixels 3 px **dentro** do retângulo `area` de cada quadro: quase tudo OK. **Suspeitos que vazaram nesse teste (podem ser falso positivo, confirmar com imagem):** `gelo_clima` (Nevasca, modo 1/2), `gelo_chao` e `gelo_cristais` (Rajada Glacial), `lava_pico` (Rio de Lava), `terra_selo` (Caixão de Areia, 0,15), `raio_estalo` (0,09), `fogo_massa` (0,15). Também apareceu `SCRIPT ERROR: Trying to cast a freed object` duas vezes em `lava_fx.rio` (conferir).
- `LightKit.make` (PointLight2D com textura radial) renderiza redondo e suave, sem quadrado, num fundo cinza com `CanvasModulate`.

## O que fazer
1. Descobrir qual(is) efeito(s) desenha(m) o quadrado da foto. Sugestões: rodar cada função de magia numa cena com chão cinza e salvar PNG (`SubViewport` com `render_target_update_mode = UPDATE_ALWAYS`; senão sai preto) e **olhar as imagens**, nas 8 direções quando o efeito segue o personagem; comparar com a foto. Atenção às magias novas com folhas de sprites (`godot/assets/vf/magia/luz/*`, `terra/*`, `natureza/*`): conferir canal alfa, `Sprite2D` com blend aditivo, `CanvasItemMaterial`, e texturas carregadas dentro de `_draw()` (ficam brancas; use cache como `scripts/world/luz_tex.gd`).
2. Se o quadrado só aparece com chuva/luz/`CanvasModulate`/pós-processamento do mundo real, testar dentro do mundo real (`--teste-*` já existentes em `godot/scripts/world/island_p14.gd`, ou criar um novo) e não só em cena isolada.
3. Corrigir **todos** os efeitos com quadrado, não só o da foto.
4. Conferir o log depois (`godot.log`) por `SHADER ERROR`, `SCRIPT ERROR` e `Parameter "version" is null`.
5. Publicar: commit + push em `main` (`git fetch -q origin && git rebase -q --autostash origin/main && git push -q origin main`), nova entrada no topo de **`changelog.json` e `godot/web/changelog.json`** (próxima versão: 0.26.31), mensagem de commit terminando com a linha `Co-Authored-By` que o ambiente indicar. Nunca commitar `ferramentas/sprites3d/armadura_ia_modelo/` nem segredos.

## Regras do dono
- Não abrir janela sem avisar; janelas de teste na **tela 2** (`--screen 1`), pequenas.
- Testes que rodam o jogo usam `APPDATA` separado (o perfil real não pode ser alterado).
- Depois do `--import` headless, reverter os `.import` modificados (`git status --porcelain | grep "^ M .*\.import" | awk '{print $2}' | tr '\n' '\0' | xargs -0 -r git checkout -q --`, a partir da raiz do repositório).
- Não inventar resultado: mostrar o comando e a evidência (imagem ou log). Sem evidência = não verificado.
- Antes de qualquer publicação de magia: compilar TODOS os shaders numa janela real (ver acima).
- Não pagar nem ativar nada que gere custo.

## Depois (só se sobrar tempo)
O dono estava no meio das **misturas de Fogo** (Fogo + Lava): Escudo de Magma (esfera de chamas com anéis de lava em órbita), Cometa de Magma (rocha em brasa caindo na diagonal, cratera e esguicho de lava) e Erupção (vulcão pequeno lançando bombas de lava em arco). O rascunho da prévia isométrica está em `prompts/rascunho-misturas-fogo/` (`magma_cenas.html` com as 3 cenas em GLSL e `monta_magma.py`, que monta `prompts/previa-fogo-mistura-isometrico.html` a partir de `prompts/previa-lava-isometrico.html`; rodar da raiz do repositório). Falta gerar, conferir as imagens e mostrar ao dono para aprovar **antes** de portar para o Godot.

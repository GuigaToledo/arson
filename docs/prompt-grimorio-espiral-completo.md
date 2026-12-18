# Prompt: Grimório dos Cinco Pilares (sistema de magias + HUD em espiral)

> Como usar: abra o projeto Arson no VS Code, abra o chat do Claude Code e cole **este arquivo inteiro** (é um prompt só). O código completo do protótipo do HUD está no **Apêndice** no fim, então não precisa abrir outro arquivo.

---

## Objetivo

Reformular o sistema de magias do Arson e criar o HUD "Grimório dos Cinco Pilares": cinco árvores de magia em espiral que convergem para o Cataclismo Primordial no centro. O personagem passa a ser só **"Mago"** (classe única, novas classes virão depois), pode seguir **qualquer elemento** e cada elemento tem seu **próprio nível mágico**, que só sobe usando magias daquele elemento.

## Como trabalhar

1. Leia `AGENTS.md`, `README.md`, `docs/magias.md` e estude o protótipo do HUD no Apêndice (as regras de liberação e o desenho estão no código) antes de qualquer mudança.
2. **Etapa 1, só levantamento, sem editar nada.** Mapeie tudo que depende do modelo atual (2 elementos por classe, nível mágico único `magia`) e me entregue um relatório com: arquivos afetados agrupados (dados de magias, regras de nível, summon, primordiais, HUD, itens, editor, salvamento, balanceamento), o que muda em cada grupo, risco (baixo, médio, alto), dependências e uma ordem de implementação em etapas pequenas e testáveis. Todas as decisões de design abaixo estão fechadas: confirme só se o código atual contradiz alguma. **Pare e espere minha aprovação.**
3. Depois, implemente por etapas, verificando cada uma com a skill `code-verify` (executar de verdade; para Godot, só execução headless, nunca abrir janela/GUI).
4. Não invente resultados de teste. Não mexa em `3d/`. Não reverta mudanças minhas. Segredos nunca vão para commit.
5. Todo número novo (dano, mana, recarga, níveis de liberação) é estimativa: marque como "a validar no balanceamento".

## Estado atual do código (já verificado)

- `godot/scripts/game/spellbook.gd`: 8 elementos (fogo, lava, água, gelo, vento, raio, terra, natureza) com 6 magias cada, mais a Luz com 8. `CLASS_ELEMENTS` fixa 2 elementos por classe. Tem também `FUSOES` (escudo fundido, mistura 7 e 8) e `SUMMON_FUSION`.
- `godot/scripts/game/primordiais.gd`: 10 primordiais por classe, liberadas por nível mágico 61 a 106 (`NIVEIS`, `ORDEM`, `CLASSE`, `LUZ`, `DADOS`).
- `godot/scripts/character/player_p2.gd`: `elem_level`, `magic_level`, `skill_gain` (hoje há um único nível `magia`; o segundo elemento desperta no 31), `spell_req`, `_announce_spells`.
- `godot/scripts/character/player_p1.gd`: `STEP = 5`, `FUS_REQ`, `BARRA`.
- Outros pontos prováveis: `game/spells.gd`, `game/prim_ctl*.gd`, `game/summon_p1.gd`, `ui/hud_p1.gd`, `equipment/item_series.gd`, `equipment/ranking.gd`, `godot/editor/*`, `godot/docs/balanceamento_magias.csv`.
- Atenção: `godot/docs/balanceamento_magias.csv` tem erros e nomes divergentes do código. A fonte da verdade são `spellbook.gd` e `primordiais.gd`.

## Decisões fechadas

### Pilares e evolução
- 5 pilares: **Fogo, Água, Vento, Natureza, Luz**.
- Evolução dos 4 elementais: Fogo → Lava, Água → Gelo, Vento → Raio, Natureza → Terra. A Luz não evolui.
- Cada elemento tem nível próprio e **só sobe usando magia daquele elemento**. O mago pode começar com a magia base de qualquer pilar. **Sem limite** de pilares ativos.
- A evolução desperta quando a base chega ao **nível 31** e começa do **nível 1 próprio**, como hoje.

### Ordem de cada espiral (da borda para o centro)
1. 6 magias do elemento base.
2. 6 magias do elemento evoluído (só nos 4 elementais).
3. **Mistura 7 e 8** (alvo único e área) entre os dois elementos do próprio pilar, ex. Cometa de Magma e Erupção (`FUSOES[...][1]` e `[2]`). Eram em `FUS_REQ` 26 e 30 do segundo elemento. A Luz não tem.
4. **Summon fundido**, o último da árvore: Fogo → Titã de Magma, Água → Colosso Glacial, Vento → Avatar da Tempestade, Natureza/Terra → Guardião Ancestral. Os dois summons separados continuam existindo e o jogador escolhe entre usar os 2 ou fundir. A Luz não tem summon fundido (a árvore dela termina nas 8 magias).
5. **3 primordiais do pilar**, uma por marco. Liberar o summon fundido (ou, na Luz, completar as 8 magias) **abre o caminho**, mas as primordiais só liberam depois de **falar com o rei** (promoção a Mago Primordial, nível 60). A promoção é **uma só para o personagem inteiro**, vale para todos os pilares. Marcos: nível da magia base do pilar em **71, 81, 91** (Luz: **76, 86, 96**), como hoje.
6. **1 magia central do pilar**, que abre quando as 3 primordiais dele estão liberadas.
7. No centro de todos os pilares: **Cataclismo Primordial**, a magia mais forte, que abre quando as 5 centrais estão liberadas.

### Removido
- O **escudo fundido** (`FUSOES[...][0]`, `FUS_REQ[3]` e tudo que depender dele). O escudo mágico normal (magia 3 de cada elemento) continua.
- A escolha de classe por elemento (`CLASS_ELEMENTS`, parâmetro `classe` nos cálculos). Mantenha a estrutura extensível para classes futuras.

### Primordiais de cada pilar
| Pilar | Primordiais |
|---|---|
| Fogo | Marca da Ruína, Ruptura Temporal, Ascensão Primordial |
| Vento | Colapso Primordial, Caos Original, Aceleração Ancestral |
| Natureza / Terra | Singularidade, Lei da Matéria, Gênese |
| Água | Eco da Eternidade, Transposição, Dízimo da Morte |
| Luz | Refração Infinita, Domínio da Morte, Silêncio Absoluto |

### Magias centrais
| Pilar | Magia central |
|---|---|
| Fogo | **Lança Solar** (nova) |
| Água | Fenda Dimensional |
| Vento | Voar |
| Natureza / Terra | Escudo Primordial |
| Luz | **Renascimento Primordial** (nova) |
| Centro (as 5 centrais liberadas) | **Cataclismo Primordial** |

Mudança de organização: antes, Fenda, Escudo, Voar e Cataclismo eram primordiais comuns liberadas por nível (61, 66, 101, 106). Agora estão distribuídas como centrais.

### Duas magias novas (números a validar)
- **Lança Solar** (Fogo, linha): canaliza por 5 s um feixe solar que varre o campo à frente, atravessa os inimigos, ignora escudos e deixa o chão em chamas por mais 5 s. Mana 160, recarga 60 s, dano 60 + 10 por nível (abaixo do Cataclismo, que é 70 + 12).
- **Renascimento Primordial** (Luz, grupo): reanima todos os aliados caídos com 50% da vida, cura o grupo em 30% da vida máxima, remove debuffs e dá 3 s de invulnerabilidade a todos. Mana 200, recarga 180 s, cura 40 + 8 por nível.

### Itens, jogadores e balanceamento
- Os itens continuam por elemento, e agora é possível **misturar elementos em armas e armaduras** (cajado, livro, conjuntos). Ajuste `item_series.gd` e `ranking.gd`.
- **Resetar todos os personagens salvos** para o novo modelo. Isso apaga progresso: faça **backup completo dos salvamentos antes** e só execute o reset quando eu mandar, nunca como efeito colateral de outra etapa.
- Não se preocupe agora com o custo de dominar vários pilares. O dono do jogo faz o nerf quando achar necessário.

## O HUD (o que construir no Godot)

- Espiral de 5 braços convergindo para o centro, estilo místico com runas, como no protótipo.
- Cada runa mostra o estado (liberada ou bloqueada). Ao selecionar, mostra nome, tipo, descrição, requisito e, nas primordiais, mana e recarga.
- Nível e barra de XP por elemento (base e evolução separados). A evolução aparece "dormente" até despertar.
- Formas: círculo (ataque, controle, área, mistura), hexágono (escudo, magia 3), losango (invocação e summon fundido), círculo pontilhado (primordial), anel duplo no centro (Cataclismo).
- O braço acende conforme as magias são liberadas. O centro acende como "Convergência" quando o Cataclismo abre.
- Valores do protótipo ainda provisórios: mistura 7 e 8 pedem nível 26 e 30 do segundo elemento; o summon fundido pede nível 31 do segundo elemento.

## Entrega da Etapa 1
Relatório de levantamento (item 2 de "Como trabalhar") com a ordem de implementação proposta. Não edite nenhum arquivo do jogo nesta etapa.

## Apêndice: protótipo do HUD (HTML completo, fonte da verdade do desenho e das regras de liberação)

Salvar como `docs/hud-magias-espiral.html` se ainda não existir. Abrir no navegador para ver: clique nas runas, use os botões de nível e "Falar com o rei". Os parâmetros do desenho estão no topo do script (`SW` = giro da espiral, `ROUT`/`RIN` = raios). Nomes, descrições e cores das magias vêm de `spellbook.gd` e `primordiais.gd`.

````html
<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<title>Arson — Grimório em Espiral (HUD de Magias)</title>
<meta name="viewport" content="width=device-width,initial-scale=1">
<style>
  :root{--gold:#d9b86a}
  *{box-sizing:border-box}
  body{margin:0;background:#05040a;color:#e8dfc8;font-family:'Cinzel','Palatino Linotype','Book Antiqua',Georgia,serif;min-height:100vh}
  header{text-align:center;padding:12px 10px 0}
  h1{margin:0;font-size:19px;letter-spacing:.35em;font-weight:400;color:var(--gold);text-transform:uppercase;text-shadow:0 0 14px #d9b86a66}
  .sub{font-size:12px;opacity:.55;letter-spacing:.1em;margin:4px 0 0}
  main{display:grid;grid-template-columns:minmax(0,1fr) 340px;gap:14px;max-width:1320px;margin:0 auto;padding:6px 14px 16px;align-items:start}
  #wrap{width:100%;max-width:calc(100vh - 70px);aspect-ratio:1/1;margin:0 auto}
  svg{width:100%;height:100%;display:block}
  .rune{font-family:'Segoe UI Historic','Noto Sans Runic','Segoe UI Symbol','Noto Sans Symbols',serif}
  .spin{transform-origin:500px 500px;animation:spin 160s linear infinite}
  .spin.rev{animation-duration:240s;animation-direction:reverse}
  .spin.slow{animation-duration:400s}
  @keyframes spin{to{transform:rotate(360deg)}}
  .breathe{animation:breathe 4s ease-in-out infinite}
  @keyframes breathe{50%{opacity:.45}}
  .node{cursor:pointer}
  .node:hover .core{filter:brightness(1.5)}
  .lbl{paint-order:stroke;stroke:#05040a;stroke-width:5px;stroke-linejoin:round;text-anchor:middle;pointer-events:none}
  .sel{fill:none;stroke:#fff;stroke-width:2;animation:pulse 1.4s ease-in-out infinite;transform-box:fill-box;transform-origin:center}
  @keyframes pulse{50%{opacity:.25;transform:scale(1.15)}}
  .ripple{fill:none;stroke-width:3;animation:rip .8s ease-out forwards;pointer-events:none}
  @keyframes rip{from{r:20;opacity:1}to{r:80;opacity:0}}
  .float{font-size:20px;font-weight:700;text-anchor:middle;paint-order:stroke;stroke:#05040a;stroke-width:4px;animation:flt 1.1s ease-out forwards;pointer-events:none}
  @keyframes flt{to{transform:translateY(-45px);opacity:0}}
  aside{display:flex;flex-direction:column;gap:10px}
  .card{border:1px solid #d9b86a33;background:#0d0a16ee;padding:10px 12px;border-radius:4px}
  #detail h2{margin:0;font-size:17px;font-weight:600;letter-spacing:.06em}
  #detail .tag{font-size:11px;letter-spacing:.14em;text-transform:uppercase;opacity:.7;margin:2px 0 8px}
  #detail p{margin:6px 0;font-size:13.5px;line-height:1.45;font-family:Georgia,serif}
  #detail .req{font-size:12px;opacity:.8}
  #detail .st{display:inline-block;font-size:11px;padding:2px 8px;border-radius:10px;margin-bottom:6px;letter-spacing:.08em}
  .stats{display:flex;gap:14px;font-size:12px;opacity:.85;margin:4px 0}
  button{background:#0d0a16;color:var(--gold);border:1px solid #d9b86a66;padding:7px 12px;font:inherit;font-size:12px;letter-spacing:.08em;cursor:pointer;border-radius:3px}
  button:hover:not(:disabled){background:#1a1526}
  button:disabled{opacity:.35;cursor:not-allowed}
  .row{display:flex;gap:6px;flex-wrap:wrap}
  .pil{padding:7px 10px;margin-bottom:8px}
  .pil b{font-weight:600;font-size:13px;letter-spacing:.1em}
  .pil .l{display:flex;justify-content:space-between;font-size:11px;opacity:.85;margin-top:5px}
  .t{height:5px;background:#1a1526;border-radius:3px;overflow:hidden;margin-top:2px}
  .f{height:100%;transition:width .35s}
  .legend{font-size:11px;opacity:.7;display:flex;gap:12px;flex-wrap:wrap;justify-content:center;padding:0 10px}
  @media(max-width:980px){main{grid-template-columns:1fr}#wrap{max-width:96vw}}
</style>
</head>
<body>
<header>
  <h1>Grimório dos Cinco Pilares</h1>
  <p class="sub">Cinco espirais convergem para o Cataclismo Primordial · clique numa runa para ver a magia</p>
</header>
<main>
  <div>
    <div id="wrap">
    <svg id="svg" viewBox="0 0 1000 1000" xmlns="http://www.w3.org/2000/svg">
      <defs>
        <radialGradient id="bg" cx="50%" cy="50%" r="70%"><stop offset="0" stop-color="#1b1230"/><stop offset=".55" stop-color="#0b0816"/><stop offset="1" stop-color="#05040a"/></radialGradient>
        <radialGradient id="nodeBg" cx="50%" cy="35%" r="75%"><stop offset="0" stop-color="#2a2140"/><stop offset="1" stop-color="#0a0813"/></radialGradient>
        <radialGradient id="coreGlow"><stop offset="0" stop-color="#fff" stop-opacity=".9"/><stop offset=".3" stop-color="#ffe9a8" stop-opacity=".55"/><stop offset="1" stop-color="#ffe9a8" stop-opacity="0"/></radialGradient>
        <filter id="glow" x="-80%" y="-80%" width="260%" height="260%"><feGaussianBlur stdDeviation="4" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
        <filter id="glowS" x="-80%" y="-80%" width="260%" height="260%"><feGaussianBlur stdDeviation="2" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
        <path id="ringA" d="M500,500 m-482,0 a482,482 0 1,1 964,0 a482,482 0 1,1 -964,0"/>
        <path id="ringB" d="M500,500 m-462,0 a462,462 0 1,1 924,0 a462,462 0 1,1 -924,0"/>
        <path id="ringC" d="M500,500 m-68,0 a68,68 0 1,1 136,0 a68,68 0 1,1 -136,0"/>
      </defs>
      <rect width="1000" height="1000" fill="url(#bg)"/>
      <g id="stars"></g><g id="static"></g><g id="dyn"></g><g id="fx"></g>
    </svg>
    </div>
    <div class="legend" id="legend"></div>
  </div>
  <aside>
    <div class="card" id="detail"></div>
    <div id="pils"></div>
    <div class="row">
      <button id="bk">Falar com o rei</button>
      <button id="b1">+1 nível em todos</button>
      <button id="b5">+5 níveis</button>
      <button id="b30">+30 níveis</button>
      <button id="br">Reiniciar</button>
    </div>
  </aside>
</main>

<script>
/* ============ DADOS (de godot/scripts/game/spellbook.gd e primordiais.gd) ============ */
const EL={
 fogo:{n:'Fogo',c:'#ff7320',ef:'queimadura (dano contínuo)',m:['Bola de Fogo','Marca Ardente','Escudo de Chamas','Sopro de Chamas','Elemental de Fogo','Chuva de Fogo']},
 lava:{n:'Lava',c:'#e64010',ef:'queimadura + atordoamento',m:['Projétil de Lava','Poça de Lava','Escudo de Lava','Rio de Lava','Golem de Lava','Meteoro']},
 agua:{n:'Água',c:'#4d99ff',ef:'o alvo não consegue se curar',m:["Jato d'Água",'Maré Sufocante',"Escudo d'Água",'Onda','Elemental de Água','Dilúvio']},
 gelo:{n:'Gelo',c:'#b3ebff',ef:'congela + lentidão de 5 s',m:['Estilhaço de Gelo','Congelar','Armadura de Gelo','Rajada Glacial','Golem de Gelo','Nevasca']},
 vento:{n:'Vento',c:'#b3f2cc',ef:'afasta o alvo',m:['Lâmina de Vento','Rajada','Escudo de Vento','Vendaval','Elemental de Vento','Tornado']},
 raio:{n:'Raio',c:'#b3a6ff',ef:'eletrizado: choques contínuos + paralisia',m:['Chain Lightning','Paralisia','Escudo Elétrico','Corrente Elétrica','Elemental de Raio','Tempestade de Raios']},
 terra:{n:'Terra',c:'#c79452',ef:'atordoamento',m:['Pedrada','Tremor','Pele de Pedra','Fenda','Golem de Terra','Terremoto']},
 natureza:{n:'Natureza',c:'#66d94d',ef:'raízes com espinhos prendem e ferem',m:['Espinho','Raízes','Casca de Árvore','Trepadeiras','Guardião de Raízes','Chuva de Espinhos']},
 luz:{n:'Luz',c:'#ffeb99',ef:'cura e proteção',m:['Cura Maior','Bênção','Corrente de Luz','Círculo Sagrado','Espírito de Luz','Aura de Bravura','Véu de Luz','Ascensão']},
};
const KIND=['','Alvo único','Controle / enfraquecer','Escudo mágico','Cone ou linha','Invocação','Área'];
const LUZ_DESC=['Cura muito você e o seu summon.','Cura você e os aliados em 5% da vida máxima por segundo, durante 1 minuto.','Raio de cura que pula de aliado em aliado (do mais ferido ao menos ferido) e volta para você.','Cura média numa área grande.','Espírito de luz no seu ombro: cura leve a cada 2 s em quem tiver menos vida, por 5 minutos.','Aumenta o ataque e a defesa do grupo por 5 minutos.','Fica invisível até lançar um ataque (cura não conta).','Imortal por 30 s, com asas de anjo dos seus elementos.'];
const LUZ_KIND=['Cura forte','Buff de cura','Chain heal','Cura em área','Espírito de luz','Buff de grupo','Invisibilidade','Imortalidade'];
function desc(el,t){
  const e=EL[el];
  if(el==='luz')return LUZ_DESC[t-1];
  if(t===1)return el==='raio'?'Raio em cadeia: acerta o primeiro alvo e salta de monstro em monstro, sem repetir, até não haver mais ninguém perto. Efeito: '+e.ef+'.':'Ataque num alvo; fica mais forte com o nível. Efeito: '+e.ef+'.';
  if(t===2)return 'Controle de grupo e enfraquecimento: '+e.ef+' em vários inimigos.';
  if(t===3)return 'Escudo mágico de '+e.n+' que absorve dano.';
  if(t===4)return 'Ataque em cone ou em linha com '+e.ef+'.';
  if(t===5)return 'Invocação: tanque que luta como monge shaolin (socos, chute giratório, cabeçada, agarrar e morder, esquiva), segue você e sobe de nível com você. Pode ser curada.';
  return 'Dano em área com '+e.ef+'.';
}
// id: [nome, tipo, descrição, mana, recarga, cor]   (* = nova, números a validar)
const PRIM={
 fenda:['Fenda Dimensional','Espaço','Teletransporta você para o lado em que está andando.',40,6,'#9973ff'],
 escudo:['Escudo Primordial','Proteção','Escudo mágico que protege 200% da sua vida. Ao ser destruído, solta fragmentos dos seus elementos nos inimigos próximos.',90,40,'#d9e6ff'],
 cata:['Cataclismo Primordial','Todos · área','Por 6 s uma tempestade apocalíptica cobre a tela: meteoros dos seus elementos caem sobre os inimigos e ondas de choque varrem a área em volta de você. A magia mais forte do jogo.',220,90,'#ffa6f2'],
 voar:['Voar','Mobilidade','Você passa a voar enquanto ela estiver ativa, gastando 10 de mana por segundo. Usar de novo desliga.',0,2,'#bfe6ff'],
 lanca:['Lança Solar *','Fogo · linha','NOVA. Por 5 s você canaliza um feixe solar que varre o campo à frente, atravessa os inimigos, ignora escudos e deixa o chão em chamas por mais 5 s. Dano 60 + 10 por nível.',160,60,'#ffc04d'],
 renasc:['Renascimento Primordial *','Luz · grupo','NOVA. Reanima todos os aliados caídos com 50% da vida, cura o grupo em 30% da vida máxima, remove debuffs e dá 3 s de invulnerabilidade. Cura 40 + 8 por nível.',200,180,'#fff7cc'],
 refracao:['Refração Infinita','Luz','12 prismas giram em volta de você por 30 s. Cada ataque mágico seu é capturado e reproduzido por eles em várias direções.',100,60,'#fff2b3'],
 morte:['Domínio da Morte','Morte','Onda de energia necrótica que enfraquece os inimigos. Quem morrer deixa fragmentos de essência que voam até você e devolvem mana.',110,45,'#8c40b3'],
 silencio:['Silêncio Absoluto','Anulação','Zona de anulação mágica: interrompe as conjurações dos inimigos e neutraliza efeitos mágicos dentro da área.',90,40,'#bfd9ff'],
 ruina:['Marca da Ruína','Entropia · alvo único','Marca um inimigo: todos os ataques que ele recebe causam dano adicional e a marca guarda o dano. Ao terminar, libera uma explosão enorme.',100,30,'#ff6626'],
 ruptura:['Ruptura Temporal','Tempo · área','Zona de lava onde os inimigos ficam extremamente lentos enquanto você e seus aliados andam normalmente. Eles queimam e o dano dobra a cada passo.',120,50,'#ff4d1a'],
 ascensao:['Ascensão Primordial','Invocação','Desperta o potencial do seu summon por 20 s: ele cresce, bate muito mais forte e também lança magias à distância.',130,60,'#ffbf4d'],
 colapso:['Colapso Primordial','Onda de choque','Concentra energia e libera uma onda de choque devastadora: quanto mais tempo carregada, maior o alcance e o estrago.',140,45,'#b3ccff'],
 caos:['Caos Original','Caos · área','Esfera de caos que muda ao acaso o estado de quem for atingido e causa várias explosões de energia na área.',110,40,'#e666ff'],
 aceleracao:['Aceleração Ancestral','Tempo · aprimoramento','Aura que aumenta a velocidade de conjuração (x5) e reduz a recarga das magias (x5) por 20 s. Seus summons atacam 10x mais rápido.',100,90,'#ffe666'],
 singularidade:['Singularidade','Gravidade · controle','Pequeno núcleo gravitacional que atrai e agrupa os inimigos. No fim, o núcleo implode e causa dano colossal.',130,50,'#8059cc'],
 materia:['Lei da Matéria','Terreno','Transforma o terreno em estruturas minerais: muralha de pilares e lanças que ferem e bloqueiam o caminho por 10 s.',110,45,'#b39973'],
 genese:['Gênese','Natureza · drenagem','Raízes de energia primordial prendem os inimigos por 5 s e absorvem 10% da vida deles por segundo, curando você e seus aliados.',120,45,'#66e659'],
 eco:['Eco da Eternidade','Tempo','Por 30 s, toda magia que você lançar é repetida por uma reprodução espectral com 50% do dano.',120,90,'#8cd9ff'],
 transposicao:['Transposição','Espaço · mobilidade','Troca de lugar com o summon ativo ou com o inimigo alvo. A chegada libera uma grande onda de impacto.',80,25,'#80f2ff'],
 dizimo:['Dízimo da Morte','Morte · drenagem','Vínculo de drenagem com um inimigo: rouba 5% da vida total dele por segundo. Se ele morrer, toda a vida drenada vai para você.',100,30,'#b33373'],
};
// Ordem de cada espiral: base(6) · evolução(6) · mistura 7 e 8 · summon fundido · 3 primordiais · central do pilar. Luz: 8 magias · 3 primordiais · central.
const PILLARS=[
 {id:'luz',  a:'luz',     name:'Luz',      prim:['refracao','morte','silencio'],        preq:[76,86,96], central:'renasc'},
 {id:'fogo', a:'fogo',    name:'Fogo',     b:'lava',  mix:['Cometa de Magma','Erupção'],                 fus:'Titã de Magma',        prim:['ruina','ruptura','ascensao'],       preq:[71,81,91], central:'lanca'},
 {id:'vento',a:'vento',   name:'Vento',    b:'raio',  mix:['Lança da Tempestade','Furacão Elétrico'],    fus:'Avatar da Tempestade', prim:['colapso','caos','aceleracao'],      preq:[71,81,91], central:'voar'},
 {id:'nat',  a:'natureza',name:'Natureza', b:'terra', mix:['Estaca de Espinhos','Floresta Petrificada'], fus:'Guardião Ancestral',   prim:['singularidade','materia','genese'], preq:[71,81,91], central:'escudo'},
 {id:'agua', a:'agua',    name:'Água',     b:'gelo',  mix:['Lança de Granizo','Tempestade de Granizo'],  fus:'Colosso Glacial',      prim:['eco','transposicao','dizimo'],      preq:[71,81,91], central:'fenda'},
];
const STEP=5, AWAKE=31, MAXLV=120, MIX_REQ=[26,30], FUS_B=31, KING_LV=60;   // valores de mistura e summon fundido são provisórios
const tierReq=t=>1+STEP*(t-1);
const pOf=id=>PILLARS.find(p=>p.id===id);
const mixCol=(c1,c2)=>{const f=c=>[1,3,5].map(i=>parseInt(c.slice(i,i+2),16));const a=f(c1),b=f(c2);return '#'+a.map((v,i)=>Math.round((v+b[i])/2).toString(16).padStart(2,'0')).join('')};

/* ============ ESTADO ============ */
const need=l=>8+Math.round(l*1.5);       // XP de demonstração
let S={}, sel=null, KING=false;
const reset=()=>{PILLARS.forEach(p=>S[p.id]={a:{lv:1,xp:0},b:{lv:0,xp:0}});KING=false};
reset();
function addXp(pid,key,v){
  const s=S[pid][key]; if(s.lv<1||s.lv>=MAXLV)return false;
  s.xp+=v; let up=false;
  while(s.xp>=need(s.lv)&&s.lv<MAXLV){s.xp-=need(s.lv);s.lv++;up=true}
  const P=pOf(pid);
  if(key==='a'&&P.b&&S[pid].a.lv>=AWAKE&&S[pid].b.lv===0)S[pid].b.lv=1;
  return up;
}
const maxA=()=>Math.max(...PILLARS.map(p=>S[p.id].a.lv));

/* ============ NÓS ============ */
const NS='http://www.w3.org/2000/svg';
const RUNES='ᚠᚢᚦᚨᚱᚲᚷᚹᚺᚾᛁᛃᛇᛈᛉᛊᛏᛒᛖᛗᛚᛜᛞᛟ';
const el=(t,a={},p)=>{const e=document.createElementNS(NS,t);for(const k in a)e.setAttribute(k,a[k]);if(p)p.appendChild(e);return e};
const ROUT=412, RIN=130, SW=4.2;   // SW = giro total da espiral (rad): maior = braço mais longo, runas mais afastadas
const armPt=(i,s)=>{const th=(i*72-90)*Math.PI/180+SW*s, r=ROUT-(ROUT-RIN)*s;return[500+r*Math.cos(th),500+r*Math.sin(th),th,r]};
// posições (parâmetro s) igualmente espaçadas ao longo do COMPRIMENTO da espiral, para as runas nunca se sobreporem
const arcS=(len)=>{const N=4000,cum=[0];let prev=armPt(0,0);
  for(let k=1;k<=N;k++){const q=armPt(0,k/N);cum.push(cum[k-1]+Math.hypot(q[0]-prev[0],q[1]-prev[1]));prev=q}
  const L=cum[N],out=[];let k=0;
  for(let j=0;j<len;j++){const t=L*j/(len-1);while(k<N&&cum[k]<t)k++;out.push(k/N)}
  return out};

function buildNodes(){
  const out=[];
  PILLARS.forEach((p,i)=>{
    const list=[];
    EL[p.a].m.forEach((_,k)=>list.push({k:'e',pid:p.id,el:p.a,key:'a',t:k+1}));
    if(p.b){
      EL[p.b].m.forEach((_,k)=>list.push({k:'e',pid:p.id,el:p.b,key:'b',t:k+1}));
      list.push({k:'m',pid:p.id,key:'b',t:7},{k:'m',pid:p.id,key:'b',t:8},{k:'f',pid:p.id,key:'a'});
    }
    p.prim.forEach((id,k)=>list.push({k:'p',pid:p.id,id,idx:k,req:p.preq[k],key:'a'}));
    list.push({k:'c',pid:p.id,id:p.central,key:'a'});
    const ss=arcS(list.length);
    list.forEach((n,j)=>{n.i=i;n.j=j;n.s=ss[j];
      const q=armPt(i,n.s);n.x=q[0];n.y=q[1];n.th=q[2];n.r=q[3];
      n.rune=RUNES[(i*7+j*5+3)%RUNES.length];out.push(n)});
  });
  out.push({k:'k',id:'cata',key:'a',x:500,y:500,i:-1,j:0,rune:'ᛝ'});
  return out;
}
const NODES=buildNodes();

function nodeMeta(n){
  const P=n.pid?pOf(n.pid):null;
  if(n.k==='e'){const e=EL[n.el],nm=e.m[n.t-1];
    return{name:nm,color:e.c,kind:n.el==='luz'?LUZ_KIND[n.t-1]:KIND[n.t],desc:desc(n.el,n.t),tag:e.n+' · magia '+n.t,shape:n.t===3&&n.el!=='luz'?'h':n.t===5?'d':'c'};}
  if(n.k==='m'){const ea=EL[P.a],eb=EL[P.b],mc=mixCol(ea.c,eb.c);
    return{name:P.mix[n.t-7],color:mc,kind:n.t===7?'Mistura · alvo único':'Mistura · área',tag:ea.n+' + '+eb.n+' · magia '+n.t,
      desc:'Mistura de '+ea.n+' e '+eb.n+', '+(n.t===7?'num alvo só':'em área')+'. Magia suprema do pilar.',shape:'c'};}
  if(n.k==='f'){const ea=EL[P.a],eb=EL[P.b];
    return{name:P.fus,color:mixCol(ea.c,eb.c),kind:'Invocação fundida',tag:ea.n+' + '+eb.n+' · último da árvore',
      desc:'Funde os summons de '+ea.n+' e '+eb.n+' num só, aprimorado. Os dois separados continuam existindo e o jogador escolhe entre usar os 2 ou fundir. Ao liberá-lo, abre-se o caminho das primordiais.',shape:'d'};}
  const d=PRIM[n.id];
  const tag=n.k==='k'?'Centro de tudo · a mais forte':n.k==='c'?'Primordial central · '+P.name:'Primordial · '+P.name;
  return{name:d[0],color:d[5],kind:d[1],desc:d[2],mana:d[3],cd:d[4],tag,shape:'p'};
}
const treeDone=p=>p.b?S[p.id].b.lv>=FUS_B:S[p.id].a.lv>=tierReq(8);
function isOpen(n){
  if(n.k==='k')return PILLARS.every(p=>isOpen(NODES.find(x=>x.k==='c'&&x.pid===p.id)));
  const p=pOf(n.pid),st=S[n.pid];
  if(n.k==='e')return st[n.key].lv>=1&&st[n.key].lv>=tierReq(n.t);
  if(n.k==='m')return st.b.lv>=MIX_REQ[n.t-7];
  if(n.k==='f')return st.b.lv>=FUS_B;
  if(n.k==='p')return KING&&treeDone(p)&&st.a.lv>=n.req;
  if(n.k==='c')return NODES.filter(x=>x.k==='p'&&x.pid===n.pid).every(isOpen);
  return false;
}
function reqText(n){
  if(n.k==='k')return 'As 5 magias centrais dos pilares liberadas';
  const P=pOf(n.pid),A=EL[P.a].n;
  if(n.k==='e'){
    if(n.key==='b')return EL[n.el].n+' desperta com '+A+' no nível '+AWAKE+'; esta magia pede nível '+tierReq(n.t)+' de '+EL[n.el].n;
    return 'Nível '+tierReq(n.t)+' de '+EL[n.el].n;}
  if(n.k==='m')return 'Nível '+MIX_REQ[n.t-7]+' de '+EL[P.b].n+' (provisório)';
  if(n.k==='f')return 'Nível '+FUS_B+' de '+EL[P.b].n+': as duas árvores e as misturas completas (provisório)';
  if(n.k==='p')return (P.b?'Summon fundido liberado, ':'Árvore de Luz completa (nível '+tierReq(8)+'), ')+'promoção com o rei (nível '+KING_LV+') e nível '+n.req+' de '+A;
  return 'As 3 primordiais de '+P.name+' liberadas';
}

/* ============ CAMADA ESTÁTICA ============ */
function buildStatic(){
  const st=document.getElementById('stars'), g=document.getElementById('static');
  for(let i=0;i<120;i++)el('circle',{cx:Math.random()*1000,cy:Math.random()*1000,r:Math.random()*1.2+.2,fill:'#fff',opacity:Math.random()*.45+.08,class:i%3?'':'breathe',style:`animation-delay:${(Math.random()*4).toFixed(1)}s`},st);
  [[496,.4],[440,.12],[300,.1],[190,.14],[90,.35]].forEach(([r,o])=>el('circle',{cx:500,cy:500,r,fill:'none',stroke:'#d9b86a','stroke-width':1,opacity:o},g));
  el('circle',{cx:500,cy:500,r:446,fill:'none',stroke:'#d9b86a','stroke-width':1,opacity:.25,'stroke-dasharray':'2 7'},g);
  let t=el('g',{class:'spin slow'},g);
  const V=k=>{const a=(k*72-90)*Math.PI/180;return[500+440*Math.cos(a),500+440*Math.sin(a)]};
  for(let k=0;k<5;k++){const a=V(k),b=V((k+2)%5);el('line',{x1:a[0],y1:a[1],x2:b[0],y2:b[1],stroke:'#d9b86a','stroke-width':1,opacity:.13},t)}
  t=el('g',{class:'spin'},g);
  let tx=el('text',{class:'rune','font-size':22,fill:'#d9b86a',opacity:.5,'letter-spacing':9},t);
  el('textPath',{href:'#ringA'},tx).textContent=(RUNES+' ').repeat(6).slice(0,118);
  t=el('g',{class:'spin rev'},g);
  tx=el('text',{class:'rune','font-size':14,fill:'#d9b86a',opacity:.32,'letter-spacing':8},t);
  el('textPath',{href:'#ringB'},tx).textContent=(RUNES.split('').reverse().join('')+' ').repeat(6).slice(0,140);
  t=el('g',{class:'spin slow'},g);
  tx=el('text',{class:'rune','font-size':12,fill:'#d9b86a',opacity:.5,'letter-spacing':3},t);
  el('textPath',{href:'#ringC'},tx).textContent=RUNES+RUNES.slice(0,4);
  for(let i=0;i<5;i++){
    for(let s=0.03;s<0.97;s+=0.055){
      const th=(i*72-90+36)*Math.PI/180+SW*s,r=ROUT-(ROUT-RIN)*s+4;
      const e=el('text',{x:500+r*Math.cos(th),y:500+r*Math.sin(th)+5,class:'rune','font-size':13,fill:'#d9b86a',opacity:.2,'text-anchor':'middle'},g);
      e.textContent=RUNES[(Math.floor(s*100)+i*3)%RUNES.length];
    }
  }
}

/* ============ CAMADA DINÂMICA ============ */
function shapePts(sh,r){
  if(sh==='h'){let a=[];for(let k=0;k<6;k++){const t=(k*60-90)*Math.PI/180;a.push((r*Math.cos(t)).toFixed(1)+','+(r*Math.sin(t)).toFixed(1))}return a.join(' ')}
  if(sh==='d'){const q=r*1.18;return `0,${-q} ${q},0 0,${q} ${-q},0`}
  return '';
}
function render(){
  const g=document.getElementById('dyn');g.innerHTML='';
  PILLARS.forEach((p,i)=>{
    const col=EL[p.a].c, ns=NODES.filter(n=>n.pid===p.id);
    let last=-1;ns.forEach(n=>{if(isOpen(n))last=n.j});
    const path=(s0,s1)=>{let d='';for(let k=0;k<=80;k++){const s=s0+(s1-s0)*k/80,q=armPt(i,s);d+=(k?'L':'M')+q[0].toFixed(1)+','+q[1].toFixed(1)}return d};
    el('path',{d:path(0,1),fill:'none',stroke:col,'stroke-width':1.6,opacity:.28,'stroke-dasharray':'3 6'},g);
    if(last>0)el('path',{d:path(0,ns[last].s),fill:'none',stroke:col,'stroke-width':4,opacity:.85,'stroke-linecap':'round',filter:'url(#glowS)'},g);
    const e=armPt(i,1);
    el('line',{x1:e[0],y1:e[1],x2:500,y2:500,stroke:col,'stroke-width':last===ns.length-1?3:1,opacity:last===ns.length-1?.8:.18,filter:last===ns.length-1?'url(#glowS)':''},g);
  });
  const cOpen=NODES.filter(n=>n.k==='c'&&isOpen(n)).length, kOpen=isOpen(NODES.find(n=>n.k==='k'));
  el('circle',{cx:500,cy:500,r:110,fill:'url(#coreGlow)',opacity:.1+cOpen*.12,class:'breathe'},g);
  NODES.forEach(n=>{
    const m=nodeMeta(n),open=isOpen(n),col=m.color;
    const R=n.k==='k'?30:n.k==='p'?20:n.k==='c'?19:n.k==='f'?16:15;
    const grp=el('g',{class:'node',transform:`translate(${n.x.toFixed(1)},${n.y.toFixed(1)})`},g);
    grp.addEventListener('click',()=>{sel=n;render();showDetail()});
    grp.addEventListener('mouseenter',()=>{if(!sel)showDetail(n)});
    if('pck'.includes(n.k))el('circle',{r:R+6,fill:'none',stroke:col,'stroke-width':1,opacity:open?.8:.25,'stroke-dasharray':n.k==='p'?'2 4':''},grp);
    if(n.k==='k')el('circle',{r:R+13,fill:'none',stroke:'#d9b86a','stroke-width':1.5,opacity:open?.9:.3,filter:open?'url(#glowS)':''},grp);
    const a={class:'core',fill:'url(#nodeBg)',stroke:col,'stroke-width':open?2.6:1.3,opacity:open?1:.5,filter:open?'url(#glow)':''};
    if(m.shape==='h'||m.shape==='d')el('polygon',{...a,points:shapePts(m.shape,R)},grp);
    else el('circle',{...a,r:R},grp);
    const rt=el('text',{class:'rune',y:R*0.42,'font-size':R*1.15,fill:open?col:'#5a5170','text-anchor':'middle',style:'pointer-events:none'},grp);rt.textContent=n.rune;
    if(sel===n)el('circle',{class:'sel',r:R+(n.k==='k'?18:10)},grp);
  });
  PILLARS.forEach((p,i)=>{
    const lab=(j,txt,size,off,col)=>{const n=NODES.find(x=>x.pid===p.id&&x.j===j),k=n.r+off;
      const t=el('text',{x:500+k*Math.cos(n.th),y:500+k*Math.sin(n.th)+4,class:'lbl','font-size':size,fill:col,style:'letter-spacing:.14em;font-weight:700'},g);t.textContent=txt};
    lab(0,EL[p.a].n.toUpperCase()+' '+S[p.id].a.lv,13,38,EL[p.a].c);
    if(p.b)lab(6,EL[p.b].n.toUpperCase()+(S[p.id].b.lv?' '+S[p.id].b.lv:' 🔒'),11,32,S[p.id].b.lv?EL[p.b].c:'#7d7396');
  });
  const cl=el('text',{x:500,y:568,class:'lbl','font-size':11,fill:'#d9b86a',style:'letter-spacing:.2em'},g);cl.textContent=kOpen?'CONVERGÊNCIA':`CENTRAIS ${cOpen}/5`;
  renderPils();
}

function showDetail(hover){
  const n=hover||sel, d=document.getElementById('detail');
  if(!n){d.innerHTML='<p class="tag">Selecione uma runa</p><p>Cada espiral é um pilar: base, evolução, misturas, summon fundido, primordiais e uma magia central. No meio de tudo, o Cataclismo Primordial.</p>';return}
  const m=nodeMeta(n),open=isOpen(n);
  d.innerHTML=`<h2 style="color:${m.color}">${m.name}</h2><div class="tag">${m.tag} · ${m.kind}</div>
   <span class="st" style="background:${open?'#1d3b22':'#3b1d22'};color:${open?'#8fe29b':'#e28f9b'}">${open?'LIBERADA':'BLOQUEADA'}</span>
   <p>${m.desc}</p>
   ${m.mana!==undefined?`<div class="stats"><span>Mana: ${m.mana}</span><span>Recarga: ${m.cd} s</span></div>`:''}
   <p class="req">Requisito: ${reqText(n)}</p>
   <div class="row"><button id="cast" ${open?'':'disabled'}>Lançar (+XP)</button><button id="unsel">Fechar</button></div>`;
  const c=d.querySelector('#cast');if(c)c.onclick=()=>cast(n);
  d.querySelector('#unsel').onclick=()=>{sel=null;render();showDetail()};
}
function renderPils(){
  const b=document.getElementById('pils');b.innerHTML='';
  const bar=(lbl,s,col,dorm)=>{
    const f=dorm?0:100*s.xp/need(s.lv);
    return `<div class="l"><span style="color:${col}">${lbl}</span><span>${dorm?'dormente':'Nv '+s.lv}</span></div><div class="t"><div class="f" style="width:${f}%;background:${col}"></div></div>`};
  PILLARS.forEach(p=>{
    const st=S[p.id],ns=NODES.filter(n=>n.pid===p.id),op=ns.filter(isOpen).length;
    const d=document.createElement('div');d.className='card pil';d.style.borderColor=EL[p.a].c+'55';
    d.innerHTML=`<b style="color:${EL[p.a].c}">${p.name}</b><small style="float:right;opacity:.65">${op}/${ns.length} magias</small>`+
      bar(EL[p.a].n,st.a,EL[p.a].c,false)+(p.b?bar(EL[p.b].n,st.b,EL[p.b].c,st.b.lv===0):'');
    b.appendChild(d);
  });
  const k=document.getElementById('bk');k.disabled=KING||maxA()<KING_LV;
  k.textContent=KING?'Promovido a Mago Primordial ✓':'Falar com o rei (nível '+KING_LV+')';
}
function cast(n){
  const m=nodeMeta(n);if(!isOpen(n))return;
  let pid=n.pid,key=n.key;
  if(n.k==='k')pid=PILLARS.reduce((a,p)=>S[p.id].a.lv>S[a.id].a.lv?p:a).id;
  const gain=4+(n.t||6)*2;
  const up=addXp(pid,key,gain);
  const fx=document.getElementById('fx');
  const r=el('circle',{cx:n.x,cy:n.y,stroke:m.color,class:'ripple'},fx);setTimeout(()=>r.remove(),900);
  const f=el('text',{x:n.x,y:n.y-36,class:'float',fill:up?'#fff':m.color},fx);
  f.textContent=up?'NÍVEL '+S[pid][key].lv+'!':'+'+gain+' XP';setTimeout(()=>f.remove(),1200);
  render();showDetail();
}
const bump=k=>{PILLARS.forEach(p=>{for(let i=0;i<k;i++){const s=S[p.id];addXp(p.id,'a',need(s.a.lv));if(s.b.lv>0)addXp(p.id,'b',need(s.b.lv))}});render();showDetail()};
document.getElementById('b1').onclick=()=>bump(1);
document.getElementById('b5').onclick=()=>bump(5);
document.getElementById('b30').onclick=()=>bump(30);
document.getElementById('bk').onclick=()=>{if(maxA()>=KING_LV){KING=true;render();showDetail()}};
document.getElementById('br').onclick=()=>{reset();sel=null;render();showDetail()};
document.getElementById('legend').innerHTML='<span>◯ ataque / controle / área / mistura</span><span>⬡ escudo</span><span>◇ invocação</span><span>◌ pontilhado: primordial</span><span>⊙ central do pilar</span>';
buildStatic();render();showDetail();
</script>
</body>
</html>
````

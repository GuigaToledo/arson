// Continente do slime: leva o mundo do jogo "Não sou um Slime Malvado" para o Arson, ao sul da
// cidade, com os monstros de lá. Rodado uma vez (30/11/2026). Rodar de novo refaz só o continente
// (linhas 150 em diante do mapa e os monstros marcados com "origem": "continente"), apagando o que
// o editor de mapa tiver mudado NELE.
//   node ferramentas/gerar_continente.js <slime_mundo.json>
const fs = require('fs');
const path = require('path');
const D = path.join(__dirname, '..', 'godot', 'data');
const S = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const W = 240, H = 200, Y0 = 160;
const ler = f => fs.readFileSync(path.join(D, f), 'utf8');
const crlf = f => ler(f).includes('\r\n');
const gravar = (f, t, c) => fs.writeFileSync(path.join(D, f), c ? t.replace(/\r\n/g, '\n').replace(/\n/g, '\r\n') : t);
const inteiro = v => JSON.stringify(v, null, 1) + '\n';
let semente = 20261130;
const rnd = () => (semente = semente * 16807 % 2147483647) / 2147483647;

// ---------------------------------------------------------------- terreno
// bioma do slime -> terreno do chão no Arson
const CHAO = { 5: ',', 6: 'r', 7: 'f', 8: 'v', 10: 'w', 11: 'n', 12: 'j', 13: 'r', 14: '.', 15: '.', 16: ':', 17: 'f', 18: 'g', 19: '~', 20: ',', 21: 'k' };
const CHAO_ZONA = { 1: '.', 2: 'j', 3: 'f', 4: '.', 28: ',' };  // zonas que merecem outro chão
const zonas = S.zonas;
const g = [];
for (let y = 0; y < H; y++) {
  const linha = [];
  for (let x = 0; x < W; x++) {
    const t = S.t[y].charCodeAt(x) - 65, z = S.z[y][x], bio = zonas[z].bio;
    const chao = CHAO_ZONA[z] || CHAO[bio] || '.';
    let c;
    if (z === 0 || (t === 16)) c = '~';
    else if (t === 17) c = ',';                 // rio raso: dá para atravessar
    else if (t === 7) c = 'l';
    else if (t === 1 || t === 14) c = 'R';      // paredes do labirinto e da fortaleza
    else if (t === 6) c = 'j';
    else c = chao;
    linha.push(c);
  }
  g.push(linha);
}

// ---------------------------------------------------------------- mapa completo
const bruto = ler('maps/ilha.txt');
const quebra = bruto.includes('\r\n');
let linhas = bruto.replace(/\r\n/g, '\n').replace(/\n$/, '').split('\n').slice(0, 150);
linhas = linhas.map(l => l.padEnd(W, '~').split(''));
while (linhas.length < Y0) linhas.push(Array(W).fill('~'));
for (const l of g) linhas.push(l.slice());

const BLOQ = c => '~HRMQl'.includes(c);
// ponte: desce do píer (x=28) até a primeira terra firme do continente
const PX = 28;
let destino = null;
const terra = [];
for (let y = Y0; y < Y0 + H; y++) for (let x = 0; x < W; x++) if (!BLOQ(linhas[y][x])) terra.push([x, y]);
// maior pedaço de terra ligado (a ponte precisa chegar nele)
const visto = new Set(); let maior = [];
for (const [x, y] of terra) {
  if (visto.has(y * W + x)) continue;
  const comp = [[x, y]]; visto.add(y * W + x);
  for (let i = 0; i < comp.length; i++) {
    const [a, b] = comp[i];
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const nx = a + dx, ny = b + dy;
      if (ny < Y0 || ny >= Y0 + H || nx < 0 || nx >= W || visto.has(ny * W + nx) || BLOQ(linhas[ny][nx])) continue;
      visto.add(ny * W + nx); comp.push([nx, ny]);
    }
  }
  if (comp.length > maior.length) maior = comp;
}
let melhor = 1e9;
for (const [x, y] of maior) { const d = (x - PX) ** 2 + (y - 146) ** 2; if (d < melhor) { melhor = d; destino = [x, y]; } }
const ponte = (x, y) => { for (let k = -1; k <= 1; k++) { const c = linhas[y][x + k]; if (c === '~' || c === 'l') linhas[y][x + k] = '='; else if (BLOQ(c)) linhas[y][x + k] = ':'; } };
{
  // em L: desce reto até a altura do destino e segue para o lado
  const [dx, dy] = destino;
  for (let y = 141; y <= dy; y++) ponte(PX, y);
  const passo = dx > PX ? 1 : -1;
  for (let x = PX; x !== dx + passo; x += passo) { for (let k = -1; k <= 1; k++) { const c = linhas[dy + k][x]; if (c === '~' || c === 'l') linhas[dy + k][x] = '='; else if (BLOQ(c)) linhas[dy + k][x] = ':'; } }
}

// garante caminho andando até todas as regiões: abre paredes e água onde for preciso (0-1 BFS)
const H2 = linhas.length;
const dist = new Int32Array(W * H2).fill(1e9), pai = new Int32Array(W * H2).fill(-1);
{
  const ini = destino[1] * W + destino[0];
  dist[ini] = 0;
  let atual = [ini], prox = [];
  let d = 0;
  while (atual.length || prox.length) {
    if (!atual.length) { atual = prox; prox = []; d++; continue; }
    const i = atual.pop();
    if (dist[i] < d) continue;
    const x = i % W, y = (i / W) | 0;
    for (const [ax, ay] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const nx = x + ax, ny = y + ay;
      if (nx < 1 || ny < Y0 || nx >= W - 1 || ny >= H2 - 1) continue;
      const c = BLOQ(linhas[ny][nx]) ? 1 : 0, j = ny * W + nx;
      if (d + c < dist[j]) { dist[j] = d + c; pai[j] = i; (c ? prox : atual).push(j); }
    }
  }
}
const porZona = zonas.map(() => []);
for (let y = Y0; y < H2; y++) for (let x = 0; x < W; x++) { const z = S.z[y - Y0][x]; if (!BLOQ(linhas[y][x])) porZona[z].push([x, y]); }
for (let z = 0; z < zonas.length; z++) {
  if ([0, 26].includes(z) || !porZona[z].length) continue;
  // leva um caminho até o meio de cada região
  const cx = porZona[z].reduce((s, p) => s + p[0], 0) / porZona[z].length, cy = porZona[z].reduce((s, p) => s + p[1], 0) / porZona[z].length;
  let alvo = porZona[z].reduce((a, p) => (p[0] - cx) ** 2 + (p[1] - cy) ** 2 < (a[0] - cx) ** 2 + (a[1] - cy) ** 2 ? p : a);
  let i = alvo[1] * W + alvo[0];
  while (i >= 0) {
    const x = i % W, y = (i / W) | 0;
    for (const [ax, ay] of [[0, 0], [1, 0], [0, 1]]) {
      const c = linhas[y + ay]?.[x + ax];
      if (c && BLOQ(c) && y + ay >= Y0) linhas[y + ay][x + ax] = c === '~' ? '=' : ':';
    }
    i = pai[i];
  }
}
// só nasce onde dá para chegar andando a partir da ponte
const alcance = new Set([destino[1] * W + destino[0]]);
{
  const fila = [destino[1] * W + destino[0]];
  for (let i = 0; i < fila.length; i++) {
    const x = fila[i] % W, y = (fila[i] / W) | 0;
    for (const [ax, ay] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const nx = x + ax, ny = y + ay, j = ny * W + nx;
      if (nx < 0 || ny < Y0 || nx >= W || ny >= H2 || alcance.has(j) || BLOQ(linhas[ny][nx])) continue;
      alcance.add(j); fila.push(j);
    }
  }
}
for (const l of porZona) for (let i = l.length - 1; i >= 0; i--) if (!alcance.has(l[i][1] * W + l[i][0])) l.splice(i, 1);
gravar('maps/ilha.txt', linhas.map(l => l.join('')).join('\n') + '\n', quebra);

// ---------------------------------------------------------------- nomes das regiões
const A = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghij';
gravar('continente.json', '{\n "y0": ' + Y0 + ',\n "zonas": ' + JSON.stringify(zonas.map(z => z.n)) + ',\n "grade": [\n  ' +
  S.z.map(r => JSON.stringify(r.map(z => A[z]).join(''))).join(',\n  ') + '\n ]\n}\n', false);

// ---------------------------------------------------------------- monstros novos
const monstros = JSON.parse(ler('monstros.json'));
const nivel = lv => Math.round(8 + lv * 0.62);
const hpC = l => 30 + 22 * l + 1.1 * l * l, atkC = l => 7 + 1.1 * l, xpC = l => 10 + 4 * l + 0.6 * l * l;
// id do slime -> id no Arson (os que o Arson já tinha são reaproveitados)
const ID = { 1: 'morcego', 2: 'goblin', 3: 'aranha_gigante', 4: 'lagarta_carniceira', 5: 'ankheg', 6: 'lobo_chifre', 7: 'cao_infernal', 8: 'lobo_invernal', 9: 'ogro', 10: 'minotauro',
  11: 'basilisco', 12: 'gigante_colinas', 13: 'rainha_aracnidea', 14: 'orc', 15: 'orc_xama', 16: 'lobo_sombrio', 17: 'lorde_orc', 18: 'dragao_vendaval', 19: 'dragao_verde',
  20: 'dragao_rubro', 21: 'dragao_glacial', 22: 'dragao_obsidiana', 23: 'dragao_pedra', 24: 'dragao_anciao', 25: 'esqueleto_guerreiro', 26: 'zumbi', 27: 'cavaleiro_negro',
  28: 'mago_sombrio', 29: 'demonio_menor', 30: 'guerreiro_gelo', 31: 'gigante_musgoso', 32: 'druida_sombrio', 33: 'gargula_pedra', 34: 'golem_lava' };
const cores = (skin, under, hair, eyes, glow) => Object.assign({ skin, under, hair, eyes }, glow ? { glow_eyes: true } : {});
// aparência provisória (até os modelos 3D): corpo, cores, tamanho, elemento, saque, fraquezas
const NOVOS = {
  lagarta_carniceira: { body: 'cobra', c: cores('#8fb04a', '#5c7a2a', '#c8d86a', '#2a1a08'), sc: 1.1, el: '', saque: [['gosma_verde', 0.6]], fraco: ['fogo'], resiste: [], zl: 4 },
  ankheg: { body: 'aranha', c: cores('#b08a3a', '#6a5020', '#e0c070', '#1a0a04'), sc: 1.25, el: 'terra', saque: [], fraco: ['agua'], resiste: ['terra'] },
  lobo_chifre: { body: 'quadrupede', variant: 'lobo', c: cores('#d8d4c0', '#9a9684', '#ffe14a', '#4ad8ff', true), sc: 1.15, el: '', saque: [], fraco: ['terra'], resiste: ['raio'] },
  cao_infernal: { body: 'quadrupede', variant: 'lobo', c: cores('#3a1c14', '#1a0a06', '#ff7a1a', '#ffcf40', true), sc: 1.2, el: 'fogo', saque: [], fraco: ['agua', 'gelo'], resiste: ['fogo'], proj: '#ff661a' },
  lobo_invernal: { body: 'quadrupede', variant: 'lobo', c: cores('#e8f4ff', '#a8c4d8', '#ffffff', '#4ab0ff', true), sc: 1.2, el: 'agua', saque: [], fraco: ['fogo'], resiste: ['gelo', 'agua'], proj: '#9fe0ff' },
  ogro: { c: cores('#a8804a', '#5a4028', '#2a1c10', '#ffb020'), sc: 1.65, el: '', saque: [], fraco: ['raio'], resiste: [] },
  minotauro: { c: cores('#6a3a24', '#3a2014', '#e8d8b0', '#ff3a1a', true), sc: 1.6, el: '', saque: [], fraco: ['agua'], resiste: ['terra'] },
  basilisco: { body: 'cobra', c: cores('#4a7a5a', '#2a4a34', '#c8e070', '#ffe040', true), sc: 1.6, el: '', saque: [], fraco: ['gelo'], resiste: ['natureza'], proj: '#9cff5a' },
  gigante_colinas: { c: cores('#b89070', '#6a5438', '#6a4a2a', '#2a1a10'), sc: 2.1, el: 'terra', saque: [], fraco: ['raio'], resiste: ['terra'] },
  lorde_orc: { c: cores('#4a6a2a', '#2a1a10', '#1a1208', '#ff2a1a', true), sc: 1.9, el: '', saque: [], fraco: ['raio'], resiste: [], chefe: true },
  dragao_vendaval: { dragao: [0.7, 0.95, 1.0], sc: 1.15, el: '', saque: [], fraco: ['terra'], resiste: ['vento', 'raio'], proj: '#9fe0ff', chefe: true },
  dragao_verde: { dragao: [0.45, 0.9, 0.35], sc: 0.95, el: 'agua', saque: [], fraco: ['fogo'], resiste: ['natureza'], proj: '#9cff5a', chefe: true },
  dragao_glacial: { dragao: [0.6, 0.85, 1.15], sc: 1.0, el: 'agua', saque: [], fraco: ['fogo'], resiste: ['gelo', 'agua'], proj: '#9fe0ff', chefe: true },
  dragao_pedra: { dragao: [0.75, 0.65, 0.5], sc: 1.05, el: 'terra', saque: [], fraco: ['agua'], resiste: ['terra', 'raio'], proj: '#e8dcc0', chefe: true },
  dragao_anciao: { dragao: [1.15, 0.75, 0.25], sc: 1.45, el: 'fogo', saque: [], fraco: ['gelo'], resiste: ['fogo', 'lava'], proj: '#ff661a', chefe: true },
  cavaleiro_negro: { c: cores('#2a2a32', '#14141a', '#4a4a56', '#ff2a40', true), sc: 1.35, el: '', saque: [], fraco: ['luz', 'raio'], resiste: [] },
  mago_sombrio: { c: cores('#6a5a7a', '#241430', '#140a20', '#b46aff', true), sc: 1.1, el: '', saque: [], fraco: ['fogo'], resiste: [], proj: '#a86aff' },
  demonio_menor: { c: cores('#a82a1a', '#4a0a06', '#1a0604', '#ffd040', true), sc: 1.3, el: 'fogo', saque: [], fraco: ['agua', 'gelo'], resiste: ['fogo'], proj: '#ff661a' },
  guerreiro_gelo: { c: cores('#bfe4f4', '#5a8aa8', '#ffffff', '#2a8aff', true), sc: 1.3, el: 'agua', saque: [], fraco: ['fogo', 'lava'], resiste: ['gelo'] },
  gigante_musgoso: { c: cores('#6a8a4a', '#3a4a24', '#9ac060', '#d8ff70', true), sc: 2.0, el: 'terra', saque: [], fraco: ['fogo'], resiste: ['natureza', 'agua'] },
  druida_sombrio: { c: cores('#8a7a5a', '#1c2a18', '#2a3a1a', '#7aff9a', true), sc: 1.1, el: '', saque: [], fraco: ['fogo'], resiste: ['natureza'], proj: '#7aff9a' },
  gargula_pedra: { body: 'morcego', c: cores('#8a8a86', '#55554f', '#aaaaa2', '#ff7a2a', true), sc: 1.7, el: 'terra', saque: [], fraco: ['agua'], resiste: ['terra', 'vento'] },
  golem_lava: { c: cores('#3a2018', '#ff5a10', '#ff9a20', '#ffe060', true), sc: 1.9, el: 'fogo', saque: [], fraco: ['agua', 'gelo'], resiste: ['fogo', 'lava'] },
};
// poder do slime -> habilidade do Arson
const COR_EL = ['#ff8a1f', '#9fe8f5', '#ffe14a', '#8bd06a', '#c8ff4a', '#c89a6a', '#b48aff'];
const EFEITO = [null, { tipo: 'lento', dur: 3 }, { tipo: 'atordoado', dur: 1 }, { tipo: 'veneno', dur: 4, poder: 6 }, { tipo: 'veneno', dur: 4, poder: 8 }, null, null];
const TIPO = { line: 'disparo', bolt: 'disparo', fireball: 'disparo', arc: 'disparo', web: 'disparo', chain: 'disparo', missiles: 'disparo', gaze: 'disparo', fire: 'disparo', frost: 'disparo',
  dash: 'salto', charge: 'salto', blink: 'salto', nova: 'onda', area: 'onda', stomp: 'onda', spin: 'onda', cloud: 'onda', zone: 'onda', tornado: 'onda', storm: 'onda', rain: 'onda',
  haste: 'uivo', shield: 'uivo', buff: 'uivo', summon: 'uivo', heal: 'cura', drain: 'dreno', leech: 'dreno' };
function magias(i) {
  const out = [];
  for (const a of (S.ab[i] || []).slice(0, 4)) {
    const tipo = TIPO[a.k] || 'onda';
    if (out.some(h => h.nome === a.n) || out.length >= 3) continue;
    const el = a.el >= 0 ? a.el : -1;
    const h = { tipo, nome: a.n, desc: a.n, cd: Math.max(5, Math.round((a.cd || 5) * 1.5)), cor: el >= 0 ? COR_EL[el] : '#ffd27a' };
    if (tipo === 'disparo') Object.assign(h, { alcance: 7, poder: 1.3 });
    if (tipo === 'salto') Object.assign(h, { alcance: 6, poder: 1.35 });
    if (tipo === 'onda') Object.assign(h, { raio: 2.4, poder: 1.2, cd: Math.max(8, h.cd) });
    if (tipo === 'dreno') Object.assign(h, { alcance: 4, poder: 1.1 });
    if (tipo === 'cura') Object.assign(h, { poder: 0.2, cd: 12 });
    if (tipo === 'uivo') Object.assign(h, { dur: 8, cd: 16 });
    if (el >= 0 && EFEITO[el] && tipo !== 'uivo' && tipo !== 'cura') h.efeito = EFEITO[el];
    out.push(h);
  }
  return out;
}
const regiaoDe = i => { if (i === 18) return zonas[27];  /* o Vendaval é o chefe da ilha dele */ const z = zonas.findIndex(q => q.t === i || (q.ts || []).includes(i) || q.boss === i || (i === 13 && q.queen)); return z >= 0 ? zonas[z] : null; };
for (const [idx, id] of Object.entries(ID)) {
  const i = +idx, def = NOVOS[id];
  if (!def) continue;
  const m = S.mt[i], z = regiaoDe(i), l = nivel(z ? z.lv : m.lv);
  const chefe = !!def.chefe;
  // força relativa dentro do próprio jogo do slime
  const kh = Math.max(0.8, Math.min(1.7, 0.7 + (m.hp > 600 ? 1 : m.hp / 300)));
  const base = def.dragao ? JSON.parse(JSON.stringify(monstros.dragao_cinzento)) : { items: [], speed: 80, range: 0.9, aspd: 1.5, aggro: 6 };
  const novo = Object.assign(base, {
    name: m.n, nivel: l, hp: Math.round(hpC(l) * kh * (chefe ? (id === 'dragao_anciao' ? 14 : 7) : 1)), atk: +(atkC(l) * (chefe ? 1.35 : 1) * (kh > 1.3 ? 1.15 : 1)).toFixed(1),
    def: +(l / (kh > 1.3 ? 5 : 9)).toFixed(1), xp: Math.round(xpC(l) * (chefe ? 12 : kh)), gold: [Math.round(l * (chefe ? 25 : 1)), Math.round(l * (chefe ? 60 : 3))],
    speed: Math.round(Math.max(40, Math.min(130, m.sp * 1.2))), scale: def.sc, regiao: z ? z.n : 'Continente do Sul', desc: m.n + ', de ' + (z ? z.n : 'continente do sul') + '.',
    saque: def.saque, fraco: def.fraco, resiste: def.resiste, habilidades: magias(i), hp_base: Math.round(hpC(l) * kh), atk_base: +atkC(l).toFixed(1),
  });
  if (def.dragao) { novo.colors = Object.assign({}, novo.colors, { tinta: def.dragao }); delete novo.drop; delete novo.drop_chance; }
  else { novo.colors = def.c; novo.body = def.body || 'humano'; if (def.variant) novo.variant = def.variant; }
  if (!novo.saque.length) novo.saque = (monstros[l > 55 ? 'golem' : 'lobo'].saque || []).slice(0, 2);
  if (def.el) novo.el = def.el; else delete novo.el;
  if (def.proj) { novo.proj = def.proj; novo.range = 5.5; } else if (!def.dragao) delete novo.proj;
  if (chefe) { novo.chefe = true; novo.respawn = 300; novo.aggro = 8; } else { delete novo.chefe; delete novo.respawn; }
  novo.sem_teto = true;
  monstros[id] = novo;
}
gravar('monstros.json', inteiro(monstros), crlf('monstros.json'));

// ---------------------------------------------------------------- onde nascem
const fixos = JSON.parse(ler('spawns.json')).filter(s => s.origem !== 'continente');
const postos = [];
const longe = (x, y, d) => postos.every(p => (p[0] - x) ** 2 + (p[1] - y) ** 2 >= d * d);
const por = (tipo, z, quantos, dmin, perto) => {
  const livres = porZona[z].filter(([x, y]) => !BLOQ(linhas[y][x]) && linhas[y][x] !== '=' && (x - destino[0]) ** 2 + (y - destino[1]) ** 2 > 18 * 18);
  if (!livres.length || !monstros[tipo]) return;
  let cx = 0, cy = 0; for (const p of porZona[z]) { cx += p[0]; cy += p[1]; } cx /= porZona[z].length; cy /= porZona[z].length;
  for (let k = 0, feitos = 0; k < 4000 && feitos < quantos; k++) {
    const p = perto ? livres.slice().sort((a, b) => (a[0] - cx) ** 2 + (a[1] - cy) ** 2 - (b[0] - cx) ** 2 - (b[1] - cy) ** 2)[k] : livres[Math.floor(rnd() * livres.length)];
    if (!p || !longe(p[0], p[1], dmin)) continue;
    postos.push(p); feitos++;
    fixos.push({ tipo, pos: [p[0] + 0.5, p[1] + 0.5], elite: !monstros[tipo].chefe && rnd() < 0.06, respawn: 0, origem: 'continente' });
  }
};
// chefes primeiro (no meio da região)
const DRAGOES = { 12: ['dragao_pedra', 'golem_lava'], 14: ['dragao_obsidiana', 'demonio_menor'], 16: ['dragao_verde', 'basilisco'], 18: ['dragao_rubro', 'cao_infernal'], 22: ['dragao_glacial', 'guerreiro_gelo'] };
for (const [z, [chefe]] of Object.entries(DRAGOES)) por(chefe, +z, 1, 6, true);
por('lorde_orc', 7, 1, 6, true); por('dragao_anciao', 19, 1, 6, true); por('dragao_vendaval', 27, 1, 6, true); por('rainha_aracnidea', 3, 1, 6, true);
for (let z = 2; z < zonas.length; z++) {
  if (z === 26 || z === 28) continue;
  const q = zonas[z];
  let tipos = (q.ts && q.ts.length ? q.ts : [q.t]).filter(v => v !== undefined).map(v => ID[v]);
  if (DRAGOES[z]) tipos = [DRAGOES[z][1]];
  if (z === 7) tipos = ['orc'];
  if (z === 19) tipos = ['golem_lava', 'demonio_menor'];
  if (!tipos.length) continue;
  const quantos = Math.max(3, Math.min(16, Math.round(porZona[z].length / 150)));
  tipos.forEach(t => por(t, z, Math.ceil(quantos / tipos.length), 4.5, false));
}
gravar('spawns.json', '[\n ' + fixos.map(s => JSON.stringify(s)).join(',\n ') + '\n]\n', crlf('spawns.json'));
console.info('continente: ponte até', destino, '· monstros novos', Object.keys(NOVOS).length, '· nascimentos', postos.length, '· terra', terra.length);

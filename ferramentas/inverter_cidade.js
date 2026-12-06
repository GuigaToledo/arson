// Inverte a cidade murada (rodado uma vez, em 30/11/2026): as casas passam para o norte (lado
// da entrada, à direita na tela) e o castelo para o sul (à esquerda). Só o portão das casas fica
// aberto. Escreve o mapa, os prédios e godot/data/cidade.json (o que antes estava no código).
//   node ferramentas/inverter_cidade.js
const fs = require('fs');
const path = require('path');
const D = path.join(__dirname, '..', 'godot', 'data');
if (fs.existsSync(path.join(D, 'cidade.json'))) { console.info('cidade.json já existe: a cidade já foi invertida.'); process.exit(1); }

const MAPA = path.join(D, 'maps', 'ilha.txt');
const bruto = fs.readFileSync(MAPA, 'utf8');
const crlf = bruto.includes('\r\n');
const linhas = bruto.replace(/\r\n/g, '\n').replace(/\n$/, '').split('\n').map(l => l.split(''));
const Y0 = 60, Y1 = 136, X0 = 4, X1 = 52;      // faixa da cidade (com a muralha)
const espelha = y => Y0 + Y1 + 1 - y;          // coordenada contínua
const r1 = v => Math.round(v * 100) / 100;
const m = ([x, y]) => [x, r1(espelha(y))];

// ---- mapa: espelha as linhas da cidade
const orig = linhas.map(l => l.slice());
for (let y = Y0; y <= Y1; y++) for (let x = X0; x <= X1; x++) linhas[y][x] = orig[Y0 + Y1 - y][x];

// ---- prédios
const PRED = path.join(D, 'predios.json');
const predios = JSON.parse(fs.readFileSync(PRED, 'utf8'));
for (const b of predios) if (b.y >= Y0 && b.y <= Y1) b.y = espelha(b.y) - b.h;
// o salão do trono fica no começo do pátio do castelo: a praça fica atrás dele, no fundo
const salao = predios.find(b => b.id === 'salao');
for (let y = salao.y; y < salao.y + salao.h; y++) for (let x = salao.x; x < salao.x + salao.w; x++) linhas[y][x] = '#';
salao.y = 112;
for (let y = salao.y; y < salao.y + salao.h; y++) for (let x = salao.x; x < salao.x + salao.w; x++) linhas[y][x] = 'I';

// ---- portões: só o do norte (lado das casas). Fecha o do sul e os dos lados.
const muro = (x, y) => { linhas[y][x] = 'M'; };
for (let x = 26; x < 30; x++) muro(x, Y1);
for (let y = espelha(104); y < espelha(100); y++) { muro(6, y); muro(50, y); }

fs.writeFileSync(MAPA, linhas.map(l => l.join('')).join(crlf ? '\r\n' : '\n') + (crlf ? '\r\n' : '\n'));
fs.writeFileSync(PRED, JSON.stringify(predios, null, 1) + '\n');

// ---- objetos e pessoas (posições antigas, espelhadas aqui)
const obj = (nome, x, y, cx, cy, w, h, flip = false, sombra = true, escala = 1) =>
  ({ nome, x, y: r1(espelha(cy + h) + (y - cy)), cx, cy: r1(espelha(cy + h)), w, h, flip, sombra, escala });
const objetos = [
  obj('poco', 41.5, 91.0, 41.0, 90.5, 1.03, 1.03),
  obj('tenda', 33.2, 90.4, 33.2, 90.4, 1.5, 1.1),
  obj('tenda', 36.6, 90.4, 36.6, 90.4, 1.1, 1.5, true),
];
for (const [n, x, y] of [['npc_cesto_banana', 34.6, 91.8], ['npc_cesto_batata', 35.2, 92.0], ['npc_caixote', 38.0, 91.4], ['npc_anfora', 32.4, 91.8],
  ['npc_cesto', 21.8, 91.2], ['npc_balde', 20.8, 90.4], ['npc_anfora', 45.4, 90.0]])
  objetos.push(obj(n, x, y, r1(x - 0.16), r1(y - 0.16), 0.32, 0.32, false, true, 0.94));
for (const [x, y] of [[15.5, 72.0], [40.5, 72.0], [15.5, 82.0], [40.5, 82.0]]) objetos.push(obj('banco', x, y, r1(x - 0.05), y, 1.16, 0.27));

const guarda = (nome, rota, face = 'S') => ({ nome, rota, face });
const guardas = [
  guarda('Guarda do Templo', [[31.5, 102.0], [40.5, 102.0], [40.5, 98.5], [31.5, 98.5]].map(m)),
  guarda('Guarda da Praça', [m([33.0, 106.0])], 'N'),
  guarda('Guarda do Portão Norte', [[25.3, 62.5]]),
  guarda('Guarda do Portão Norte', [[30.7, 62.5]]),
  guarda('Guarda da Avenida', [[27.5, 93.0], [27.5, 118.0], [27.5, 130.0], [27.5, 118.0]].map(m)),
];
// a passagem do castelo ganha os dois guardas que ficavam no portão fechado
guardas.push(guarda('Guarda do Castelo', [[24.8, 107.4]], 'N'), guarda('Guarda do Castelo', [[31.2, 107.4]], 'N'));

const andarilho = (nome, modelo, rota) => ({ nome, modelo, rota: rota.map(m) });
const emCasa = (casa, nome, modelo) => ({ nome, modelo, casa });
const moradores = [
  andarilho('Dona Berta, a Padeira', 'taverneira', [[12.5, 102.0], [23.0, 102.0]]),
  andarilho('Joana, a Tecelã', 'vendedora', [[10.5, 112.0], [22.0, 112.0]]),
  andarilho('Caio, o Lenhador', 'carregador', [[30.5, 122.0], [40.0, 122.0]]),
  emCasa('casa_zaira', 'Zaira, a Aguadeira', 'aguadeira'), emCasa('casa_nadira', 'Nadira, a Vendedora', 'vendedora'),
  emCasa('casa_samira', 'Samira, a Oleira', 'anfora'), emCasa('casa_tarek', 'Tarek, o Carregador', 'carregador'),
  emCasa('ferraria', 'Borin, o Ferreiro', 'ferreiro'), emCasa('casa_lira', 'Aveline, a Noviça', 'sacerdotisa'),
  emCasa('casa_elyra', 'Corvin, o Escriba', 'fregues'), emCasa('casa_9', 'Dona Hilda, a Cozinheira', 'taverneira'),
  emCasa('casa_12', 'Tobias, o Mensageiro', 'viajante'),
  andarilho('Rufus, o Lenhador', 'fregues', [[15.5, 133.0], [26.0, 133.0]]),
  andarilho('Mara, a Costureira', 'vendedora', [[27.5, 112.5], [27.5, 128.0]]),
  andarilho('Ilsa, a Lavadeira', 'aguadeira', [[30.0, 133.0], [46.0, 133.0]]),
];

const cidade = {
  portoes: [{ vao: [26, 60, 4, 1], dentro: [0, 1] }],
  castelo: [11, 108, 35, 27],
  lampioes: [[25.4, 63.0], [30.6, 63.0], [14.0, 67.0], [42.0, 67.0], [14.0, 86.0], [42.0, 86.0], [25.4, 91.0], [30.6, 91.0], [25.4, 98.0], [30.6, 98.0],
    [25.4, 107.0], [30.6, 107.0], [25.4, 118.0], [30.6, 118.0], [25.4, 129.0], [30.6, 129.0], [9.0, 90.0], [47.0, 90.0]].map(m),
  objetos,
  guardas,
  viajante: [[27.5, 96], [27.5, 118], [27.5, 130], [27.5, 118], [14, 102.5], [27.5, 102.5], [45, 102.5], [27.5, 102.5]].map(m),
  pescador: [28.0, 147.3],
  moradores,
  dorme: {
    'Dona Berta, a Padeira': 'casa_nadira', 'Joana, a Tecelã': 'casa_tarek', 'Caio, o Lenhador': 'casa_12',
    'Zaira, a Aguadeira': 'casa_zaira', 'Nadira, a Vendedora': 'casa_nadira', 'Samira, a Oleira': 'casa_samira',
    'Tarek, o Carregador': 'casa_tarek', 'Borin, o Ferreiro': 'ferraria', 'Aveline, a Noviça': 'casa_lira',
    'Corvin, o Escriba': 'casa_elyra', 'Dona Hilda, a Cozinheira': 'casa_9', 'Tobias, o Mensageiro': 'casa_12',
    'Rufus, o Lenhador': 'casa_9', 'Mara, a Costureira': 'casa_zaira', 'Ilsa, a Lavadeira': 'casa_samira',
  },
  bonecos: [[24.5, 102.5], [26.3, 102.5], [28.1, 102.5]],
  // roda do fim da tarde, no fundo do pátio do castelo; "caminho" vai da avenida até lá
  praca: { centro: [28.0, 128.0], avenida: 28.0, caminho: [[28.0, 107.0], [28.0, 110.5], [17.0, 110.5], [17.0, 126.0]] },
};
// uma linha por item, para ler e editar com facilidade
const linha = v => JSON.stringify(v);
const texto = '{\n' + Object.entries(cidade).map(([k, v]) => {
  if (Array.isArray(v) && typeof v[0] === 'object') return ` ${linha(k)}: [\n` + v.map(x => '  ' + linha(x)).join(',\n') + '\n ]';
  return ` ${linha(k)}: ${linha(v)}`;
}).join(',\n') + '\n}\n';
fs.writeFileSync(path.join(D, 'cidade.json'), texto);
console.info('cidade invertida');

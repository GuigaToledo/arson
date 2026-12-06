// Cliente mínimo da API do Tripo (v3). A chave NUNCA fica no repositório: é lida de ~/.tripo_key.
// uso:
//   node tripo.js saldo
//   node tripo.js gerar <nome> <pedidos.json>      (texto -> modelo 3D com textura)
//   node tripo.js tarefa <nome> <rota> <corpo-json>  (ex.: rig, retarget); "$id:nome" vira o task_id salvo
// Os modelos vão para MODELOS (fora do repositório), com registro em tarefas.json.
const fs = require('fs');
const path = require('path');
const os = require('os');
const BASE = 'https://openapi.tripo3d.ai/v3';
const MODELOS = 'E:/Claude Jobs/modelos-tripo';
const chave = fs.readFileSync(path.join(os.homedir(), '.tripo_key'), 'utf8').trim();
const cab = { Authorization: 'Bearer ' + chave };
fs.mkdirSync(MODELOS, { recursive: true });
const REG = MODELOS + '/tarefas.json';
const reg = fs.existsSync(REG) ? JSON.parse(fs.readFileSync(REG)) : {};
const salvar = () => fs.writeFileSync(REG, JSON.stringify(reg, null, 1));
const sleep = ms => new Promise(r => setTimeout(r, ms));

async function api(metodo, rota, corpo) {
  const r = await fetch(BASE + rota, { method: metodo, headers: corpo ? { ...cab, 'Content-Type': 'application/json' } : cab, body: corpo ? JSON.stringify(corpo) : undefined });
  const j = await r.json().catch(() => ({}));
  if (!r.ok || (j.code !== 0 && j.code !== undefined)) throw new Error(`${rota}: HTTP ${r.status} código ${j.code} ${j.message || ''} ${j.suggestion || ''}`);
  return j.data;
}

async function saldo() {
  const r = await fetch('https://api.tripo3d.ai/v2/openapi/user/balance', { headers: cab });
  return (await r.json()).data;
}

async function esperar(id) {
  for (let i = 0; i < 240; i++) {
    const t = await api('GET', '/tasks/' + id);
    if (t.status === 'success') return t;
    if (['failed', 'cancelled', 'banned', 'expired'].includes(t.status)) throw new Error('tarefa ' + t.status + ' ' + JSON.stringify(t).slice(0, 300));
    await sleep(5000);
  }
  throw new Error('demorou demais: ' + id);
}

async function baixar(url, destino) {
  const r = await fetch(url);
  if (!r.ok) throw new Error('download ' + r.status);
  fs.writeFileSync(destino, Buffer.from(await r.arrayBuffer()));
}

async function rodar(nome, rota, corpo) {
  const ant = reg[nome];
  let id = ant && ant.rota === rota && JSON.stringify(ant.corpo) === JSON.stringify(corpo) ? ant.id : null;
  if (!id) {
    id = (await api('POST', rota, corpo)).task_id;
    reg[nome] = { rota, corpo, id };
    salvar();
  }
  const t = await esperar(id);
  const out = t.output || {};
  reg[nome].saida = Object.keys(out);
  reg[nome].custo = t.credits_consumed ?? t.consumed_credit;
  const arquivos = [];
  for (const [k, v] of Object.entries(out)) {
    if (typeof v === 'string' && v.startsWith('http')) {
      const ext = (v.split('?')[0].match(/\.(\w{2,5})$/) || [0, k.includes('image') ? 'webp' : 'glb'])[1];
      const destino = `${MODELOS}/${nome}${k === 'model_url' || k.includes('model') ? '' : '_' + k.replace('_url', '')}.${ext}`;
      await baixar(v, destino);
      arquivos.push(destino);
    }
  }
  if (t.output && !arquivos.length) reg[nome].resultado = t.output;
  reg[nome].arquivos = arquivos;
  salvar();
  console.info(nome, 'pronto', reg[nome].custo ?? '', arquivos.map(a => path.basename(a)).join(' '), arquivos.length ? '' : JSON.stringify(out).slice(0, 300));
}

const trocar = o => JSON.parse(JSON.stringify(o).replace(/"\$id:([\w-]+)"/g, (m, n) => JSON.stringify(reg[n].id)));

(async () => {
  const [acao, ...a] = process.argv.slice(2);
  if (acao === 'saldo') return console.info(await saldo());
  if (acao === 'tarefa') {
    await rodar(a[0], a[1], trocar(JSON.parse(a[2])));
  } else if (acao === 'rig') {
    // esqueleto humanoide nos modelos já gerados: node tripo.js rig a,b,c
    const nomes = a[0].split(',');
    for (let i = 0; i < nomes.length; i += 4) {
      await Promise.all(nomes.slice(i, i + 4).map(n => rodar(n + '_rig', '/animations/rig', {
        input: reg[n].id, model: 'v1.0-20240301', rig_type: 'biped', out_format: 'glb',
      }).catch(e => console.info(n, 'ERRO', e.message))));
    }
  } else if (acao === 'gerar') {
    const pedidos = JSON.parse(fs.readFileSync(a[0]));
    const nomes = a[1] ? a[1].split(',') : Object.keys(pedidos.itens);
    // poucos de cada vez (limite do serviço)
    for (let i = 0; i < nomes.length; i += 4) {
      await Promise.all(nomes.slice(i, i + 4).map(n => rodar(n, '/generation/text-to-model', {
        model: 'v3.1-20260211', prompt: pedidos.itens[n] + ', ' + pedidos.estilo, negative_prompt: pedidos.negativo,
        texture: true, pbr: true, face_limit: 30000,
      }).catch(e => console.info(n, 'ERRO', e.message))));
    }
  }
  console.info('saldo', (await saldo()).balance);
})().catch(e => { console.info('ERRO', e.message); process.exit(1); });

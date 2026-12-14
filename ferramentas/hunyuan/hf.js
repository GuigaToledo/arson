// Cliente mínimo (sem instalar nada, sem conta) para Spaces do Hugging Face em Gradio.
// uso: node hf.js imagem <saida.webp> "<prompt>"  |  node hf.js 3d <imagem> <saida.glb>  |  node hf.js info
const fs = require('fs');
const path = require('path');

async function chamar(base, prefixo, ep, data) {
  const r = await fetch(`${base}${prefixo}/call/${ep}`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ data }) });
  const t = await r.text();
  if (!r.ok) throw new Error('POST ' + r.status + ' ' + t.slice(0, 300));
  const id = JSON.parse(t).event_id;
  const s = await (await fetch(`${base}${prefixo}/call/${ep}/${id}`, { signal: AbortSignal.timeout(900000) })).text();
  const blocos = s.split('\n\n').filter(Boolean);
  const fim = blocos[blocos.length - 1] || '';
  if (!/^event: complete/m.test(fim)) throw new Error('falhou: ' + fim.slice(0, 600));
  return JSON.parse(fim.split('\n').find(l => l.startsWith('data: ')).slice(6));
}

async function enviar(base, arq) {
  const f = new FormData();
  f.append('files', new Blob([fs.readFileSync(arq)]), path.basename(arq));
  const r = await fetch(base + '/upload', { method: 'POST', body: f });
  const j = await r.json();
  return { path: j[0], meta: { _type: 'gradio.FileData' }, orig_name: path.basename(arq) };
}

const achar = (x, re, out = []) => {
  if (x && typeof x === 'object') {
    if (typeof x.url === 'string' && re.test(x.url)) out.push(x.url);
    for (const v of Object.values(x)) achar(v, re, out);
  }
  return out;
};

async function baixar(url, destino) {
  const r = await fetch(url);
  if (!r.ok) throw new Error('download ' + r.status);
  const b = Buffer.from(await r.arrayBuffer());
  fs.writeFileSync(destino, b);
  console.log('salvo', destino, (b.length / 1048576).toFixed(1) + ' MB');
}

(async () => {
  const [acao, a, b] = process.argv.slice(2);
  const H = process.env.H || 'https://tencent-hunyuan3d-2-1.hf.space';
  if (acao === 'info') {
    const j = await (await fetch(H + '/info')).json();
    for (const ep of ['/shape_generation', '/generation_all']) {
      const e = j.named_endpoints[ep];
      console.log(ep, e.parameters.map(p => (p.parameter_name || p.label) + (p.parameter_has_default ? '=' + JSON.stringify(p.parameter_default) : '')).join(', '));
    }
  } else if (acao === 'imagem') {
    const res = await chamar('https://black-forest-labs-flux-1-schnell.hf.space', '/gradio_api', 'infer', [b, 7, false, 1024, 1024, 4]);
    await baixar(achar(res, /./)[0], a);
  } else if (acao === '3d') {
    const img = await enviar(H, a);
    const j = await (await fetch(H + '/info')).json();
    const ep = process.env.EP || 'generation_all';
    const quero = { image: img, mv_image_front: H.includes("2mv") ? img : null, steps: 30, guidance_scale: 5, seed: 1234, octree_resolution: 256, check_box_rembg: process.env.REMBG !== "0", num_chunks: 8000, randomize_seed: false };
    const data = j.named_endpoints['/' + ep].parameters.map(p => {
      const n = p.parameter_name || p.label;
      return n in quero ? quero[n] : (p.parameter_has_default ? p.parameter_default : null);
    });
    
    // algumas versões têm um estado interno da página como 1º campo
    const cfg = await (await fetch(H + '/config')).json();
    const fn_index = cfg.dependencies.findIndex(d => d.api_name === ep);
    while (data.length < cfg.dependencies[fn_index].inputs.length) data.unshift(null);
    const session_hash = 'h' + Math.random().toString(36).slice(2);
    const jr = await fetch(H + '/queue/join', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ data, fn_index, session_hash, trigger_id: cfg.dependencies[fn_index].targets[0][0], event_data: null }) });
    console.log('fila', jr.status, (await jr.text()).slice(0, 200));
    const txt = await (await fetch(H + '/queue/data?session_hash=' + session_hash, { signal: AbortSignal.timeout(900000) })).text();
    const msgs = txt.split('\n').filter(l => l.startsWith('data: ')).map(l => JSON.parse(l.slice(6)));
    const fim = msgs.find(m => m.msg === 'process_completed');
    console.log(msgs.map(m => m.msg).join(' > ').slice(0, 300));
    if (!fim || !fim.success) throw new Error('falhou: ' + JSON.stringify(fim && fim.output).slice(0, 600));
    const res = fim.output;
    const urls = achar(res, /\.(glb|obj)(\?|$)/i);
    console.log('arquivos', urls.map(u => u.split('/').pop()));
    const melhor = urls.filter(u => /textur/i.test(u)).pop() || urls.pop();
    if (!melhor) throw new Error('sem modelo: ' + JSON.stringify(res).slice(0, 400));
    await baixar(melhor, b);
  }
})().catch(e => { console.log('ERRO', e.message); process.exit(1); });

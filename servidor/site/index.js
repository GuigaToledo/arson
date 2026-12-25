// Mostra o site do Arson (página, novidades, wiki e download) dentro de www.guigatoledo.com.br/Arson/.
// Só lê: os arquivos vêm prontos da publicação do jogo. O resto do domínio não passa por aqui.
const PAGINAS = 'https://guigatoledo.github.io/arson/';
const ARQUIVOS = 'https://github.com/guigatoledo/arson/releases/download/pc/';
const CASA = 'https://www.guigatoledo.com.br/Arson/';
const PODE = /^(|index\.html|atualizacoes\.html|wiki\.html|site\.css|casa\.js|(changelog|wiki|version)\.json|godot\/icon\.png|(arte|godot\/assets)\/[\w\-./]+\.(png|webp|jpg|svg))$/;
const BAIXAR = { 'Arson-Instalador.exe': 'application/octet-stream' };
const FICA = ['content-type', 'content-length', 'content-range', 'accept-ranges', 'last-modified', 'etag'];

function resposta(r, extra) {
  const h = new Headers();
  for (const n of FICA) if (r.headers.has(n)) h.set(n, r.headers.get(n));
  h.set('x-content-type-options', 'nosniff');
  h.set('x-frame-options', 'DENY');
  h.set('referrer-policy', 'no-referrer');
  for (const n in extra) h.set(n, extra[n]);
  return new Response(r.body, { status: r.status, headers: h });
}

const naoTem = () => new Response('Página não encontrada.', { status: 404, headers: { 'content-type': 'text/plain; charset=utf-8' } });

export default {
  async fetch(req) {
    const u = new URL(req.url);
    const m = u.pathname.match(/^\/arson(\/(.*))?$/i);
    if (!m) return u.pathname.toLowerCase().startsWith('/arson') ? naoTem() : fetch(req);
    if (req.method !== 'GET' && req.method !== 'HEAD') return new Response('Só leitura.', { status: 405, headers: { allow: 'GET, HEAD' } });
    let p;
    try { p = decodeURIComponent(m[2] || ''); } catch { return naoTem(); }
    // um endereço só: www, com A maiúsculo e a barra no fim
    if (m[1] === undefined || !u.pathname.startsWith('/Arson/') || u.hostname !== 'www.guigatoledo.com.br') return Response.redirect(CASA + p.split('/').map(encodeURIComponent).join('/'), 301);
    if (p.startsWith('baixar/')) {
      const nome = p.slice(7);
      if (!Object.hasOwn(BAIXAR, nome)) return naoTem();
      const h = {};
      if (req.headers.has('range')) h.range = req.headers.get('range');
      const r = await fetch(ARQUIVOS + nome, { method: req.method, headers: h });
      if (!r.ok) return new Response('O instalador está sendo trocado por um mais novo. Tente de novo em um minuto.', { status: 503, headers: { 'content-type': 'text/plain; charset=utf-8', 'retry-after': '60' } });
      return resposta(r, { 'content-type': BAIXAR[nome], 'content-disposition': `attachment; filename="${nome}"`, 'cache-control': 'no-store' });
    }
    if (!PODE.test(p) || p.includes('..')) return naoTem();
    const imagem = /\.(png|webp|jpg|svg)$/.test(p);
    const r = await fetch(PAGINAS + p, { method: req.method, cf: { cacheTtlByStatus: { '200-299': imagem ? 86400 : 60, '400-599': 0 }, cacheEverything: true } });
    if (!r.ok) return r.status === 404 ? naoTem() : new Response('O site está se atualizando. Tente de novo em um minuto.', { status: 503, headers: { 'content-type': 'text/plain; charset=utf-8' } });
    return resposta(r, { 'cache-control': imagem ? 'public, max-age=86400' : 'no-cache' });
  },
};

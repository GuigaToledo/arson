import { Contas } from "./contas.js";

export { Contas };

// Servidor de sinalização do Arson, compatível com o protocolo do PeerJS (peerjs-server):
//   GET  /peerjs/id                      -> um id aleatório (o navegador pede quando não escolhe um)
//   WS   /peerjs?key=&id=&token=         -> registra o id; manda {type:"OPEN"}
//   mensagens OFFER/ANSWER/CANDIDATE/LEAVE com {dst, payload} são repassadas ao destino com {src}
// Os dados do jogo NÃO passam por aqui (vão direto por WebRTC); isto só ajuda a se encontrarem.
// Um único Durable Object guarda todos os ids conectados.

const CORS = {
  "access-control-allow-origin": "*",
  "access-control-allow-methods": "GET, POST, OPTIONS",
  "access-control-allow-headers": "*",
};

const ORIGENS = ["https://guigatoledo.github.io", "http://localhost", "http://127.0.0.1"];
const MAX_MSG = 64 * 1024;
const MAX_POR_IP = 20;
const ID_OK = /^[A-Za-z0-9_-]{1,100}$/;
const INST_OK = /^[0-9a-f]{32}$/;
const RETENCAO_MS = 180 * 24 * 3600 * 1000;  // registros de instalação/IP somem após 180 dias sem uso (LGPD)
const PEND_MS = 30 * 24 * 3600 * 1000;      // doações não buscadas somem após 30 dias
const AVISO_MS = 24 * 3600 * 1000;
// limite de pedidos por IP (por minuto): impede encher o armazenamento ou derrubar o servidor
const LIMITES = { entrar: 10, consulta: 40, id: 30, ws: 30, admin_erro: 5, servidor_erro: 5, oferta: 40 };
const MSG_POR_10S = 600;                     // mensagens de sinalização por conexão
// O servidor oficial é uma máquina só, que prova quem é com o segredo SERVIDOR_TOKEN (cabeçalho x-servidor). O lugar de
// anfitrião do mundo é dele: tira de lá o jogador que estiver hospedando e, se reiniciar, ninguém o toma por 3 minutos.
const MUNDO_OK = /^arson-godot-mundo-v2-q9w4z(-[A-Za-z0-9_-]{1,60})?$/;
const FOLGA_OFICIAL_MS = 3 * 60 * 1000;
// ações do GM e os valores aceitos ([mínimo, máximo]; null = não leva número)
const ACOES = Object.assign(Object.create(null), { nivel: [1, 800], magia: [1, 1000], xp: [1, 1000000000], curar: null, reviver: null, teleportar: null });
const json = (o, st = 200) => new Response(JSON.stringify(o), { status: st, headers: { ...CORS, "content-type": "application/json" } });

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    if (req.method === "OPTIONS") return new Response(null, { headers: CORS });
    if (url.pathname === "/" || url.pathname === "/health") {
      return new Response("arson-sinal ok", { headers: CORS });
    }
    // navegadores só de páginas conhecidas; os apps nativos não mandam Origin
    const origem = req.headers.get("Origin");
    if (origem && !ORIGENS.some((o) => origem === o || origem.startsWith(o + ":"))) {
      return new Response("origem não permitida", { status: 403, headers: CORS });
    }
    // um objeto só, criado na América do Sul (perto dos jogadores)
    if (url.pathname.startsWith("/conta")) {
      return env.CONTAS.get(env.CONTAS.idFromName("global-sam2"), { locationHint: "sam" }).fetch(req);
    }
    return env.SALA.get(env.SALA.idFromName("global-sam2"), { locationHint: "sam" }).fetch(req);
  },
};

const ALFABETO = "abcdefghijklmnopqrstuvwxyz0123456789";
function idAleatorio() {
  const b = crypto.getRandomValues(new Uint8Array(16));
  return Array.from(b, (x) => ALFABETO[x % ALFABETO.length]).join("");
}

// compara sem vazar pelo tempo quantos caracteres batem
function iguais(a, b) {
  const x = new TextEncoder().encode(String(a)), y = new TextEncoder().encode(String(b));
  if (x.length !== y.length) return false;
  return crypto.subtle.timingSafeEqual(x, y);
}

// IPv6: a casa inteira é a primeira metade do endereço (a outra metade muda sozinha a cada poucas horas)
function casa(ip) {
  if (!ip.includes(":")) return ip;
  const [ini, fim] = ip.split("::");
  const a = ini ? ini.split(":") : [], b = fim ? fim.split(":") : [];
  const g = ip.includes("::") ? [...a, ...Array(Math.max(0, 8 - a.length - b.length)).fill("0"), ...b] : a;
  return g.slice(0, 4).map((x) => x.toLowerCase().replace(/^0+(?=.)/, "")).join(":");
}

// Marca do endereço: o servidor do jogo reconhece quem volta do mesmo lugar sem nunca saber o endereço de ninguém.
async function marca(ip, segredo) {
  const t = new TextEncoder();
  const k = await crypto.subtle.importKey("raw", t.encode("ip:" + (segredo || "sem")), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  const h = new Uint8Array(await crypto.subtle.sign("HMAC", k, t.encode(casa(ip))));
  return Array.from(h.slice(0, 8), (x) => x.toString(16).padStart(2, "0")).join("");
}

export class Sala {
  constructor(state, env) {
    this.state = state;
    this.env = env;
    this.taxa = new Map();   // "tipo:ip" -> {n, ate}
    this.msgs = new Map();   // id da conexão -> {n, ate}
  }

  // já errou demais neste minuto? (não conta esta vez)
  travado(tipo, ip) {
    const c = this.taxa.get(tipo + ":" + ip);
    return !!c && c.ate > Date.now() && c.n >= LIMITES[tipo];
  }

  // true = passou do limite
  excedeu(tipo, ip) {
    const agora = Date.now();
    if (this.taxa.size > 20000) for (const [k, v] of this.taxa) if (v.ate < agora) this.taxa.delete(k);
    const k = tipo + ":" + ip;
    let c = this.taxa.get(k);
    if (!c || c.ate < agora) { c = { n: 0, ate: agora + 60000 }; this.taxa.set(k, c); }
    c.n++;
    return c.n > LIMITES[tipo];
  }

  // apaga o que passou do prazo (LGPD): registros, histórico, doações, avisos e banimentos vencidos
  async limpar(agora) {
    const st = this.state.storage;
    const regras = [
      ["reg:", (v) => agora - (v.ultima || 0) > RETENCAO_MS],
      ["hist:", (v) => agora - (v.t || 0) > RETENCAO_MS],
      ["pend:", (v) => agora - (v.t || 0) > PEND_MS],
      ["aviso:", (v) => agora - (v.t || 0) > AVISO_MS],
      ["ban:", (v) => v.ate > 0 && v.ate < agora],
    ];
    for (const [prefixo, vencido] of regras) {
      const fora = [];
      for (const [k, v] of await st.list({ prefix: prefixo })) if (vencido(v || {})) fora.push(k);
      for (let i = 0; i < fora.length; i += 128) await st.delete(fora.slice(i, i + 128));
    }
  }

  // ---- registro de jogadores e banimentos (decididos aqui, no servidor; o cliente nunca é confiável)
  async bloqueio(inst, ip, nome) {
    const agora = Date.now();
    for (const [t, v] of [["instalacao", inst], ["ip", ip], ["personagem", nome ? String(nome).toLowerCase() : ""]]) {
      if (!v) continue;
      const b = await this.state.storage.get(`ban:${t}:${v}`);
      if (b && (b.ate === 0 || b.ate > agora)) return { ...b, tipo: t };
    }
    return null;
  }

  async registrar(inst, ip, nome) {
    const agora = Date.now();
    const chave = `reg:${inst}`;
    const r = (await this.state.storage.get(chave)) || { inst, nomes: [], ips: [], primeira: agora, conexoes: 0, historico: [] };
    if (nome && !r.nomes.includes(nome)) r.nomes.push(nome);
    if (ip && !r.ips.includes(ip)) r.ips.push(ip);
    r.ultima = agora;
    r.ultimoNome = nome || r.ultimoNome || "";
    r.conexoes += 1;
    r.historico.push({ t: agora, ip, nome });
    if (r.historico.length > 50) r.historico.shift();
    await this.state.storage.put(chave, r);
    if (Math.random() < 0.02) await this.limpar(agora);
  }

  async admin(req, url, ip) {
    // tentativas erradas por IP são limitadas (adivinhar o token fica inviável)
    if (this.travado("admin_erro", ip)) return json({ erro: "muitas tentativas, espere 1 minuto" }, 429);
    if (!this.env.ADMIN_TOKEN || !iguais(req.headers.get("x-admin") || "", this.env.ADMIN_TOKEN)) {
      this.excedeu("admin_erro", ip);
      return json({ erro: "não autorizado" }, 401);
    }
    const st = this.state.storage;
    const agora = Date.now();
    const corpo = req.method === "POST" ? await req.json().catch(() => ({})) : {};
    const online = () => this.state.getWebSockets().map((w) => w.deserializeAttachment()).filter((a) => a && a.id);
    const achar_alvo = async (nome) => {
      const n = String(nome || "").toLowerCase();
      for (const a of online()) if (a.nome && a.nome.toLowerCase() === n) return { inst: a.inst, ip: a.ip, nome: a.nome };
      for (const [, v] of await st.list({ prefix: "reg:" })) if (v.nomes.some((x) => x.toLowerCase() === n)) return { inst: v.inst, ip: v.ips[v.ips.length - 1], nome };
      return null;
    };
    if (url.pathname === "/admin/jogadores") {
      return json(online().map((a) => ({ peer: a.id, nome: a.nome || "", inst: a.inst || "", ip: a.ip, oficial: !!a.oficial })));
    }
    if (url.pathname === "/admin/historico") {
      const out = [];
      for (const [, v] of await st.list({ prefix: "hist:", reverse: true, limit: 200 })) out.push(v);
      return json(out);
    }
    if (url.pathname === "/admin/ban") {
      const alvo = (await achar_alvo(corpo.nome)) || {};
      const inst = corpo.inst || alvo.inst, ip = corpo.ip || alvo.ip, nome = corpo.nome || alvo.nome;
      const min = Number(corpo.minutos || 0);
      const ate = min > 0 ? agora + min * 60000 : 0;
      const aplicados = [];
      for (const t of corpo.tipos || []) {
        const v = t === "instalacao" ? inst : t === "ip" ? ip : t === "personagem" ? String(nome || "").toLowerCase() : "";
        if (!v) continue;
        await st.put(`ban:${t}:${v}`, { ate, motivo: String(corpo.motivo || "").slice(0, 200), admin: String(corpo.admin || "GM"), criado: agora, nome: nome || "" });
        aplicados.push(t);
      }
      if (!aplicados.length) return json({ erro: "nada para banir (jogador não encontrado?)" }, 400);
      await st.put(`hist:${String(agora).padStart(15, "0")}${Math.random().toString(36).slice(2, 6)}`, { acao: "ban", tipos: aplicados, nome: nome || "", inst: inst || "", ip: ip || "", minutos: min, motivo: String(corpo.motivo || ""), admin: String(corpo.admin || "GM"), t: agora, ate, estado: ate === 0 ? "permanente" : "temporário" });
      await st.put(`aviso:${String(agora).padStart(15, "0")}`, { nome: nome || "?", minutos: min, t: agora });
      for (const w of this.state.getWebSockets()) {
        const a = w.deserializeAttachment();
        if (a && ((aplicados.includes("instalacao") && a.inst === inst) || (aplicados.includes("ip") && a.ip === ip) || (aplicados.includes("personagem") && a.nome && a.nome.toLowerCase() === String(nome).toLowerCase()))) {
          try { w.send(JSON.stringify({ type: "BANNED", payload: { motivo: corpo.motivo || "", ate } })); w.close(4003, "banido"); } catch (e) {}
        }
      }
      return json({ ok: true, aplicados, ate });
    }
    if (url.pathname === "/admin/unban") {
      const alvo = (await achar_alvo(corpo.nome)) || {};
      const chaves = [`ban:personagem:${String(corpo.nome || "").toLowerCase()}`];
      if (alvo.inst || corpo.inst) chaves.push(`ban:instalacao:${corpo.inst || alvo.inst}`);
      if (alvo.ip || corpo.ip) chaves.push(`ban:ip:${corpo.ip || alvo.ip}`);
      let n = 0;
      for (const c of chaves) if (await st.get(c)) { await st.delete(c); n++; }
      await st.put(`hist:${String(agora).padStart(15, "0")}${Math.random().toString(36).slice(2, 6)}`, { acao: "unban", nome: corpo.nome || "", t: agora, admin: String(corpo.admin || "GM"), removidos: n, estado: "removido" });
      return json({ ok: true, removidos: n });
    }
    if (url.pathname === "/admin/doar") {
      if (!INST_OK.test(String(corpo.inst || "")) || !["ouro", "item"].includes(corpo.tipo)) return json({ erro: "pedido inválido" }, 400);
      await st.put(`pend:${corpo.inst}:${String(agora).padStart(15, "0")}${Math.random().toString(36).slice(2, 5)}`, { tipo: corpo.tipo, valor: Number(corpo.valor || 0), item: String(corpo.item || "").slice(0, 80), t: agora });
      await st.put(`hist:${String(agora).padStart(15, "0")}${Math.random().toString(36).slice(2, 6)}`, { acao: "doacao", tipo: corpo.tipo, valor: corpo.valor, item: corpo.item || "", inst: corpo.inst, t: agora, admin: String(corpo.admin || "GM"), estado: "pendente" });
      return json({ ok: true });
    }
    // ações do GM num jogador: entram na mesma fila das doações e o jogo dele busca
    if (url.pathname === "/admin/acao") {
      const limite = ACOES[corpo.tipo];
      if (!INST_OK.test(String(corpo.inst || "")) || limite === undefined) return json({ erro: "pedido inválido" }, 400);
      const ordem = { tipo: corpo.tipo, t: agora };
      if (limite) {
        const v = Math.floor(Number(corpo.valor));
        if (!(v >= limite[0] && v <= limite[1])) return json({ erro: `valor fora do limite (${limite[0]} a ${limite[1]})` }, 400);
        ordem.valor = v;
      }
      if (corpo.tipo === "teleportar") {
        const x = Number(corpo.x), y = Number(corpo.y);
        if (!(x >= 0 && x < 2000 && y >= 0 && y < 2000)) return json({ erro: "posição inválida" }, 400);
        ordem.x = x;
        ordem.y = y;
      }
      await st.put(`pend:${corpo.inst}:${String(agora).padStart(15, "0")}${Math.random().toString(36).slice(2, 5)}`, ordem);
      await st.put(`hist:${String(agora).padStart(15, "0")}${Math.random().toString(36).slice(2, 6)}`, { acao: "gm", tipo: corpo.tipo, valor: ordem.valor, inst: corpo.inst, t: agora, admin: String(corpo.admin || "GM"), estado: "pendente" });
      return json({ ok: true });
    }
    return json({ erro: "rota desconhecida" }, 404);
  }

  achar(id) {
    for (const ws of this.state.getWebSockets()) {
      const a = ws.deserializeAttachment();
      if (a && a.id === id) return ws;
    }
    return null;
  }

  async fetch(req) {
    const url = new URL(req.url);
    const ipReq = req.headers.get("CF-Connecting-IP") || "?";
    const devagar = () => json({ erro: "muitos pedidos, espere 1 minuto" }, 429);
    if (url.pathname.endsWith("/id")) {
      if (this.excedeu("id", ipReq)) return devagar();
      return new Response(idAleatorio(), { headers: { ...CORS, "content-type": "text/plain" } });
    }
    if (url.pathname.startsWith("/admin/")) return this.admin(req, url, ipReq);
    if (["/status", "/avisos", "/pendencias", "/pulso"].includes(url.pathname) && this.excedeu("consulta", ipReq)) return devagar();
    if (url.pathname === "/entrar" && req.method === "POST") {
      if (this.excedeu("entrar", ipReq)) return devagar();
      const c = await req.json().catch(() => ({}));
      if (!INST_OK.test(String(c.inst || ""))) return json({ erro: "instalação inválida" }, 400);
      const nome = String(c.nome || "").slice(0, 16);
      await this.registrar(c.inst, ipReq, nome);
      const b = await this.bloqueio(c.inst, ipReq, nome);
      return json(b ? { banido: true, motivo: b.motivo, ate: b.ate, tipo: b.tipo } : { banido: false });
    }
    if (url.pathname === "/status") {
      const b = await this.bloqueio(url.searchParams.get("inst") || "", ipReq, url.searchParams.get("nome") || "");
      return json(b ? { banido: true, motivo: b.motivo, ate: b.ate, tipo: b.tipo } : { banido: false });
    }
    if (url.pathname === "/avisos") {
      const desde = Number(url.searchParams.get("desde") || 0);
      const out = [];
      for (const [, v] of await this.state.storage.list({ prefix: "aviso:", reverse: true, limit: 10 })) if (v.t > desde && Date.now() - v.t < 600000) out.push(v);
      return json(out.reverse());
    }
    if (url.pathname === "/pendencias") {
      const inst = url.searchParams.get("inst") || "";
      if (!INST_OK.test(inst)) return json([]);
      const out = [];
      for (const [k, v] of await this.state.storage.list({ prefix: `pend:${inst}:` })) { out.push(v); await this.state.storage.delete(k); }
      return json(out);
    }
    // uma consulta só (banimento, avisos e presentes) no lugar das três de antes
    if (url.pathname === "/pulso") {
      const inst = url.searchParams.get("inst") || "";
      const nome = url.searchParams.get("nome") || "";
      const desde = Number(url.searchParams.get("desde") || 0);
      const b = await this.bloqueio(inst, ipReq, nome);
      const avisos = [];
      for (const [, v] of await this.state.storage.list({ prefix: "aviso:", reverse: true, limit: 10 })) if (v.t > desde && Date.now() - v.t < 600000) avisos.push(v);
      const pend = [];
      if (INST_OK.test(inst)) {
        for (const [k, v] of await this.state.storage.list({ prefix: `pend:${inst}:` })) { pend.push(v); await this.state.storage.delete(k); }
      }
      return json({ ...(b ? { banido: true, motivo: b.motivo, ate: b.ate, tipo: b.tipo } : { banido: false }), avisos: avisos.reverse(), pendencias: pend });
    }
    if (req.headers.get("Upgrade") !== "websocket") {
      return new Response("peerjs", { headers: CORS });
    }
    if (this.excedeu("ws", ipReq)) return devagar();
    const id = url.searchParams.get("id");
    const token = url.searchParams.get("token");
    // quem diz ser o servidor oficial tem de provar; errando, nem entra
    const senha = req.headers.get("x-servidor");
    const oficial = senha !== null && !this.travado("servidor_erro", ipReq) && !!this.env.SERVIDOR_TOKEN && iguais(senha, this.env.SERVIDOR_TOKEN) && MUNDO_OK.test(id || "");
    if (senha !== null && !oficial) {
      this.excedeu("servidor_erro", ipReq);
      return json({ erro: "não autorizado" }, 401);
    }
    const mInst = /([0-9a-f]{32})$/.exec(token || "");
    const instWs = mInst ? mInst[1] : "";
    const regWs = instWs ? await this.state.storage.get(`reg:${instWs}`) : null;
    const nomeWs = regWs ? regWs.ultimoNome || "" : "";
    const banWs = oficial ? null : await this.bloqueio(instWs, ipReq, nomeWs);
    const ipk = await marca(ipReq, this.env.SERVIDOR_TOKEN);
    const visto = MUNDO_OK.test(id || "") ? (await this.state.storage.get("oficial:" + id)) || 0 : 0;
    // daqui até guardar quem é, nada de esperar: dois jogos não podem pegar o mesmo lugar ao mesmo tempo
    const par = new WebSocketPair();
    const [cli, srv] = Object.values(par);
    this.state.acceptWebSocket(srv);
    const ip = req.headers.get("CF-Connecting-IP") || "?";
    const deste_ip = this.state.getWebSockets().filter((w) => (w.deserializeAttachment() || {}).ip === ip).length;
    if (banWs) {
      srv.send(JSON.stringify({ type: "BANNED", payload: { motivo: banWs.motivo, ate: banWs.ate } }));
      srv.close(4003, "banido");
    } else if (!id || !token || !ID_OK.test(id) || !ID_OK.test(token) || deste_ip >= MAX_POR_IP) {
      srv.send(JSON.stringify({ type: "ERROR", payload: { msg: "No id or token supplied" } }));
      srv.close(1008, "bad");
    } else {
      const agora = Date.now();
      const velho = this.achar(id);
      // conexão velha que sumiu sem fechar (queda de rede): quem não dá sinal há 20 s perde o id
      const va = velho ? velho.deserializeAttachment() : null;
      const vivo = va && agora - (va.t || 0) < 20000;
      const dele = agora - Math.max(visto, va && va.oficial ? va.t || 0 : 0) < FOLGA_OFICIAL_MS;
      if (!oficial && (dele || (velho && va.token !== token && vivo))) {
        // o jogo pode receber só o fechamento, sem o recado: o código também diz (4011 = o lugar é do servidor oficial)
        srv.send(JSON.stringify({ type: "ID-TAKEN", payload: { msg: "ID is taken", oficial: dele } }));
        srv.close(dele ? 4011 : 1008, dele ? "oficial" : "taken");
      } else {
        // 4010: o jogo de quem hospedava entende que o servidor chegou e entra nele
        if (velho) {
          velho.serializeAttachment(null);        // enquanto fecha, ela ainda aparece na lista: já não é ninguém
          try { velho.close(oficial ? 4010 : 1000, oficial ? "oficial" : "replaced"); } catch (e) {}
        }
        srv.serializeAttachment({ id, token, ip, ipk, inst: instWs, nome: nomeWs, t: agora, ...(oficial ? { oficial: true, g: agora } : {}) });
        srv.send(JSON.stringify({ type: "OPEN" }));
        if (oficial) await this.state.storage.put("oficial:" + id, agora);
      }
    }
    return new Response(null, { status: 101, webSocket: cli });
  }

  webSocketMessage(ws, msg) {
    const a = ws.deserializeAttachment();
    if (!a) return;
    const agora = Date.now();
    // conexão que manda mensagens demais é derrubada
    let c = this.msgs.get(a.id);
    if (!c || c.ate < agora) { c = { n: 0, ate: agora + 10000 }; this.msgs.set(a.id, c); }
    if (++c.n > (a.oficial ? 10 * MSG_POR_10S : MSG_POR_10S)) { try { ws.close(1008, "rapido"); } catch (e) {} return; }
    if (this.msgs.size > 5000) for (const [k, v] of this.msgs) if (v.ate < agora) this.msgs.delete(k);
    // grava o "último sinal" no máximo a cada 5 s (antes era a cada mensagem)
    if (agora - (a.t || 0) > 5000) {
      a.t = agora;
      if (a.oficial && agora - (a.g || 0) > 60000) { a.g = agora; this.state.storage.put("oficial:" + a.id, agora); }
      ws.serializeAttachment(a);
    }
    if ((typeof msg === "string" ? msg.length : msg.byteLength) > MAX_MSG) { ws.close(1009, "grande"); return; }
    let m;
    try { m = JSON.parse(typeof msg === "string" ? msg : new TextDecoder().decode(msg)); } catch (e) { return; }
    if (!m || !["OFFER", "ANSWER", "CANDIDATE", "LEAVE"].includes(m.type) || typeof m.dst !== "string" || !ID_OK.test(m.dst)) return;
    if (m.type === "OFFER" && this.excedeu("oferta", a.ip)) return;
    const alvo = this.achar(m.dst);
    if (!alvo) {
      if (m.type !== "LEAVE") ws.send(JSON.stringify({ type: "EXPIRE", src: m.dst }));
      return;
    }
    // só passa o que é do protocolo; quem mandou é carimbado aqui, nunca acreditando no que veio escrito
    const vai = { type: m.type, src: a.id, dst: m.dst, payload: m.payload };
    if (m.type === "OFFER" && (alvo.deserializeAttachment() || {}).oficial) vai.de = { inst: a.inst || "", ipk: a.ipk || "", nome: a.nome || "" };
    try { alvo.send(JSON.stringify(vai)); } catch (e) {}
  }

  async webSocketClose(ws) {
    const a = ws.deserializeAttachment();
    if (a && a.oficial && a.t) await this.state.storage.put("oficial:" + a.id, Date.now());
    try { ws.close(); } catch (e) {}
  }
  webSocketError(ws) {
    try { ws.close(); } catch (e) {}
  }
}

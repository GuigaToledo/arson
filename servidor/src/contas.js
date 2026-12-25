// Contas do Arson: usuário e senha, personagens, nomes únicos e Top Rank.
// A senha não chega aqui. O jogo manda só o resultado do PBKDF2; guardamos outro resumo, com sal nosso.
// Classe Durable Object com SQLite (migração v2). Um objeto só, como a sala.

const CORS = {
  "access-control-allow-origin": "*",
  "access-control-allow-methods": "GET, POST, OPTIONS",
  "access-control-allow-headers": "*",
};
const json = (o, st = 200) => new Response(JSON.stringify(o), { status: st, headers: { ...CORS, "content-type": "application/json" } });

const USER_OK = /^[\p{L}\p{N}_]{3,20}$/u;
const NOME_OK = /^[\p{L}\p{N}][\p{L}\p{N} '\-]{0,15}$/u;
const HEX32 = /^[0-9a-f]{32}$/;
const HEX64 = /^[0-9a-f]{64}$/;
const CAT_FIXA = new Set(["nivel", "magia", "producao", "dano", "cura"]);
const OFICIO = /^producao:[a-z0-9_]{1,24}$/;
// quem aparece no Top Rank: nem conta suspensa, nem personagem banido (o apagado já perde as marcas em /conta/apagar)
const NO_RANK = " AND usuario NOT IN (SELECT usuario FROM contas WHERE suspensa = 1) AND nome_chave NOT IN (SELECT nome_chave FROM banidos WHERE ate = 0 OR ate > ?)";
const LIMITE = { criar: 5, entrar: 12, nome: 40, ranking: 40, guardar: 30, pulso: 60, admin_erro: 5 };
const FALHAS_MAX = 8;            // por usuário e endereço
const FALHAS_CONTA = 60;         // somando todos os endereços (assim ninguém tranca a conta dos outros com 8 erros)
const SESSAO_MS = 30 * 24 * 3600 * 1000;
const SESSAO_CURTA_MS = 12 * 3600 * 1000;
const SESSOES_MAX = 10;
const COPIA_MS = 3600 * 1000;    // uma cópia antiga por hora de jogo
const COPIAS_MAX = 12;
const RESERVADOS = /^(servidor|server|admin|administrador|gm|gamemaster|moderador|arson|sistema|suporte)/i;
const BLOQUEIO_MS = 15 * 60 * 1000;
const TRAVA_MS = 3 * 60 * 1000;
const CAMPO_MAX = 900_000;
const ALF = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";

export function chaveUsuario(s) {
  return String(s || "").trim().toLowerCase();
}

export function conferirUsuario(s) {
  const t = String(s || "").trim();
  if (!t) return "Escreva um usuário.";
  if (t.length < 3) return "Use pelo menos 3 caracteres.";
  if (t.length > 20) return "No máximo 20 caracteres.";
  if (!USER_OK.test(t)) return "Use letras, números e _.";
  return "";
}

export function conferirSenha(usuario, senha) {
  const s = String(senha || "");
  if (s.length < 8) return "A senha precisa de 8 caracteres ou mais.";
  if (s.length > 72) return "Senha longa demais.";
  if (chaveUsuario(usuario) && chaveUsuario(s) === chaveUsuario(usuario)) return "A senha não pode ser igual ao usuário.";
  return "";
}

export function conferirNome(s) {
  const t = String(s || "").trim().replace(/\s+/g, " ");
  if (!t) return "Escreva um nome.";
  if (t.length > 16) return "No máximo 16 caracteres.";
  if (!NOME_OK.test(t)) return "Use letras e números no nome.";
  if (RESERVADOS.test(t)) return "Esse nome é da equipe do jogo.";
  return "";
}

export function chaveNome(s) {
  return String(s || "").trim().replace(/\s+/g, " ").toLowerCase();
}

export function categoriaOk(c) {
  return CAT_FIXA.has(c) || OFICIO.test(c);
}

function iguais(a, b) {
  const x = new TextEncoder().encode(String(a));
  const y = new TextEncoder().encode(String(b));
  if (x.length !== y.length) return false;
  return crypto.subtle.timingSafeEqual(x, y);
}

async function sha256hex(texto) {
  const d = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(texto));
  return [...new Uint8Array(d)].map((x) => x.toString(16).padStart(2, "0")).join("");
}

async function resumir(salServidor, resumoCliente) {
  return sha256hex(salServidor + ":" + resumoCliente);
}

// sal estável para quem não tem conta: a resposta não diz se o usuário existe (o segredo impede refazer a conta por fora)
async function salFalso(usuario, segredo) {
  return (await sha256hex(`sal:${segredo || "sem"}:${usuario}`)).slice(0, 32);
}

function tokenNovo() {
  const b = crypto.getRandomValues(new Uint8Array(32));
  return [...b].map((x) => x.toString(16).padStart(2, "0")).join("");
}

function salNovo() {
  const b = crypto.getRandomValues(new Uint8Array(16));
  return [...b].map((x) => x.toString(16).padStart(2, "0")).join("");
}

export function codigoRecuperacao() {
  const b = crypto.getRandomValues(new Uint8Array(16));
  const s = [...b].map((x) => ALF[x % ALF.length]).join("");
  return `${s.slice(0, 4)}-${s.slice(4, 8)}-${s.slice(8, 12)}-${s.slice(12, 16)}`;
}

function codigoChave(c) {
  return String(c || "").toUpperCase().replace(/[^A-Z0-9]/g, "");
}

function um(sql, q, ...a) {
  const r = sql.exec(q, ...a).toArray();
  return r[0] || null;
}

function linhas(sql, q, ...a) {
  return sql.exec(q, ...a).toArray();
}

function garantir(sql) {
  sql.exec(`CREATE TABLE IF NOT EXISTS contas (
    usuario TEXT PRIMARY KEY,
    exibicao TEXT NOT NULL,
    sal_cliente TEXT NOT NULL,
    sal_servidor TEXT NOT NULL,
    resumo TEXT NOT NULL,
    rec_hash TEXT NOT NULL,
    falhas INTEGER NOT NULL DEFAULT 0,
    bloqueio INTEGER NOT NULL DEFAULT 0,
    suspensa INTEGER NOT NULL DEFAULT 0,
    jogando TEXT NOT NULL DEFAULT '',
    jogando_ate INTEGER NOT NULL DEFAULT 0,
    criado INTEGER NOT NULL
  )`);
  sql.exec(`CREATE TABLE IF NOT EXISTS sessoes (
    token TEXT PRIMARY KEY,
    usuario TEXT NOT NULL,
    longa INTEGER NOT NULL DEFAULT 1,
    expira INTEGER NOT NULL
  )`);
  sql.exec(`CREATE TABLE IF NOT EXISTS personagens (
    usuario TEXT NOT NULL,
    vaga INTEGER NOT NULL,
    nome TEXT NOT NULL DEFAULT '',
    nome_chave TEXT NOT NULL DEFAULT '',
    classe TEXT NOT NULL DEFAULT '',
    vocacao TEXT NOT NULL DEFAULT '',
    nivel INTEGER NOT NULL DEFAULT 1,
    revisao INTEGER NOT NULL DEFAULT 0,
    cfg TEXT NOT NULL DEFAULT '',
    mapa TEXT NOT NULL DEFAULT '',
    atualizado INTEGER NOT NULL DEFAULT 0,
    PRIMARY KEY (usuario, vaga)
  )`);
  sql.exec(`CREATE TABLE IF NOT EXISTS baus (
    usuario TEXT PRIMARY KEY,
    revisao INTEGER NOT NULL DEFAULT 0,
    dados TEXT NOT NULL DEFAULT '',
    atualizado INTEGER NOT NULL DEFAULT 0
  )`);
  sql.exec(`CREATE TABLE IF NOT EXISTS nomes (
    nome_chave TEXT PRIMARY KEY,
    usuario TEXT NOT NULL,
    vaga INTEGER NOT NULL
  )`);
  sql.exec(`CREATE TABLE IF NOT EXISTS recordes (
    categoria TEXT NOT NULL,
    nome_chave TEXT NOT NULL,
    nome TEXT NOT NULL,
    usuario TEXT NOT NULL,
    classe TEXT NOT NULL DEFAULT '',
    vocacao TEXT NOT NULL DEFAULT '',
    valor INTEGER NOT NULL,
    nivel INTEGER NOT NULL DEFAULT 1,
    quando INTEGER NOT NULL,
    PRIMARY KEY (categoria, nome_chave)
  )`);
  sql.exec("CREATE TABLE IF NOT EXISTS banidos (nome_chave TEXT PRIMARY KEY, ate INTEGER NOT NULL)");
  sql.exec(`CREATE TABLE IF NOT EXISTS copias (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    usuario TEXT NOT NULL,
    vaga INTEGER NOT NULL,
    revisao INTEGER NOT NULL,
    quando INTEGER NOT NULL,
    cfg TEXT NOT NULL,
    mapa TEXT NOT NULL
  )`);
  sql.exec("CREATE INDEX IF NOT EXISTS recordes_ordem ON recordes (categoria, valor)");
}

function excedeu(taxa, tipo, ip, agora) {
  if (taxa.size > 20000) for (const [k, v] of taxa) if (v.ate < agora) taxa.delete(k);
  const k = tipo + ":" + ip;
  let c = taxa.get(k);
  if (!c || c.ate < agora) {
    c = { n: 0, ate: agora + 60000 };
    taxa.set(k, c);
  }
  c.n += 1;
  return c.n > (LIMITE[tipo] || 20) * (taxa.folga || 1);
}

function campo(s) {
  const t = String(s || "");
  if (t.length > CAMPO_MAX || (t && !/^[A-Za-z0-9+/=]+$/.test(t))) return null;
  return t;
}

// A conta joga em um computador por vez: o baú da casa é um só para todos os personagens dela.
function travada(conta, inst, agora) {
  return !!(conta.jogando && conta.jogando !== inst && Number(conta.jogando_ate) > agora);
}

// o servidor guarda só o resumo da chave da sessão: quem visse o banco não entraria em conta nenhuma
async function sessaoDe(sql, req, agora) {
  const t = String(req.headers.get("x-conta") || "");
  if (!HEX64.test(t)) return null;
  const r = await sha256hex(t);
  const s = um(sql, "SELECT token, usuario, longa, expira FROM sessoes WHERE token = ?", r);
  if (!s) return null;
  if (Number(s.expira) < agora) {
    sql.exec("DELETE FROM sessoes WHERE token = ?", r);
    return null;
  }
  const dura = Number(s.longa) ? SESSAO_MS : SESSAO_CURTA_MS;
  if (Number(s.expira) - agora < dura * 0.9) sql.exec("UPDATE sessoes SET expira = ? WHERE token = ?", agora + dura, r);
  return s;
}

async function abrirSessao(sql, usuario, lembrar, agora) {
  const token = tokenNovo();
  sql.exec("DELETE FROM sessoes WHERE expira < ?", agora);
  sql.exec("INSERT INTO sessoes (token, usuario, longa, expira) VALUES (?, ?, ?, ?)", await sha256hex(token), usuario, lembrar ? 1 : 0, agora + (lembrar ? SESSAO_MS : SESSAO_CURTA_MS));
  for (const s of linhas(sql, "SELECT token FROM sessoes WHERE usuario = ? ORDER BY expira DESC", usuario).slice(SESSOES_MAX)) sql.exec("DELETE FROM sessoes WHERE token = ?", s.token);
  return token;
}

function resumoPersonagens(sql, usuario) {
  return linhas(sql, "SELECT vaga, nome, classe, vocacao, nivel, revisao FROM personagens WHERE usuario = ? ORDER BY vaga", usuario).map((p) => ({
    vaga: Number(p.vaga), nome: p.nome, classe: p.classe, vocacao: p.vocacao, nivel: Number(p.nivel), revisao: Number(p.revisao),
  }));
}

function gravarRecorde(sql, categoria, nome, nomeChave, usuario, classe, vocacao, valor, nivel, agora) {
  if (!categoriaOk(categoria) || valor < 1 || valor > 2_000_000_000) return;
  const velho = um(sql, "SELECT valor FROM recordes WHERE categoria = ? AND nome_chave = ?", categoria, nomeChave);
  if (velho && Number(velho.valor) >= valor) return;
  sql.exec(
    `INSERT INTO recordes (categoria, nome_chave, nome, usuario, classe, vocacao, valor, nivel, quando)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
     ON CONFLICT (categoria, nome_chave) DO UPDATE SET
       nome = excluded.nome, usuario = excluded.usuario, classe = excluded.classe,
       vocacao = excluded.vocacao, valor = excluded.valor, nivel = excluded.nivel, quando = excluded.quando`,
    categoria, nomeChave, nome, usuario, classe, vocacao, valor, nivel, agora,
  );
}

export class Contas {
  constructor(state, env) {
    this.state = state;
    this.env = env;
    this.taxa = new Map();
    this.taxa.folga = Number(env.FOLGA_DE_TESTE) || 1;   // só o teste local liga: ele faz em segundos o que gente faz em horas
    this.erros = new Map();   // "usuario|ip" -> {n, ate}
    this.pronto = false;
  }

  sql() {
    const sql = this.state.storage.sql;
    if (!this.pronto) {
      garantir(sql);
      this.pronto = true;
    }
    return sql;
  }

  // ---- a equipe, pela máquina do servidor (comando "arson conta")
  async admin(corpo, agora) {
    const sql = this.sql();
    // a lista inteira de banidos do mundo oficial: quem está nela não aparece no Top Rank
    if (corpo.op === "banidos") {
      if (!Array.isArray(corpo.lista) || corpo.lista.length > 5000) return json({ ok: false, erro: "Pedido inválido." }, 400);
      sql.exec("DELETE FROM banidos");
      for (const b of corpo.lista) {
        const ch = chaveNome(b && b.nome);
        if (ch) sql.exec("INSERT OR REPLACE INTO banidos (nome_chave, ate) VALUES (?, ?)", ch, Math.floor(Number(b.ate) || 0) * 1000);
      }
      return json({ ok: true, erro: "" });
    }
    const u = chaveUsuario(corpo.usuario);
    const dono = u ? null : um(sql, "SELECT usuario FROM nomes WHERE nome_chave = ?", chaveNome(corpo.nome));
    const c = um(sql, "SELECT usuario, exibicao, bloqueio, suspensa, jogando_ate, criado FROM contas WHERE usuario = ?", u || (dono ? dono.usuario : ""));
    if (!c) return json({ ok: false, erro: "Não achei essa conta." }, 404);
    switch (corpo.op) {
      case "ver":
        return json({ ok: true, usuario: c.exibicao, criada: Number(c.criado), suspensa: !!Number(c.suspensa), jogando: Number(c.jogando_ate) > agora, personagens: resumoPersonagens(sql, c.usuario),
          copias: linhas(sql, "SELECT id, vaga, quando, length(cfg) AS tam FROM copias WHERE usuario = ? ORDER BY id DESC", c.usuario) });
      case "codigo": {
        const codigo = codigoRecuperacao();
        sql.exec("UPDATE contas SET rec_hash = ?, bloqueio = 0, falhas = 0 WHERE usuario = ?", await sha256hex(codigoChave(codigo)), c.usuario);
        return json({ ok: true, codigo });
      }
      case "soltar":
        sql.exec("UPDATE contas SET jogando = '', jogando_ate = 0, bloqueio = 0, falhas = 0 WHERE usuario = ?", c.usuario);
        return json({ ok: true });
      case "suspender":
      case "liberar":
        sql.exec("UPDATE contas SET suspensa = ? WHERE usuario = ?", corpo.op === "suspender" ? 1 : 0, c.usuario);
        if (corpo.op === "suspender") sql.exec("DELETE FROM sessoes WHERE usuario = ?", c.usuario);
        return json({ ok: true });
      case "voltar": {
        const k = um(sql, "SELECT * FROM copias WHERE id = ? AND usuario = ?", Number(corpo.copia) || 0, c.usuario);
        if (!k) return json({ ok: false, erro: "Não achei essa cópia." }, 404);
        if (Number(c.jogando_ate) > agora) return json({ ok: false, erro: "A pessoa está jogando. Peça para ela sair." }, 409);
        const p = um(sql, "SELECT revisao, cfg, mapa FROM personagens WHERE usuario = ? AND vaga = ?", c.usuario, Number(k.vaga));
        if (!p) return json({ ok: false, erro: "Esse personagem foi apagado." }, 409);
        sql.exec("INSERT INTO copias (usuario, vaga, revisao, quando, cfg, mapa) VALUES (?, ?, ?, ?, ?, ?)", c.usuario, Number(k.vaga), Number(p.revisao), agora, p.cfg, p.mapa);
        sql.exec("UPDATE personagens SET cfg = ?, mapa = ?, revisao = revisao + 1, atualizado = ? WHERE usuario = ? AND vaga = ?", k.cfg, k.mapa, agora, c.usuario, Number(k.vaga));
        return json({ ok: true });
      }
    }
    return json({ ok: false, erro: "Ordem desconhecida." }, 400);
  }

  async fetch(req) {
    const url = new URL(req.url);
    const ip = req.headers.get("CF-Connecting-IP") || "?";
    const agora = Date.now();
    const sql = this.sql();
    const devagar = () => json({ ok: false, erro: "Muitos pedidos. Espere um minuto." }, 429);
    const rota = url.pathname;

    if (req.method === "GET" && rota === "/conta/sal") {
      if (excedeu(this.taxa, "entrar", ip, agora)) return devagar();
      const erro = conferirUsuario(url.searchParams.get("u") || "");
      if (erro) return json({ ok: false, erro }, 400);
      const u = chaveUsuario(url.searchParams.get("u"));
      const c = um(sql, "SELECT sal_cliente FROM contas WHERE usuario = ?", u);
      return json({ ok: true, sal: c ? c.sal_cliente : await salFalso(u, this.env.SERVIDOR_TOKEN), erro: "" });
    }

    if (req.method === "GET" && rota === "/conta/nome") {
      if (excedeu(this.taxa, "nome", ip, agora)) return devagar();
      const bruto = url.searchParams.get("n") || "";
      const erro = conferirNome(bruto);
      if (erro) return json({ ok: true, livre: false, erro });
      const ch = chaveNome(bruto);
      const dono = um(sql, "SELECT usuario, vaga FROM nomes WHERE nome_chave = ?", ch);
      const s = await sessaoDe(sql, req, agora);
      const meu = dono && s && dono.usuario === s.usuario;
      return json({ ok: true, livre: !dono || meu, erro: dono && !meu ? "Esse nome já está em uso." : "" });
    }

    if (req.method === "GET" && rota === "/conta/ranking") {
      if (excedeu(this.taxa, "ranking", ip, agora)) return devagar();
      const cat = String(url.searchParams.get("c") || "");
      if (!categoriaOk(cat)) return json({ ok: false, erro: "Categoria desconhecida." }, 400);
      const lista = linhas(sql, "SELECT nome, classe, vocacao, valor, nivel FROM recordes WHERE categoria = ?" + NO_RANK + " ORDER BY valor DESC, quando ASC LIMIT 100", cat, agora)
        .map((r, i) => ({ pos: i + 1, nome: r.nome, classe: r.classe || "", vocacao: r.vocacao || "", valor: Number(r.valor), nivel: Number(r.nivel) }));
      let eu = {};
      const ch = chaveNome(url.searchParams.get("nome") || "");
      if (ch) {
        const meu = um(sql, "SELECT valor, quando FROM recordes WHERE categoria = ?" + NO_RANK + " AND nome_chave = ?", cat, agora, ch);
        if (meu) {
          const n = um(sql, "SELECT COUNT(*) AS n FROM recordes WHERE categoria = ?" + NO_RANK + " AND (valor > ? OR (valor = ? AND quando < ?))", cat, agora, Number(meu.valor), Number(meu.valor), Number(meu.quando));
          eu = { pos: Number(n ? n.n : 0) + 1, valor: Number(meu.valor) };
        }
      }
      return json({ ok: true, erro: "", lista, eu, quando: agora });
    }

    let corpo = {};
    if (req.method === "POST") {
      if (Number(req.headers.get("content-length") || 0) > 3_000_000) return json({ ok: false, erro: "Pedido grande demais." }, 413);
      const texto = await req.text();
      if (texto.length > 3_000_000) return json({ ok: false, erro: "Pedido grande demais." }, 413);
      try { corpo = JSON.parse(texto); } catch (e) { corpo = null; }
      if (!corpo || typeof corpo !== "object") return json({ ok: false, erro: "Pedido inválido." }, 400);
    } else if (req.method !== "GET") {
      return json({ ok: false, erro: "Pedido inválido." }, 405);
    }

    if (rota === "/conta/admin") {
      const c = this.taxa.get("admin_erro:" + ip);
      if (c && c.ate > agora && c.n >= LIMITE.admin_erro) return devagar();
      if (!this.env.SERVIDOR_TOKEN || !iguais(req.headers.get("x-servidor") || "", this.env.SERVIDOR_TOKEN)) {
        excedeu(this.taxa, "admin_erro", ip, agora);
        return json({ ok: false, erro: "não autorizado" }, 401);
      }
      return this.admin(corpo, agora);
    }

    if (rota === "/conta/criar") {
      if (excedeu(this.taxa, "criar", ip, agora)) return devagar();
      const erroU = conferirUsuario(corpo.usuario);
      if (erroU) return json({ ok: false, erro: erroU }, 400);
      // a senha em si não chega: o jogo já conferiu o tamanho e mandou só o resumo
      if (!HEX32.test(String(corpo.sal || "")) || !HEX64.test(String(corpo.resumo || ""))) return json({ ok: false, erro: "Senha mal formada." }, 400);
      const u = chaveUsuario(corpo.usuario);
      if (um(sql, "SELECT usuario FROM contas WHERE usuario = ?", u)) return json({ ok: false, erro: "Esse usuário já existe." }, 409);
      const salServidor = salNovo();
      const codigo = codigoRecuperacao();
      sql.exec(
        "INSERT INTO contas (usuario, exibicao, sal_cliente, sal_servidor, resumo, rec_hash, falhas, bloqueio, criado) VALUES (?, ?, ?, ?, ?, ?, 0, 0, ?)",
        u, String(corpo.usuario).trim(), String(corpo.sal), salServidor, await resumir(salServidor, String(corpo.resumo)), await sha256hex(codigoChave(codigo)), agora,
      );
      const token = await abrirSessao(sql, u, corpo.lembrar !== false, agora);
      return json({ ok: true, erro: "", token, recuperacao: codigo, usuario: String(corpo.usuario).trim(), personagens: [] });
    }

    if (rota === "/conta/entrar" || rota === "/conta/recuperar") {
      if (excedeu(this.taxa, "entrar", ip, agora)) return devagar();
      const erroU = conferirUsuario(corpo.usuario);
      if (erroU) return json({ ok: false, erro: erroU }, 400);
      const u = chaveUsuario(corpo.usuario);
      const c = um(sql, "SELECT * FROM contas WHERE usuario = ?", u);
      if (!c) return json({ ok: false, erro: "Usuário ou senha não confere." }, 401);
      if (Number(c.suspensa)) return json({ ok: false, erro: "Esta conta foi suspensa pela administração." }, 403);
      const quem = u + "|" + ip;
      if (this.erros.size > 20000) for (const [k, v] of this.erros) if (v.ate < agora) this.erros.delete(k);
      const e = this.erros.get(quem);
      if ((e && e.ate > agora && e.n >= FALHAS_MAX) || Number(c.bloqueio) > agora) return json({ ok: false, erro: "Muitas tentativas. Espere 15 minutos." }, 429);
      let bate = false;
      if (rota === "/conta/entrar") {
        if (!HEX64.test(String(corpo.resumo || ""))) return json({ ok: false, erro: "Usuário ou senha não confere." }, 401);
        bate = iguais(c.resumo, await resumir(c.sal_servidor, String(corpo.resumo)));
      } else {
        const ch = codigoChave(corpo.codigo);
        if (ch.length < 8 || !HEX32.test(String(corpo.sal || "")) || !HEX64.test(String(corpo.resumo || ""))) return json({ ok: false, erro: "Código ou senha inválidos." }, 400);
        bate = iguais(c.rec_hash, await sha256hex(ch));
      }
      if (!bate) {
        const n = (e && e.ate > agora ? e.n : 0) + 1;
        this.erros.set(quem, { n, ate: agora + BLOQUEIO_MS });
        // a soma é feita no banco: dois pedidos ao mesmo tempo contam como dois
        sql.exec("UPDATE contas SET falhas = falhas + 1 WHERE usuario = ?", u);
        sql.exec("UPDATE contas SET falhas = 0, bloqueio = ? WHERE usuario = ? AND falhas >= ?", agora + BLOQUEIO_MS, u, FALHAS_CONTA);
        return json({ ok: false, erro: n >= FALHAS_MAX ? "Muitas tentativas. Espere 15 minutos." : rota === "/conta/entrar" ? "Usuário ou senha não confere." : "Usuário ou código não confere." }, 401);
      }
      this.erros.delete(quem);
      let recuperacao = "";
      if (rota === "/conta/recuperar") {
        // o código vale uma vez: sai um novo, e quem estava conectado nesta conta sai
        recuperacao = codigoRecuperacao();
        sql.exec("UPDATE contas SET rec_hash = ? WHERE usuario = ?", await sha256hex(codigoChave(recuperacao)), u);
        sql.exec("DELETE FROM sessoes WHERE usuario = ?", u);
        const salServidor = salNovo();
        sql.exec(
          "UPDATE contas SET sal_cliente = ?, sal_servidor = ?, resumo = ?, falhas = 0, bloqueio = 0 WHERE usuario = ?",
          String(corpo.sal), salServidor, await resumir(salServidor, String(corpo.resumo)), u,
        );
      } else {
        sql.exec("UPDATE contas SET falhas = 0, bloqueio = 0 WHERE usuario = ?", u);
      }
      const token = await abrirSessao(sql, u, corpo.lembrar !== false, agora);
      const bau = um(sql, "SELECT revisao FROM baus WHERE usuario = ?", u);
      return json({
        ok: true, erro: "", token, recuperacao, usuario: c.exibicao, personagens: resumoPersonagens(sql, u), revisao_casa: bau ? Number(bau.revisao) : 0,
      });
    }

    const s = await sessaoDe(sql, req, agora);
    if (!s) return json({ ok: false, erro: "Entre de novo na conta.", codigo: "sessao" }, 401);
    const u = s.usuario;
    const inst = String(req.headers.get("x-inst") || "");
    if (!HEX32.test(inst)) return json({ ok: false, erro: "Pedido inválido." }, 400);
    const soltar = () => sql.exec("UPDATE contas SET jogando = '', jogando_ate = 0 WHERE usuario = ? AND jogando = ?", u, inst);
    const segurar = () => sql.exec("UPDATE contas SET jogando = ?, jogando_ate = ? WHERE usuario = ?", inst, agora + TRAVA_MS, u);

    if (rota === "/conta/sair") {
      sql.exec("DELETE FROM sessoes WHERE token = ?", s.token);
      soltar();
      return json({ ok: true, erro: "" });
    }

    if (rota === "/conta/lista") return json({ ok: true, erro: "", personagens: resumoPersonagens(sql, u) });

    if (rota === "/conta/senha") {
      if (excedeu(this.taxa, "entrar", ip, agora)) return devagar();
      const c = um(sql, "SELECT * FROM contas WHERE usuario = ?", u);
      if (!c || !HEX64.test(String(corpo.resumo || "")) || !HEX32.test(String(corpo.sal || "")) || !HEX64.test(String(corpo.resumo_novo || ""))) {
        return json({ ok: false, erro: "Senha mal formada." }, 400);
      }
      if (!iguais(c.resumo, await resumir(c.sal_servidor, String(corpo.resumo)))) return json({ ok: false, erro: "A senha atual não confere." }, 401);
      const salServidor = salNovo();
      sql.exec(
        "UPDATE contas SET sal_cliente = ?, sal_servidor = ?, resumo = ? WHERE usuario = ?",
        String(corpo.sal), salServidor, await resumir(salServidor, String(corpo.resumo_novo)), u,
      );
      sql.exec("DELETE FROM sessoes WHERE usuario = ? AND token <> ?", u, s.token);
      return json({ ok: true, erro: "" });
    }

    const vaga = Number(corpo.vaga);
    if (!Number.isInteger(vaga) || vaga < 1 || vaga > 4) return json({ ok: false, erro: "Vaga inválida." }, 400);
    const row = um(sql, "SELECT * FROM personagens WHERE usuario = ? AND vaga = ?", u, vaga);
    const conta = um(sql, "SELECT jogando, jogando_ate FROM contas WHERE usuario = ?", u);
    const fora = travada(conta, inst, agora);
    const ocupada = () => json({ ok: false, erro: "Esta conta está jogando em outro computador.", codigo: "ocupada" }, 409);

    if (rota === "/conta/preparar") {
      if (excedeu(this.taxa, "guardar", ip, agora)) return devagar();
      if (fora) return ocupada();
      segurar();
      const bau = um(sql, "SELECT revisao, dados FROM baus WHERE usuario = ?", u);
      return json({
        ok: true,
        erro: "",
        revisao: row ? Number(row.revisao) : 0,
        cfg: row ? row.cfg : "",
        mapa: row ? row.mapa : "",
        nome: row ? row.nome : "",
        classe: row ? row.classe : "",
        vocacao: row ? row.vocacao : "",
        nivel: row ? Number(row.nivel) : 1,
        revisao_casa: bau ? Number(bau.revisao) : 0,
        casa: bau ? bau.dados : "",
      });
    }

    // só olhar (a tela de escolher personagem num computador novo): não segura a conta
    if (rota === "/conta/pegar") {
      if (excedeu(this.taxa, "guardar", ip, agora)) return devagar();
      if (!row) return json({ ok: false, erro: "Personagem não encontrado." }, 404);
      return json({ ok: true, erro: "", revisao: Number(row.revisao), cfg: row.cfg, mapa: row.mapa });
    }

    if (rota === "/conta/pulso") {
      if (excedeu(this.taxa, "pulso", ip, agora)) return devagar();
      if (fora) return ocupada();
      segurar();
      return json({ ok: true, erro: "", revisao: row ? Number(row.revisao) : 0 });
    }

    if (rota === "/conta/soltar") {
      soltar();
      return json({ ok: true, erro: "" });
    }

    if (rota === "/conta/apagar") {
      if (excedeu(this.taxa, "guardar", ip, agora)) return devagar();
      if (fora) return ocupada();
      if (row && row.nome_chave) {
        sql.exec("DELETE FROM nomes WHERE nome_chave = ? AND usuario = ?", row.nome_chave, u);
        sql.exec("DELETE FROM recordes WHERE nome_chave = ? AND usuario = ?", row.nome_chave, u);
      }
      sql.exec("DELETE FROM copias WHERE usuario = ? AND vaga = ?", u, vaga);
      sql.exec("DELETE FROM personagens WHERE usuario = ? AND vaga = ?", u, vaga);
      return json({ ok: true, erro: "" });
    }

    if (rota === "/conta/guardar") {
      if (excedeu(this.taxa, "guardar", ip, agora)) return devagar();
      if (fora) return ocupada();
      const revisao = Number(corpo.revisao);
      if (!Number.isInteger(revisao) || revisao < 0) return json({ ok: false, erro: "Revisão inválida." }, 400);
      const atual = row ? Number(row.revisao) : 0;
      if (revisao !== atual) {
        return json({ ok: false, erro: "Este personagem foi salvo em outro computador.", revisao: atual, cfg: row ? row.cfg : "", mapa: row ? row.mapa : "" }, 409);
      }
      const nome = String(corpo.nome || "").trim().replace(/\s+/g, " ").slice(0, 16);
      const erroN = conferirNome(nome);
      if (erroN) return json({ ok: false, erro: erroN }, 400);
      const ch = chaveNome(nome);
      const dono = um(sql, "SELECT usuario, vaga FROM nomes WHERE nome_chave = ?", ch);
      if (dono && (dono.usuario !== u || Number(dono.vaga) !== vaga)) return json({ ok: false, erro: "Esse nome já está em uso.", codigo: "nome" }, 409);
      const cfg = campo(corpo.cfg);
      const mapa = campo(corpo.mapa);
      const casa = campo(corpo.casa);
      if (cfg === null || mapa === null || casa === null) return json({ ok: false, erro: "Arquivo do personagem inválido." }, 400);
      const classe = String(corpo.classe || "").slice(0, 24);
      const vocacao = String(corpo.vocacao || "").slice(0, 24);
      const nivel = Math.max(1, Math.min(100000, Math.floor(Number(corpo.nivel) || 1)));
      if (row && row.cfg) {
        const velhas = linhas(sql, "SELECT id, quando FROM copias WHERE usuario = ? AND vaga = ? ORDER BY id DESC", u, vaga);
        if (!velhas.length || agora - Number(velhas[0].quando) >= COPIA_MS) {
          sql.exec("INSERT INTO copias (usuario, vaga, revisao, quando, cfg, mapa) VALUES (?, ?, ?, ?, ?, ?)", u, vaga, atual, agora, row.cfg, row.mapa || "");
          for (const c of velhas.slice(COPIAS_MAX - 1)) sql.exec("DELETE FROM copias WHERE id = ?", c.id);
        }
      }
      if (!cfg) return json({ ok: false, erro: "Arquivo do personagem inválido." }, 400);
      if (row && row.nome_chave && row.nome_chave !== ch) {
        sql.exec("DELETE FROM nomes WHERE nome_chave = ? AND usuario = ?", row.nome_chave, u);
        sql.exec("DELETE FROM recordes WHERE nome_chave = ? AND usuario = ?", row.nome_chave, u);
      }
      segurar();
      if (!dono) sql.exec("INSERT INTO nomes (nome_chave, usuario, vaga) VALUES (?, ?, ?)", ch, u, vaga);
      const nova = atual + 1;
      sql.exec(
        `INSERT INTO personagens (usuario, vaga, nome, nome_chave, classe, vocacao, nivel, revisao, cfg, mapa, atualizado)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
         ON CONFLICT (usuario, vaga) DO UPDATE SET
           nome = excluded.nome, nome_chave = excluded.nome_chave, classe = excluded.classe, vocacao = excluded.vocacao,
           nivel = excluded.nivel, revisao = excluded.revisao,
           cfg = excluded.cfg, mapa = excluded.mapa, atualizado = excluded.atualizado`,
        u, vaga, nome, ch, classe, vocacao, nivel, nova, cfg, mapa, agora,
      );
      let revisaoCasa = 0;
      let casaFora = "";
      const bau = um(sql, "SELECT revisao, dados FROM baus WHERE usuario = ?", u);
      const casaAtual = bau ? Number(bau.revisao) : 0;
      const casaPedida = Number(corpo.revisao_casa);
      if (casa && Number.isInteger(casaPedida) && casaPedida === casaAtual) {
        revisaoCasa = casaAtual + 1;
        sql.exec(
          `INSERT INTO baus (usuario, revisao, dados, atualizado) VALUES (?, ?, ?, ?)
           ON CONFLICT (usuario) DO UPDATE SET revisao = excluded.revisao, dados = excluded.dados, atualizado = excluded.atualizado`,
          u, revisaoCasa, casa, agora,
        );
        casaFora = casa;
      } else if (bau) {
        revisaoCasa = casaAtual;
        casaFora = bau.dados;
      }
      if (Array.isArray(corpo.recordes)) {
        for (const r of corpo.recordes.slice(0, 24)) {
          if (!r || typeof r !== "object") continue;
          gravarRecorde(sql, String(r.categoria || ""), nome, ch, u, classe, vocacao, Math.floor(Number(r.valor) || 0), nivel, agora);
        }
      }
      return json({ ok: true, erro: "", revisao: nova, revisao_casa: revisaoCasa, casa: casaPedida === casaAtual ? "" : casaFora });
    }

    return json({ ok: false, erro: "Rota desconhecida." }, 404);
  }
}

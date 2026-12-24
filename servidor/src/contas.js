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
const LIMITE = { criar: 5, entrar: 12, nome: 40, ranking: 40, guardar: 30 };
const FALHAS_MAX = 8;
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

function salFalso(usuario) {
  // sal estável para quem não tem conta, para a resposta não dizer se o usuário existe
  let h = 2166136261;
  const s = "arson-sal:" + usuario;
  for (let i = 0; i < s.length; i++) h = Math.imul(h ^ s.charCodeAt(i), 16777619);
  const b = new Uint8Array(16);
  let x = h >>> 0;
  for (let i = 0; i < 16; i++) {
    x = Math.imul(x ^ (x >>> 13), 1274126177) >>> 0;
    b[i] = x & 255;
  }
  return [...b].map((n) => n.toString(16).padStart(2, "0")).join("");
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
    criado INTEGER NOT NULL
  )`);
  sql.exec(`CREATE TABLE IF NOT EXISTS sessoes (
    token TEXT PRIMARY KEY,
    usuario TEXT NOT NULL,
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
    jogando TEXT NOT NULL DEFAULT '',
    jogando_ate INTEGER NOT NULL DEFAULT 0,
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
  return c.n > (LIMITE[tipo] || 20);
}

function campo(s) {
  const t = String(s || "");
  if (t.length > CAMPO_MAX || (t && !/^[A-Za-z0-9+/=]+$/.test(t))) return null;
  return t;
}

function travado(row, token, agora) {
  return !!(row && row.jogando && row.jogando !== token && row.jogando_ate > agora);
}

function sessaoDe(sql, req, agora) {
  const t = String(req.headers.get("x-conta") || "");
  if (!HEX64.test(t)) return null;
  const s = um(sql, "SELECT token, usuario, expira FROM sessoes WHERE token = ?", t);
  if (!s) return null;
  if (Number(s.expira) < agora) {
    sql.exec("DELETE FROM sessoes WHERE token = ?", t);
    return null;
  }
  return s;
}

function abrirSessao(sql, usuario, lembrar, agora) {
  const token = tokenNovo();
  const expira = agora + (lembrar ? 30 : 0.5) * 24 * 3600 * 1000;
  sql.exec("INSERT INTO sessoes (token, usuario, expira) VALUES (?, ?, ?)", token, usuario, expira);
  return token;
}

function resumoPersonagens(sql, usuario) {
  return linhas(sql, "SELECT vaga, nome, classe, vocacao, nivel, revisao FROM personagens WHERE usuario = ? ORDER BY vaga", usuario).map((p) => ({
    vaga: Number(p.vaga), nome: p.nome, classe: p.classe, vocacao: p.vocacao, nivel: Number(p.nivel), revisao: Number(p.revisao),
  }));
}

async function gravarRecorde(sql, categoria, nome, nomeChave, usuario, classe, vocacao, valor, nivel, agora) {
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
      return json({ ok: true, sal: c ? c.sal_cliente : salFalso(u), erro: "" });
    }

    if (req.method === "GET" && rota === "/conta/nome") {
      if (excedeu(this.taxa, "nome", ip, agora)) return devagar();
      const bruto = url.searchParams.get("n") || "";
      const erro = conferirNome(bruto);
      if (erro) return json({ ok: true, livre: false, erro });
      const ch = chaveNome(bruto);
      const dono = um(sql, "SELECT usuario, vaga FROM nomes WHERE nome_chave = ?", ch);
      const token = String(req.headers.get("x-conta") || "");
      const s = HEX64.test(token) ? um(sql, "SELECT usuario FROM sessoes WHERE token = ?", token) : null;
      const meu = dono && s && dono.usuario === s.usuario;
      return json({ ok: true, livre: !dono || meu, erro: dono && !meu ? "Esse nome já está em uso." : "" });
    }

    if (req.method === "GET" && rota === "/conta/ranking") {
      if (excedeu(this.taxa, "ranking", ip, agora)) return devagar();
      const cat = String(url.searchParams.get("c") || "");
      if (!categoriaOk(cat)) return json({ ok: false, erro: "Categoria desconhecida." }, 400);
      const lista = linhas(sql, "SELECT nome, classe, vocacao, valor, nivel FROM recordes WHERE categoria = ? ORDER BY valor DESC, quando ASC LIMIT 100", cat)
        .map((r, i) => ({ pos: i + 1, nome: r.nome, classe: r.classe || "", vocacao: r.vocacao || "", valor: Number(r.valor), nivel: Number(r.nivel) }));
      let eu = {};
      const ch = chaveNome(url.searchParams.get("nome") || "");
      if (ch) {
        const meu = um(sql, "SELECT valor, quando FROM recordes WHERE categoria = ? AND nome_chave = ?", cat, ch);
        if (meu) {
          const n = um(sql, "SELECT COUNT(*) AS n FROM recordes WHERE categoria = ? AND (valor > ? OR (valor = ? AND quando < ?))", cat, Number(meu.valor), Number(meu.valor), Number(meu.quando));
          eu = { pos: Number(n ? n.n : 0) + 1, valor: Number(meu.valor) };
        }
      }
      return json({ ok: true, erro: "", lista, eu, quando: agora });
    }

    let corpo = {};
    if (req.method === "POST") {
      const tam = Number(req.headers.get("content-length") || 0);
      if (tam > 3_000_000) return json({ ok: false, erro: "Pedido grande demais." }, 413);
      corpo = await req.json().catch(() => null);
      if (!corpo || typeof corpo !== "object") return json({ ok: false, erro: "Pedido inválido." }, 400);
    } else if (req.method !== "GET") {
      return json({ ok: false, erro: "Pedido inválido." }, 405);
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
      const token = abrirSessao(sql, u, true, agora);
      return json({ ok: true, erro: "", token, recuperacao: codigo, usuario: String(corpo.usuario).trim(), personagens: [] });
    }

    if (rota === "/conta/entrar" || rota === "/conta/recuperar") {
      if (excedeu(this.taxa, "entrar", ip, agora)) return devagar();
      const erroU = conferirUsuario(corpo.usuario);
      if (erroU) return json({ ok: false, erro: erroU }, 400);
      const u = chaveUsuario(corpo.usuario);
      const c = um(sql, "SELECT * FROM contas WHERE usuario = ?", u);
      if (!c) return json({ ok: false, erro: "Usuário ou senha não confere." }, 401);
      if (Number(c.bloqueio) > agora) return json({ ok: false, erro: "Muitas tentativas. Espere 15 minutos." }, 429);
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
        const falhas = Number(c.falhas) + 1;
        const bloqueio = falhas >= FALHAS_MAX ? agora + BLOQUEIO_MS : 0;
        sql.exec("UPDATE contas SET falhas = ?, bloqueio = ? WHERE usuario = ?", falhas >= FALHAS_MAX ? 0 : falhas, bloqueio, u);
        return json({ ok: false, erro: bloqueio ? "Muitas tentativas. Espere 15 minutos." : "Usuário ou senha não confere." }, 401);
      }
      if (rota === "/conta/recuperar") {
        const salServidor = salNovo();
        sql.exec(
          "UPDATE contas SET sal_cliente = ?, sal_servidor = ?, resumo = ?, falhas = 0, bloqueio = 0 WHERE usuario = ?",
          String(corpo.sal), salServidor, await resumir(salServidor, String(corpo.resumo)), u,
        );
      } else {
        sql.exec("UPDATE contas SET falhas = 0, bloqueio = 0 WHERE usuario = ?", u);
      }
      const token = abrirSessao(sql, u, corpo.lembrar !== false, agora);
      const bau = um(sql, "SELECT revisao FROM baus WHERE usuario = ?", u);
      return json({
        ok: true, erro: "", token, usuario: c.exibicao, personagens: resumoPersonagens(sql, u), revisao_casa: bau ? Number(bau.revisao) : 0,
      });
    }

    const s = sessaoDe(sql, req, agora);
    if (!s) return json({ ok: false, erro: "Entre de novo na conta." }, 401);
    const u = s.usuario;

    if (rota === "/conta/sair") {
      sql.exec("DELETE FROM sessoes WHERE token = ?", s.token);
      sql.exec("UPDATE personagens SET jogando = '', jogando_ate = 0 WHERE usuario = ? AND jogando = ?", u, s.token);
      return json({ ok: true, erro: "" });
    }

    if (rota === "/conta/senha") {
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
      return json({ ok: true, erro: "" });
    }

    const vaga = Number(corpo.vaga);
    if (!Number.isInteger(vaga) || vaga < 1 || vaga > 4) return json({ ok: false, erro: "Vaga inválida." }, 400);
    const row = um(sql, "SELECT * FROM personagens WHERE usuario = ? AND vaga = ?", u, vaga);

    if (rota === "/conta/preparar") {
      if (travado(row, s.token, agora)) return json({ ok: false, erro: "Este personagem está aberto em outro computador." }, 409);
      const ate = agora + TRAVA_MS;
      if (row) sql.exec("UPDATE personagens SET jogando = ?, jogando_ate = ? WHERE usuario = ? AND vaga = ?", s.token, ate, u, vaga);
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

    if (rota === "/conta/pulso") {
      if (!row) return json({ ok: true, erro: "", revisao: 0 });
      if (travado(row, s.token, agora)) return json({ ok: false, erro: "Este personagem está aberto em outro computador." }, 409);
      sql.exec("UPDATE personagens SET jogando = ?, jogando_ate = ? WHERE usuario = ? AND vaga = ?", s.token, agora + TRAVA_MS, u, vaga);
      return json({ ok: true, erro: "", revisao: Number(row.revisao) });
    }

    if (rota === "/conta/soltar") {
      if (row && row.jogando === s.token) sql.exec("UPDATE personagens SET jogando = '', jogando_ate = 0 WHERE usuario = ? AND vaga = ?", u, vaga);
      return json({ ok: true, erro: "" });
    }

    if (rota === "/conta/apagar") {
      if (excedeu(this.taxa, "guardar", ip, agora)) return devagar();
      if (travado(row, s.token, agora)) return json({ ok: false, erro: "Este personagem está aberto em outro computador." }, 409);
      if (row && row.nome_chave) sql.exec("DELETE FROM nomes WHERE nome_chave = ? AND usuario = ?", row.nome_chave, u);
      sql.exec("DELETE FROM personagens WHERE usuario = ? AND vaga = ?", u, vaga);
      return json({ ok: true, erro: "" });
    }

    if (rota === "/conta/guardar") {
      if (excedeu(this.taxa, "guardar", ip, agora)) return devagar();
      if (travado(row, s.token, agora)) return json({ ok: false, erro: "Este personagem está aberto em outro computador." }, 409);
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
      if (dono && (dono.usuario !== u || Number(dono.vaga) !== vaga)) return json({ ok: false, erro: "Esse nome já está em uso." }, 409);
      const cfg = campo(corpo.cfg);
      const mapa = campo(corpo.mapa);
      const casa = campo(corpo.casa);
      if (cfg === null || mapa === null || casa === null) return json({ ok: false, erro: "Arquivo do personagem inválido." }, 400);
      const classe = String(corpo.classe || "").slice(0, 24);
      const vocacao = String(corpo.vocacao || "").slice(0, 24);
      const nivel = Math.max(1, Math.min(100000, Math.floor(Number(corpo.nivel) || 1)));
      if (row && row.cfg) {
        sql.exec("INSERT INTO copias (usuario, vaga, revisao, quando, cfg, mapa) VALUES (?, ?, ?, ?, ?, ?)", u, vaga, atual, agora, row.cfg, row.mapa || "");
        const velhas = linhas(sql, "SELECT id FROM copias WHERE usuario = ? AND vaga = ? ORDER BY id DESC", u, vaga);
        for (const c of velhas.slice(3)) sql.exec("DELETE FROM copias WHERE id = ?", c.id);
      }
      if (row && row.nome_chave && row.nome_chave !== ch) sql.exec("DELETE FROM nomes WHERE nome_chave = ? AND usuario = ?", row.nome_chave, u);
      if (!dono) sql.exec("INSERT INTO nomes (nome_chave, usuario, vaga) VALUES (?, ?, ?)", ch, u, vaga);
      const nova = atual + 1;
      sql.exec(
        `INSERT INTO personagens (usuario, vaga, nome, nome_chave, classe, vocacao, nivel, revisao, jogando, jogando_ate, cfg, mapa, atualizado)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
         ON CONFLICT (usuario, vaga) DO UPDATE SET
           nome = excluded.nome, nome_chave = excluded.nome_chave, classe = excluded.classe, vocacao = excluded.vocacao,
           nivel = excluded.nivel, revisao = excluded.revisao, jogando = excluded.jogando, jogando_ate = excluded.jogando_ate,
           cfg = excluded.cfg, mapa = excluded.mapa, atualizado = excluded.atualizado`,
        u, vaga, nome, ch, classe, vocacao, nivel, nova, s.token, agora + TRAVA_MS, cfg, mapa, agora,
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
          await gravarRecorde(sql, String(r.categoria || ""), nome, ch, u, classe, vocacao, Math.floor(Number(r.valor) || 0), nivel, agora);
        }
      }
      return json({ ok: true, erro: "", revisao: nova, revisao_casa: revisaoCasa, casa: casaPedida === casaAtual ? "" : casaFora });
    }

    return json({ ok: false, erro: "Rota desconhecida." }, 404);
  }
}

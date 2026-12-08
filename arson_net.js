'use strict';
// ============================================================
//  ARSON (Godot) — rede pelo navegador com PeerJS.
//  Mesma ideia do Arson antigo: o primeiro jogador assume o ID fixo
//  do anfitrião; os outros se conectam nele. Se o anfitrião sair,
//  outro jogador assume sozinho.
//
//  O Godot só chama:
//    ArsonNet.start(nome)        -> começa a conectar
//    ArsonNet.setMe(json)        -> estado do meu personagem (~10x/s)
//    ArsonNet.poll()             -> JSON {status, host, ready, me, players}
//    ArsonNet.say(texto)         -> mensagem de chat
// ============================================================
(function () {
  // ---- atualização automática: a página sabe a própria versão (arson_net.js?v=xxxx) e
  // confere version.json a cada minuto. O Godot vê updateReady() e recarrega salvando tudo.
  const BUILD = (() => { try { return new URL(document.currentScript.src).searchParams.get('v') || ''; } catch (e) { return ''; } })();
  let NEW_BUILD = '';
  function jaTentou() {
    try { const [v, t] = (sessionStorage.getItem('arson-tentou') || ':0').split(':'); return v === NEW_BUILD && Date.now() - Number(t) < 300000; } catch (e) { return false; }
  }
  function recarregar() {
    try { sessionStorage.setItem('arson-tentou', NEW_BUILD + ':' + Date.now()); } catch (e) { }
    const u = new URL(location.href);
    u.searchParams.set('v', NEW_BUILD);
    location.replace(u.toString());
  }
  function checkVersion() {
    if (!BUILD) return;
    fetch('version.json?t=' + Date.now(), { cache: 'no-store' }).then(r => r.ok ? r.json() : null).then(j => {
      if (j && j.v && j.v !== BUILD) {
        NEW_BUILD = j.v;
        // ainda não entrou no mundo: recarrega já (na tela inicial do jogo, volta para ela)
        if ((!window.ArsonNet || !window.ArsonNet.emJogo()) && !jaTentou()) {
          try { if (document.body.classList.contains('jogando')) sessionStorage.setItem('arson-resume', '0'); } catch (e) { }
          recarregar();
        }
      }
    }).catch(() => { });
  }
  setInterval(checkVersion, 60000);
  setTimeout(checkVersion, 15000);
  const SALA = (new URLSearchParams(location.search).get('sala') || '').replace(/[^a-z0-9-]/gi, '').slice(0, 24);
  const BASE_ID = 'arson-godot-taverna-v1-q9w4z' + (SALA ? '-' + SALA : '');
  // Mundo reserva: se o dono da sala principal não deixa entrar (app em segundo plano, aba
  // travada, rede dele fechada), depois de algumas tentativas o jogo usa a sala reserva em vez
  // de ficar offline. Se a reserva também falhar, volta para a principal.
  const FALHAS_ATE_RESERVA = 6;
  let HOST_ID = BASE_ID, falhasEntrada = 0;
  function falhouEntrar() {
    if (++falhasEntrada < FALHAS_ATE_RESERVA) return;
    falhasEntrada = 0;
    HOST_ID = HOST_ID === BASE_ID ? BASE_ID + '-reserva' : BASE_ID;
  }
  const naReserva = () => HOST_ID !== BASE_ID;
  const MAX_PLAYERS = 20;
  const STUN = [{ urls: 'stun:stun.l.google.com:19302' }, { urls: 'stun:stun1.l.google.com:19302' }, { urls: 'stun:global.stun.twilio.com:3478' }];
  // openrelay.metered.ca e freestun.net estão fora do ar. Incluir esse TURN faz o
  // anfitrião (e o celular) esperar um servidor morto e a oferta não completa.
  // Sem credencial nova, só STUN. Um nível só: o valor salvo antigo (1 ou 2) não pode
  // cair em "só retransmissão".
  // servidor de sinalização próprio (Cloudflare Worker); só apresenta os jogadores, os dados vão direto
  const SINAL = { host: 'arson-sinal.arson-rpg.workers.dev', port: 443, secure: true, path: '/', key: 'peerjs' };
  // identificador da instalação (o Godot informa): vai no fim do token para o servidor conferir banimentos
  let INST = '';
  // sorteio criptográfico: o token é o que impede outro de tomar o seu id no servidor de salas
  const sorteio = n => Array.from(crypto.getRandomValues(new Uint8Array(n)), x => 'abcdefghijklmnopqrstuvwxyz0123456789'[x % 36]).join('');
  const tok = () => sorteio(16) + INST;
  const ICE = [
    { nome: 'conexão direta', cfg: { iceServers: STUN } },
  ];
  const CDNS = ['https://cdn.jsdelivr.net/npm/peerjs@1.5.4/dist/peerjs.min.js', 'https://unpkg.com/peerjs@1.5.4/dist/peerjs.min.js', 'https://cdnjs.cloudflare.com/ajax/libs/peerjs/1.5.4/peerjs.min.js'];

  const uid = sorteio(8);
  const S = {
    peer: null, isHost: false, ready: false, running: false, gen: 0, timer: 0,
    conns: new Map(), hostConn: null, lastRx: 0, fails: 0, backoff: 0, level: 0, attempt: 0, cdn: 0,
    status: 'desconectado', me: null, name: 'Viajante', players: {}, chat: [], lastSend: 0,
    world: null, worldIn: null, events: [], inbox: [],
  };
  try { S.level = Math.min(ICE.length - 1, Math.max(0, Number(localStorage.getItem('arson-g-net-level')) || 0)); } catch (e) { }

  const diag = m => { S.status = m; console.debug('[arson-net]', m); };
  const now = () => performance.now();

  function loadLib() {
    if (S.cdn >= CDNS.length) S.cdn = 0;
    const url = CDNS[S.cdn++];
    diag('Baixando biblioteca de rede…');
    const s = document.createElement('script');
    s.src = url;
    s.onload = () => loop();
    s.onerror = () => retry('Não consegui baixar a biblioteca de rede.');
    document.head.appendChild(s);
  }
  function loop() {
    if (!S.running) return;
    if (typeof Peer === 'undefined') { loadLib(); return; }
    tryHost();
  }
  function kill() { try { if (S.peer) S.peer.destroy(); } catch (e) { } S.peer = null; S.hostConn = null; S.conns.clear(); }
  function retry(why, fast) {
    if (!S.running) return;
    S.ready = false; S.isHost = false;
    const gen = ++S.gen;
    kill();
    S.backoff = fast ? 1.2 : Math.min(15, S.backoff ? S.backoff * 2 : 2);
    // o servidor do jogo está assumindo o mundo: espera ele pegar o lugar de anfitrião e entra nele
    if (now() < (S.passagemAte || 0)) S.backoff = Math.max(S.backoff, ESPERA_PASSAGEM);
    diag(why + ' Tentando de novo…');
    clearTimeout(S.timer);
    S.timer = setTimeout(() => { if (gen === S.gen) loop(); }, S.backoff * 1000 + Math.random() * 800);
  }
  function escalate() {
    S.fails++;
    if (S.fails >= 2 && S.level < ICE.length - 1) { S.level++; S.fails = 0; }
    else if (S.fails >= 3) { S.level = 0; S.fails = 0; }
  }

  function tryHost() {
    const gen = ++S.gen;
    kill();
    S.attempt++;
    diag('Procurando o mundo…');
    let p;
    try { p = new Peer(HOST_ID, { debug: 0, ...SINAL, token: tok(), config: ICE[Math.min(S.level, ICE.length - 1)].cfg }); } catch (e) { retry('Erro ao iniciar a rede.'); return; }
    S.peer = p;
    let decided = false;
    const to = setTimeout(() => { if (gen === S.gen && !decided) { decided = true; retry('O servidor de salas não respondeu.'); } }, 12000);
    p.on('open', () => { if (gen !== S.gen) return; decided = true; clearTimeout(to); becomeHost(); });
    p.on('connection', c => { if (gen === S.gen) accept(c); });
    p.on('disconnected', () => { if (gen === S.gen && S.isHost && !p.destroyed) setTimeout(() => { try { p.reconnect(); } catch (e) { } }, 1500); });
    p.on('error', e => {
      if (gen !== S.gen) return;
      if (decided && S.isHost && e.type === 'unavailable-id') retry('Outro jogador assumiu o mundo; juntando.', true);
      else if (!decided && e.type === 'unavailable-id') { decided = true; clearTimeout(to); join(); }
      else if (!decided) { decided = true; clearTimeout(to); retry('Falha no servidor de salas (' + e.type + ').'); }
    });
  }

  // Servidor dedicado: quando ele liga e alguém já hospeda, ele entra como convidado e manda 'srv'.
  // O anfitrião avisa todos e solta o mundo; o servidor assume e todos se reconectam nele.
  const ESPERA_PASSAGEM = 4;
  function passarAoServidor() {
    if (!S.isHost) return;
    S.passagemAte = now() + 8000;
    for (const o of S.conns.values()) if (o.c.open) { try { o.c.send({ t: 'srv' }); } catch (err) { } }
    const gen = S.gen;
    setTimeout(() => { if (gen === S.gen) retry('O servidor do jogo chegou; passando o mundo para ele.', true); }, 300);
  }

  function becomeHost() {
    S.isHost = true; S.ready = true; S.fails = 0; S.backoff = 0;
    S.players = {};
    falhasEntrada = 0;
    diag(naReserva() ? 'Online — mundo reserva, você hospeda.' : 'Online — você está hospedando o mundo.');
  }

  function accept(c) {
    c.on('open', () => {
      if (S.conns.size >= MAX_PLAYERS) { setTimeout(() => c.close(), 200); return; }
      S.conns.set(c.peer, { c, uid: null });
    });
    c.on('data', d => {
      const e = S.conns.get(c.peer);
      if (!e || !d || typeof d !== 'object') return;
      if (d.t === 'st' && d.s && typeof d.s === 'object') {
        e.uid = String(d.uid || '').slice(0, 16);
        const s = clean(d.s);
        if (s) {
          s.seen = now(); S.players[e.uid] = s;
          // repassa na hora aos outros (sem esperar o próximo envio do mundo): menos atraso entre jogadores
          const m1 = { t: 'p1', u: e.uid, s };
          for (const o of S.conns.values()) if (o !== e && o.uid && o.c.open) { try { o.c.send(m1); } catch (err) { } }
        }
      } else if (d.t === 'srv') {
        passarAoServidor();
      } else if (d.t === 'say' && e.uid) {
        relaySay(e.uid, d.text);
      } else if (d.t === 'ev' && e.uid && d.e && typeof d.e === 'object') {
        if (S.inbox.length < 200) S.inbox.push({ from: e.uid, e: d.e });
      }
    });
    const gone = () => {
      const e = S.conns.get(c.peer);
      if (e && e.uid) delete S.players[e.uid];
      S.conns.delete(c.peer);
    };
    c.on('close', gone);
    c.on('error', gone);
  }

  function join() {
    const gen = ++S.gen;
    kill();
    diag('Mundo encontrado. Entrando (' + ICE[S.level].nome + ')…');
    let p;
    try { p = new Peer(undefined, { debug: 0, ...SINAL, token: tok(), config: ICE[S.level].cfg }); } catch (e) { retry('Erro ao iniciar a rede.'); return; }
    S.peer = p;
    p.on('open', () => {
      if (gen !== S.gen) return;
      const c = p.connect(HOST_ID, { reliable: true, serialization: 'json' });
      S.hostConn = c;
      const to = setTimeout(() => {
        if (gen !== S.gen || c.open) return;
        escalate();
        falhouEntrar();
        retry('A conexão com o anfitrião demorou demais.');
      }, 10000);
      c.on('open', () => {
        if (gen !== S.gen) return;
        clearTimeout(to);
        S.isHost = false; S.ready = true; S.fails = 0; S.backoff = 0; S.lastRx = now();
        try { localStorage.setItem('arson-g-net-level', String(S.level)); } catch (e) { }
        falhasEntrada = 0;
        diag(naReserva() ? 'Online — conectado ao mundo reserva.' : 'Online — conectado ao mundo.');
      });
      c.on('data', d => {
        if (gen !== S.gen || !d) return;
        S.lastRx = now();
        if (d.t === 'w' && d.p) { S.players = d.p; if (d.m) S.worldIn = d.m; }
        else if (d.t === 'p1' && d.u && d.s && typeof d.s === 'object' && d.u !== uid) S.players[String(d.u).slice(0, 16)] = d.s;
        else if (d.t === 'say') pushChat(d.n, d.text);
        else if (d.t === 'ev2' && d.e && S.events.length < 200) S.events.push(d.e);
        else if (d.t === 'srv') S.passagemAte = now() + 8000;
      });
      c.on('close', () => { if (gen === S.gen) retry('O anfitrião saiu.', true); });
      c.on('error', () => { if (gen !== S.gen) return; if (!S.ready) falhouEntrar(); retry('Conexão com o anfitrião perdida.', true); });
    });
    p.on('error', e => {
      if (gen !== S.gen) return;
      if (e.type === 'peer-unavailable') retry('O anfitrião saiu; assumindo o mundo…', true);
      else { if (!S.ready) falhouEntrar(); retry('Falha na conexão (' + e.type + ').'); }
    });
  }

  // Ninguém fica separado: quem está no mundo reserva (porque não conseguiu entrar no principal)
  // continua tentando o principal sem sair de onde está e, quando consegue, vai para lá.
  let sonda = null;
  function sondar() {
    if (!S.running || !S.ready || !naReserva() || sonda) return;
    let p;
    try { p = new Peer(undefined, { debug: 0, ...SINAL, token: tok(), config: ICE[Math.min(S.level, ICE.length - 1)].cfg }); } catch (e) { return; }
    sonda = p;
    let t = 0;
    const fim = () => { clearTimeout(t); if (sonda === p) sonda = null; try { p.destroy(); } catch (e) { } };
    const voltar = porque => { fim(); if (!S.running || !naReserva()) return; HOST_ID = BASE_ID; falhasEntrada = 0; retry(porque, true); };
    t = setTimeout(fim, 10000);
    p.on('open', () => {
      const c = p.connect(BASE_ID, { reliable: true, serialization: 'json' });
      c.on('open', () => voltar('Achei os outros jogadores, juntando todos.'));
    });
    p.on('error', e => {
      // principal vazio e eu sozinho na reserva: volto para lá, onde quem chegar me encontra
      if (e.type === 'peer-unavailable' && S.isHost && S.conns.size === 0) voltar('Voltando ao mundo principal.');
      else fim();
    });
  }
  setInterval(sondar, 25000);

  // só aceita campos conhecidos, com tamanho limitado
  function clean(s) {
    if (!isFinite(s.x) || !isFinite(s.y)) return null;
    const eq = {};
    if (s.eq && typeof s.eq === 'object') for (const k of Object.keys(s.eq).slice(0, 12)) eq[String(k).slice(0, 3)] = String(s.eq[k]).slice(0, 40);
    return {
      x: Math.max(-20000, Math.min(20000, +s.x)), y: Math.max(-20000, Math.min(20000, +s.y)),
      vx: isFinite(s.vx) ? Math.max(-600, Math.min(600, +s.vx)) : 0, vy: isFinite(s.vy) ? Math.max(-600, Math.min(600, +s.vy)) : 0,
      f: String(s.f || 'S').slice(0, 2), a: String(s.a || 'idle').slice(0, 8), n: String(s.n || 'Viajante').slice(0, 16), eq,
      sh: Array.isArray(s.sh) ? s.sh.slice(0, 2).map(x => String(x).replace(/[^a-z]/g, '').slice(0, 9)) : [], shf: isFinite(s.shf) ? Math.max(0, Math.min(1, +s.shf)) : 0,
      d: s.d ? 1 : 0, k: Math.max(0, Math.min(60, s.k | 0)), sf: s.sf ? 1 : 0, l: Math.max(1, Math.min(9999, s.l | 0)), c: String(s.c || '').replace(/[^a-z]/g, '').slice(0, 8), hp: Math.max(0, Math.min(100, s.hp | 0)),
      mp: Math.max(0, Math.min(100, s.mp | 0)),
      pt: String(s.pt || '').replace(/[^A-Za-z0-9_-]/g, '').slice(0, 24),
      sm: Array.isArray(s.sm) ? s.sm.slice(0, 2).filter(a => Array.isArray(a) && a.length === 6).map(a => [a[0] | 0, a[1] | 0, String(a[2]).replace(/[^a-z]/g, '').slice(0, 9), a[3] ? 1 : 0, String(a[4]).slice(0, 2), String(a[5]).replace(/[^a-z]/g, '').slice(0, 8)]) : [],
    };
  }

  function pushChat(n, text) {
    S.chat.push({ n: String(n || '?').slice(0, 16), text: String(text || '').slice(0, 120) });
    if (S.chat.length > 30) S.chat.shift();
  }
  function relaySay(fromUid, text) {
    const p = fromUid === uid ? S.me : S.players[fromUid];
    const n = p ? p.n : '?';
    pushChat(n, text);
    for (const e of S.conns.values()) if (e.c.open) e.c.send({ t: 'say', n, text: String(text || '').slice(0, 120) });
  }

  // anfitrião: envia o mundo 10x por segundo e limpa quem sumiu
  function tique() {
    if (!S.running) return;
    // sou anfitrião mas o meu jogo parou: os monstros congelariam para todos. Solto o mundo
    // (outro jogador assume) e volto como convidado quando o jogo andar de novo.
    if (S.isHost && S.ready && S.conns.size > 0 && S.vivo && now() - S.vivo > 4000) {
      S.parado = true; S.ready = false; S.isHost = false; ++S.gen; clearTimeout(S.timer); kill();
      diag('Jogo em segundo plano: outro jogador assume o mundo.');
      return;
    }
    if (S.isHost && S.ready) {
      const t = now();
      for (const k of Object.keys(S.players)) if (k !== uid && t - (S.players[k].seen || 0) > 6000) delete S.players[k];
      if (S.me) S.players[uid] = Object.assign({}, S.me, { seen: t });
      let msg = { t: 'w', p: S.players, m: S.world };
      // a biblioteca recusa mensagem de 16300 bytes ou mais e derruba o jogador
      if (new TextEncoder().encode(JSON.stringify(msg)).length >= 16000) msg = { t: 'w', p: S.players, m: null };
      for (const e of S.conns.values()) if (e.uid && e.c.open) { try { e.c.send(msg); } catch (err) { } }
    } else if (S.ready && now() - S.lastRx > 15000) {
      retry('O anfitrião parou de responder.', true);
    }
  }
  // o relógio vem de um trabalhador à parte: numa aba em segundo plano o navegador atrasa os
  // temporizadores da página (até 1 por minuto) e o anfitrião parava de responder
  let relogio = null;
  try {
    relogio = new Worker(URL.createObjectURL(new Blob(['setInterval(() => postMessage(0), 100);'], { type: 'text/javascript' })));
    relogio.onmessage = tique;
  } catch (e) { setInterval(tique, 100); }

  // fechar a página libera a sala na hora, para outro jogador assumir
  window.addEventListener('pagehide', () => { if (S.running) kill(); });
  window.addEventListener('pageshow', e => { if (e.persisted && S.running) retry('Voltando ao jogo.', true); });

  window.ArsonNet = {
    emJogo() { return S.running; },
    start(name) {
      if (S.running) return;
      S.name = String(name || 'Viajante').slice(0, 16);
      S.running = true;
      loop();
    },
    setMe(json) {
      let s;
      try { s = clean(JSON.parse(json)); } catch (e) { return; }
      if (!s) return;
      S.me = s;
      if (!S.isHost && S.ready && S.hostConn && S.hostConn.open) {
        try { S.hostConn.send({ t: 'st', uid, s }); } catch (e) { }
      } else if (S.isHost && S.ready) {
        const m1 = { t: 'p1', u: uid, s };
        for (const o of S.conns.values()) if (o.uid && o.c.open) { try { o.c.send(m1); } catch (err) { } }
      }
    },
    say(text) {
      text = String(text || '').trim().slice(0, 120);
      if (!text || !S.ready) return;
      if (S.isHost) relaySay(uid, text);
      else if (S.hostConn && S.hostConn.open) { S.hostConn.send({ t: 'say', text }); }
    },
    poll() {
      S.vivo = now();
      if (S.parado) { S.parado = false; setTimeout(() => retry('Voltando ao jogo.', true), 1500); }
      const others = {};
      for (const k of Object.keys(S.players)) if (k !== uid) others[k] = S.players[k];
      const chat = S.chat; S.chat = [];
      const events = S.events; S.events = [];
      const inbox = S.inbox; S.inbox = [];
      const world = S.isHost ? null : S.worldIn; S.worldIn = null;
      return JSON.stringify({ status: S.status, host: S.isHost, ready: S.ready, uid, players: others, chat, events, inbox, world });
    },
    // anfitrião: estado dos monstros (vai junto com os jogadores, 10x/s)
    setWorld(json) {
      if (!S.isHost) return;
      try { S.world = JSON.parse(json); } catch (e) { }
    },
    // qualquer um -> anfitrião (no anfitrião, cai na própria caixa de entrada)
    send(json) {
      let e; try { e = JSON.parse(json); } catch (er) { return; }
      if (!S.ready) return;
      if (S.isHost) { S.inbox.push({ from: uid, e }); return; }
      if (S.hostConn && S.hostConn.open) { try { S.hostConn.send({ t: 'ev', e }); } catch (er) { } }
    },
    // anfitrião -> um jogador
    sendTo(to, json) {
      let e; try { e = JSON.parse(json); } catch (er) { return; }
      if (!S.isHost) return;
      if (to === uid) { S.events.push(e); return; }
      for (const c of S.conns.values()) if (c.uid === to && c.c.open) { try { c.c.send({ t: 'ev2', e }); } catch (er) { } }
    },
    // ?nome=Fulano no endereço tem prioridade (atalho e testes automáticos)
    setInst(i) { INST = String(i || '').replace(/[^0-9a-f]/g, '').slice(0, 32); },
    savedName() {
      const q = (new URLSearchParams(location.search).get('nome') || '').replace(/[^\p{L}\p{N} _-]/gu, '').trim().slice(0, 16);
      if (q) return q;
      try { return localStorage.getItem('arson-g-nome') || ''; } catch (e) { return ''; }
    },
    build() { return BUILD; },
    updateReady() { return NEW_BUILD !== '' && !jaTentou(); },
    // recarrega para a versão nova e, na volta, entra direto no personagem (pula a tela inicial)
    reloadForUpdate(slot) { try { sessionStorage.setItem('arson-resume', String(slot || 1)); } catch (e) { } recarregar(); },
    takeResume() { try { const r = Number(sessionStorage.getItem('arson-resume') || 0); sessionStorage.removeItem('arson-resume'); return r; } catch (e) { return 0; } },
    saveName(n) { try { localStorage.setItem('arson-g-nome', String(n).slice(0, 16)); } catch (e) { } },
  };
})();

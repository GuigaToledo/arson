// Servidor de sinalização do Arson, compatível com o protocolo do PeerJS (peerjs-server):
//   GET  /peerjs/id                      -> um id aleatório (o navegador pede quando não escolhe um)
//   WS   /peerjs?key=&id=&token=         -> registra o id; manda {type:"OPEN"}
//   mensagens OFFER/ANSWER/CANDIDATE/LEAVE com {dst, payload} são repassadas ao destino com {src}
// Os dados do jogo NÃO passam por aqui (vão direto por WebRTC); isto só ajuda a se encontrarem.
// Um único Durable Object guarda todos os ids conectados.

const CORS = {
  "access-control-allow-origin": "*",
  "access-control-allow-methods": "GET, OPTIONS",
  "access-control-allow-headers": "*",
};

const ORIGENS = ["https://guigatoledo.github.io", "http://localhost", "http://127.0.0.1"];
const MAX_MSG = 64 * 1024;
const MAX_POR_IP = 20;
const ID_OK = /^[A-Za-z0-9_-]{1,64}$/;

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
    return env.SALA.get(env.SALA.idFromName("global-sam"), { locationHint: "sam" }).fetch(req);
  },
};

const ALFABETO = "abcdefghijklmnopqrstuvwxyz0123456789";
function idAleatorio() {
  const b = crypto.getRandomValues(new Uint8Array(16));
  return Array.from(b, (x) => ALFABETO[x % ALFABETO.length]).join("");
}

export class Sala {
  constructor(state) {
    this.state = state;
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
    if (url.pathname.endsWith("/id")) {
      return new Response(idAleatorio(), { headers: { ...CORS, "content-type": "text/html" } });
    }
    if (req.headers.get("Upgrade") !== "websocket") {
      return new Response("peerjs", { headers: CORS });
    }
    const id = url.searchParams.get("id");
    const token = url.searchParams.get("token");
    const par = new WebSocketPair();
    const [cli, srv] = Object.values(par);
    this.state.acceptWebSocket(srv);
    const ip = req.headers.get("CF-Connecting-IP") || "?";
    const deste_ip = this.state.getWebSockets().filter((w) => (w.deserializeAttachment() || {}).ip === ip).length;
    if (!id || !token || !ID_OK.test(id) || !ID_OK.test(token) || deste_ip >= MAX_POR_IP) {
      srv.send(JSON.stringify({ type: "ERROR", payload: { msg: "No id or token supplied" } }));
      srv.close(1008, "bad");
    } else {
      const velho = this.achar(id);
      // conexão velha que sumiu sem fechar (queda de rede): quem não dá sinal há 20 s perde o id
      const va = velho ? velho.deserializeAttachment() : null;
      const vivo = va && Date.now() - (va.t || 0) < 20000;
      if (velho && va.token !== token && vivo) {
        srv.send(JSON.stringify({ type: "ID-TAKEN", payload: { msg: "ID is taken" } }));
        srv.close(1008, "taken");
      } else {
        if (velho) { try { velho.close(1000, "replaced"); } catch (e) {} }
        srv.serializeAttachment({ id, token, ip, t: Date.now() });
        srv.send(JSON.stringify({ type: "OPEN" }));
      }
    }
    return new Response(null, { status: 101, webSocket: cli });
  }

  webSocketMessage(ws, msg) {
    const a = ws.deserializeAttachment();
    if (!a) return;
    a.t = Date.now();
    ws.serializeAttachment(a);
    if ((typeof msg === "string" ? msg.length : msg.byteLength) > MAX_MSG) { ws.close(1009, "grande"); return; }
    let m;
    try { m = JSON.parse(typeof msg === "string" ? msg : new TextDecoder().decode(msg)); } catch (e) { return; }
    if (!m || m.type === "HEARTBEAT") return;
    if (["OFFER", "ANSWER", "CANDIDATE", "LEAVE", "EXPIRE"].includes(m.type) && m.dst) {
      const alvo = this.achar(m.dst);
      if (alvo) {
        m.src = a.id;
        try { alvo.send(JSON.stringify(m)); } catch (e) {}
      } else if (m.type !== "LEAVE" && m.type !== "EXPIRE") {
        ws.send(JSON.stringify({ type: "EXPIRE", src: m.dst }));
      }
    }
  }

  webSocketClose(ws) {
    try { ws.close(); } catch (e) {}
  }
  webSocketError(ws) {
    try { ws.close(); } catch (e) {}
  }
}

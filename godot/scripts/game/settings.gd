class_name Settings
extends RefCounted
## Configurações do jogador (salvas separadas do progresso): automação, zoom e resolução.

const PATH := "user://arson_config.cfg"

## Automação (menu → Automação). Porcentagens de 5 a 95.
static var auto := {
	"alvo": false, "ataque": false, "perseguir": false,
	"sabio": true,
	"cura": false, "cura_pct": 60,
	"pocao_vida": false, "pocao_vida_pct": 35,
	"pocao_mana": false, "pocao_mana_pct": 25,
	"infinitas": false,
	"summon_agressivo": true,
	"summon_auto": true,
	"escudo_auto": true,
	"so_meu_nivel": false,
	"modo60": false,
	"clarao_impacto": true,
	"treino": false, "treino_id": "luz:1",
}
## Tecla Insert: o que estava ligado antes de pausar ({} = não está pausado). O arquivo guarda sempre o de antes da pausa.
static var pausa := {}
const AUTOMATICOS := ["alvo", "ataque", "perseguir", "sabio", "cura", "pocao_vida", "pocao_mana", "summon_agressivo", "summon_auto", "escudo_auto", "treino"]


## O que faz o Grande Sábio lutar e cuidar do personagem.
const LUTA := ["alvo", "ataque", "cura", "pocao_vida", "pocao_mana"]


## Desliga todas as automações de uma vez, ou religa as que estavam ligadas. Devolve se ficou pausado.
## Com a luta toda desligada (personagem novo) não há o que pausar: liga a luta.
static func alternar_pausa() -> bool:
	if pausa.is_empty() and LUTA.any(func(k): return auto[k]):
		for k in AUTOMATICOS:
			pausa[k] = bool(auto[k])
			auto[k] = false
		return true
	for k in pausa:
		auto[k] = pausa[k] or auto[k]
	pausa = {}
	if not LUTA.any(func(k): return auto[k]):
		for k in LUTA:
			auto[k] = true
	save()
	return false


static var zoom := 1.9
## Tamanho do chat da tela (arrastando a borda).
static var chat := Vector2(190, 66)
## Painel de DPS e cura acima do chat.
static var medidor_aberto := false
## Painel das missões recolhido (sobra só o botão).
static var missoes_fechadas := false
## O filme da abertura já passou inteiro uma vez neste computador.
static var abertura_vista := false
## 0 = automática; 1 (mais leve) a 10 (resolução total e todos os efeitos).
static var quality := 0
## Nível em uso agora (na automática, muda sozinho conforme o desempenho).
static var level_now := 10

## Fração da resolução da tela usada em cada nível (1 a 10).
const LEVELS := [0.0, 0.4, 0.45, 0.5, 0.55, 0.62, 0.7, 0.78, 0.86, 0.93, 1.0]
const LEVEL_NAMES := ["Automática", "1 · mínima", "2 · muito leve", "3 · leve", "4 · econômica", "5 · média", "6 · boa", "7 · alta", "8 · muito alta", "9 · ultra", "10 · máxima"]


## "Modo 60 fps" (menu → Gráficos): batalha com menos efeitos e resolução menor, para o celular
## chegar perto de 60 quadros por segundo.
static func modo60() -> bool:
	return bool(auto["modo60"])


## Clarão rápido quando uma magia acerta (só visual). Padrão ligado; pode desligar no menu.
static func clarao_impacto() -> bool:
	return bool(auto.get("clarao_impacto", true))


## Os 10 níveis para os sistemas antigos, que pensavam em 6 (faixas de luzes, pós-processamento, redesenho).
## O clima usa o nível de 1 a 10 direto (ver WeatherFx).
static func legado() -> int:
	return [1, 1, 1, 2, 2, 3, 4, 4, 5, 6, 6][clampi(level_now, 0, 10)]
const ZOOM_MIN := 0.55
const ZOOM_MAX := 3.0

static var _loaded := false


static func load_all() -> void:
	if _loaded:
		return
	_loaded = true
	_ler()
	_lido = _agora()


static func _ler() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK or not c.has_section("config"):      # arquivo cortado no meio (o jogo fechou enquanto gravava): vale a cópia
		if c.load(PATH + ".copia") != OK:
			return
	_por(c.get_value("config", "auto", {}))
	var de_cada = c.get_value("config", "autos", {})
	_autos = de_cada if de_cada is Dictionary else {}
	zoom = clampf(float(c.get_value("config", "zoom", zoom)), ZOOM_MIN, ZOOM_MAX)
	quality = clampi(int(c.get_value("config", "qualidade", 0)), 0, 10)
	if int(c.get_value("config", "qualidade_v", 1)) < 2:  # salvo na escala antiga de 6 níveis: converte para a de 10
		quality = [0, 2, 4, 6, 7, 9, 10][clampi(quality, 0, 6)]
	var tc = c.get_value("config", "chat", chat)
	if tc is Vector2:
		chat = Vector2(clampf(tc.x, 120.0, 1400.0), clampf(tc.y, 40.0, 900.0))
	medidor_aberto = bool(c.get_value("config", "medidor", false))
	missoes_fechadas = c.get_value("config", "missoes_fechadas", false) == true
	abertura_vista = c.get_value("config", "abertura", false) == true


static func _por(a) -> void:
	if a is Dictionary:
		for k in auto:
			if a.has(k) and typeof(a[k]) == typeof(auto[k]):
				auto[k] = a[k]


## A automação de cada personagem (caminho do arquivo dele -> escolhas): criar ou jogar com outro não mexe na deste.
static var _autos := {}
static var dono := ""


## Entrou no jogo com este personagem: vale a automação dele. Quem ainda não tem uma própria fica com a que estava.
static func do_personagem(quem: String) -> void:
	load_all()
	if not pausa.is_empty() and quem != dono:
		alternar_pausa()
	if quem != dono and _autos.has(quem):
		_por(_autos[quem])
	dono = quem


## O que esta cópia do jogo leu (ou gravou por último). Só o que mudou desde então é dela.
static var _lido := {}


## Tudo o que vai para o arquivo, como está agora.
static func _agora() -> Dictionary:
	var a := auto.duplicate()
	for k in pausa:
		a[k] = pausa[k] or auto[k]
	return {"auto": a, "autos": _autos.duplicate(true), "zoom": zoom, "qualidade": quality, "qualidade_v": 2, "chat": chat,
		"medidor": medidor_aberto, "missoes_fechadas": missoes_fechadas, "abertura": abertura_vista}


## Junta com o que está no arquivo: vale o que esta cópia mudou; no resto fica o do arquivo, que pode ter sido escolhido
## noutra cópia aberta ao mesmo tempo (a mais antiga devolvia tudo ao que tinha lido ao abrir).
static func _junta(meu: Dictionary, lido: Dictionary, disco: Dictionary) -> Dictionary:
	var r := disco.duplicate(true)
	for k in meu:
		if meu[k] is Dictionary and disco.get(k) is Dictionary:
			r[k] = _junta(meu[k], lido[k] if lido.get(k) is Dictionary else {}, disco[k])
		elif not disco.has(k) or not lido.has(k) or meu[k] != lido[k]:
			r[k] = meu[k]
	return r


static func save() -> void:
	load_all()
	if dono != "":
		_autos[dono] = _agora().auto
	var meu := _agora()
	var no_disco := {}
	var d := ConfigFile.new()
	if d.load(PATH) == OK and d.has_section("config"):
		for k in d.get_section_keys("config"):
			no_disco[k] = d.get_value("config", k)
	var fica := _junta(meu, _lido, no_disco)
	var c := ConfigFile.new()
	for k in fica:
		c.set_value("config", k, fica[k])
	if gravar(c, PATH) == OK:
		_lido = meu


## Grava num arquivo ao lado e só depois troca: se o jogo fechar no meio, o de antes continua inteiro (e fica guardado em .copia).
static func gravar(c: ConfigFile, onde: String) -> int:
	var novo := onde + ".novo"
	var e := c.save(novo)
	if e != OK:
		return e
	if FileAccess.file_exists(onde) and ConfigFile.new().load(onde) == OK:
		DirAccess.copy_absolute(onde, onde + ".copia")
	return DirAccess.rename_absolute(novo, onde)


## Quantas vezes por segundo os monstros e outros personagens são redesenhados (o jogador sempre 24).
static func anim_hz() -> float:
	var lg := legado()
	return 12.0 if lg <= 2 else (18.0 if lg <= 4 else 24.0)


## Quantas das 6 "faixas" de luzes decorativas (cogumelos, cristais) ficam acesas em cada nível.
static func light_share() -> int:
	var n: int = [0, 1, 2, 2, 3, 4, 6][clampi(legado(), 0, 6)]
	# celular: cada luz a mais redesenha o chão inteiro de novo (no Redmi o nível 2 caía de 60 para 22 FPS);
	# fica na quantidade do nível 1 e os níveis maiores sobem só resolução e efeitos
	return mini(n, 1) if is_mobile() else n


## No computador toda a interface (e o mundo, com a câmera compensando) é desenhada 15% menor.
const UI_PC := 0.85


static func ui_pc() -> float:
	return 1.0 if is_mobile() else UI_PC


## Zoom da câmera já compensando a interface menor do computador (o mundo fica do mesmo tamanho).
static func zoom_camera() -> float:
	return zoom / ui_pc()


static var _mobile := -1
static var _leve := -1


## Modo leve de segurança: a página liga quando o vídeo do celular reiniciou (falta de memória
## de vídeo). Começa no nível 1, com texturas pequenas, até o jogador escolher outra qualidade.
static func safe_mode() -> bool:
	if _leve < 0:
		_leve = 0
		var boot = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Boot")
		if boot and boot.crashes >= 1:
			_leve = 1
	return _leve == 1


## App fechou sozinho 2 vezes seguidas: abre o chão sem texturas (só cores).
static func very_safe() -> bool:
	var boot = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Boot")
	return boot != null and boot.crashes >= 2


## Celular/tablet? O jogo é só para PC; fica para os ajustes leves que ainda perguntam.
static func is_mobile() -> bool:
	if _mobile < 0:
		_mobile = 1 if OS.has_feature("mobile") else 0
	return _mobile == 1

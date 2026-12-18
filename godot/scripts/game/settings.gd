class_name Settings
extends RefCounted
## Configurações do jogador (salvas separadas do progresso): automação, zoom e resolução.

const PATH := "user://arson_config.cfg"

## Automação (menu → Automação). Porcentagens de 5 a 95.
static var auto := {
	"alvo": false, "ataque": false,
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
	"cinema": true,
	"treino": false, "treino_id": "luz:1",
}
static var zoom := 1.9
## Tamanho do chat da tela (arrastando a borda).
static var chat := Vector2(190, 66)
## Painel de DPS e cura acima do chat.
static var medidor_aberto := false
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


## Cena curta (escurecer, cartão, aberração e zoom) só em magias de estágio alto e golpes de chefe (B5).
static func cinema() -> bool:
	return bool(auto.get("cinema", true))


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
	var c := ConfigFile.new()
	if c.load(PATH) != OK:
		return
	var a = c.get_value("config", "auto", {})
	if a is Dictionary:
		for k in auto:
			if a.has(k) and typeof(a[k]) == typeof(auto[k]):
				auto[k] = a[k]
	zoom = clampf(float(c.get_value("config", "zoom", zoom)), ZOOM_MIN, ZOOM_MAX)
	quality = clampi(int(c.get_value("config", "qualidade", 0)), 0, 10)
	if int(c.get_value("config", "qualidade_v", 1)) < 2:  # salvo na escala antiga de 6 níveis: converte para a de 10
		quality = [0, 2, 4, 6, 7, 9, 10][clampi(quality, 0, 6)]
	var tc = c.get_value("config", "chat", chat)
	if tc is Vector2:
		chat = Vector2(clampf(tc.x, 120.0, 1400.0), clampf(tc.y, 40.0, 900.0))
	medidor_aberto = bool(c.get_value("config", "medidor", false))


static func save() -> void:
	var c := ConfigFile.new()
	c.set_value("config", "auto", auto)
	c.set_value("config", "zoom", zoom)
	c.set_value("config", "qualidade", quality)
	c.set_value("config", "qualidade_v", 2)
	c.set_value("config", "chat", chat)
	c.set_value("config", "medidor", medidor_aberto)
	c.save(PATH)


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
		if OS.has_feature("web"):
			_leve = 1 if str(JavaScriptBridge.eval("(function(){try{return localStorage.getItem('arson-leve')||''}catch(e){return ''}})()", true)) == "1" else 0
	return _leve == 1


## App fechou sozinho 2 vezes seguidas: abre o chão sem texturas (só cores).
static func very_safe() -> bool:
	var boot = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Boot")
	return boot != null and boot.crashes >= 2


## Celular/tablet? (Android, iPhone, iPad — inclusive o iPad que se diz "Mac").
static func is_mobile() -> bool:
	if _mobile < 0:
		var m := OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
		if not m and OS.has_feature("web"):
			m = bool(JavaScriptBridge.eval("/Android|iPhone|iPad|iPod|Mobile/i.test(navigator.userAgent) || (navigator.maxTouchPoints > 1 && /Macintosh/.test(navigator.userAgent))", true))
		_mobile = 1 if m else 0
	return _mobile == 1

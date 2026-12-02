class_name GameMaster
extends Node2D
## Game Master (etapa 1): ativação secreta pelo chat, transformação em GM e restauração do personagem.
## IMPORTANTE (limite conhecido): o jogo ainda não tem contas nem servidor com autoridade; por isso a
## "autorização" aqui é só o comando secreto no cliente. Banimentos e permissões reais dependem do servidor
## (etapas 8 e 9 do plano). Nada do GM é salvo no personagem: o arquivo continua com o progresso real.
## O comando secreto não é enviado ao chat (ninguém vê).

const SENHA := "guigamestredojogo"
const NIVEL := 1000

static var inst: GameMaster

var p: Player
var _orig := {}
var _painel: CanvasLayer
var _t := 0.0


static func ativo() -> bool:
	return inst != null and is_instance_valid(inst)


## Texto digitado no chat. Devolve true se era um comando do GM (então NÃO vai para o chat).
static func tentar(texto: String, jogador: Player) -> bool:
	var t := texto.strip_edges()
	if t == SENHA:
		if not ativo():
			ativar(jogador)
		return true
	if ativo() and (t == "/gm off" or t == "/gm desligar"):
		inst.desativar()
		return true
	return false


static func ativar(jogador: Player) -> void:
	if ativo() or jogador == null:
		return
	var g := GameMaster.new()
	g.p = jogador
	g.name = "GameMaster"
	jogador.add_child(g)
	inst = g
	g._transformar()


func _transformar() -> void:
	# guarda tudo que vai mudar, para restaurar exatamente depois
	_orig = {"nome": p.display_name, "level": p.level, "skills": p.skills.duplicate(true), "xp": p.xp, "mago": p.mago_real,
		"imortal": p.immortal_t, "real": p._real.duplicate(true), "invis": p.invis}
	if p._real.is_empty():
		p._real = {"xp": p.xp, "skills": p.skills.duplicate(true)}
	p._real["mago_real"] = p.mago_real  # o arquivo guarda o valor verdadeiro
	p.level = NIVEL
	for k in p.skills:
		p.skills[k] = [NIVEL, 0.0]
	p.mago_real = true
	p.display_name = "GM"
	p._recalc()
	p.hp = p.max_hp
	p.mp = p.max_mp
	set_process_unhandled_input(true)
	_animacao()
	Registro.add("aviso", "Game Master ativado. F2 abre o painel; /gm off desliga.")


func desativar() -> void:
	if p == null or not is_instance_valid(p):
		return
	p.display_name = str(_orig.get("nome", p.display_name))
	p.level = int(_orig.get("level", 1))
	p.skills = (_orig.get("skills", p.skills) as Dictionary).duplicate(true)
	p.xp = int(_orig.get("xp", p.xp))
	p.mago_real = bool(_orig.get("mago", false))
	p.immortal_t = float(_orig.get("imortal", 0.0))
	p.invis = bool(_orig.get("invis", false))
	p._real = (_orig.get("real", {}) as Dictionary).duplicate(true)
	p._recalc()
	p.hp = minf(p.hp, p.max_hp)
	p.mp = minf(p.mp, p.max_mp)
	SpellFx.ring(p.get_parent(), p.global_position, 2.5, Color(0.7, 0.45, 1.0), 0.6)
	CombatText.add(p.global_position + Vector2(0, -150), "Game Master desativado", Color(0.8, 0.7, 1.0), true)
	if _painel != null and is_instance_valid(_painel):
		_painel.queue_free()
	if inst == self:
		inst = null
	queue_free()


## Animação de transformação: três ondas roxas e douradas e uma coluna de faíscas.
func _animacao() -> void:
	var par := p.get_parent()
	CombatText.add(p.global_position + Vector2(0, -150), "GAME MASTER", Color(0.85, 0.6, 1.0), true)
	for i in 3:
		var cor := Color(0.65, 0.4, 1.0) if i % 2 == 0 else Color(1.0, 0.85, 0.4)
		get_tree().create_timer(0.25 * i).timeout.connect(func():
			if p != null and is_instance_valid(p):
				SpellFx.ring(par, p.global_position, 2.0 + 1.2 * i, cor, 0.7)
				SpellFx.burst(par, p.global_position + Vector2(0, -50), 40, 220.0, 0.9, 0.09, Color(1, 0.95, 0.7), cor, 60.0))


func _physics_process(_delta: float) -> void:
	if p == null or not is_instance_valid(p):
		return
	# vida e mana infinitas, imunidade a dano, morte, venenos e efeitos negativos
	p.immortal_t = maxf(p.immortal_t, 5.0)
	p.hp = p.max_hp
	p.mp = p.max_mp
	p.debuffs.clear()
	p.dead = false


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## Aura exclusiva do GM: anel violeta e dourado girando ao redor do personagem (desenhado no mundo).
func _draw() -> void:
	draw_set_transform(Vector2(0, -6), 0.0, Vector2(1, 0.5))
	for k in 2:
		var r := 34.0 + 8.0 * k + 3.0 * sin(_t * 2.0 + k)
		var cor := Color(0.65, 0.4, 1.0, 0.55) if k == 0 else Color(1.0, 0.85, 0.4, 0.5)
		draw_arc(Vector2.ZERO, r, _t * (1.2 if k == 0 else -0.9), _t * (1.2 if k == 0 else -0.9) + TAU * 0.78, 40, cor, 2.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in 6:
		var a := _t * 1.4 + i * TAU / 6.0
		draw_circle(Vector2(cos(a) * 26.0, -30.0 + sin(a * 1.7) * 24.0), 1.8, Color(1.0, 0.9, 0.6, 0.85))


func _unhandled_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k != null and k.pressed and not k.echo and k.physical_keycode == KEY_F2:
		_alternar_painel()
		get_viewport().set_input_as_handled()


func _alternar_painel() -> void:
	if _painel != null and is_instance_valid(_painel):
		_painel.queue_free()
		_painel = null
		return
	_painel = GmPanel.new()
	_painel.gm = self
	get_tree().root.add_child(_painel)


const Registro := preload("res://scripts/game/registro.gd")

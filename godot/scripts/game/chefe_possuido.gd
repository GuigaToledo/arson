extends "res://scripts/game/alma_ceifada.gd"
## Chefe possuído pelo Rei do Abismo: o corpo de um chefe caído, tomado por sangue e sombra, que anda e luta ao lado dele.
## Mesmas regras das almas do Ceifador (50% da força no nível 1 da magia, 100% no 12) e os golpes que o chefe tinha em vida.
## Sem class_name: quem usa faz preload.

const Efx := preload("res://scripts/world/rei_fx.gd")
const VERMELHO := Color(1.0, 0.28, 0.24)


static func possuir(rei: Node2D, d: Dictionary, onde: Vector2, dir: String) -> Summon:
	var a = _montar(load("res://scripts/game/chefe_possuido.gd").new(), rei.owner_p, str(d.tipo))
	a.mestre = rei
	a.dados = d
	a.nivel = int(d.nivel)
	a.quieto = true
	a.display_name = "%s (possuído)" % str(d.nome)
	a.color = VERMELHO
	a.body_path = str(d.corpo)
	a.tamanho = float(d.tamanho)
	a.facing = dir
	a.position = onde
	rei.get_parent().add_child(a)
	return a


func _ready() -> void:
	super()
	if visual.layers.has(-1):
		var sp: AnimatedSprite2D = visual.layers[-1]._sprite
		var m := ShaderMaterial.new()
		m.shader = Efx.POSSUIDO
		sp.material = m
		Efx.Cova.Aj.recorte(sp)

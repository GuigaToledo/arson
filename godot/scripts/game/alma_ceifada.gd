extends "res://scripts/game/morto_vivo.gd"
## Aliado do Ceifador: a alma de um monstro que ele matou, de volta como sombra. Segue o Ceifador e some com ele.
## Vida e defesa são as do monstro morto; o ataque é o de uma invocação comum do dono, um pouco maior ou menor conforme
## o monstro (o ataque dos monstros é feito para a vida do jogador e sumia perto da deles). Tudo vezes a fração do nível
## da magia (50% no 1, 100% no 12).
## Sem class_name: quem usa faz preload.

var mestre: Node2D
var dados := {}
var _passo := 0


## dados: {tipo, nome, corpo, tamanho, vida, jeito, def}
static func nascer(ceifador: Node2D, d: Dictionary, onde: Vector2, dir: String) -> Summon:
	var a = _montar(load("res://scripts/game/alma_ceifada.gd").new(), ceifador.owner_p, str(d.tipo))
	a.mestre = ceifador
	a.dados = d
	a.quieto = true
	a.display_name = "%s (alma)" % str(d.nome)
	a.color = COR
	a.body_path = str(d.corpo)
	a.tamanho = float(d.tamanho)
	a.facing = dir
	a.position = onde
	ceifador.get_parent().add_child(a)
	return a


func fracao() -> float:
	return float(mestre.fracao()) if is_instance_valid(mestre) else 0.5


func _recalc() -> void:
	vida_total = maxf(1.0, float(dados.vida) * fracao())
	super()


func power() -> float:
	return (float(mestre.ataque_comum()) if is_instance_valid(mestre) else 0.0) * float(dados.jeito) * fracao()


func _centro() -> Node2D:
	return mestre if is_instance_valid(mestre) else owner_p


## Cada alma no seu monstro; sobrando almas, elas se repartem por igual (com um monstro só, todas nele).
func _reparte_sempre() -> bool:
	return true


## As almas não puxam a luta para perto do jogador.
func _isca() -> Vector2:
	return Vector2.ZERO


## Entre um poder e outro, golpe simples: dez aliados empurrando ao mesmo tempo virariam bagunça.
func _strike() -> void:
	if _atirar():
		return
	_atk_cd = 0.9
	_passo += 1
	var tgt := foe
	play_action("punch" if _passo % 2 == 0 else "kick", 0.5)
	await get_tree().create_timer(0.25).timeout
	if dead or not is_instance_valid(tgt) or tgt.dead:
		return
	_ferir(tgt, 1.0, {"efeito": info.get("efeito_ataque", {})})


func take_damage(n: int, src) -> void:
	super(maxi(1, int(round(n - float(dados.def) * fracao()))), src)


## O Ceifador caiu ou uma alma nova tomou o lugar: some em fumaça, sem contar como morte.
func sumir() -> void:
	if dead:
		return
	dead = true
	hp = 0.0
	if not is_inside_tree():
		queue_free()
		return
	var tw := create_tween()
	tw.tween_property(visual, "modulate", Color(0.6, 0.4, 1.0, 0.0), 0.7)
	tw.tween_callback(queue_free)

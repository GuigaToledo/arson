extends Node2D
## Alvo no lugar da invocação de outro jogador (existe só em quem hospeda o mundo): os monstros a veem, perseguem e
## atacam como as demais. O dano vai pela rede para o dono dela, que é quem sabe a vida e decide se ela cai.
## Sem class_name: quem usa faz preload.

var owner_p: Node2D                # o RemotePlayer dono dela
var rid := 0
var display_name := "invocação"
var hp := 100.0                    # em %: basta para saber se ela está de pé
var max_hp := 100.0
var dead := false
var velocity := Vector2.ZERO
var _ate := Vector2.ZERO


func _ready() -> void:
	add_to_group("summons")
	_ate = global_position


func ir(onde: Vector2, vida: int) -> void:
	hp = float(vida)
	if global_position.distance_squared_to(onde) > 90000.0:
		global_position = onde
	_ate = onde


func _physics_process(delta: float) -> void:
	global_position += (_ate - global_position) * minf(1.0, delta * 10.0)


func take_damage(n: int, src) -> void:
	if not dead and NetSync.inst != null and is_instance_valid(owner_p):
		NetSync.inst.ferir_aliado(str(owner_p.uid), rid, n, src if src is String else "monstro")

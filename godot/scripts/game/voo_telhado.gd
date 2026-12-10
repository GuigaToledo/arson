extends RefCounted
## Voo e casas: quem voa passa por cima dos telhados e só entra num prédio pela porta ou por uma
## janela. Lá dentro, as paredes seguram; para sair, é por uma passagem também.

const FOLGA := 0.3          # distância (tiles) que quem voa por dentro fica da parede
const TELHADO_MAX := 300.0  # o castelo é alto demais: o personagem sairia da tela

var dentro: Building = null
var sobre: Building = null
var _antes := Vector2.ZERO
var _z := 0
var _camera_subiu := false


func comecar(pl: Actor) -> void:
	_antes = Iso.to_grid(pl.global_position)
	dentro = _predio_em(pl, _antes)
	sobre = null
	if not pl.no_alto:
		_z = pl.z_index


func terminar(pl: Actor) -> void:
	dentro = null
	sobre = null
	pl.no_alto = false


## Confere a posição de quem voa e devolve quantos pixels ele sobe a mais por causa do telhado.
func passo(pl: Actor) -> float:
	var g := Iso.to_grid(pl.global_position)
	var salto := g.distance_to(_antes) > 3.0   # teleporte: não atravessou parede nenhuma
	if dentro != null and (salto or not is_instance_valid(dentro)):
		dentro = null
	if dentro != null:
		g = _segurar(pl, g)
		if not Rect2(dentro.og, dentro.rect.size).has_point(g):
			dentro = null
	if dentro == null:
		var b := _predio_em(pl, g)
		if b != null and b != sobre and not salto and _entrou_por_passagem(b, g):
			dentro = b
			sobre = null
		else:
			sobre = b
	_antes = g
	pl.no_alto = sobre != null
	return minf(sobre.altura_telhado(g), TELHADO_MAX) if sobre != null else 0.0


## Em cima do telhado o personagem é desenhado na frente da casa (até terminar de descer), e a
## câmera sobe junto para ele não ficar na beirada da tela.
func camada(pl: Player, voo_y: float) -> void:
	var extra := minf(0.0, voo_y + 44.0)
	if (extra < -0.5 or _camera_subiu) and pl.camera != null:
		pl.camera.offset.y = -30.0 + extra * 0.75
		_camera_subiu = extra < -0.5
	if pl.no_alto:
		pl.z_index = 8
	elif pl.z_index == 8 and voo_y > -70.0:
		pl.z_index = _z


## Ao pousar: no chão de dentro da casa em que entrou, ou fora de qualquer casa.
func pode_pousar(p: Vector2) -> bool:
	var g := Iso.to_grid(p)
	if dentro != null:
		return Rect2(dentro.og, dentro.rect.size).has_point(g)
	var tree := Engine.get_main_loop() as SceneTree
	for b: Building in tree.get_nodes_in_group("predios"):
		if Rect2(b.og, b.rect.size).has_point(g):
			return false
	return true


func _predio_em(pl: Actor, g: Vector2) -> Building:
	for b: Building in pl.get_tree().get_nodes_in_group("predios"):
		if Rect2(b.og, b.rect.size).has_point(g):
			return b
	return null


func _entrou_por_passagem(b: Building, g: Vector2) -> bool:
	var a := b.local(_antes - b.og)
	var p := b.local(g - b.og)
	var m := b.medida()
	if a.y >= m.y:
		return b.passagem(0, p.x)
	if a.y < 0.0:
		return b.passagem(1, p.x)
	if a.x < 0.0:
		return b.passagem(2, p.y)
	if a.x >= m.x:
		return b.passagem(3, p.y)
	return false


## Dentro da casa: encostou numa parede fechada, não passa.
func _segurar(pl: Actor, g: Vector2) -> Vector2:
	var p := dentro.local(g - dentro.og)
	var m := dentro.medida()
	var q := p
	if p.y > m.y - FOLGA and not dentro.passagem(0, p.x):
		q.y = m.y - FOLGA
	if p.y < FOLGA and not dentro.passagem(1, p.x):
		q.y = FOLGA
	if p.x < FOLGA and not dentro.passagem(2, p.y):
		q.x = FOLGA
	if p.x > m.x - FOLGA and not dentro.passagem(3, p.y):
		q.x = m.x - FOLGA
	if q == p:
		return g
	var novo := dentro.og + dentro.local(q)
	pl.global_position = Iso.to_screen(novo)
	return novo

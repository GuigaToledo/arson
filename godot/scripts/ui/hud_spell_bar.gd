## Barra de atalhos: quatro fileiras de 12 magias com 2 casas a mais cada uma (só do mouse). As poções ficam no canto, em cima da água e da comida (fome_medidor.gd). Mostra recarga, nível bloqueado e falta de mana.
class_name SpellBar
extends Control
const SZ := 31.0
const GAP := 4.0
## Casas com tecla de cada fileira (à direita delas ficam as 2 casas a mais).
const N := 12
const FILEIRAS := 4
## Os números das casas das fileiras de cima começam aqui (casa da barra = número - FILA2 + N).
const FILA2 := 14
const TOTAL := FILA2 + N * (FILEIRAS - 1) + 2 * FILEIRAS
const ALTURA := SZ * FILEIRAS + GAP * (FILEIRAS - 1)
## Meia largura da barra (com as casas a mais).
const METADE := ((N + 2) * (SZ + GAP) + 10.0) * 0.5
var player: Player
## Onde a barra aparece na tela (ela mesma é desenhada numa textura).
var holder: Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## [fileira, coluna] de uma casa da barra. As oito últimas ficam à direita: duas em cada fileira de cima e, no fim, duas na de baixo.
static func lugar(c: int) -> Vector2i:
	var extra := c - N * FILEIRAS
	return Vector2i((1 + int(extra / 2.0)) % FILEIRAS, N + extra % 2) if extra >= 0 else Vector2i(int(float(c) / N), c % N)

## O que se escreve no canto da casa: a tecla que o jogador escolheu (nada, se ela é só do mouse).
static func tecla(casa: int) -> String:
	return Player.Teclas.curto(casa)

## Casa da barra do jogador de um número de casa (-1 = número sem casa).
func _casa(i: int) -> int:
	if i < N:
		return i
	return i - FILA2 + N if i >= FILA2 else -1

func _rect(i: int) -> Rect2:
	var onde := lugar(_casa(i))      # fileira 0 = a de baixo
	var x := onde.y * (SZ + GAP) + (10.0 if onde.y >= N else 0.0)
	return Rect2(Vector2(x, (FILEIRAS - 1 - onde.x) * (SZ + GAP)), Vector2(SZ, SZ))

func slot_at(pos: Vector2) -> int:
	if holder == null or not holder.is_visible_in_tree():
		return -1
	var lp := pos - holder.get_global_rect().position
	for i in TOTAL:
		if i >= N and i < FILA2:
			continue
		var c := _casa(i)
		if not Hud.slot_ready(player, c):
			continue
		if _rect(i).has_point(lp):
			return i
	return -1

func _draw() -> void:
	if player == null:
		return
	var font := ThemeDB.fallback_font
	var n := N
	for i in TOTAL:
		if i >= n and i < FILA2:
			continue
		var cb := _casa(i)
		if cb >= 0 and not Hud.slot_ready(player, cb):
			continue
		var r := _rect(i)
		draw_rect(r, Color(UiKit.NOITE, 0.88))
		var c := r.get_center() + Vector2(0, -5)
		var key := ""
		if cb >= 0:
			var s: Dictionary = player.bar_spell(cb)
			key = tecla(cb)
			if not s.is_empty():
				var bid := str(player.bar[cb])
				SpellTree.icon(self, Rect2(r.position + Vector2(3, 2), Vector2(SZ - 6, SZ - 6)), bid, player.classe, player.spell_unlocked(bid), Time.get_ticks_msec() / 1000.0)
			var cd := player.recarga(str(player.bar[cb])) if cb < player.bar.size() else 0.0
			if s.is_empty():
				pass
			elif not player.spell_unlocked(str(player.bar[cb])):
				draw_rect(r, Color(0, 0, 0, 0.35))
			elif cd > 0.0:
				var f := Player.Recargas.fracao(player.cds, str(player.bar[cb]), s)
				draw_rect(Rect2(r.position + Vector2(0, r.size.y * (1.0 - f)), Vector2(r.size.x, r.size.y * f)), Color(0, 0, 0, 0.65))
				if cd >= 2.05:      # segundos que faltam, nas recargas próprias da magia
					var seg := str(int(ceil(cd)))
					var lw := font.get_string_size(seg, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
					draw_string_outline(font, r.get_center() + Vector2(-lw * 0.5, 6), seg, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color.BLACK)
					draw_string(font, r.get_center() + Vector2(-lw * 0.5, 6), seg, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiKit.TEXTO)
			elif player.mp < float(s.mana):
				draw_rect(r, Color(0, 0, 0.15, 0.5))
		draw_rect(r, UiKit.FIO, false, 1.5)
		if cb >= 0 and cb < player.bar.size() and player.combo_vale(str(player.bar[cb])):
			var puls := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 110.0)
			draw_rect(r.grow(2.0), Color(UiKit.ARCANO_LUZ, 0.55 + 0.45 * puls), false, 3.0)
		draw_string_outline(font, r.position + Vector2(3, 11), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color.BLACK)
		draw_string(font, r.position + Vector2(3, 11), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiKit.TITULO)

extends StyleBox
## Moldura pintada em 3D (assets/ui/molduras) esticada em nove partes, com o desenho em meia escala para ficar nítido em tela cheia.
## Sem class_name: use UiKit.janela(), quadro(), pergaminho() e botao().

const PASTA := "res://assets/ui/molduras/"
const LADRILHO := RenderingServer.NINE_PATCH_TILE_FIT
const ESTICA := RenderingServer.NINE_PATCH_STRETCH
static var _tex := {}

## Fundo que se repete por baixo da moldura ("" = nenhum) e quanto ele entra para dentro da borda.
var fundo := ""
var recuo := 0.0
var arte := ""
var canto := 128.0
var canto_y := 0.0
var escala := 0.5
var modo := ESTICA
var tom := Color.WHITE
var tom_fundo := Color.WHITE
## quanto a arte sobra para fora da janela (as caveiras dos cantos)
var sobra := 0.0


static func tex(nome: String) -> Texture2D:
	if not _tex.has(nome):
		_tex[nome] = load(PASTA + nome + ".png")
	return _tex[nome]


func margens(x: float, y: float) -> StyleBox:
	content_margin_left = x
	content_margin_right = x
	content_margin_top = y
	content_margin_bottom = y
	return self


func _draw(ci: RID, r: Rect2) -> void:
	RenderingServer.canvas_item_add_set_transform(ci, Transform2D(0.0, Vector2(escala, escala), 0.0, r.position))
	var q := Rect2(Vector2.ZERO, r.size / escala)
	if fundo != "":
		var f := q.grow(-recuo / escala)
		RenderingServer.canvas_item_add_texture_rect(ci, f, tex(fundo).get_rid(), true, tom_fundo)
	if arte != "":
		var t := tex(arte)
		var cy := canto_y if canto_y > 0.0 else canto
		q = q.grow(sobra / escala)
		# janela pequena: os cantos encolhem junto em vez de se atropelar
		var m := Vector2(minf(canto, q.size.x * 0.5), minf(cy, q.size.y * 0.5))
		RenderingServer.canvas_item_add_nine_patch(ci, q, Rect2(Vector2.ZERO, t.get_size()), t.get_rid(), m, m, modo, modo, true, tom)
	RenderingServer.canvas_item_add_set_transform(ci, Transform2D.IDENTITY)

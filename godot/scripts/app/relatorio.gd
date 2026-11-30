extends Node
## App de Windows: vigia o registro do jogo e, quando aparece um erro novo, grava um relatório
## (texto + foto da tela) em user://relatorios, para o Claude analisar depois. F12 grava um
## relatório na hora ("deu algo errado agora"). Usado com preload (sem class_name).

const PASTA := "user://relatorios"
const LOG := "user://logs/godot.log"
const MAXIMO := 25  # por abertura do jogo
## Mensagens conhecidas que não atrapalham.
const IGNORAR := ["RID of type", "ObjectDB instances leaked", "MSAA is not yet supported"]

var _lido := 0
var _t := 3.0
var _vistos := {}
var _feitos := 0
var _lentos := 0


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 3.0
	# lentidão: 3 leituras seguidas abaixo de 20 quadros por segundo (depois de abrir)
	_lentos = _lentos + 1 if Engine.get_frames_per_second() < 20.0 and Time.get_ticks_msec() > 40000 else 0
	if _lentos == 3:
		_gravar("jogo lento", [])
	var f := FileAccess.open(LOG, FileAccess.READ)
	if f == null:
		return
	if f.get_length() < _lido:
		_lido = 0
	f.seek(_lido)
	var novo := f.get_buffer(mini(f.get_length() - _lido, 200000)).get_string_from_utf8()
	_lido = f.get_position()
	var erros: Array = []
	for linha in novo.split("\n", false):
		if not (linha.begins_with("ERROR") or linha.begins_with("SCRIPT ERROR")):
			continue
		if IGNORAR.any(func(x): return linha.contains(x)) or _vistos.has(linha):
			continue
		_vistos[linha] = true
		erros.append(linha.strip_edges())
	if not erros.is_empty():
		_gravar("erro", erros)


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F12:
		_gravar("pedido do jogador (F12)", [])
		CombatText.add(get_parent().player.global_position + Vector2(0, -110), "Relatório salvo", Color(0.7, 0.9, 1.0))


func _gravar(motivo: String, erros: Array) -> void:
	if _feitos >= MAXIMO:
		return
	_feitos += 1
	DirAccess.make_dir_recursive_absolute(PASTA)
	var nome := "%s/%s_%02d" % [PASTA, Time.get_datetime_string_from_system().replace(":", "-"), _feitos]
	var p = get_parent().player
	var t := PackedStringArray()
	t.append("motivo: " + motivo)
	t.append("versão: " + Boot._read("res://app/jogo.txt"))
	t.append("fps: %d   memória: %d MB   vídeo: %d MB" % [Engine.get_frames_per_second(),
		OS.get_static_memory_usage() / 1048576, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576])
	if p != null and is_instance_valid(p):
		t.append("posição: %s   nível: %d   personagem: %s" % [Vector2i(Iso.to_grid(p.global_position)), p.level, p.display_name])
	t.append_array(PackedStringArray(erros))
	var f := FileAccess.open(LOG, FileAccess.READ)
	if f:
		f.seek(maxi(0, f.get_length() - 6000))
		t.append("---- fim do registro ----")
		t.append(f.get_buffer(6000).get_string_from_utf8())
	var out := FileAccess.open(nome + ".txt", FileAccess.WRITE)
	if out:
		out.store_string("\n".join(t))
	if DisplayServer.get_name() != "headless":
		var img := get_viewport().get_texture().get_image()
		if img:
			img.resize(img.get_width() / 2, img.get_height() / 2)
			img.save_png(nome + ".png")

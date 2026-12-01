extends SceneTree
## Regrava os atributos de data/items/*.tres pela curva (scripts/equipment/item_curva.gd).
## uso: godot --headless --path godot -s ../ferramentas/assar_itens.gd


func _init() -> void:
	var Curva = load("res://scripts/equipment/item_curva.gd")
	var n := 0
	for f in DirAccess.get_files_at("res://data/items"):
		if not f.ends_with(".tres"):
			continue
		var caminho := "res://data/items/" + f
		var it = load(caminho)
		if it.stats.is_empty():
			continue
		var st: Dictionary = Curva.atributos(it.slot, Curva.nivel_de(it), Curva.elementos_de(it.stats))
		var partes := PackedStringArray()
		for k in st:
			partes.append("\"%s\": %d" % [k, st[k]])
		var linhas := FileAccess.get_file_as_string(caminho).split("\n")
		for i in linhas.size():
			if linhas[i].begins_with("stats = "):
				linhas[i] = "stats = {%s}" % ", ".join(partes) + ("\r" if linhas[i].ends_with("\r") else "")
		FileAccess.open(caminho, FileAccess.WRITE).store_string("\n".join(linhas))
		n += 1
	print("ASSADOS ", n)
	quit()

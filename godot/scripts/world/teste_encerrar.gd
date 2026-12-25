extends Node
## --teste-encerrar: com o mundo aberto, o jogo abre o novo e termina na hora, sem cair nem congelar (AppUpdate.encerrar).
## O novo (--filho) só deixa um arquivo dizendo que abriu.


func _ready() -> void:
	if "--filho" in OS.get_cmdline_user_args():
		var f := FileAccess.open("user://filho.txt", FileAccess.WRITE)
		f.store_string("abriu")
		f = null
		print("ENCERRAR filho abriu")
		AppUpdate.encerrar(get_tree())
		return
	DirAccess.remove_absolute("user://filho.txt")
	await get_tree().create_timer(3.0).timeout
	print("ENCERRAR pedindo para fechar")
	AppUpdate.encerrar(get_tree(), PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "--teste-encerrar", "--filho"]))

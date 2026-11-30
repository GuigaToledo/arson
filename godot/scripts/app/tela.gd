extends Node
## App de Windows: F11 ou Alt+Enter alternam entre janela e tela cheia, em qualquer tela do jogo.
## Fica direto na raiz, por último, para receber a tecla antes do chat. Usado com preload.


func _input(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed and not ev.echo):
		return
	var alt_enter: bool = ev.alt_pressed and (ev.keycode == KEY_ENTER or ev.keycode == KEY_KP_ENTER)
	if ev.keycode != KEY_F11 and not alt_enter:
		return
	get_viewport().set_input_as_handled()
	var cheia := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED if cheia else DisplayServer.WINDOW_MODE_FULLSCREEN)

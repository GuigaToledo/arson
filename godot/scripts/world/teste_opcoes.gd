extends SceneTree
## Duas cópias do jogo abertas ao mesmo tempo (a abertura pode levar mais de um minuto num PC fraco): a que abriu antes
## não pode apagar o que foi escolhido na outra. Uso: godot --headless --path godot -s res://scripts/world/teste_opcoes.gd

var falhas := 0


func ve(ok: bool, o_que: String) -> void:
	falhas += 0 if ok else 1
	print("OPCOES %s: %s" % ["ok" if ok else "FALHOU", o_que])


func _init() -> void:
	var c := ConfigFile.new()
	c.set_value("config", "auto", {"sabio": true, "modo60": false, "cura_pct": 95})
	c.set_value("config", "autos", {"a": {"sabio": true, "modo60": false, "cura_pct": 95}})
	c.set_value("config", "zoom", 0.55)
	c.set_value("config", "qualidade", 0)
	c.set_value("config", "qualidade_v", 2)
	c.save(Settings.PATH)
	Settings._loaded = false
	Settings.do_personagem("a")      # esta é a cópia antiga: leu tudo como estava
	# a outra cópia escolhe qualidade 1, Modo 60 e desliga o Grande Sábio
	var o := ConfigFile.new()
	o.load(Settings.PATH)
	for k in ["auto", "autos"]:
		var d: Dictionary = o.get_value("config", k)
		var alvo: Dictionary = d if k == "auto" else d["a"]
		alvo["modo60"] = true
		alvo["sabio"] = false
		o.set_value("config", k, d)
	o.set_value("config", "qualidade", 1)
	o.save(Settings.PATH)
	# a antiga grava outra coisa (o zoom, ao mexer na roda do mouse)
	Settings.zoom = 0.8
	Settings.save()
	Settings.save()
	var f := ConfigFile.new()
	f.load(Settings.PATH)
	ve(int(f.get_value("config", "qualidade")) == 1, "a qualidade escolhida na outra continua: %s" % f.get_value("config", "qualidade"))
	ve(f.get_value("config", "autos")["a"].modo60 == true, "o Modo 60 continua")
	ve(f.get_value("config", "autos")["a"].sabio == false, "o Grande Sábio continua como ficou")
	ve(is_equal_approx(float(f.get_value("config", "zoom")), 0.8), "o que esta mudou vale")
	# e o que esta muda depois ganha da outra
	Settings.quality = 5
	Settings.auto["cura_pct"] = 40
	Settings.save()
	f.load(Settings.PATH)
	ve(int(f.get_value("config", "qualidade")) == 5 and int(f.get_value("config", "autos")["a"].cura_pct) == 40, "a última escolha feita ganha")
	# fechar e abrir de novo devolve tudo
	Settings.quality = 0
	Settings.zoom = 1.9
	Settings._loaded = false
	Settings.dono = ""
	Settings.do_personagem("a")
	ve(Settings.quality == 5 and is_equal_approx(Settings.zoom, 0.8) and Settings.auto.modo60 == true and Settings.auto.sabio == false, "fechar e abrir devolve as escolhas")
	print("OPCOES total falhas=%d" % falhas)
	quit()

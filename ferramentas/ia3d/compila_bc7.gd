extends SceneTree
func _init():
	var rd := RenderingServer.create_local_rendering_device()
	var s := RDShaderSource.new(); s.language = RenderingDevice.SHADER_LANGUAGE_GLSL
	s.source_compute = FileAccess.get_file_as_string("res://bc7.txt").replace("#[compute]\n", "")
	var v := rd.shader_compile_spirv_from_source(s)
	print("ERRO: ", v.compile_error_compute, " salvo ", ResourceSaver.save(v, "res://shaders/bc7_spirv.res"))
	quit()

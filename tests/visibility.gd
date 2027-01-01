extends SceneTree
# Feed each shader the same camera poses. The much more expensive reference
# never takes speculative steps. Output hit mask, ray distance and retained
# surface contribution (before color grading) instead of a screenshot.
const Track = preload("../scripts/horizon.gd")


func _initialize():
	run.call_deferred()


func instrument(source: String, reference: bool) -> ShaderMaterial:
	if reference:
		source = source.replace("224+304+6", "512+6").replace("224. : 160.", "512. : 512.")
		var trial = source.find("extra=max(")
		assert(trial >= 0)
		source = source.left(trial) + "extra=0." + source.substr(source.find(";", trial))
		assert("512+6" in source and "512. : 512." in source)
	var end = source.rfind(" ALBEDO=")
	assert(end > 0)
	var code = source.left(end)
	if "float fog=" in source:
		code = code.replace("vec3 col=haze;", "vec3 col=haze; float weight=0.;")
		code = code.replace("col=mix(col,haze,smoothstep(budget", """
  weight=(1.-fog)*(1.-smoothstep(budget*.74,budget,trace));
  col=mix(col,haze,smoothstep(budget""")
		assert("weight=(" in code)
	else:
		assert("if(!hit){" in code and "far_limit" not in code)
		code += " float weight=hit ? 1. : 0.;"
	var material = ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = code + """
 ALBEDO=vec3(hit ? 1. : 0.,log2(1.+t)*.05,weight);
}
"""
	return material


func run():
	var args = OS.get_cmdline_user_args()
	var stream = FileAccess.open(args[1], FileAccess.WRITE)
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_process_input(false)
	game.ui.visible = false
	game.silhouette.visible = false
	game.quality = 1.
	game.apply_quality()
	var sim = game.dive
	var code = sim.mat.shader.code
	var materials = [
		instrument(FileAccess.get_file_as_string(args[0]), false),
		instrument(code, false), instrument(code, true)
	]
	var params = sim.mat.shader.get_shader_uniform_list()
	print("VIEWPORT ", root.size, " frames per route=", Track.TRACK_FRAMES)
	for world in 3:
		for ultra in [false, true]:
			sim.ultra = ultra
			sim.begin(world, Track.TRACKS[world])
			for i in Track.TRACK_FRAMES:
				sim.step(1. / 60., Track.steering(i), 8., world)
				sim.draw(Vector2(root.size).aspect(), 8.)
				for material in materials:
					for param in params:
						material.set_shader_parameter(param.name, sim.mat.get_shader_parameter(param.name))
					game.field_quad.material_override = material
					await RenderingServer.frame_post_draw
					var image = root.get_texture().get_image()
					image.convert(Image.FORMAT_RGB8)
					stream.store_buffer(image.get_data())
			print("TRACK world=",world," ultra=",ultra," end=",sim.scale_index)
	stream.close()
	quit()

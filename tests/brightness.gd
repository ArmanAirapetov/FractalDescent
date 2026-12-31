extends SceneTree
# Pair identical rays. Reuse the current flight path, evaluating both the
# concept-04 material and Soft at every pose. Keep UI and flyer out of the test.
var classic = ShaderMaterial.new()
var exposure = 1.
var clock = 0.


func _initialize():
	run.call_deferred()


func old_meter(sim, dt: float, pace: float):
	# concept-04 Dive.step/integrate, driven by the shared camera.
	clock += dt * sqrt(maxf(.32, pace))
	var light = sim.SUN.normalized()
	var ahead = -sim.orient.z * sim.clearance * 1.5
	var opening = sim.field(ahead + light * sim.clearance) / sim.clearance
	var facing = maxf(0., -sim.orient.z.dot(light))
	var target = 1.23 - .35 * smoothstep(.05, 1.6, opening) - .24 * facing
	exposure = lerpf(exposure, target, 1. - exp(-dt * 1.6))


func run():
	var args = OS.get_cmdline_user_args()
	classic.shader = Shader.new()
	classic.shader.code = FileAccess.get_file_as_string(args[0])
	var uniforms = classic.shader.get_shader_uniform_list()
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
	sim.prefs.reset_visuals()
	sim.prefs.apply()
	sim.ultra = true
	sim.pixel = 1.16 / root.size.y
	for world in 3:
		for style in 3:
			sim.visual_style = style
			sim.begin(world, [3157829, 3157818, 3157849][world])
			exposure = 1.
			clock = 0.
			for frame in 240:
				var pace = lerpf(1., 4., smoothstep(120., 150., frame))
				for tick in 4:
					sim.step(1. / 120., Vector2.ZERO, pace, world)
					old_meter(sim, 1. / 120., pace)
				if frame < 120:
					continue
				sim.draw(Vector2(root.size).aspect(), pace)
				for param in uniforms:
					classic.set_shader_parameter(param.name, sim.mat.get_shader_parameter(param.name))
				classic.set_shader_parameter("drift", clock)
				classic.set_shader_parameter("exposure", exposure)
				for material in [classic, sim.mat]:
					game.field_quad.material_override = material
					await RenderingServer.frame_post_draw
					var image = root.get_texture().get_image()
					image.convert(Image.FORMAT_RGB8)
					stream.store_buffer(image.get_data())
			print("ROUTE ", world, "/", style, " depth=", sim.scale_index)
	stream.close()
	quit()

extends SceneTree
# Long flights can leave the camera looking straight along an old tangent.
# A frame-pair test alone cannot flag an opening that stays empty throughout.
const Track = preload("../scripts/horizon.gd")


func _initialize():
	run.call_deferred()


func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_process_input(false)
	game.silhouette.visible = false
	game.ui.visible = false
	game.quality = 1.
	game.apply_quality()
	var sim = game.dive
	var code = sim.mat.shader.code
	var end = code.rfind(" ALBEDO=")
	assert(end > 0)
	var mask = Shader.new()
	mask.code = code.left(end) + " ALBEDO=vec3(hit ? 1. : 0.);\n}"
	sim.mat.shader = mask
	var failures = 0
	for world in 3:
		sim.begin(world, Track.TRACKS[world])
		var peak = [0., 0.]
		var total = [0., 0.]
		var frames = 0
		for i in 2700:
			var t = (i + 1) / 60.
			var speed = 1. if t < 3. else (4. if t < 6. else 8.)
			var turn = Vector2(.46 * sin(t * 1.52), .26 * cos(t * 1.29)) if t >= 9. else Vector2.ZERO
			sim.step(1. / 60., turn, speed, 0)
			if i % 12 != 0:
				continue
			frames += 1
			for profile in 2:
				sim.ultra = profile == 1
				sim.draw(Vector2(root.size).aspect(), speed)
				await RenderingServer.frame_post_draw
				var image = root.get_texture().get_image()
				image.convert(Image.FORMAT_L8)
				var missing = 100. * image.get_data().count(0) / (image.get_width() * image.get_height())
				total[profile] += missing
				if missing > peak[profile]:
					peak[profile] = missing
					if missing > 1.:
						print("GAP world=",world," profile=",profile," t=",t," pct=",missing," depth=",sim.scale_index)
		for profile in 2:
			print("OPENINGS world=",world," profile=",profile," frames=",frames,
				" mean_pct=",snappedf(total[profile]/frames,.0001)," max_pct=",snappedf(peak[profile],.001))
			if peak[profile] > 0.:
				failures += 1
	print("OPENINGS failures=",failures)
	quit(1 if failures else 0)

extends SceneTree
# Instrument the shipping ray marcher. Red marks a hit, green encodes depth,
# blue marks distant geometry. No material animation can hide a missing wall.
var sim
var pairs = 0
var checks = 0
var failures = 0
var worst = 0.
var hits_checked = 0
var false_hits = 0


func _initialize():
	run.call_deferred()


func sample(pixel: float):
	sim.pixel = pixel
	sim.draw(root.get_visible_rect().size.aspect(), 1.)
	var image = await capture()
	return image.get_data()


func capture():
	await process_frame
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	return image


# A rendered wall must also be a surface according to the flight simulation.
# Reconstruct the same world point for rays across the entire field of view.
func check_surfaces(pace: float):
	var size = Vector2(root.size)
	sim.draw(size.aspect(), pace)
	var image = await capture()
	var frame = sim.mat.get_shader_parameter("frame")
	var aperture = sim.mat.get_shader_parameter("aperture")
	var tolerance = .0014 if sim.ultra else .0023
	var hits = 0
	for y in range(1, image.get_height(), 6):
		for x in range(1, image.get_width(), 6):
			var c = image.get_pixel(x, y)
			var z = c.r8 - 96 + ((c.g8 - 96) + (c.b8 - 96) / 128.) / 128.
			var t = pow(2., z / 8.) - 1.
			if t < .9:
				continue
			var xy = (Vector2(x + .5, y + .5) * 2. - size) / size.y
			var ray = frame * Vector3(xy.x * aperture, -xy.y * aperture, -1.)
			var distance = sim.clearance * t
			var gap = sim.field(ray.normalized() * distance)
			hits += 1
			# Allow for packed depth rounding and float32 ancestor coordinates.
			if gap > distance * (tolerance + .0002):
				false_hits += 1
	hits_checked += hits
	if hits == 0:
		failures += 1


func approach(code: String, at: int):
	var probe = Shader.new()
	# Use log depth for the extended horizon, with two base-128 fractional
	# digits. Keep all channels clear of rounding errors near black.
	probe.code = code.left(at) + """
 float z=hit ? 8.*log2(1.+t) : 0.;
 ALBEDO=(vec3(floor(z),floor(fract(z)*128.),floor(fract(z*128.)*128.))+96.)/255.;
}
"""
	sim.mat.shader = probe
	for world in 3:
		for ultra in [false, true]:
			sim.ultra = ultra
			for seed_id in 3:
				for pace in [1., 4., 8.]:
					sim.begin(world, 3157817 + world + 3 * seed_id)
					for target in [0, 3, 8]:
						for tick in 30000:
							if sim.scale_index >= target:
								break
							sim.step(1. / 120., Vector2.ZERO, pace, 0)
						if sim.scale_index != target:
							failures += 1
						await check_surfaces(pace)
	if false_hits:
		failures += 1
	print("SURFACES checked=", hits_checked, " false_hits=", false_hits)


func transition_tick(world: int) -> int:
	sim.begin(world, 3157817 + world)
	for tick in 18000:
		sim.step(1. / 120., Vector2.ZERO, 1., 0)
		if sim.scale_index >= 7:
			return tick
	return -1


func sequence(world: int, at: int):
	sim.begin(world, 3157817 + world)
	for tick in at - 8:
		sim.step(1. / 120., Vector2.ZERO, 1., 0)
	var previous = PackedByteArray()
	var distant = 0
	var hits = 0
	var sky_changes = 0
	var peak = 0.
	var crossed = false
	for i in 17:
		var level = sim.scale_index
		sim.step(1. / 120., Vector2.ZERO, 1., 0)
		crossed = crossed or sim.scale_index != level
		var frame = await sample(.001)
		if i in [0, 8, 16]:
			# Same rays, but a different pixel footprint for the material.
			var low = await sample(.005)
			checks += 1
			if low != frame:
				failures += 1
		var changes = 0
		for j in range(0, frame.size(), 3):
			hits += int(frame[j] > 128)
			distant += int(frame[j + 2] > 128)
			if i and (frame[j] > 128) != (previous[j] > 128):
				changes += 1
		if i:
			pairs += 1
			peak = maxf(peak, 300. * changes / frame.size())
			sky_changes += changes
		previous = frame
	worst = maxf(worst, peak)
	if not crossed or hits == 0 or distant == 0 or peak > 2.:
		failures += 1
	print("TRACK world=", world, " ultra=", sim.ultra, " crossed=", crossed,
		" distant_samples=", distant, " sky_changes=", sky_changes, " peak_pct=", snappedf(peak,.001))


func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_process_input(false)
	game.silhouette.visible = false
	game.ui.visible = false
	game.quality = 1.
	game.apply_quality()
	sim = game.dive
	var code = sim.mat.shader.code
	var at = code.rfind(" ALBEDO=")
	if at < 0:
		quit(1)
		return
	var probe = Shader.new()
	probe.code = code.left(at) + """
 ALBEDO=vec3(hit ? 1. : 0., min(log2(1.+t)/20.,1.), hit && t>3. ? 1. : 0.);
}
"""
	sim.mat.shader = probe
	for world in 3:
		var tick = transition_tick(world)
		if tick < 8:
			failures += 1
			continue
		for ultra in [false, true]:
			sim.ultra = ultra
			await sequence(world, tick)
	await approach(code, at)
	print("BACKGROUND pairs=", pairs, " footprints=", checks,
		" max_pct=", snappedf(worst,.001), " failures=", failures)
	quit(1 if failures else 0)

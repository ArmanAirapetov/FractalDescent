extends SceneTree
# Instrument the shipping ray marcher. Red marks a hit, green encodes depth,
# blue marks distant geometry. No material animation can hide a missing wall.
var sim
var pairs = 0
var checks = 0
var failures = 0
var worst = 0.


func _initialize():
	run.call_deferred()


func sample(pixel: float):
	sim.pixel = pixel
	sim.draw(root.get_visible_rect().size.aspect(), 1.)
	await process_frame
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	return image.get_data()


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
 ALBEDO=vec3(hit ? 1. : 0., min(t/far_limit,1.), hit && t>3. ? 1. : 0.);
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
	print("BACKGROUND pairs=", pairs, " footprints=", checks,
		" max_pct=", snappedf(worst,.001), " failures=", failures)
	quit(1 if failures else 0)

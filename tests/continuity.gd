extends SceneTree
# Render two representations of the very same camera pose, with no animation
# between them. This isolates rebasing errors from normal motion and steering.
var game
var sim
var results = []
var failures = 0


func _initialize():
	run.call_deferred()


func sample():
	sim.draw(root.get_visible_rect().size.aspect(), 1.)
	await process_frame
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	if not image or image.is_empty():
		push_error("The continuity test requires a GPU and a visible viewport")
		quit(1)
		return PackedByteArray()
	image.convert(Image.FORMAT_RGB8)
	var data = image.get_data()
	# Prevent a blank viewport or failed shader from passing a comparison.
	var contrast = 0
	for i in range(3, data.size(), 1539):
		contrast = maxi(contrast, absi(data[i + 1] - data[1]))
	if contrast < 3:
		push_error("Unexpected flat frame")
		failures += 1
	return data


func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_process_input(false)
	game.hero.visible = false
	game.silhouette.visible = false
	game.ui.visible = false
	game.quality = .65
	game.apply_quality()
	sim = game.dive
	var worst = 0.
	var total = 0.
	var reverse = 0
	var overlap = 0
	for combination in 18:
		sim.ultra = combination >= 9
		var family = combination % 3
		sim.visual_style = int(combination / 3) % 3
		sim.begin(family, 3157817 + family)
		var count = 0
		var backs = 0
		var edges = 0
		# Constant local speed can spend longer in a gallery than the old wall boost.
		for f in 7200:
			sim.step(1. / 30., Vector2.ZERO, 1., 0)
			if sim.scale_index < 3:
				continue
			var into = sim.clearance <= .064 and sim.clearance >= .061 and count < 7
			var out = sim.clearance >= .199 and sim.clearance <= .204 and backs < 3
			var handoff = edges < 4 and absf(sim.clearance - sim.SHARE) < .002
			if not into and not out and not handoff:
				continue
			var actual = sim.clearance
			if handoff:
				edges += 1
				overlap += 1
				sim.clearance = sim.SHARE + 1.e-8
			if into:
				count += 1
			elif out:
				backs += 1
				reverse += 1
			var a = await sample()
			if into:
				sim.magnify()
			elif out:
				sim.withdraw()
			sim.clearance = sim.SHARE - 1.e-8 if handoff else sim.field()
			var b = await sample()
			if handoff:
				sim.clearance = actual
			var diff = 0
			var visible = 0
			for j in range(0, a.size(), 3):
				var error = (
					absi(a[j] - b[j]) + absi(a[j + 1] - b[j + 1]) + absi(a[j + 2] - b[j + 2])
				)
				diff += error
				if error > 60:
					visible += 1
			var mean = float(diff) / a.size()
			var fraction = 300. * visible / a.size()
			total += mean
			worst = maxf(worst, mean)
			results.append(mean)
			if mean > 1.5 or fraction > 2.0:
				failures += 1
			print(
				"PAIR profile=",
				"Ultra" if sim.ultra else "Performance",
				" visual=",
				sim.STYLES[sim.visual_style],
				" family=",
				family,
				" layer=",
				sim.scale_index,
				" edge=",
				handoff,
				" into=",
				into,
				" diff=",
				snappedf(mean, .001),
				" percent=",
				snappedf(fraction, .01)
			)
			if count == 7 and backs == 3 and edges == 4:
				break
	print(
		"SUMMARY pairs=",
		results.size(),
		" reverse=",
		reverse,
		" edges=",
		overlap,
		" mean=",
		snappedf(total / maxi(1, results.size()), .001),
		" worst=",
		snappedf(worst, .001),
		" failures=",
		failures
	)
	quit(1 if failures or results.size() != 252 or reverse != 54 or overlap != 72 else 0)

extends SceneTree
# Runs outside the shipped game, with XDG_DATA_HOME set to a disposable folder.
var errors = 0


func check(condition: bool, reason: String):
	if not condition:
		errors += 1
		if errors <= 10:
			push_error(reason)


func _initialize():
	run.call_deferred()


func probe_dive(sim, style: int, variant: int):
	var key = 3157817 + variant
	sim.begin(style, key)
	# Fly straight at a flat face, an arbitrary far corner, or a normal start.
	if variant == 0:
		sim.orient = Basis.looking_at(Vector3(.85, .52, .2).normalized(), Vector3.UP)
	elif variant == 1:
		sim.orient = Basis.looking_at(Vector3(.64, -.54, -.57).normalized(), Vector3.UP)
	sim.velocity = -sim.orient.z
	var direction = sim.velocity
	var max_scale = 0
	var smallest = 10.
	var biggest = 0.
	var total = 18000 if variant == 0 else 3600
	for tick in total:
		var prev = sim.clearance
		var prior = sim.scale_index
		var steering = Vector2.ZERO
		if variant == 2 and tick % 522 < 80:
			steering = Vector2.from_angle(tick * .021) * .7
		sim.step(1. / 30., steering, 1., style)
		var world_step = sim.clearance * pow(3., prior - sim.scale_index) / prev
		check(world_step > .944 and world_step < 1.06, "distance discontinuity on change of cell")
		check(sim.eye.is_finite() and sim.clearance > .0001, "invalid state")
		if variant != 2:
			check((-sim.orient.z).dot(direction) > .9999, "heading changed without touch")
		smallest = minf(smallest, sim.clearance)
		biggest = maxf(biggest, sim.clearance)
		max_scale = maxi(max_scale, sim.scale_index)
	check(max_scale >= 3, "insufficient magnification")
	check(sim.history.size() <= 96, "scale history overflow")
	print(
		"Flight ",
		style,
		"/",
		variant,
		" simulated seconds ",
		total / 30,
		" max magnification exponent ",
		max_scale,
		" range ",
		snappedf(smallest, .001),
		"–",
		snappedf(biggest, .001)
	)


func compare_rates(sim, style: int):
	var states = []
	for rate in [30, 60, 120]:
		sim.begin(style, 3157817 + style)
		for second in 12:
			var drag = Vector2(.5, -.2) if second % 4 == 2 else Vector2.ZERO
			for tick in rate:
				sim.step(1. / rate, drag, 1., style)
		states.append([sim.scale_index, sim.eye, sim.orient, sim.velocity])
	check(states[0] == states[1] and states[0] == states[2], "motion depends on frame rate")
	print("Consistent trajectory at 30, 60 and 120 Hz in world ", style)


func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.update_view(1. / 60.)
	var menu_eye = game.dive.eye
	var menu_orientation = game.dive.orient
	var menu_size = game.silhouette.size
	game.menu("start")
	check(game.dive.eye == menu_eye and game.dive.orient == menu_orientation, "jump on start")
	game._process(1. / 60.)
	check(game.silhouette.size.distance_to(menu_size) < 1., "jump in flyer size on start")
	var pt = Vector2(150, 481)
	game.touch(0, pt, true)
	game.motion(0, pt + Vector2(70, -16))
	for i in 30:
		game.flight(1. / 60.)
	check(game.dive.angular.x > .5 and game.dive.angular.y > 0., "drag not steering")
	game.touch(0, pt + Vector2(70, -16), false)
	check(game.flip >= 1., "steering triggered a flip")
	game.touch(0, pt, true)
	for i in 36:
		game.flight(1. / 60.)
	game.motion(0, pt + Vector2(-51, 0))
	game.flight(1. / 60.)
	check(game.brake > .9 and game.pace < .6 and game.stick.x < 0., "no steering while braking")
	game.touch(0, pt, false)
	game.touch(0, pt, true)
	game.touch(0, pt, false)
	game.flight(1. / 60.)
	check(game.flip < .1 and game.burst > 0., "missing somersault")
	game.menu("pause")
	var here = game.dive.eye
	game._process(.05)
	check(game.dive.eye == here, "motion while paused")
	game.menu("resume")
	for style in 3:
		compare_rates(game.dive, style)
		for variant in 3:
			probe_dive(game.dive, style, variant)
		game.menu("home")
		game.menu("hero+")
		game.menu("world+")
		game.menu("expedition")
		var original_key = game.active.world_key
		var old_style = game.active.style
		game.pos = game.active.site
		game.dist = 14.996
		game.flight(.02)
		check(game.active.awake and game.active.discovered, "failed activation")
		game.pos = Vector2.ZERO
		for tick in 530:
			game._process(1. / 60.)
			if game.active.level > 0:
				break
		check(game.active.level == 1 and game.active.style != old_style, "failed hidden descent")
		game.menu("journal")
		game.menu("load0")
		check(
			game.active.world_key == original_key and game.active.style == old_style,
			"journal did not restore generator"
		)
		check(game.dist == 0 and game.pos == Vector2.ZERO, "journal did not restore entry position")
		await process_frame
	game.queue_free()
	await process_frame
	var fresh = load("res://main.tscn").instantiate()
	root.add_child(fresh)
	check(fresh.journal.size() == 3, "journal persistence")
	print("RESULT errors=", errors)
	quit(1 if errors else 0)

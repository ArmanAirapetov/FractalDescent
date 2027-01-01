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
	var palette = []
	for name in ["sky", "body", "lit", "ember"]:
		palette.append(sim.mat.get_shader_parameter(name))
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
		if tick % 300 == 0:
			sim.draw(.45, 1.)
			for i in 4:
				var channel = ["sky", "body", "lit", "ember"][i]
				check(sim.mat.get_shader_parameter(channel) == palette[i], "palette drift")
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
	var initial_style = sim.visual_style
	for rate in [30, 60, 120]:
		sim.visual_style = initial_style
		sim.begin(style, 3157817 + style)
		for second in 12:
			# The 30 Hz reference keeps a single style throughout the flight.
			if rate != 30:
				sim.visual_style = second % 3
				sim.draw(.45, 1.)
			var drag = Vector2(.5, -.2) if second % 4 == 2 else Vector2.ZERO
			for tick in rate:
				sim.step(1. / rate, drag, 1., style)
		states.append([sim.scale_index, sim.eye, sim.orient, sim.velocity])
	sim.visual_style = initial_style
	check(states[0] == states[1] and states[0] == states[2], "motion depends on style or rate")
	print("Identical trajectory across styles at 30, 60 and 120 Hz in world ", style)


func flight_state(game):
	var sim = game.dive
	return [
		sim.world_seed, sim.family, sim.shift, sim.phase, sim.width, sim.noise.state,
		sim.eye, sim.orient, sim.angular, sim.velocity, sim.bank, sim.scale_index,
		sim.clearance, sim.clock, sim.elapsed, sim.exposure, sim.log_view,
		sim.history.duplicate(true), game.run_time, game.time, game.launch, game.flip,
		game.burst, game.brake, game.pace, game.cruise_speed, game.aim, game.stick, game.hand,
		game.hero.body.transform, game.silhouette.position, game.silhouette.size
	]


func press(game, code: int):
	var key = InputEventKey.new()
	key.pressed = true
	key.keycode = code
	game._input(key)


func key_style(game, index: int):
	press(game, KEY_1 + index)


func speed_gesture(game, y: float, dy: float):
	var first = Vector2(125, y)
	var second = Vector2(220, y)
	game.touch(2, first, true)
	game.touch(3, second, true)
	game.motion(2, first + Vector2(0, dy))
	game.motion(3, second + Vector2(0, dy))
	game.touch(2, first + Vector2(0, dy), false)
	game.motion(3, second + Vector2(95, -10))
	for i in 20:
		game.flight(1. / 60.)
	game.touch(3, second, false)
	check(game.stick == Vector2.ZERO and game.hand == -1 and game.fingers.is_empty()
		and not game.changing_speed and not game.slowing and game.flip == 1.
		and game.brake == 0. and game.burst == 0., "stray gesture after speed change")


func check_speed(game):
	for i in 180:
		game.flight(1. / 60.)
	speed_gesture(game, 560, -95)
	check(game.cruise_speed == 2., "fine speed gesture")
	speed_gesture(game, 560, -73)
	check(game.cruise_speed == 4., "fast speed gesture")
	speed_gesture(game, 180, 163)
	check(game.cruise_speed == 1., "reverse speed gesture")
	speed_gesture(game, 560, -300)
	check(game.cruise_speed == 8. and game.speed_timer > 1., "two-finger acceleration")
	press(game, KEY_PLUS)
	check(game.cruise_speed == 8., "keyboard exceeded 8x")
	game.menu("pause")
	var frozen = flight_state(game)
	game.menu("ultra")
	press(game, KEY_0)
	game._process(.05)
	check(game.dive.ultra and Engine.max_fps == 60 and flight_state(game) == frozen,
		"Ultra changed flight state")
	game.menu("performance")
	check(not game.dive.ultra and Engine.max_fps == 60 and flight_state(game) == frozen,
		"Performance changed flight state")
	game.menu("ultra")
	game.menu("resume")
	check(game.cruise_speed == 8., "resume lost speed")
	speed_gesture(game, 190, 420)
	var eye = game.dive.eye
	var basis = game.dive.orient
	var clock = game.dive.clock
	game.touch(1, Vector2(162, 443), true)
	game.motion(1, Vector2(85, 473))
	for i in 100:
		game.flight(1. / 60.)
	game.touch(1, Vector2(85, 473), false)
	check(game.pace == 0. and game.dive.eye == eye and game.dive.clock > clock
		and game.dive.orient != basis and game.speed_timer == 0., "hover, look or HUD")
	press(game, KEY_R)
	press(game, KEY_PLUS)
	check(game.cruise_speed == 1.25, "keyboard speed")
	press(game, KEY_MINUS)
	var wheel = InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	game._input(wheel)
	check(game.cruise_speed == .75, "mouse wheel")
	press(game, KEY_0)
	check(game.cruise_speed == 0., "keyboard hover")
	print("Speed gesture, handoff, hover, look, HUD, keyboard, wheel and paused quality OK")


func compare_flight_rates(game):
	var states = []
	for rate in [30, 60, 120]:
		game.menu("home")
		game.menu("ultra" if rate == 30 else "performance")
		game.preview_seed = 3157832
		game.setup_dive(game.preview_seed)
		game.menu("start")
		check(game.cruise_speed == 1., "new flight retained speed")
		var angle = rad_to_deg(asin(game.dive.orient.z.y))
		check(angle > 54.9 and angle < 70.1, "launch angle")
		for second in 15:
			if second == 2:
				game.set_cruise(0.)
			elif second == 4:
				game.set_cruise(8.)
			elif second == 11:
				game.set_cruise(.25)
			game.stick = Vector2(.12, -.25) if second == 3 else Vector2.ZERO
			for tick in rate:
				game.flight(1. / rate)
		var sim = game.dive
		states.append([sim.eye, sim.orient, sim.velocity, sim.scale_index, sim.clock, game.pace])
		check(sim.scale_index >= 3, "shallow accelerated descent")
	check(states[0] == states[1] and states[1] == states[2], "trajectory depends on profile")
	game.menu("pause")
	game.menu("ultra")
	print("Identical launch, hover and 8x descent at 30, 60, 120 Hz, depth ", states[0][3])


func compare_styles(game):
	game.menu("compare")
	check(game.mode == "compare" and game.compare_controls, "missing comparison controls")
	var frozen = flight_state(game)
	for i in [2, 0, 1]:
		game.menu("style" + str(i))
		game._process(.05)
		check(game.dive.visual_style == i, "comparison selector")
		check(game.dive.mat.get_shader_parameter("visual_style") == i, "material mismatch")
		check(game.hero.material.get_shader_parameter("visual_style") == i, "pilot mismatch")
		check(flight_state(game) == frozen, "comparison advanced the simulation")
	game.touch(0, Vector2(175, 415), true)
	check(not game.compare_controls, "cannot hide comparison controls")
	key_style(game, 2)
	game.back()
	check(game.mode == "pause", "comparison did not return to pause")
	key_style(game, 1)
	check(game.mode == "compare" and game.dive.visual_style == 1, "paused shortcut")
	check(flight_state(game) == frozen, "paused keyboard shortcut changed pose")
	game.menu("resume")
	print("All three materials preserve the frozen scene and pilot pose")


class MotionProbe extends "res://dive.gd":
	var displacement: Vector3

	func advance(delta: Vector3):
		# Withdrawing also calls advance() to restore a parent cell.
		if displacement == Vector3.ZERO:
			displacement = delta
		super.advance(delta)


func check_pace(world: int):
	var sim = MotionProbe.new()
	for pace in [.25, 1., 2., 4., 8.]:
		sim.begin(world, 3157817 + world)
		var worst = 0.
		var rebases = 0
		var rounding = 0.
		var glides = 0
		for tick in int(120 * 45 / pace):
			var level = sim.scale_index
			var gap = sim.clearance
			var before = sim.travel
			var previous = sim.eye
			sim.displacement = Vector3.ZERO
			var turn = Vector2(.92, .33) if tick % 1200 < 168 else Vector2.ZERO
			sim.step(1. / 120., turn, pace, world)
			# Reconstruct the actual displacement in the previous cell.
			var delta = sim.wrap_cell(sim.eye - previous)
			if level < sim.scale_index:
				delta = sim.history.back()[4] - before
			if level > sim.scale_index:
				delta = sim.wrap_cell(sim.eye * 3. + sim.shift - previous)
			rebases += int(level != sim.scale_index)
			# Accumulated float32 rounding is largest when restoring the parent.
			rounding = maxf(rounding, delta.distance_to(sim.displacement))
			var fraction = sim.displacement.length() / gap
			var error = absf(120. * fraction / (.89 * pace) - 1.)
			worst = maxf(worst, error)
			var relative = sim.clearance * pow(3., level - sim.scale_index) / gap
			if absf(relative - 1.) < fraction * .1:
				glides += 1
			check(sim.clearance > 0. and sim.eye.is_finite(), "unsafe approach")
		check(rounding < .00001, "world position drift")
		check(worst < .000001 and glides > 0 and rebases > 0, "pace drift or untested walls")
		print("PACE world=", world, " x=", pace, " glides=", glides, " rebases=", rebases,
			" max_rounding=", snappedf(rounding, .00000001), " max_error_pct=", snappedf(worst * 100., .000001))


func check_settings(game):
	var prefs = game.dive.prefs
	check(prefs.preset == 1 and prefs.effects == [30,25,0,15,35,0,15,50,50],
		"Soft defaults")
	check(prefs.levels == [70,35,60,50] and not prefs.muted, "mix defaults")
	var frozen = flight_state(game)
	game.menu("settings")
	for preset in 3:
		game.menu("preset" + str(preset))
		check(prefs.effects.slice(0, 7) == prefs.VALUES[preset], "preset mismatch")
		game._process(.03)
		check(flight_state(game) == frozen, "settings preview moved")
	game.menu("reset")
	game.menu("audio")
	game.menu("mute")
	check(prefs.muted, "mute")
	game.menu("reset")
	check(not prefs.muted and prefs.levels == prefs.MIX, "audio reset")
	game.back()
	check(game.mode == "home" and prefs.preset == 1, "settings return")
	game.menu("start")
	game.set_cruise(8.)
	for i in 240:
		game.flight(1. / 60.)
		game.update_view(1. / 60.)
	var diameter = game.silhouette.size
	var aperture = game.dive.mat.get_shader_parameter("aperture")
	press(game, KEY_SPACE)
	for i in 100:
		game.flight(1. / 60.)
		game.update_view(1. / 60.)
		check(game.pace == 8. and game.silhouette.size.is_equal_approx(diameter)
			and game.dive.mat.get_shader_parameter("aperture") == aperture, "flip at 8x")
	game.menu("pause")
	game.menu("settings")
	await process_frame
	var rect = game.ui.buttons["slider0"]
	game.touch(0, rect.get_center(), true)
	game.motion(0, rect.end)
	game.touch(0, rect.end, false)
	check(prefs.preset == -1 and prefs.effects[0] == 100, "custom drag")
	game.menu("audio")
	await process_frame
	rect = game.ui.buttons["slider2"]
	game.touch(0, rect.get_center(), true)
	game.touch(0, rect.get_center(), false)
	check(prefs.levels[2] == 50, "audio drag")
	game.back()
	check(game.mode == "pause", "settings did not return to pause")
	game.menu("home")
	print("Visual and audio settings, frozen preview and 8x flip OK")


func check_audio(game):
	var audio = game.sound
	game.menu("home")
	game.menu("start")
	for i in 90:
		audio.mix_frame(.05, game)
	check(audio.music.playing and audio.wind.playing and audio.rooms[game.map_id].playing,
		"missing loop")
	var music = audio.music.get_stream_playback()
	var volume = audio.music.volume_linear
	game.set_cruise(0.)
	for i in 110:
		game.flight(.05)
		audio.mix_frame(.05, game)
	check(audio.wind.volume_linear < .0001, "hover wind")
	game.menu("pause")
	for i in 40:
		audio.mix_frame(.05, game)
	check(audio.music.volume_linear < volume * .4 and not audio.wind.playing, "pause mix")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(audio.music.stream_paused, "focus mute")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	game.menu("home")
	game.menu("world+")
	for i in 90:
		audio.mix_frame(.05, game)
	check(not audio.music.stream_paused and music == audio.music.get_stream_playback()
		and audio.rooms[game.map_id].playing, "world or focus interrupted score")
	game.menu("settings")
	game.menu("audio")
	game.menu("mute")
	for i in 35:
		audio.mix_frame(.05, game)
	for player in audio.get_children():
		check(player.volume_linear == 0., "mute leaked")
	game.back()
	print("Loops, hover fade, pause, focus, cross-world music and mute OK")


func check_range():
	var sim = preload("res://dive.gd").new()
	for world in 3:
		sim.begin(world, [808011870, 3157818, 3157819][world])
		var previous = Vector2(log(sim.clearance), sim.log_view)
		var rate = Vector2.ZERO
		var variation = Vector2.ZERO
		var entries = 0
		var exits = 0
		for i in 1200:
			var level = sim.scale_index
			var t = i / 60.
			sim.step(1. / 60., Vector2(.45 * sin(t * 1.52), .26 * cos(t * 1.29)), 8., world)
			if level < sim.scale_index:
				entries += 1
			if level > sim.scale_index:
				exits += 1
			# Both ranges in the initial cell's units, even across a rebase.
			var raw = log(sim.clearance) - sim.scale_index * sim.LOG_SCALE
			var filtered = raw + log(sim.viewing_scale())
			var delta = Vector2(raw, filtered) - previous
			check(absf(delta.y) < .13, "optical range jumped on a cell boundary")
			if i > 0:
				variation += (delta - rate).abs()
			rate = delta
			previous = Vector2(raw, filtered)
		check(entries > 0 and exits > 0, "range test did not cross cells in both directions")
		check(variation.y < .5 * variation.x, "range filter failed to suppress abrupt zoom")
		var frozen = sim.viewing_scale()
		sim.step(.05, Vector2.RIGHT, 0., world)
		check(frozen == sim.viewing_scale(), "optical range drift during hover")
		print("RANGE world=", world, " in=", entries, " out=", exits,
			" change in log-scale rate, raw/filtered=", variation)


func check_frame_timing(game):
	var elapsed = 0.
	var motion = 0.
	var jitter = 0.
	for i in 180:
		var dt = 1. / 60.
		if i < 120:
			dt += .005 if i % 2 == 0 else -.005
		elapsed += dt
		var step = game.motion_interval(dt)
		motion += step
		jitter += absf(step - 1. / 60.)
	check(absf(motion - elapsed) < .000001 and jitter < .2, "uneven or drifting frame timing")
	for profile in [true, false]:
		game.dive.ultra = profile
		game.configure_graphics()
		var ceiling = game.quality
		game.adapt_quality(22., 26.)
		check(game.light_target == 0. and game.quality == ceiling, "lighting must adapt first")
		for i in 20:
			game.adapt_quality(22., 26.)
		check(game.quality < ceiling and game.quality >= .17, "unbounded rendering cost")
		check(Engine.max_fps == 60, "free flight fell back to 30 fps")
		for i in 640:
			game.adapt_quality(16.7, 18.)
		check(game.quality == ceiling and game.light_target == 1., "quality did not recover")
	game.configure_graphics()


func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.update_view(1. / 60.)
	check(game.dive.visual_style == 0, "Lumina must be the default")
	check(not game.dive.ultra, "Performance must be the default")
	check_range()
	check_frame_timing(game)
	await check_settings(game)
	game.update_view(0.)
	var preview = flight_state(game)
	game.menu("style2")
	check(game.dive.visual_style == 2 and flight_state(game) == preview, "preview changed")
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
	var steering = flight_state(game)
	key_style(game, 0)
	check(game.dive.visual_style == 0 and flight_state(game) == steering, "style interrupted drag")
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
	compare_styles(game)
	check_speed(game)
	compare_flight_rates(game)
	for style in 3:
		check_pace(style)
		compare_rates(game.dive, style)
		for variant in 3:
			probe_dive(game.dive, style, variant)
		game.menu("home")
		game.menu("hero+")
		game.menu("world+")
		game.menu("expedition")
		var prior = game.cruise_speed
		press(game, KEY_0)
		check(Engine.max_fps == 60 and game.cruise_speed == prior, "expedition speed leak")
		key_style(game, 2)
		game.menu("pause")
		game.menu("compare")
		check(game.mode == "pause" and game.dive.visual_style == 1, "expedition style leak")
		check(not game.hero.material.get_shader_parameter("in_dive"), "expedition lighting")
		game.menu("resume")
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
	check_audio(game)
	game.queue_free()
	await process_frame
	var fresh = load("res://main.tscn").instantiate()
	root.add_child(fresh)
	check(fresh.dive.ultra, "quality persistence")
	check(fresh.journal.size() == 3, "journal persistence")
	check(fresh.dive.visual_style == 1, "visual style persistence")
	check(fresh.dive.prefs.effects[0] == 100 and fresh.dive.prefs.preset == -1
		and fresh.dive.prefs.levels[2] == 50 and fresh.dive.prefs.muted, "settings persistence")
	fresh.queue_free()
	await create_timer(.25).timeout
	print("RESULT errors=", errors)
	quit(1 if errors else 0)

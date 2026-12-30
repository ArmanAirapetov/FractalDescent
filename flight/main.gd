extends Node3D
const World = preload("res://world.gd")
const Hero = preload("res://hero.gd")
const Hud = preload("res://hud.gd")
const MAPS = ["Living Architecture", "Organic Abyss", "Geometric Labyrinth"]
const HEROES = ["Winged Explorer", "Freefall Figure", "Alien Manta"]
const BOOK = "user://landmarks_v1.json"
const TUNE_SPEED = [5.85, 6.25, 5.55]
const TURN_RATE = [7.7, 7.3, 8.4]
var mode = "home"
var return_mode = "home"
var map_id = 0
var hero_id = 0
var hero: Hero
var cam = Camera3D.new()
var ui: Control
var root_seed: int
var journal: Array = []
var page = 0
var active: World
var prev: World
var previews = {}
var spawn_list: Array[int] = []
var sky_mat = ShaderMaterial.new()
var box = BoxMesh.new()
var gem = SphereMesh.new()
var pos = Vector2.ZERO
var velocity = Vector2.ZERO
var dist = 0.
var local_scale = 1.
var next_gate = -1
var time = 0.
var run_time = 0.
var flip = 1.
var burst = 0.
var brake = 0.
var pace = 1.
var hand = -1
var origin: Vector2
var held = 0.
var dragging = false
var slowing = false
var stick = Vector2.ZERO
var notice = ""
var notice_time = 0.
var flash = 0.
var saved_entry = {}
var quality = 0.78
var last_perf = 0
var samples: Array[float] = []
var misses = 0
var last_stamp = 0
var fps30 = false
var diving = true
var dive = preload("res://dive.gd").new()
var field_quad: MeshInstance3D
var default_quality = .78
var hidden_hud = 0.
var tap_count = 0
var did_brake = false
var did_steer = false


func _ready():
	randomize()
	get_tree().auto_accept_quit = false
	get_tree().quit_on_go_back = false
	DisplayServer.screen_set_keep_on(true)
	gem.radial_segments = 8
	gem.rings = 3
	gem.radius = .5
	gem.height = 1.
	cam.near = .024
	cam.far = 120.
	cam.fov = 76.
	add_child(cam)
	var sky = MeshInstance3D.new()
	field_quad = sky
	var screen = QuadMesh.new()
	screen.size = Vector2(2, 2)
	sky.mesh = screen
	sky_mat.shader = preload("res://sky.gdshader")
	sky.material_override = sky_mat
	sky.extra_cull_margin = 100.
	cam.add_child(sky)
	sky.position.z = -2.
	if FileAccess.file_exists(BOOK):
		var list = JSON.parse_string(FileAccess.get_file_as_string(BOOK))
		if list is Array:
			for item in list:
				if (
					item is Dictionary
					and item.has_all(["seed", "key", "style", "level", "name", "xy", "motion"])
				):
					journal.append(item)
	if OS.has_feature("web"):
		quality = .67
	default_quality = quality
	get_viewport().scaling_3d_scale = quality
	ui = Hud.new()
	ui.game = self
	var layer = CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reset_hero()
	new_world(3157817, map_id, 0)
	setup_dive(3157817)
	last_perf = Time.get_ticks_msec()


func setup_dive(k: int):
	diving = true
	for node in get_children():
		if node is World:
			node.visible = false
	field_quad.material_override = dive.mat
	dive.begin(map_id, k)
	spawn_list.clear()
	quality = .38 if OS.has_feature("android") else .72
	if OS.has_feature("web"):
		quality = .54
	apply_quality()
	hidden_hud = 0.
	cam.transform = Transform3D.IDENTITY
	samples.clear()
	misses = 0
	fps30 = false
	Engine.max_fps = 60


func apply_quality():
	get_viewport().scaling_3d_scale = quality


func expedition():
	diving = false
	field_quad.material_override = sky_mat
	quality = default_quality
	apply_quality()
	samples.clear()
	misses = 0
	fps30 = false
	Engine.max_fps = 60


func reset_hero():
	if hero:
		hero.queue_free()
	hero = Hero.new()
	add_child(hero)
	hero.build(hero_id)


func new_world(k: int, s: int, d: int):
	for c in get_children():
		if c is World:
			c.queue_free()
	prev = null
	previews.clear()
	active = World.new()
	active.setup(k, s, d, box, gem)
	add_child(active)
	spawn_list = [0, 1, 2]
	dist = 0.
	velocity = Vector2.ZERO
	pos = Vector2.ZERO
	next_gate = -1
	local_scale = 1.
	flip = 1.
	burst = 0.
	brake = 0.
	pace = 1.
	notice_time = 0.
	run_time = 0.
	cancel_touch()
	store_entry()


func store_entry():
	saved_entry = {
		"seed": root_seed,
		"key": active.world_key,
		"style": active.style,
		"level": active.level,
		"name": active.site_name,
		"xy": [pos.x, pos.y],
		"motion": [velocity.x, velocity.y]
	}


func spawn_branch(i: int):
	if previews.has(i):
		return
	var room = World.new()
	var gate = active.portals[i]
	var ratio = World.HIDDEN if i == 3 else World.REDUCTION
	room.setup(active.children_keys[i], active.styles[i], active.level + 1, box, gem)
	room.position = Vector3(gate.x, gate.y, -World.LENGTH)
	room.scale = Vector3.ONE * ratio
	add_child(room)
	previews[i] = room


func enter_gate():
	var idx = next_gate
	spawn_branch(idx)
	var target: World = previews[idx]
	var offset = target.position
	var ratio = target.scale.x
	var old_style = active.style
	if prev:
		prev.queue_free()
	prev = active
	# Invert the child's affine transform for everything still visible behind us.
	prev.position = -offset / ratio
	prev.scale = Vector3.ONE / ratio
	for j in previews:
		if j != idx:
			previews[j].queue_free()
	previews.clear()
	pos = (pos - active.portals[idx]) / ratio
	dist = (dist - World.LENGTH) / ratio
	active = target
	active.transform = Transform3D.IDENTITY
	spawn_list = [0, 1, 2]
	next_gate = -1
	local_scale = 1.
	store_entry()
	if old_style != active.style:
		message(MAPS[active.style], 2.0)
	print(
		"ENTER layer=",
		active.level,
		" world=",
		active.style,
		" gate=",
		idx,
		" time=",
		snappedf(run_time, .1)
	)


func message(msg: String, duration: float = 1.85):
	notice = msg
	notice_time = duration


func record_site():
	active.discovered = true
	for item in journal:
		if int(item.key) == active.world_key:
			return
	journal.push_front(saved_entry.duplicate(true))
	var save = FileAccess.open(BOOK, FileAccess.WRITE)
	if save:
		save.store_string(JSON.stringify(journal))
		save.close()
		message("Discovered   ·   " + active.site_name)
	else:
		message("Discovery saved for this session")


func cancel_touch():
	hand = -1
	stick = Vector2.ZERO
	held = 0.
	dragging = false
	slowing = false


func touch(id: int, at: Vector2, down: bool):
	if down:
		if hand != -1:
			return
		var action = ui.hit(at)
		if action != "":
			menu(action)
		elif mode == "flight":
			hand = id
			origin = at
			held = 0.
	elif hand == id:
		if (
			mode == "flight"
			and not dragging
			and not slowing
			and held < .24
			and at.distance_to(origin) < 10.
			and flip >= 1.
		):
			flip = 0.
			burst = 1.16
			tap_count += 1
			print("FLIP")
		cancel_touch()


func motion(id: int, at: Vector2):
	if hand != id:
		return
	var diff = at - origin
	if diff.length() > 9.:
		dragging = true
		did_steer = true
	if dragging:
		stick = (Vector2(diff.x, -diff.y) / 74.).limit_length(1.)


func _input(e):
	if e is InputEventScreenTouch:
		touch(e.index, e.position, e.pressed)
	elif e is InputEventScreenDrag:
		motion(e.index, e.position)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		touch(99, e.position, e.pressed)
	elif e is InputEventMouseMotion:
		motion(99, e.position)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE, KEY_P:
				back()
			KEY_SPACE, KEY_ENTER:
				if mode == "home":
					menu("start")
				elif mode == "pause":
					menu("resume")
				elif mode == "flight":
					touch(100, Vector2(170, 490), true)
					touch(100, Vector2(170, 490), false)


func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		back()
	if (
		(what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED)
		and mode == "flight"
	):
		menu("pause")


func back():
	if mode == "flight":
		menu("pause")
	elif mode == "pause":
		menu("resume")
	elif mode == "home":
		if OS.has_feature("android"):
			get_tree().quit()
	else:
		menu("back")


func menu(action: String):
	cancel_touch()
	match action:
		"world+", "world-":
			map_id = posmod(map_id + (1 if action == "world+" else -1), 3)
			setup_dive(3157817 + map_id)
		"hero+", "hero-":
			hero_id = posmod(hero_id + (1 if action == "hero+" else -1), 3)
			reset_hero()
		"start", "expedition":
			root_seed = randi_range(1, 2147483646)
			if action == "start":
				time = 0.
				setup_dive(root_seed)
				run_time = 0.
				flip = 1.
				burst = 0.
				brake = 0.
				pace = 1.
				flash = 0.
				notice_time = 0.
				velocity = Vector2.ZERO
			else:
				expedition()
				new_world(root_seed, map_id, 0)
			mode = "flight"
			print("FLIGHT seed=", root_seed, " style=", map_id, " suit=", hero_id)
		"pause":
			mode = "pause"
		"resume":
			mode = "flight"
		"home":
			mode = "home"
			setup_dive(3157817 + map_id)
		"journal", "guide":
			return_mode = mode
			mode = action
			page = 0
		"back", "close":
			mode = return_mode
		"prev":
			page = maxi(0, page - 1)
		"next":
			page += 1
		_:
			if action.begins_with("load"):
				var item = journal[action.substr(4).to_int()]
				root_seed = int(item.seed)
				expedition()
				new_world(int(item.key), int(item.style), int(item.level))
				pos = Vector2(item.xy[0], item.xy[1])
				velocity = Vector2(item.motion[0], item.motion[1])
				store_entry()
				mode = "flight"
				message("Revisiting   ·   " + item.name)
	ui.queue_redraw()


func flight(dt: float):
	run_time += dt
	if hand != -1:
		held += dt
		if held >= .24 and not dragging and not slowing:
			slowing = true
			did_brake = true
			print("BRAKE")
	var keys = Input.get_vector("ui_left", "ui_right", "ui_down", "ui_up")
	var turn = stick if keys == Vector2.ZERO else keys
	brake = move_toward(brake, 1. if slowing or Input.is_key_pressed(KEY_SHIFT) else 0., dt * 5.8)
	flip = minf(1., flip + dt / .88)
	burst = maxf(0., burst - dt)
	var boost = 1. + smoothstep(0., .55, burst) * (1.45 if hero_id == 1 else 1.)
	pace = lerpf(pace, lerpf(boost, .29, brake), 1. - exp(-dt * 8.))
	if diving:
		hidden_hud += dt
		dive.step(dt, turn, pace * [1., 1.09, .93][hero_id], hero_id)
		return
	var normal_speed = TUNE_SPEED[hero_id]
	velocity = velocity.lerp(
		turn * TURN_RATE[hero_id] * lerpf(1., .88 if hero_id == 2 else .61, brake),
		1. - exp(-dt * (9.5 if hero_id == 2 else 7.5))
	)
	var remaining = World.LENGTH - dist
	var chosen = 0
	for i in 4 if active.awake else 3:
		if (
			pos.distance_squared_to(active.portals[i])
			< pos.distance_squared_to(active.portals[chosen])
		):
			chosen = i
	if remaining < 7.4 and next_gate < 0:
		next_gate = chosen
	var goal = active.portals[next_gate if next_gate >= 0 else chosen]
	var scale_to = World.HIDDEN if next_gate == 3 else World.REDUCTION
	local_scale = lerpf(scale_to, 1., smoothstep(0., 8., remaining))
	pos += velocity * dt * local_scale
	# Deflect glancing hits and funnel the last few metres into the chosen opening.
	pos = pos.limit_length(5.62)
	if next_gate >= 0:
		var clearance = scale_to * 4.34 + smoothstep(0., 7.4, remaining) * 5.4
		pos = goal + (pos - goal).limit_length(clearance)
		if turn.length() < .08:
			pos = pos.lerp(goal, 1. - exp(-2.15 * dt))
	var old = dist
	dist += dt * normal_speed * pace * local_scale
	if active.has_site:
		var r = pos.distance_to(active.site)
		if not active.discovered and absf(dist - 15.) < 4.1 and r < 4.45:
			record_site()
		if old < 15. and dist >= 15. and r < 1.78:
			active.awake = true
			spawn_list.push_front(3)
			flash = 1.
			message("Awakened   ·   Gold passage open", 2.65)
			print("AWAKEN ", active.site_name)
	if dist >= World.LENGTH:
		enter_gate()
	if prev and dist > 5.:
		prev.queue_free()
		prev = null


func update_view(dt: float):
	var home = mode == "home" or (mode in ["journal", "guide"] and return_mode == "home")
	if diving:
		if home:
			dive.step(dt * .21, Vector2.ZERO, 1., hero_id)
		dive.draw(get_viewport().get_visible_rect().size.aspect(), pace)
		var turn = dive.angular * .55
		cam.fov = 72.
		hero.position = Vector3(-turn.x * .35, -.23 + turn.y * .25, -4.15)
		hero.scale = Vector3.ONE * (.395 if home else .169)
		hero.pose(time, turn, brake, flip)
		if home:
			hero.position.y = .1 * sin(time * 1.25)
			hero.rotation.z += sin(time * .86) * .14
		return
	var steer = velocity / TURN_RATE[hero_id]
	var tilt = sin(time * .34) * .095 if home else 0.
	var center = Vector2(sin(time * .22) * 1.1, cos(time * .34) * .5) if home else pos
	var z = -dist if not home else -2.7 + sin(time * .26) * 1.1
	var follow = Vector3(center.x, center.y, z)
	cam.position = follow + Vector3(-steer.x * .38, .29 - steer.y * .3, 4.15) * local_scale
	cam.rotation.z = tilt - steer.x * .115
	cam.fov = lerpf(cam.fov, 76. + (pace - 1.) * 7., 1. - exp(-dt * 5.))
	hero.position = follow
	hero.scale = Vector3.ONE * local_scale * (.497 if home else .254)
	hero.pose(time, steer, brake, flip)
	if home:
		hero.position.y += sin(time * 1.42) * .1 + .21
		hero.rotation.z = sin(time * .91) * .16
	var haze: Vector3 = active.haze_color
	sky_mat.set_shader_parameter("tint", haze)
	active.material.set_shader_parameter("distance_unit", local_scale)
	if prev:
		prev.material.set_shader_parameter("distance_unit", local_scale)
	if active.shrine:
		active.shrine.visible = dist < 16.5
	for index in previews:
		var room: World = previews[index]
		room.visible = next_gate < 0 or next_gate == index or dist < World.LENGTH - 3.
		room.material.set_shader_parameter("distance_unit", local_scale)


func perf():
	var now = Time.get_ticks_msec()
	if last_stamp and mode == "flight":
		samples.append(float(now - last_stamp))
	last_stamp = now
	if now - last_perf < 3000:
		return
	last_perf = now
	if samples.size() < 12:
		samples.clear()
		return
	samples.sort()
	var p95 = samples[int(samples.size() * .95)]
	var fps = Engine.get_frames_per_second()
	print(
		"PERF t=",
		snappedf(run_time, .1),
		" fps=",
		fps,
		" p95=",
		p95,
		" max=",
		samples.back(),
		" scale=",
		quality,
		" zoom=",
		dive.scale_index if diving else 0,
		" objects=",
		Performance.get_monitor(Performance.OBJECT_COUNT),
		" memMB=",
		int(OS.get_static_memory_usage() / 1048576.)
	)
	samples.clear()
	if fps < 51 and not fps30:
		var floor_quality = .22 if diving else .52
		if quality > floor_quality + .01:
			quality = maxf(floor_quality, quality - (.05 if diving else .09))
			get_viewport().scaling_3d_scale = quality
		else:
			misses += 1
			if misses >= 2:
				fps30 = true
				Engine.max_fps = 30
	elif fps >= 58:
		misses = 0


func _process(delta):
	var dt = minf(delta, .075)
	if spawn_list.size() > 0 and Engine.get_process_frames() % 3 == 0:
		spawn_branch(spawn_list.pop_front())
	if mode == "home" or mode == "flight":
		time += dt
		if mode == "flight":
			flight(dt)
		if not diving:
			active.move_site(dt)
		update_view(dt)
		flash = maxf(0., flash - dt * 1.7)
		notice_time = maxf(0., notice_time - dt)
		ui.queue_redraw()
	perf()

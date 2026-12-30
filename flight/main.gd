extends Node3D
const World = preload("res://world.gd")
const Hero = preload("res://hero.gd")
const Hud = preload("res://hud.gd")
const MAPS = ["Living Architecture", "Organic Abyss", "Geometric Labyrinth"]
const HEROES = ["Winged Explorer", "Freefall Figure", "Alien Manta"]
const BOOK = "user://landmarks_v1.json"
const SETTINGS = "user://visuals.cfg"
const TUNE_SPEED = [5.85, 6.25, 5.55]
const TURN_RATE = [7.7, 7.3, 8.4]
var mode = "home"
var compare_controls = true
var return_mode = "home"
var map_id = 0
var hero_id = 0
var hero: Hero
var portrait = SubViewport.new()
var silhouette = TextureRect.new()
var launch = 1.
var preview_seed = 0
var aim = Vector2.ZERO
var last_speed = 1.
var cam = Camera3D.new()
var ui: Control
var root_seed: int
var journal: Array = []
var page = 0
var active: World
var prev: World
var previews = {}
var ahead = {}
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
var cruise_speed = 1.
var speed_timer = 0.
var fingers = {}
var changing_speed = false
var gesture_y = 0.
var gesture_speed = 1.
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
		get_window().size_changed.connect(resize_web)
	var config = ConfigFile.new()
	if config.load(SETTINGS) == OK:
		var saved = config.get_value("flight", "visual_style", 0)
		if saved is int and saved >= 0 and saved < dive.STYLES.size():
			dive.visual_style = saved
		dive.ultra = config.get_value("flight", "graphics_quality", 0) == 1
	default_quality = quality
	get_viewport().scaling_3d_scale = quality
	ui = Hud.new()
	ui.game = self
	var layer = CanvasLayer.new()
	add_child(layer)
	# The avatar has independent supersampling. A mobile resolution change
	# in the fractal cannot turn a glove, helmet or feather into a single pixel.
	portrait.size = Vector2i(416, 416)
	portrait.own_world_3d = true
	portrait.transparent_bg = true
	portrait.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(portrait)
	var portrait_camera = Camera3D.new()
	portrait_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	portrait_camera.size = 3.78
	portrait_camera.position.z = 4.
	portrait.add_child(portrait_camera)
	layer.add_child(silhouette)
	silhouette.texture = portrait.get_texture()
	silhouette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	silhouette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	silhouette.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	silhouette.material = ShaderMaterial.new()
	silhouette.material.shader = preload("res://silhouette.gdshader")
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reset_hero()
	new_world(3157817, map_id, 0)
	preview_world()
	last_perf = Time.get_ticks_msec()


func preview_world():
	preview_seed = randi_range(1, 2147483646)
	setup_dive(preview_seed)
	launch = 0.
	flip = 1.
	brake = 0.
	pace = 1.
	aim = Vector2.ZERO


func setup_dive(k: int):
	diving = true
	for node in get_children():
		if node is World:
			node.visible = false
	field_quad.material_override = dive.mat
	dive.begin(map_id, k)
	spawn_list.clear()
	configure_graphics()
	hidden_hud = 0.
	cam.transform = Transform3D.IDENTITY
	last_speed = 1.
	aim = Vector2.ZERO


func configure_graphics():
	quality = 1. if dive.ultra else .82
	if OS.has_feature("android"):
		quality = [.37, .32, .41][map_id] if dive.ultra else [.27, .24, .30][map_id]
	elif OS.has_feature("web"):
		var pixels = get_window().size
		var budget = 148000. if dive.ultra else 76000.
		var cap = .78 if dive.ultra else .54
		quality = clampf(sqrt(budget / maxf(1., pixels.x * pixels.y)), .22, cap)
	apply_quality()
	samples.clear()
	misses = 0
	last_stamp = 0
	last_perf = Time.get_ticks_msec()
	fps30 = dive.ultra
	Engine.max_fps = 30 if dive.ultra else 60


func resize_web():
	if diving:
		configure_graphics()
		if mode != "flight" and mode != "home":
			update_view(0.)


func save_visuals():
	var config = ConfigFile.new()
	config.set_value("flight", "visual_style", dive.visual_style)
	config.set_value("flight", "graphics_quality", int(dive.ultra))
	if config.save(SETTINGS) != OK:
		push_warning("Graphics settings saved for this session only")


func select_quality(ultra: bool):
	if not diving or mode not in ["home", "pause"] or dive.ultra == ultra:
		return
	dive.ultra = ultra
	configure_graphics()
	if mode == "pause":
		draw_reef()
	save_visuals()
	ui.queue_redraw()
	print("QUALITY ", "Ultra" if ultra else "Performance")


func apply_quality():
	get_viewport().scaling_3d_scale = quality


func expedition():
	diving = false
	hero.material.set_shader_parameter("in_dive", false)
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
	portrait.add_child(hero)
	hero.build(hero_id)


func light_flyer():
	hero.material.set_shader_parameter("in_dive", true)
	hero.material.set_shader_parameter("sunlight", dive.sunlight)
	hero.material.set_shader_parameter("reflection", dive.reflection)
	hero.material.set_shader_parameter("accent", dive.accent)
	hero.material.set_shader_parameter("visual_style", dive.visual_style)


# Change only material uniforms, even while steering or halfway through a flip.
func select_style(index: int):
	if not diving or mode not in ["home", "flight", "pause", "compare"]:
		return
	if index < 0 or index >= dive.STYLES.size():
		return
	if mode == "pause":
		menu("compare")
	if dive.visual_style != index:
		dive.visual_style = index
		light_flyer()
		# Keep performance windows specific to one material.
		samples.clear()
		last_perf = Time.get_ticks_msec()
		save_visuals()
		print("VISUAL ", dive.STYLES[index])
	ui.queue_redraw()


func new_world(k: int, s: int, d: int):
	for c in get_children():
		if c is World:
			c.queue_free()
	prev = null
	previews.clear()
	ahead.clear()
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


func branch(parent: World, i: int) -> World:
	var room = World.new()
	var gate = parent.portals[i]
	var ratio = World.HIDDEN if i == 3 else World.REDUCTION
	room.setup(parent.children_keys[i], parent.styles[i], parent.level + 1, box, gem)
	room.position = parent.transform * Vector3(gate.x, gate.y, -World.LENGTH)
	room.scale = parent.scale * ratio
	add_child(room)
	return room


func spawn_branch(i: int):
	if not previews.has(i):
		previews[i] = branch(active, i)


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
	# Rooms visible through the selected gate follow the same change of basis.
	previews = ahead
	ahead = {}
	for room in previews.values():
		room.position = (room.position - offset) / ratio
		room.scale /= ratio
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


func set_cruise(value: float):
	if not diving or mode != "flight":
		return
	cruise_speed = clampf(snappedf(value, .01), 0., 4.)
	speed_timer = 1.5
	if cruise_speed == 0.:
		pace = 0.
		burst = 0.
	ui.queue_redraw()


func cancel_touch():
	fingers.clear()
	changing_speed = false
	clear_steering()


func clear_steering():
	hand = -1
	stick = Vector2.ZERO
	held = 0.
	dragging = false
	slowing = false


func touch(id: int, at: Vector2, down: bool):
	# A pair takes exclusive ownership through the last release. Neither
	# release may become a tap, a brake or a turn with a stale origin.
	if diving and mode == "flight" and id < 99:
		if down:
			fingers[id] = at
			if fingers.size() >= 2 or changing_speed:
				if fingers.size() == 2:
					clear_steering()
					changing_speed = true
					gesture_speed = cruise_speed
					gesture_y = finger_center()
					speed_timer = 1.5
				return
		else:
			fingers.erase(id)
			if changing_speed:
				changing_speed = not fingers.is_empty()
				speed_timer = 1.5
				return
	if down:
		if hand != -1:
			return
		var action = ui.hit(at)
		if action != "":
			menu(action)
		elif mode == "compare":
			compare_controls = not compare_controls
			ui.queue_redraw()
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


func finger_center() -> float:
	var points = fingers.values()
	return (points[0].y + points[1].y) * .5


func motion(id: int, at: Vector2):
	if fingers.has(id):
		fingers[id] = at
		if changing_speed:
			if fingers.size() == 2:
				var dy = gesture_y - finger_center()
				var value = gesture_speed + signf(dy) * maxf(0., absf(dy) - 5.) / 90.
				set_cruise(value)
			return
	if hand != id:
		return
	var diff = at - origin
	if diff.length() > 9.:
		dragging = true
		did_steer = true
	if dragging:
		# Ramp steering in from the thumb dead zone.
		var magnitude = clampf((diff.length() - 8.) / 74., 0., 1.)
		stick = Vector2(diff.x, -diff.y).normalized() * magnitude * (.65 + .35 * magnitude)


func _input(e):
	if e is InputEventScreenTouch:
		if e.canceled:
			cancel_touch()
		else:
			touch(e.index, e.position, e.pressed)
	elif e is InputEventScreenDrag:
		motion(e.index, e.position)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		touch(99, e.position, e.pressed)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			set_cruise(cruise_speed + (.25 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -.25))
	elif e is InputEventMouseMotion:
		motion(99, e.position)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
				set_cruise(cruise_speed + .25)
			KEY_MINUS, KEY_KP_SUBTRACT:
				set_cruise(cruise_speed - .25)
			KEY_0, KEY_KP_0:
				set_cruise(0.)
			KEY_R:
				set_cruise(1.)
			KEY_1, KEY_2, KEY_3:
				select_style(e.keycode - KEY_1)
			KEY_ESCAPE, KEY_P:
				back()
			KEY_SPACE, KEY_ENTER:
				if mode == "home":
					menu("start")
				elif mode == "pause" or mode == "compare":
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
	elif mode == "compare":
		menu("pause")
	elif mode == "pause":
		menu("resume")
	elif mode == "home":
		if OS.has_feature("android"):
			get_tree().quit()
	else:
		menu("back")


func menu(action: String):
	if action.begins_with("style"):
		select_style(action.substr(5).to_int())
		return
	cancel_touch()
	match action:
		"performance", "ultra":
			select_quality(action == "ultra")
		"world+", "world-":
			map_id = posmod(map_id + (1 if action == "world+" else -1), 3)
			preview_world()
		"hero+", "hero-":
			hero_id = posmod(hero_id + (1 if action == "hero+" else -1), 3)
			reset_hero()
		"start", "expedition":
			root_seed = randi_range(1, 2147483646)
			if action == "start":
				root_seed = preview_seed
				launch = 0.
				cruise_speed = 1.
				speed_timer = 0.
				samples.clear()
				last_perf = Time.get_ticks_msec()
				hidden_hud = 0.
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
		"pause", "options":
			mode = "pause"
		"compare":
			if diving and mode == "pause":
				mode = "compare"
				compare_controls = true
		"resume":
			mode = "flight"
		"home":
			mode = "home"
			preview_world()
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
	# Resolve launch, braking and boost envelopes at the same rate as
	# steering. The 30 and 60 FPS profiles follow the same path.
	var ticks = maxi(1, ceili(dt * 119.99)) if diving else 1
	for i in ticks:
		flight_tick(dt / ticks)


func flight_tick(dt: float):
	run_time += dt
	if hand != -1:
		held += dt
		if held >= .24 and not dragging and not slowing:
			slowing = true
			did_brake = true
			print("BRAKE")
	var keys = Input.get_vector("ui_left", "ui_right", "ui_down", "ui_up")
	var turn = stick if keys == Vector2.ZERO else keys
	brake = move_toward(brake, 1. if slowing or Input.is_key_pressed(KEY_SHIFT) else 0., dt * 4.4)
	flip = minf(1., flip + dt / .88)
	burst = maxf(0., burst - dt)
	var impulse = smoothstep(0., .7, burst) * (1. - smoothstep(.88, 1.16, burst))
	var boost = 1. + impulse * (1.45 if hero_id == 1 else 1.)
	if diving:
		hidden_hud += dt
		speed_timer = maxf(0., speed_timer - dt)
		launch = minf(1., launch + dt / 2.5)
		var target = minf(4., cruise_speed * boost) * lerpf(1., .29, smoothstep(0., 1., brake))
		pace = lerpf(pace, target, 1. - exp(-dt * 7.))
		dive.step(dt, turn, dive_speed() * [1., 1.09, .93][hero_id], hero_id)
		return
	pace = lerpf(pace, lerpf(boost, .29, smoothstep(0., 1., brake)), 1. - exp(-dt * 7.))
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
			flash = .55
			message("Awakened   ·   Gold passage open", 2.65)
			print("AWAKEN ", active.site_name)
	if dist >= World.LENGTH:
		enter_gate()
	if prev and dist > 5.:
		prev.queue_free()
		prev = null


func place_flyer(center: Vector2, diameter: float, steer: Vector2, dt: float):
	aim = aim.lerp(steer, 1. - exp(-dt * 9.))
	last_speed = lerpf(last_speed, pace, 1. - exp(-dt * 4.6))
	diameter *= 1.15 if hero_id == 1 else 1.
	diameter *= 1. - .085 * (minf(last_speed, 2.2) - 1.)
	silhouette.size = Vector2.ONE * diameter
	silhouette.position = center - silhouette.size * .5
	hero.pose(time, aim, brake, flip, last_speed if diving else 1.)


func dive_speed() -> float:
	return pace * lerpf(.17, 1., smoothstep(0., 1., launch))


func draw_reef():
	var pixels = get_window().size.y * quality
	dive.pixel = clampf(1.16 / maxf(1., pixels), .00052 if dive.ultra else .00091, .005)
	dive.draw(get_viewport().get_visible_rect().size.aspect(), dive_speed())


func update_view(dt: float):
	var home = mode == "home"
	var viewport_size = get_viewport().get_visible_rect().size
	if diving:
		if home:
			# Preserve the overlook even when the menu stays open for minutes.
			dive.step(dt * .35, Vector2.ZERO, 0., hero_id)
		draw_reef()
		light_flyer()
		var turn = dive.angular * .60
		var progress = smoothstep(0., 1., launch)
		var anchor = viewport_size * .5
		anchor.y += lerpf(-49. + sin(time * 1.25) * 9., 52., progress)
		anchor += Vector2(-turn.x * 30., -turn.y * 17.)
		place_flyer(anchor, lerpf(minf(292., viewport_size.x * .74), 66., progress), turn, dt)
		hero.rotation.z += sin(time * .86) * .16 * (1. - progress)
		return
	var steer = velocity / TURN_RATE[hero_id]
	var follow = Vector3(pos.x, pos.y, -dist)
	cam.position = follow + Vector3(-steer.x * .38, .29 - steer.y * .3, 4.15) * local_scale
	cam.rotation.z = -steer.x * .115
	cam.fov = lerpf(cam.fov, 76. + (pace - 1.) * 6., 1. - exp(-dt * 4.4))
	place_flyer(cam.unproject_position(follow), 119., steer, dt)
	var haze: Vector3 = active.haze_color
	if next_gate >= 0 and previews.has(next_gate):
		haze = haze.lerp(
			previews[next_gate].haze_color, smoothstep(World.LENGTH - 7., World.LENGTH, dist)
		)
	sky_mat.set_shader_parameter("tint", haze)
	active.project_view(local_scale)
	if prev:
		prev.project_view(local_scale)
	for room in ahead.values():
		room.project_view(local_scale)
	for index in previews:
		var room: World = previews[index]
		room.visible = next_gate < 0 or next_gate == index or dist < World.LENGTH - 3.
		room.project_view(local_scale)


func perf():
	var now = Time.get_ticks_msec()
	if mode != "flight":
		last_stamp = 0
		return
	if last_stamp:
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
		" visual=",
		dive.STYLES[dive.visual_style] if diving else "Expedition",
		" profile=",
		("Ultra" if dive.ultra else "Performance") if diving else "Expedition",
		" cruise=",
		snappedf(cruise_speed, .01) if diving else 1.,
		" zoom=",
		dive.scale_index if diving else 0,
		" objects=",
		Performance.get_monitor(Performance.OBJECT_COUNT),
		" memMB=",
		int(OS.get_static_memory_usage() / 1048576.)
	)
	samples.clear()
	if diving and dive.ultra:
		if fps < 29 and quality > .28:
			quality = maxf(.28, quality - .035)
			apply_quality()
		return
	if diving and OS.has_feature("android") and fps >= 51 and fps < 57 and quality > .23:
		quality = maxf(.22, quality - .03)
		apply_quality()
	elif fps < 51 and not fps30:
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
	if not diving and mode == "flight" and Engine.get_process_frames() % 3 == 0:
		if not spawn_list.is_empty():
			spawn_branch(spawn_list.pop_front())
		elif next_gate >= 0 and previews.has(next_gate) and ahead.size() < 3:
			var i = ahead.size()
			ahead[i] = branch(previews[next_gate], i)
	if mode == "home" or mode == "flight":
		time += dt
		if mode == "flight":
			flight(dt)
		if not diving:
			active.move_site(dt, dist)
		update_view(dt)
		flash = maxf(0., flash - dt * 1.7)
		notice_time = maxf(0., notice_time - dt)
		ui.queue_redraw()
	perf()

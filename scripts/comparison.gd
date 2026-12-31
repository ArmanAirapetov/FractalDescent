extends SceneTree
# All captures use the shipped scene and one fixed 30 Hz input sequence.
# This runner also works against a clean concept-03 checkout.
const SEEDS = [3157829, 3157836, 3157837]
const STILL = [136, 96, 159]
const DIVE_SEEDS = [3157832, 3157821, 3157840]
const SIZE = Vector2i(1080, 2412)
const COLUMN = Vector2i(640, 960)
var stage = SubViewport.new()
var game
var stream: FileAccess
var current: bool


class Telemetry extends Control:
	var game
	var font = load("res://fonts/SpaceGrotesk-Bold.ttf")

	func _draw():
		var w = size.x
		var ink = Color("05111fe6")
		var accent = [Color("84ffdd"), Color("ffbc90"), Color("babaff")][game.map_id]
		draw_rect(Rect2(0, 0, w, 46), ink)
		var top = game.dive.get_script().get_script_constant_map().get("MAX_SPEED", 4.)
		draw_rect(Rect2(0, 46, w * game.cruise_speed / top, 2), accent)
		draw_string(font, Vector2(16, 29), game.MAPS[game.map_id], 0, -1, 16, Color.WHITE)
		draw_string(font, Vector2(w - 105, 29), "DEPTH  %02d" % game.dive.scale_index, 0, -1, 15, accent)
		var speed = "HOVER" if game.cruise_speed == 0. else "%.2f×" % game.cruise_speed
		var badge = Rect2(w * .5 - 45, size.y - 65, 90, 38)
		draw_rect(badge, ink)
		draw_string(font, badge.position + Vector2(0, 25), speed, 1, 90, 17, accent)


func _initialize():
	run.call_deferred()


func prepare(world: int, seed_value: int):
	game.map_id = world
	game.hero_id = world
	game.reset_hero()
	game.preview_seed = seed_value
	game.time = 0.
	game.setup_dive(seed_value)
	game.menu("start")
	game.quality = 1.
	game.apply_quality()


func controls(frame: int, deep: bool):
	# A desktop focus change must not pause an unattended recording.
	game.mode = "flight"
	var point = Vector2(195, 680)
	if frame == 108:
		game.touch(0, point, true)
	if frame > 108 and frame <= 128:
		game.motion(0, point + Vector2(1.4, .9) * (frame - 108))
	if frame == 129:
		game.touch(0, point + Vector2(28, 18), false)
	if frame == 202:
		game.touch(0, point, true)
		game.touch(0, point, false)
	if deep:
		if frame >= 84 and frame <= 108:
			game.set_cruise(1. - smoothstep(84., 108., frame))
		if frame >= 136 and frame <= 175:
			game.set_cruise(1.6 * smoothstep(136., 175., frame))
		if frame >= 245 and frame <= 292:
			game.set_cruise(lerpf(1.6, 4., smoothstep(245., 292., frame)))
		if frame >= 342 and frame <= 408:
			game.set_cruise(lerpf(4., .75, smoothstep(342., 408., frame)))
	game.time += 1. / 30.
	game.flight(1. / 30.)
	game.update_view(1. / 30.)


func run():
	var args = OS.get_cmdline_user_args()
	var mode = args[0] if args.size() else "stills"
	var deep = mode == "deep"
	var proofs = mode == "proof"
	var folder = ProjectSettings.globalize_path("res://../output/frames/")
	stage.size = SIZE
	if mode != "stills":
		if args.size() < 2:
			quit(1)
			return
		if proofs:
			folder = args[1] + "/"
			stage.size = Vector2i(148, 320)
		else:
			stream = FileAccess.open(args[1], FileAccess.WRITE)
			if not stream:
				quit(1)
				return
			stage.size = COLUMN if mode == "movie" else Vector2i(540, 1206 if deep else 1080)
	if not stream:
		DirAccess.make_dir_recursive_absolute(folder)
	stage.size_2d_override = Vector2i(roundi(900. * Vector2(stage.size).aspect()), 900)
	stage.size_2d_override_stretch = true
	stage.own_world_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	game = load("res://main.tscn").instantiate()
	stage.add_child(game)
	game.set_process(false)
	game.set_process_input(false)
	game.ui.visible = false
	current = "ultra" in game.dive
	if current:
		game.dive.ultra = true
	var meter = Telemetry.new()
	if deep:
		meter.game = game
		game.ui.get_parent().add_child(meter)
		meter.size = stage.size_2d_override
	else:
		meter.free()
	await process_frame
	for k in (24 if proofs else 3):
		var world = k % 3
		var key = DIVE_SEEDS[world] if deep else SEEDS[world]
		prepare(world, 3157817 + k if proofs else key)
		var maximum = 0
		for frame in (450 if deep or proofs else 300):
			controls(frame, deep or proofs)
			maximum = maxi(maximum, game.dive.scale_index)
			if mode == "stills" and frame != STILL[world]:
				continue
			if proofs and frame not in [72, 120, 175, 220, 270, 310, 350, 400, 448]:
				continue
			if deep:
				meter.queue_redraw()
			game.dive.pixel = clampf(1.16 / stage.size.y, .00052 if current else .00091, .005)
			var speed = game.dive_speed() if current else game.pace
			game.dive.draw(Vector2(stage.size).aspect(), speed)
			var styles = [0, 1, 2] if mode in ["movie", "stills"] else [0]
			for style in styles:
				game.dive.visual_style = style
				game.light_flyer()
				await RenderingServer.frame_post_draw
				var image = stage.get_texture().get_image()
				image.convert(Image.FORMAT_RGB8)
				if stream:
					stream.store_buffer(image.get_data())
				else:
					var name = "%d-%s-%s.png" % [
						world + 1, game.MAPS[world].replace(" ", ""), game.dive.STYLES[style]
					]
					if proofs:
						name = "%d-%02d-%03d.png" % [world, k, frame]
					if image.save_png(folder + name) != OK:
						quit(1)
						return
			if frame % 60 == 0 and not proofs:
				print("Capture ", world + 1, "/3 frame ", frame, " depth ", game.dive.scale_index)
		print("PATH seed=", game.preview_seed, " max_depth=", maximum, " end=", game.dive.scale_index)
	if stream:
		stream.close()
	print("CAPTURE complete")
	quit()

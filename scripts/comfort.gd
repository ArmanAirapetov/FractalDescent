extends "comparison.gd"
# Demo and lighting triptych use the same seeded flights. For the soundtrack
# Godot Movie Maker runs the very same inputs at 30 Hz into the game mixer.
const ROUTES = [3157829, 3157818, 3157849]


func run():
	var args = OS.get_cmdline_user_args()
	var mix = args[0] == "mix"
	var compare = args[0] == "effects"
	stage.size = Vector2i(432, 720) if compare else Vector2i(540, 1206)
	if mix:
		stage.size = Vector2i(64, 144)
	stage.size_2d_override = Vector2i(roundi(900. * Vector2(stage.size).aspect()), 900)
	stage.size_2d_override_stretch = true
	stage.own_world_3d = true
	stage.audio_listener_enable_2d = true
	stage.render_target_update_mode = SubViewport.UPDATE_DISABLED if mix else SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	game = load("res://main.tscn").instantiate()
	stage.add_child(game)
	game.set_process(false)
	game.set_process_input(false)
	game.ui.visible = false
	game.dive.ultra = true
	game.sound.enabled = mix
	game.dive.prefs.reset_visuals()
	game.dive.prefs.apply()
	var meter = Telemetry.new()
	if not compare and not mix:
		meter.game = game
		game.ui.get_parent().add_child(meter)
		meter.size = stage.size_2d_override
	else:
		meter.free()
	if not mix:
		stream = FileAccess.open(args[1], FileAccess.WRITE)
		if not stream:
			quit(1)
			return
	for world in 3:
		if compare and args.size() > 2 and world != args[2].to_int():
			continue
		prepare(world, ROUTES[world])
		game.dive.visual_style = world if compare else 0
		for frame in 450:
			controls(frame, true)
			if mix:
				game.sound.suspend(false)
				game.sound.mix_frame(1. / 30., game)
				await process_frame
				continue
			if compare and (frame < 90 or frame >= 390):
				continue
			if not compare:
				meter.queue_redraw()
			for preset in ([0, 1, 2] if compare else [1]):
				game.dive.prefs.choose(preset)
				game.dive.prefs.apply()
				game.dive.pixel = 1.16 / stage.size.y
				game.dive.draw(Vector2(stage.size).aspect(), game.pace)
				game.light_flyer()
				await RenderingServer.frame_post_draw
				var image = stage.get_texture().get_image()
				image.convert(Image.FORMAT_RGB8)
				stream.store_buffer(image.get_data())
			if frame % 90 == 0:
				print("CAPTURE ", world, " frame ", frame, " depth ", game.dive.scale_index)
	if stream:
		stream.close()
	print("CAPTURE complete")
	quit()

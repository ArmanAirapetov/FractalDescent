extends "comparison.gd"
# Re-run this camera track against two game builds at 60 Hz.
const TRACKS = [808011870, 3157818, 3157819]
const TRACK_FRAMES = 420


static func steering(frame: int) -> Vector2:
	var t = frame / 60.
	return Vector2(.42 * sin(t * 1.35), .23 * cos(t * 1.6)) * smoothstep(1., 2., t)


func run():
	var args = OS.get_cmdline_user_args()
	var mix = args[0] == "mix"
	var style = int(args[1]) if args.size() > 1 else 0
	stage.size = Vector2i(64, 144) if mix else Vector2i(360, 804)
	stage.size_2d_override = Vector2i(403, 900)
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
	if not mix:
		stream = FileAccess.open(args[0], FileAccess.WRITE)
		if not stream:
			quit(1)
			return
	for world in 3:
		prepare(world, TRACKS[world])
		game.dive.visual_style = style
		game.cruise_speed = 8.
		game.pace = 8.
		game.launch = 1.
		for i in TRACK_FRAMES:
			game.mode = "flight"
			game.stick = steering(i)
			game.time += 1. / 60.
			game.flight(1. / 60.)
			game.update_view(1. / 60.)
			if mix:
				game.sound.suspend(false)
				game.sound.mix_frame(1. / 60., game)
				await process_frame
				continue
			game.dive.pixel = 1.16 / stage.size.y
			game.dive.draw(Vector2(stage.size).aspect(), game.pace)
			await RenderingServer.frame_post_draw
			var image = stage.get_texture().get_image()
			image.convert(Image.FORMAT_RGB8)
			stream.store_buffer(image.get_data())
			if i % 60 == 0:
				print("FRAME ", world, " ", i, " depth=", game.dive.scale_index)
		print("ROUTE ", world, " eye=", game.dive.eye, " depth=", game.dive.scale_index)
	if not mix:
		stream.close()
	stage.queue_free()
	await process_frame
	await process_frame
	print("CAPTURE complete")
	quit()

extends SceneTree
# Reuse one simulation. Between the three draws of each frame, only the
# material uniforms change. The temporary viewport is independent of the desktop.
const LENGTH = 300
const SEEDS = [3157835, 3157824, 3157840]
const STILL = [55, 110, 50]
const SIZE = Vector2i(1080, 2412)
const COLUMN = Vector2i(640, 960)
var stage = SubViewport.new()
var game
var stream: FileAccess


func _initialize():
	run.call_deferred()


func prepare(world: int):
	game.map_id = world
	game.hero_id = world
	game.reset_hero()
	game.preview_seed = SEEDS[world]
	game.time = 0.
	game.setup_dive(game.preview_seed)
	game.menu("start")
	game.quality = 1.
	game.apply_quality()


func move(frame: int):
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
	game.time += 1. / 30.
	game.flight(1. / 30.)
	game.update_view(1. / 30.)


func run():
	var args = OS.get_cmdline_user_args()
	var movie = args.has("movie")
	var folder = ProjectSettings.globalize_path("res://../output/frames/")
	if movie:
		stream = FileAccess.open(args[1], FileAccess.WRITE)
		if not stream:
			quit(1)
			return
	DirAccess.make_dir_recursive_absolute(folder)
	stage.size = COLUMN if movie else SIZE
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
	await process_frame
	for world in 3:
		prepare(world)
		for frame in LENGTH:
			move(frame)
			if not movie and frame != STILL[world]:
				continue
			game.dive.pixel = clampf(1.16 / stage.size.y, .00091, .004)
			game.dive.draw(Vector2(stage.size).aspect(), game.pace)
			for style in 3:
				game.dive.visual_style = style
				game.light_flyer()
				await RenderingServer.frame_post_draw
				var image = stage.get_texture().get_image()
				image.convert(Image.FORMAT_RGB8)
				if movie:
					stream.store_buffer(image.get_data())
				else:
					var name = "%d-%s-%s.png" % [
						world + 1, game.MAPS[world].replace(" ", ""), game.dive.STYLES[style]
					]
					if image.save_png(folder + name) != OK:
						quit(1)
						return
			if frame % 30 == 0:
				print("Capture ", world + 1, "/3 frame ", frame)
	if movie:
		stream.close()
	print("CAPTURE complete")
	quit()

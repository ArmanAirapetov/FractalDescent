extends SceneTree
# Deterministic in-engine capture for reviewing the three worlds side by side
# with the source board. No player save is written.
var game
var frame_no = 0
const LENGTH = 300
const SEEDS = [3157817, 3157818, 3157819]


func _initialize():
	game = load("res://main.tscn").instantiate()
	root.add_child.call_deferred(game)


func _process(_delta):
	if not game.is_node_ready():
		return false
	var n = frame_no % LENGTH
	var section = int(frame_no / LENGTH)
	if n == 0:
		game.set_process_input(false)
		game.map_id = section
		game.hero_id = section
		game.reset_hero()
		game.menu("start")
		game.setup_dive(SEEDS[section])
		game.quality = 1.
		game.apply_quality()
		game.last_perf = 2147483647
		game.hidden_hud = 6.
	if n == 108:
		game.touch(0, Vector2(195, 680), true)
	if n > 108 and n <= 128:
		game.motion(0, Vector2(195 + (n - 108) * 1.4, 680 + (n - 108) * .9))
	if n == 129:
		game.touch(0, Vector2(223, 698), false)
	if n == 202:
		game.touch(0, Vector2(195, 680), true)
		game.touch(0, Vector2(195, 680), false)
	frame_no += 1
	return frame_no >= LENGTH * 3

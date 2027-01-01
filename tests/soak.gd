extends "res://main.gd"
# In a disposable Android export, use this script on the root of main.tscn.
# The normal game does not import the test or expose a benchmark mode.
const WINDOWS = 50
const SEEDS = [808011870, 3157818, 3157819]
var route_index = -1
var route_start = 0
var route_stamp = 0
var route_times: Array[float] = []
var period = 0


func start_route():
	route_index += 1
	if route_index == 6:
		print("BENCH COMPLETE")
		mode = "pause"
		get_tree().quit()
		return
	map_id = route_index % 3
	dive.ultra = route_index >= 3
	dive.prefs.muted = false
	dive.prefs.levels[0] = 0
	preview_seed = SEEDS[map_id]
	setup_dive(preview_seed)
	menu("start")
	set_process_input(false)
	dive.visual_style = 0
	route_start = Time.get_ticks_usec()
	route_times.clear()
	route_stamp = 0
	period = 0
	print("BENCH START ", route_index, " q=", quality, " world=", map_id, " seed=", preview_seed,
		" size=", get_window().size, " ultra=", dive.ultra)


func _process(delta):
	if route_index < 0:
		start_route()
		return
	var now = Time.get_ticks_usec()
	var secs = (now - route_start) * .000001
	if route_stamp:
		route_times.append((now - route_stamp) * .001)
	route_stamp = now
	if secs > 3. * (period + 1) and not route_times.is_empty():
		route_times.sort()
		var fps = 1000. * route_times.size() / route_times.reduce(func(a, b): return a + b)
		print("BENCH RESULT ", route_index, " world=", map_id, " ultra=", dive.ultra,
			" period=", period, " style=", dive.visual_style, " speed=", cruise_speed,
			" fps=", snappedf(fps, .1), " p95=", snappedf(route_times[int(route_times.size() * .95)], .1),
			" max=", snappedf(route_times.back(), .1), " q=", quality, " zoom=", dive.scale_index)
		route_times.clear()
		period += 1
		if period == WINDOWS:
			start_route()
			return
		# Each 45-second block warms up at 1x and 4x, then runs flat out.
		cruise_speed = [1., 4., 8.][mini(2, period % 15)]
		dive.visual_style = floori((period % 15) / 5.)
	stick = Vector2(sin(secs * 1.52) * .46, cos(secs * 1.29) * .26) if period % 15 >= 3 else Vector2.ZERO
	super._process(delta)

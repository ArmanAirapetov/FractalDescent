extends Control
const B = preload("res://fonts/SpaceGrotesk-Bold.ttf")
const R = preload("res://fonts/SpaceGrotesk-Regular.ttf")
const WHITE = Color("f5fff8")
const MINT = Color("a3ffde")
const GREY = Color("aac4c4")
const NIGHT = Color("06141c")
const GOLD = Color("ffd08a")
var game
var panel_top: float
var track_left: float
var track_width: float
var buttons = {}
var cx: float
var w: float
var left: float
var shade: GradientTexture2D
var layers = {}


func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade = GradientTexture2D.new()
	shade.fill_from = Vector2(.5, 0)
	shade.fill_to = Vector2(.5, 1)
	shade.gradient = Gradient.new()
	shade.gradient.offsets = PackedFloat32Array([0, .22, .45, .55, .73, 1])
	shade.gradient.colors = PackedColorArray(
		[
			Color("020d16de"),
			Color("01141b9f"),
			Color("02142100"),
			Color("00151d00"),
			Color("031117f1"),
			Color("030f16ff")
		]
	)


func hit(p: Vector2):
	for key in buttons:
		if buttons[key].has_point(p):
			return key
	return ""


func label(text: String, x: float, y: float, px: int, col = WHITE, align = 0, bold = true):
	var font = B if bold else R
	var width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(
		font,
		Vector2(round(x - width * align * .5), round(y)),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		px,
		col
	)


func box(rect: Rect2, fill: Color, edge = Color.TRANSPARENT, rad = 16):
	var key = [fill, edge, rad]
	if not layers.has(key):
		var s = StyleBoxFlat.new()
		s.bg_color = fill
		s.set_corner_radius_all(rad)
		if edge.a > 0:
			s.set_border_width_all(1)
			s.border_color = edge
		layers[key] = s
	draw_style_box(layers[key], rect)


func line(a, b, col, width = 2.):
	draw_line(a, b, col, width, true)


func chevron(x, y, d, col = MINT):
	line(Vector2(x - 3 * d, y - 6), Vector2(x + 3 * d, y), col)
	line(Vector2(x + 3 * d, y), Vector2(x - 3 * d, y + 6), col)


func icon(kind: String, p: Vector2, col: Color):
	var x = p.x
	var y = p.y
	match kind:
		"journal":
			for s in [-1, 1]:
				draw_polyline(
					PackedVector2Array(
						[
							p + Vector2(0, -6),
							p + Vector2(10 * s, -9),
							p + Vector2(10 * s, 6),
							p + Vector2(0, 9),
							p + Vector2(0, -6)
						]
					),
					col,
					1.7,
					true
				)
		"pause":
			for s in [-1, 1]:
				line(p + Vector2(4 * s, -8), p + Vector2(4 * s, 8), col, 3.)
		"resume":
			draw_colored_polygon(
				PackedVector2Array([p + Vector2(-5, -9), p + Vector2(9, 0), p + Vector2(-5, 9)]),
				col
			)
		"options":
			chevron(x, y, -1, col)
		"back":
			for s in [-1, 1]:
				line(p + Vector2(7 * s, -7), p + Vector2(-7 * s, 7), col)
		"guide":
			label("?", x, y + 7, 23, col, 1)
		"hero":
			for s in [-1., 1.]:
				draw_polyline(
					PackedVector2Array(
						[
							p + Vector2(0, 1),
							p + Vector2(13 * s, -6),
							p + Vector2(5 * s, 7),
							p + Vector2(0, 1)
						]
					),
					col,
					1.65,
					true
				)
			draw_circle(p + Vector2(0, -5), 2.6, col)
		"world":
			for i in 3:
				var a = i * PI / 3.
				draw_arc(p, 10, 0, TAU, 6, col, 1.5, true)
				line(p, p + Vector2.from_angle(-PI * .5 + a * 2.) * 10, col, 1.5)


func icon_button(id: String, x: float, y: float):
	buttons[id] = Rect2(x - 25, y - 25, 50, 50)
	draw_circle(Vector2(x, y), 22, Color("071620cc"), true, -1, true)
	draw_arc(Vector2(x, y), 22., 0, TAU, 48, Color("d2fff941"), 1., true)
	icon(id, Vector2(x, y), WHITE)


func cta(id, text, y, solid = true):
	var rect = Rect2(left, y, w, 62)
	buttons[id] = rect
	box(
		rect,
		MINT if solid else Color("0b222edd"),
		Color.TRANSPARENT if solid else Color("487075"),
		18
	)
	label(text, cx, y + 39, 21, NIGHT if solid else WHITE, 1)


func pick(id, t, val, y):
	buttons[id + "-"] = Rect2(left, y, 55, 59)
	buttons[id + "+"] = Rect2(left + 55, y, w - 55, 59)
	chevron(left + 25, y + 29, -1)
	chevron(left + w - 25, y + 29, 1)
	label(t, cx, y + 19, 11, GREY, 1)
	label(val, cx, y + 44, 20, WHITE, 1)


func style_switch(y):
	var width = (w - 20.) / 3.
	var px = mini(16, int(width / 6.25))
	for i in game.dive.STYLES.size():
		var rect = Rect2(left + 10 + width * i, y, width, 46)
		buttons["style" + str(i)] = rect
		var chosen = i == game.dive.visual_style
		if chosen:
			box(rect.grow(-1), Color("194341"), MINT, 13)
		label(game.dive.STYLES[i], rect.get_center().x, y + 28, px, MINT if chosen else WHITE, 1)


func quality_switch(y):
	var unit = (w - 20.) / 3.
	label("Graphics quality", left + 10. + unit * .5, y + 28, mini(13, int(unit / 8.)), GREY, 1)
	for i in 2:
		var rect = Rect2(left + 10 + unit * (i + 1), y, unit, 46)
		buttons[["performance", "ultra"][i]] = rect
		var chosen = int(game.dive.ultra) == i
		if chosen:
			box(rect.grow(-1), Color("194341"), MINT, 13)
		var px = mini(15, int(unit / 6.9))
		label(["Performance", "Ultra"][i], rect.get_center().x, y + 28, px, MINT if chosen else WHITE, 1)


func speed_meter():
	var speed = game.cruise_speed
	box(Rect2(cx - 89, 89, 178, 62), Color("04121cdb"), Color("c2fff643"), 19)
	label("HOVER" if speed <= 0. else "%.2f×" % speed, cx, 117, 19, MINT, 1)
	var start = Vector2(cx - 68, 133)
	line(start, start + Vector2(136, 0), Color("395564"), 3.)
	var spacing = 136. / game.dive.MAX_SPEED
	for i in range(int(game.dive.MAX_SPEED) + 1):
		var x = start.x + spacing * i
		line(Vector2(x, 129), Vector2(x, 137), GREY, 1.)
	var tip = start + Vector2(speed * spacing, 0.)
	line(start, tip, MINT, 3.)
	draw_circle(tip, 5., WHITE, true, -1, true)


func compare():
	if not game.compare_controls:
		return
	icon_button("options", left + 20, 61)
	icon_button("resume", left + w - 20, 61)
	# Keep the scene at full brightness. Tapping the scene hides even this bar.
	box(Rect2(left, 766, w, 96), Color("061520ed"), Color("c2fff643"), 20)
	label("Tap scene to hide controls", cx, 793, 14, GREY, 1, false)
	style_switch(804)


func segment(id: String, text: String, rect: Rect2, selected: bool):
	buttons[id] = rect
	if selected:
		box(rect.grow(-1), Color("194341"), MINT, 13)
	label(text, rect.get_center().x, rect.get_center().y + 5, 15, MINT if selected else WHITE, 1)


func slider_percent(x: float) -> int:
	return clampi(roundi(100. * (x - track_left) / track_width), 0, 100)


func slider(index: int, title: String, value: int, y: float):
	var start = Vector2(track_left, y)
	var tip = start + Vector2(track_width * value * .01, 0.)
	buttons["slider" + str(index)] = Rect2(track_left - 12, y - 22, track_width + 24, 44)
	label(title, left + 17, y + 5, mini(15, int(w / 22)), WHITE, 0, false)
	line(start, start + Vector2(track_width, 0), Color("395564"), 4.)
	if value > 0:
		line(start, tip, MINT, 4.)
	draw_circle(tip, 9. if game.slider == index else 6., MINT, true, -1, true)
	label(str(value) + "%", left + w - 17, y + 5, 14, MINT, 2)


func settings():
	if not game.show_panel:
		return
	var prefs = game.dive.prefs
	var audio = game.audio_tab
	panel_top = 429. if audio else 221.
	var y = panel_top
	box(Rect2(left, y, w, 866 - y), Color("061520f7"), Color("c2fff643"), 22)
	label("Settings", left + 18, y + 38, 26)
	if not audio and prefs.preset < 0:
		label("Custom", left + w - 65, y + 35, 14, GOLD, 2)
	icon_button("back", left + w - 29, y + 29)
	var half = (w - 24.) * .5
	segment("effects", "Visual effects", Rect2(left + 12, y + 58, half, 46), not audio)
	segment("audio", "Audio", Rect2(cx, y + 58, half, 46), audio)
	track_left = left + w * .446
	track_width = w * .554 - 71.
	if audio:
		segment("mute", "Muted · Tap to unmute" if prefs.muted else "Mute all",
			Rect2(left + 12, y + 116, w - 24, 46), prefs.muted)
		for i in prefs.AUDIO.size():
			slider(i, prefs.AUDIO[i], prefs.levels[i], y + 195 + i * 49)
	else:
		var unit = (w - 24.) / 3.
		for i in 3:
			segment("preset" + str(i), prefs.PRESETS[i],
				Rect2(left + 12 + unit * i, y + 113, unit, 46), i == prefs.preset)
		for i in prefs.EFFECTS.size():
			slider(i, prefs.EFFECTS[i], prefs.effects[i], y + 186 + i * 46)
	line(Vector2(left + 20, 803), Vector2(left + w - 20, 803), Color("31505b"), 1.)
	buttons["reset"] = Rect2(left + 5, 807, 93, 54)
	label("Reset", left + 51, 839, 16, GREY, 1)
	buttons["preview"] = Rect2(left + 100, 807, w - 106, 54)
	label("Tap scene to preview", left + w - 18, 839, 14, MINT, 2, false)


func home():
	draw_texture_rect(shade, Rect2(Vector2.ZERO, size), false)
	icon_button("guide", left + 20, 61)
	icon_button("journal", left + 74, 61)
	buttons["settings"] = Rect2(left + w - 100, 36, 100, 50)
	box(buttons["settings"].grow(-3), Color("071620cc"), Color("d2fff941"), 22)
	label("Settings", left + w - 50, 66, 16, WHITE, 1)
	for s in [-1, 1]:
		line(Vector2(cx + s * 22, 55), Vector2(cx, 66), MINT)
		line(Vector2(cx + s * 22, 55), Vector2(cx, 82), MINT)
	draw_colored_polygon(
		PackedVector2Array(
			[Vector2(cx - 5, 51), Vector2(cx, 44), Vector2(cx + 5, 51), Vector2(cx, 58)]
		),
		GOLD
	)
	label("F R A C T A L", cx, 157, 30, MINT, 1)
	label("DESCENT", cx, 224, mini(73, int(w / 4.57)), WHITE, 1)
	box(Rect2(left, 490, w, 260), Color("071923ef"), Color("b4e9dc38"), 20)
	pick("world", "W O R L D", game.MAPS[game.map_id], 494)
	pick("hero", "F L Y E R", game.HEROES[game.hero_id], 554)
	for y in [553, 613, 692]:
		line(Vector2(left + 44, y), Vector2(left + w - 44, y), Color("bde7ef2c"), 1)
	label("Visual style", cx, 634, 13, GREY, 1)
	style_switch(640)
	quality_switch(697)
	cta("start", "Free flight", 763)
	buttons["expedition"] = Rect2(left, 831, w, 53)
	label("Landmark expedition", cx, 862, 16, WHITE, 1, false)


func flight():
	if game.diving:
		if game.changing_speed or game.speed_timer > 0.:
			speed_meter()
		if game.hidden_hud < 4.:
			icon_button("pause", left + w - 19, 60)
		else:
			buttons["pause"] = Rect2(left + w - 50, 30, 64, 63)
			for s in [-1, 1]:
				var p = Vector2(left + w - 19 + s * 3, 60)
				line(p + Vector2(0, -6), p + Vector2(0, 6), Color(1, 1, 1, .43), 2.2)
		return
	icon_button("pause", left + w - 19, 60)
	box(Rect2(left, 38, 121, 44), Color("071720c9"), Color("a9ded335"), 22)
	label("LAYER", left + 15, 65, 12, MINT)
	label("%03d" % (game.active.level + 1), left + 69, 67, 18)
	var txt = ""
	if game.notice_time > 0.:
		txt = game.notice
	elif game.run_time < 5. and not game.did_steer:
		txt = "Drag anywhere to steer"
	elif game.run_time < 11. and not game.did_brake:
		txt = "Hold still to slow down"
	elif game.run_time < 17. and game.tap_count == 0:
		txt = "Tap to flip and accelerate"
	elif game.brake > .7:
		txt = "Gliding slowly"
	if txt != "":
		var tw = B.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 42
		box(Rect2(cx - tw * .5, 739, tw, 44), Color("03151ded"), Color("c5ecd14e"), 22)
		label(txt, cx, 767, 16, GOLD if game.notice_time > 0 else WHITE, 1)
	if game.hand != -1 and game.dragging:
		var p = game.origin
		draw_arc(p, 48, 0, TAU, 46, Color(1, 1, 1, .32), 1.4, true)
		draw_circle(p + game.stick * Vector2(48, -48), 8, Color(1, 1, 1, .55), true, -1, true)
	var progress = clampf(game.dist / game.World.LENGTH, 0, 1)
	line(Vector2(cx - 72, 849), Vector2(cx + 72, 849), Color("000e15af"), 5.)
	line(Vector2(cx - 72, 849), Vector2(cx - 72 + 144 * progress, 849), MINT, 3.)
	draw_circle(Vector2(cx - 72 + 144 * progress, 849), 4, MINT)


func _draw():
	if not game or not game.active:
		return
	cx = size.x * .5
	w = minf(379., size.x - 40.)
	left = cx - w * .5
	buttons.clear()
	if game.mode == "home":
		home()
		return
	if game.mode == "flight":
		flight()
		return
	if game.mode == "settings":
		settings()
		return
	if game.mode == "compare":
		compare()
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("020f18ef"))
	if game.mode == "pause":
		label(
			"F R E E   F L I G H T" if game.diving else "LAYER   %03d" % (game.active.level + 1),
			cx,
			145,
			15,
			MINT,
			1
		)
		label("Paused", cx, 214, 52, WHITE, 1)
		label(
			game.MAPS[game.map_id if game.diving else game.active.style],
			cx,
			257,
			19,
			GREY,
			1,
			false
		)
		cta("resume", "Resume flight", 348)
		if game.diving:
			quality_switch(278)
			cta("compare", "Compare styles", 430, false)
		cta("journal", "Discovery journal", 512 if game.diving else 430, false)
		cta("guide", "How to fly", 594 if game.diving else 512, false)
		cta("settings", "Settings", 676 if game.diving else 594, false)
		cta("home", "End flight", 773 if game.diving else 691, false)
		return
	icon_button("back", left + w - 20, 61)
	if game.mode == "guide":
		label("How to fly", left, 143, 43, WHITE)
		var notes = [
			["Drag to turn", "Start anywhere. Lift to drift."],
			["Hold to brake", "Keep holding as you steer slowly."],
			["Tap to flip", "Dive faster for a moment."],
			["Two fingers up or down", "Change speed from hover to %d×." % game.dive.MAX_SPEED],
			["Wheel or + / −", "0 to hover. R to return to 1×."],
			["Landmark expedition", "Approach a bloom to save its location."],
			["Fly through its center", "Awaken it to open a hidden route."]
		]
		for i in notes.size():
			var y = 211 + i * 82
			label("0" + str(i + 1), left, y, 14, MINT)
			label(notes[i][0], left + 37, y, 20)
			label(notes[i][1], left + 37, y + 28, 15, GREY, 0, false)
		cta("back", "Got it", 776)
		buttons["back"] = Rect2(left, 776, w, 62)
		buttons["close"] = Rect2(left + w - 45, 36, 50, 50)
	elif game.mode == "journal":
		label("Discovery journal", left, 146, mini(38, int(w / 9.)), WHITE)
		if game.journal.is_empty():
			icon("journal", Vector2(cx, 390), GOLD)
			label("No discoveries yet", cx, 450, 23, WHITE, 1)
			label("Approach a golden bloom in flight", cx, 493, 16, GREY, 1, false)
			label("to save its location here.", cx, 516, 16, GREY, 1, false)
		else:
			label("Choose a site to fly its approach again.", left, 184, 15, GREY, 0, false)
			for i in 6:
				var ix = i + game.page * 6
				if ix >= game.journal.size():
					break
				var item = game.journal[ix]
				var y = 220 + i * 90
				var rect = Rect2(left, y, w, 77)
				buttons["load" + str(ix)] = rect
				box(rect, Color("102832"), Color("284e52"))
				label(item.name, left + 19, y + 31, 20, GOLD)
				label(
					game.MAPS[int(item.style)] + "   ·   Layer " + str(int(item.level) + 1),
					left + 19,
					y + 57,
					14,
					GREY,
					0,
					false
				)
				chevron(left + w - 25, y + 38, 1)
			if game.page > 0:
				buttons["prev"] = Rect2(left, 775, 88, 55)
				label("Previous", left, 807, 16, MINT)
			if game.journal.size() > (game.page + 1) * 6:
				buttons["next"] = Rect2(left + w - 88, 775, 88, 55)
				label("Next", left + w, 807, 16, MINT, 2)
			label(str(game.page + 1), cx, 807, 16, WHITE, 1)

extends RefCounted
# Percentages on disk and in the controls. Only the renderer and mixer use ratios.
const FILE = "user://visuals.cfg"
const PRESETS = ["Calm", "Soft", "Living"]
const VALUES = [
	[10, 5, 0, 0, 10, 0, 0],
	[30, 25, 0, 15, 35, 0, 15],
	[65, 60, 35, 45, 70, 20, 50],
]
const EFFECTS = ["Glow", "Reflections", "Light waves", "Auto exposure", "Material detail",
	"Camera sway", "Field of view", "Brightness", "Contrast"]
const AUDIO = ["Master", "Music", "World ambience", "Flight sounds"]
const MIX = [70, 35, 60, 50]
var preset = 1
var effects = VALUES[1] + [50, 50]
var levels = MIX.duplicate()
var muted = false


func choose(index: int):
	preset = index
	for i in VALUES[index].size():
		effects[i] = VALUES[index][i]


func reset_visuals():
	choose(1)
	effects[7] = 50
	effects[8] = 50


func set_effect(index: int, value: int):
	effects[index] = clampi(value, 0, 100)
	preset = -1


func read_values(config: ConfigFile, section: String, names: Array, values: Array):
	for i in names.size():
		var value = config.get_value(section, names[i].to_snake_case(), values[i])
		if value is int and value >= 0 and value <= 100:
			values[i] = value


func restore(dive):
	var config = ConfigFile.new()
	if config.load(FILE) != OK:
		return
	var style = config.get_value("flight", "visual_style", 0)
	if style is int and style >= 0 and style < dive.STYLES.size():
		dive.visual_style = style
	dive.ultra = config.get_value("flight", "graphics_quality", 0) == 1
	read_values(config, "effects", EFFECTS, effects)
	var saved = config.get_value("effects", "preset", 1)
	preset = -1
	if saved is int and saved >= 0 and saved < VALUES.size() and effects.slice(0, 7) == VALUES[saved]:
		preset = saved
	read_values(config, "audio", AUDIO, levels)
	muted = config.get_value("audio", "muted", false) == true


func save(dive):
	var config = ConfigFile.new()
	config.set_value("flight", "visual_style", dive.visual_style)
	config.set_value("flight", "graphics_quality", int(dive.ultra))
	config.set_value("effects", "preset", preset)
	config.set_value("audio", "muted", muted)
	for i in EFFECTS.size():
		config.set_value("effects", EFFECTS[i].to_snake_case(), effects[i])
	for i in AUDIO.size():
		config.set_value("audio", AUDIO[i].to_snake_case(), levels[i])
	if config.save(FILE) != OK:
		push_warning("Settings saved for this session only")


func apply():
	RenderingServer.global_shader_parameter_set("effects", Vector4(
		effects[0], effects[1], effects[2], effects[4]) * .01)
	RenderingServer.global_shader_parameter_set("grade", Vector2(
		.5 + effects[7] * .01, .5 + effects[8] * .01))

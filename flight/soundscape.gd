extends Node
# One persistent score, independent room beds and a small movement mixer.
const MUSIC = preload("res://audio/music.ogg")
const ROOMS = [
	preload("res://audio/halls.ogg"), preload("res://audio/abyss.ogg"),
	preload("res://audio/crystal.ogg")
]
var music: AudioStreamPlayer
var rooms: Array[AudioStreamPlayer] = []
var wind: AudioStreamPlayer
var turn: AudioStreamPlayer2D
var flip: AudioStreamPlayer
var portal: AudioStreamPlayer
var enabled = not OS.has_feature("web")
var suspended = false
var duck = 1.
var speed = 0.
var pan = 0.


func voice(clip: AudioStream, spatial = false):
	var player = AudioStreamPlayer2D.new() if spatial else AudioStreamPlayer.new()
	player.stream = clip
	player.volume_linear = 0.
	# Stream compressed loops instead of decoding minutes of PCM on first tap.
	player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(player)
	return player


func _ready():
	music = voice(MUSIC)
	for room in ROOMS:
		rooms.append(voice(room))
	wind = voice(preload("res://audio/air.ogg"))
	turn = voice(preload("res://audio/turn.ogg"), true)
	turn.max_distance = 10000.
	flip = voice(preload("res://audio/flip.ogg"))
	portal = voice(preload("res://audio/portal.ogg"))


func suspend(value: bool):
	if value == suspended:
		return
	suspended = value
	music.stream_paused = value
	for room in rooms:
		room.stream_paused = value
	if value:
		for player in [wind, turn, flip, portal]:
			player.stop()
			player.volume_linear = 0.


func cue(player: AudioStreamPlayer):
	if enabled and not suspended and player.volume_linear > 0.:
		player.play()


func gain(player, target: float, weight: float, loop = false):
	var level = lerpf(player.volume_linear, target, weight)
	if target == 0. and level < .0001:
		level = 0.
		if player.playing and player != music:
			player.stop()
	elif loop and not player.playing:
		player.play()
	player.volume_linear = level


func mix_frame(dt: float, game):
	if not enabled or suspended:
		return
	var prefs = game.dive.prefs
	var levels = prefs.levels
	var master = 0. if prefs.muted else levels[0] * .0001
	var flying = game.mode == "flight"
	var paused = game.mode == "pause" or game.mode == "compare" or (
		game.mode in ["settings", "guide", "journal"] and game.return_mode == "pause")
	duck = lerpf(duck, .33 if paused else 1., 1. - exp(-dt * 3.))
	var smooth = 1. - exp(-dt * 12.)
	gain(music, master * levels[1] * duck, smooth, true)
	var world = game.map_id if game.diving else game.active.style
	for i in rooms.size():
		var bed = master * levels[2] * duck if i == world else 0.
		gain(rooms[i], bed, 1. - exp(-dt * (1.75 if master else 12.)), true)
	var movement = master * levels[3] if flying else 0.
	var steer = game.dive.angular if game.diving else game.velocity / game.TURN_RATE[game.hero_id]
	speed = lerpf(speed, game.pace if flying else 0., 1. - exp(-dt * 4.5))
	pan = lerpf(pan, clampf(steer.x, -1., 1.), smooth)
	var center = get_viewport().get_visible_rect().size * .5
	turn.position = center + Vector2(center.x * pan * .82, 0.)
	wind.pitch_scale = .78 + minf(speed, 4.) * .15 + maxf(0., speed - 4.) * .045
	var fade = smooth if flying else 1. - exp(-dt * 32.)
	var airflow = minf(1., sqrt(speed) * .5) if speed > .0001 else 0.
	gain(wind, movement * airflow, fade, true)
	var rustle = minf(1., steer.length()) if steer.length() > .001 else 0.
	gain(turn, movement * rustle, fade, true)
	gain(flip, movement, fade)
	gain(portal, movement, fade)

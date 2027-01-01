extends RefCounted
# Camera-centred coordinates. A change of basis magnifies ALL the space in
# front of the player, even the part of a wall between two obvious openings.
const REEF = preload("res://reef.gdshader")
const STYLES = ["Lumina", "Iridescence", "Monolith"]
const SUN = Vector3(-2., 3., 1.)
const MAX_SPEED = 8.
# Sky, mineral, light and accent stay in the same family throughout a flight.
const PALETTE = [
	["0a2141", "06645d", "39f8bf", "ffbd46"],
	["36132f", "a52946", "ff7960", "ffd19c"],
	["171747", "4c36a0", "bf91ff", "68f6ff"]
]
# Hysteresis is entirely inside the shared part of the two representations.
const LIMIT = .061
const EXIT = .204
const SHARE = .074
const FULL = .162
var support = Vector4(0, 0, 0, -16)
# The source cell of each tangent is needed to trace the opposite wall.
var plane_level = -1
var support_level = -1
var returning = false
var prefs = preload("res://preferences.gd").new()
var pixel = .0018
var mat = ShaderMaterial.new()
var visual_style: int = 0:
	set(value):
		visual_style = value
		mat.set_shader_parameter("visual_style", value)
var ultra = false
var family = 0
var pattern = 0
var exposure = 1.
var sunlight = Vector3.ZERO
var reflection = Vector3.ZERO
var accent = Vector3.ZERO
var eye = Vector3.ZERO
var orient = Basis.IDENTITY
var velocity = Vector3.FORWARD
var angular = Vector2.ZERO
var clock = 0.
var phase = 0.
var width = .35
var clearance = .35
# Log of the filtered viewing scale in the original world coordinates.
# A rebase multiplies clearance by 3 and increments scale_index together.
const LOG_SCALE = 1.0986122886681098
const VIEW_RESPONSE = .15
var log_view = 0.
var light_quality = 1.
var scale_index = 0
var bank = 0.
var world_seed = 0
var elapsed = 0.
var shift = Vector3.ZERO
var outer = Vector3.ZERO
var grand = Vector3.ZERO
var great = Vector3.ZERO
# These cells span 81, 243 and 729 local units. Rebuild their centres
# from the last rebase to avoid accumulating tiny float32 increments.
var fourth = Vector3.ZERO
var fifth = Vector3.ZERO
var sixth = Vector3.ZERO
var plane = Vector4(0, 0, 0, -16)
var depth = 0
var history: Array = []
var travel = Vector3.ZERO
var noise = RandomNumberGenerator.new()


func _init():
	mat.shader = REEF


static func wrap_cell(p: Vector3) -> Vector3:
	return p - (p * .5).round() * 2.


func begin(world: int, k: int):
	family = world
	world_seed = k
	noise.seed = k
	phase = noise.randf_range(0., TAU)
	width = noise.randf_range(.267, .319)
	pattern = noise.randi_range(0, 2)
	shift = Vector3(
		noise.randf_range(-.18, .18), noise.randf_range(-.23, .23), noise.randf_range(-.18, .18)
	)
	outer = Vector3.ZERO
	grand = Vector3.ZERO
	great = Vector3.ZERO
	fourth = Vector3.ZERO
	fifth = Vector3.ZERO
	sixth = Vector3.ZERO
	angular = Vector2.ZERO
	scale_index = 0
	bank = 0.
	clock = 0.
	elapsed = 0.
	history.clear()
	depth = 0
	travel = Vector3.ZERO
	plane = Vector4(0, 0, 0, -16)
	support = plane
	plane_level = -1
	support_level = -1
	returning = false
	find_overlook()
	clearance = field()
	log_view = log(clearance)
	exposure = 1.
	for i in 4:
		var c = Color(PALETTE[family][i])
		var tint = Vector3(c.r, c.g, c.b)
		mat.set_shader_parameter(["sky", "body", "lit", "ember"][i], tint)
		if i == 2:
			reflection = tint
		elif i == 3:
			accent = tint
	mat.set_shader_parameter("key", SUN.normalized())
	mat.set_shader_parameter("family", family)
	mat.set_shader_parameter("width", width)
	mat.set_shader_parameter("shift", shift)
	mat.set_shader_parameter("phase", phase)


# Find a ledge looking across an open shaft. The search happens once, before
# the preview. No direction or point of interest is imposed during flight.
func sight_line(direction: Vector3) -> float:
	var distance = field()
	for i in 22:
		var gap = field(direction * distance)
		if gap < .008 or distance > 5.:
			break
		distance += gap * .96
	return distance


func find_overlook():
	var best = -INF
	var start = Vector3.ZERO
	orient = Basis.from_euler(Vector3(-1.08, .48, 0.))
	for i in 12:
		var yaw = noise.randf_range(-PI, PI)
		var view = Basis.from_euler(Vector3(
			-noise.randf_range(.96, 1.22), yaw, noise.randf_range(-.32, .32)
		))
		var outward = Vector3(sin(yaw), 0., cos(yaw))
		eye = outward * noise.randf_range(.08, .225) + Vector3.UP * noise.randf_range(.32, .6)
		var gap = field()
		if gap < .09:
			continue
		var ahead = sight_line(-view.z)
		var near_edge = sight_line((-view.z - view.y * .88).normalized())
		var far_edge = sight_line((-view.z + view.y * .72).normalized())
		var score = minf(15., ahead / gap) + minf(9., far_edge / gap) * .5
		score -= absf(near_edge / gap - 1.7) * 1.3 + absf(ahead - 2.)
		if score > best:
			best = score
			start = eye
			orient = view
	eye = start
	velocity = -orient.z


# Signed clearance shared with cut() in reef.gdshader. Every copy has period
# two. The phase of its architecture belongs to an absolute octave, even
# when that octave moves between the fine and ancestor stacks.
func carved(p: Vector3, level: int) -> float:
	var a = wrap_cell(p).abs()
	var variant = posmod(pattern + level, 3)
	var w = width + .037 * (variant - 1)
	var small = minf(a.x, a.z)
	var large = maxf(a.x, a.z)
	if family == 0:
		# Stepped courtyards, a central shaft and vaulted cross galleries.
		var tier = maxf(minf(.73 - large, .36 - a.y), minf(.59 - large, .51 - a.y))
		tier = maxf(tier, minf(.45 - large, .67 - a.y))
		var arch = minf(w - small, .53 - Vector2(small, maxf(0., a.y - .06)).length())
		var arcade = minf(.105 - absf(small - .63), .22 + .074 * variant - a.y)
		return maxf(maxf(tier, w - large), maxf(arch, arcade))
	var mid = maxf(small, minf(large, a.y))
	if family == 1:
		# Eight satellite chambers rotate and change radius on successive
		# levels. Each of their walls is carved again by the finer rosettes.
		var lo = minf(small, a.y)
		var pores = Vector3(large - .81, small - (.12 + variant * .17), a.y - .42)
		var vault = maxf(.81 + .043 * variant - a.length(), w - Vector2(lo, mid).length())
		var hollow = maxf(vault, .35 - .028 * variant - pores.length())
		# A staggered ring of solid buds projects back into the chamber.
		var bud = Vector3(large - .52, small - (.31 - variant * .105), a.y - .57)
		return minf(hollow, bud.length() - .217)
	var hi = maxf(large, a.y)
	# Recessed square portals with two deep reveals around each tunnel.
	var rim = maxf(minf(w + .19 - mid, .59 - hi), minf(w + .09 - mid, .78 - hi))
	return maxf(w - mid, rim)


# Recover a large chamber from its entry snapshot instead of accumulating
# movements that are smaller than a float32 ULP in the chamber's coordinates.
func chamber(level: int) -> Vector4:
	if level < 0:
		return Vector4.ZERO
	var age = scale_index - level
	var center = sixth
	var path = travel
	for i in mini(age - 6, history.size()):
		var entry = history[-1 - i]
		path /= 3.
		center = wrap_cell(entry[9] + path / 729.)
		path += entry[4]
	return Vector4(center.x, center.y, center.z, pow(3., mini(age, 24)))


func bounded_plane(tangent: Vector4, level: int, offset: Vector3) -> float:
	var d = tangent.w + Vector3(tangent.x, tangent.y, tangent.z).dot(offset)
	if level < 0 or d <= 0. or offset.length_squared() < .25:
		return d
	var room = chamber(level)
	var q = offset / room.w
	var inside = carved(Vector3(room.x, room.y, room.z) + q, level)
	return minf(d, maxf(0., maxf(inside, .002 - q.length())) * room.w)


func field(offset = Vector3.ZERO) -> float:
	var d = bounded_plane(plane, plane_level, offset)
	if depth >= 6:
		d = maxf(d, carved(sixth + offset / 729., scale_index - 6) * 729.)
		# After pulling back, restore the exact coarse field over the overlap.
		if returning:
			var inherited = bounded_plane(support, support_level, offset)
			if offset == Vector3.ZERO and inherited > SHARE and d < FULL and inherited > d:
				# The blend itself depends on clearance. At a concave corner
				# the tangent can be far above the restored wall. Feeding back
				# the previous frame then oscillates. Solve the decreasing
				# blend at the eye, and use that weight for rays and probes.
				var low = SHARE
				var high = FULL
				for i in 16:
					var mid = (low + high) * .5
					if lerpf(inherited, d, smoothstep(SHARE, FULL, mid)) > mid:
						low = mid
					else:
						high = mid
				d = (low + high) * .5
			else:
				d = lerpf(inherited, d, smoothstep(SHARE, FULL, clearance))
	if depth >= 5:
		d = maxf(d, carved(fifth + offset / 243., scale_index - 5) * 243.)
	if depth >= 4:
		d = maxf(d, carved(fourth + offset / 81., scale_index - 4) * 81.)
	if depth >= 3:
		d = maxf(d, carved(great + offset / 27., scale_index - 3) * 27.)
	if depth >= 2:
		d = maxf(d, carved(grand + offset / 9., scale_index - 2) * 9.)
	if depth >= 1:
		d = maxf(d, carved(outer + offset / 3., scale_index - 1) * 3.)
	var p = eye + offset
	var unit = 1.
	for i in 10:
		d = maxf(d, unit * carved(p, scale_index + i))
		unit /= 3.
		if d >= unit:
			break
		p = p * 3. + shift
	return d


func advance(delta: Vector3):
	travel += delta
	eye = wrap_cell(eye + delta)
	if not history.is_empty():
		var origin = history.back()
		outer = wrap_cell(origin[0] + travel / 3.)
		grand = wrap_cell(origin[1] + travel / 9.)
		great = wrap_cell(origin[2] + travel / 27.)
		fourth = wrap_cell(origin[6] + travel / 81.)
		fifth = wrap_cell(origin[7] + travel / 243.)
		sixth = wrap_cell(origin[8] + travel / 729.)
	elif depth > 0:
		# At the oldest retained snapshot there is no earlier anchor.
		outer = wrap_cell(outer + delta / 3.)
		grand = wrap_cell(grand + delta / 9.)
		great = wrap_cell(great + delta / 27.)
		fourth = wrap_cell(fourth + delta / 81.)
		fifth = wrap_cell(fifth + delta / 243.)
		sixth = wrap_cell(sixth + delta / 729.)
	plane.w += Vector3(plane.x, plane.y, plane.z).dot(delta)


# Transport the same tangent on both sides of a crossing. Filtering the normal
# avoids instant switches between two faces at a corner. Its height at the
# camera remains the actual signed distance.
func update_support(dt: float):
	if depth < 6:
		support_level = plane_level
		support = plane
		return
	if returning:
		if clearance < FULL:
			return
		returning = false
	var level = scale_index - 6
	var h = carved(sixth, level) * 729.
	var n = Vector3(plane.x, plane.y, plane.z)
	support_level = level if plane_level < 0 or h > plane.w else plane_level
	if h > plane.w:
		var r = .000045
		n = Vector3.ZERO
		for axis in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
			var slope = carved(sixth + axis * r, level) - carved(sixth - axis * r, level)
			n += axis * (slope / (2. * r))
	var prev = Vector3(support.x, support.y, support.z)
	n = prev.lerp(n.limit_length(1.), 1. - exp(-dt * 13.))
	support = Vector4(n.x, n.y, n.z, maxf(h, plane.w))


func magnify():
	history.append([eye, outer, grand, plane, travel, depth, great, fourth, fifth, sixth, plane_level])
	if history.size() > 96:
		history.pop_front()
	plane_level = support_level
	plane = support
	plane.w = maxf(-16., plane.w * 3.)
	support = plane
	returning = false
	travel = Vector3.ZERO
	sixth = fifth
	fifth = fourth
	fourth = great
	great = grand
	grand = outer
	outer = eye
	eye = wrap_cell(eye * 3. + shift)
	depth = mini(depth + 1, 6)
	scale_index += 1


func withdraw():
	support_level = plane_level
	var inherited = plane
	inherited.w /= 3.
	var snapshot = history.pop_back()
	var delta = travel / 3.
	eye = snapshot[0]
	outer = snapshot[1]
	grand = snapshot[2]
	plane = snapshot[3]
	plane_level = snapshot[10]
	travel = snapshot[4]
	depth = snapshot[5]
	great = snapshot[6]
	fourth = snapshot[7]
	fifth = snapshot[8]
	sixth = snapshot[9]
	advance(delta)
	support = inherited
	returning = true
	clearance /= 3.
	scale_index -= 1


func step(dt: float, stick: Vector2, pace: float, hero: int):
	# Integrate long frames and short frames using the same small steps.
	var count = maxi(1, ceili(dt * 119.99))
	for i in count:
		integrate(dt / count, stick, pace, hero)
	# Meter the space ahead and its opening to the light without GPU readback.
	# A slow response keeps the exposure steady over tiny pores and rebases.
	var ahead = -orient.z * clearance * 1.5
	var light = SUN.normalized()
	var opening = field(ahead + light * clearance) / clearance
	var facing = maxf(0., -orient.z.dot(light))
	var target = 1.23 - .35 * smoothstep(.05, 1.6, opening) - .24 * facing
	exposure = lerpf(exposure, clampf(target, .8, 1.15), 1. - exp(-dt * .75))


func integrate(dt: float, stick: Vector2, pace: float, hero: int):
	elapsed += dt
	var motion = clampf(pace, 0., MAX_SPEED)
	clock += dt
	var target = stick * [1.32, 1.18, 1.57][hero]
	angular = angular.lerp(target, 1. - exp(-dt * (4.65 if stick.length() > .04 else 4.15)))
	var roll = -.39 * angular.x
	bank = lerpf(bank, roll, 1. - exp(-dt * 2.85))
	# No waypoint, target correction or obstacle avoidance. Releasing the stick
	# damps angular velocity and the pilot continues along the chosen heading.
	orient = (orient * Basis.from_euler(Vector3(angular.y, -angular.x, 0.) * dt)).orthonormalized()
	velocity = velocity.lerp(-orient.z, 1. - exp(-dt * 3.1)).normalized()
	if motion <= 0.:
		return
	# At 8x a 120 Hz step covers less than 6% of the current clearance.
	# A rebase multiplies displacement and clearance equally.
	var delta = velocity * (clearance * .89 * motion * dt)
	advance(delta)
	support.w += Vector3(support.x, support.y, support.z).dot(delta)
	update_support(dt)
	clearance = field()
	if clearance < LIMIT:
		magnify()
		clearance = field()
	elif clearance > EXIT and not history.is_empty():
		withdraw()
		clearance = field()
	# Keep camera movement and collision distances exact. Only the optical
	# range follows a smoothed scale, including when we back out of a cell.
	log_view = lerpf(log_view, log(clearance) - scale_index * LOG_SCALE, 1. - exp(-dt / VIEW_RESPONSE))


func viewing_scale() -> float:
	# Form a bounded local ratio before passing it to the float32 renderer.
	return exp(clampf(log_view + scale_index * LOG_SCALE - log(clearance), -LOG_SCALE, LOG_SCALE))


func draw(aspect: float, pace: float):
	# When crossing the threshold, both simulation states render in precisely
	# the same coordinates. Detail, lighting and pattern wavelengths follow distance.
	var shared = clearance <= SHARE
	var parent = plane
	if shared:
		parent = support
		parent.w = maxf(-16., parent.w * 3.)
	var distance = clearance * (3. if shared else 1.)
	mat.set_shader_parameter("eye", wrap_cell(eye * 3. + shift) if shared else eye)
	var sway = .13 * sin(clock * .3 + phase) * prefs.effects[5] * .01
	var frame = orient * Basis(Vector3.BACK, bank + sway)
	sunlight = frame.transposed() * SUN.normalized()
	mat.set_shader_parameter("frame", frame)
	mat.set_shader_parameter("exposure", lerpf(1., exposure, prefs.effects[3] * .01))
	mat.set_shader_parameter("aspect", aspect)
	var aperture = .88 + .065 * (pace - 1.) * prefs.effects[6] * .01
	mat.set_shader_parameter("aperture", aperture / maxf(1., aspect * .78))
	mat.set_shader_parameter("clearance", distance)
	mat.set_shader_parameter("view_scale", viewing_scale())
	mat.set_shader_parameter("light_quality", light_quality)
	var parents = mini(6, depth + 1) if shared else depth
	var level = scale_index + int(shared)
	var first = eye if shared else outer
	var second = outer if shared else grand
	var third = grand if shared else great
	mat.set_shader_parameter("outer", first)
	mat.set_shader_parameter("grand", second)
	mat.set_shader_parameter("great", third)
	var far_a = great if shared else fourth
	var far_b = fourth if shared else fifth
	var far_c = fifth if shared else sixth
	mat.set_shader_parameter("fourth", far_a)
	mat.set_shader_parameter("fifth", far_b)
	mat.set_shader_parameter("sixth", far_c)
	mat.set_shader_parameter("depth", parents)
	mat.set_shader_parameter("motif", (pattern + level) % 3)
	# Unit-Lipschitz cuts: an ancestor negative here cannot contribute any
	# positive clearance before this radius. The shader pads for normals.
	var skip = Vector3.ZERO
	if parents >= 1:
		skip.x = -3. * carved(first, level - 1)
	if parents >= 2:
		skip.y = -9. * carved(second, level - 2)
	if parents >= 3:
		skip.z = -27. * carved(third, level - 3)
	mat.set_shader_parameter("skip_radius", skip)
	var far_skip = Vector3.ZERO
	if parents >= 4:
		far_skip.x = -81. * carved(far_a, level - 4)
	if parents >= 5:
		far_skip.y = -243. * carved(far_b, level - 5)
	if parents >= 6 and distance >= FULL:
		far_skip.z = -729. * carved(far_c, level - 6)
	mat.set_shader_parameter("far_skip", far_skip)
	mat.set_shader_parameter("ultra", ultra)
	var room = chamber(support_level if shared else plane_level)
	if shared:
		room.w *= 3.
	mat.set_shader_parameter("plane_room", room)
	mat.set_shader_parameter("support_room", chamber(support_level))
	mat.set_shader_parameter("room_motif", Vector2i(
		posmod(pattern + (support_level if shared else plane_level), 3),
		posmod(pattern + support_level, 3)))
	mat.set_shader_parameter("plane", parent)
	mat.set_shader_parameter("support", support)
	mat.set_shader_parameter("coarse", smoothstep(SHARE, FULL, distance))
	mat.set_shader_parameter("pixel", pixel)
	mat.set_shader_parameter("drift", clock)

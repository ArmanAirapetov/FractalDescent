extends RefCounted
# Camera-centred coordinates. A change of basis magnifies ALL the space in
# front of the player, even the part of a wall between two obvious openings.
const REEF = preload("res://reef.gdshader")
const PALETTE = [
	["073942", "034c41", "41ffa2", "ffc438"],
	["381733", "8f2719", "ff9a34", "fff09b"],
	["211743", "3641a7", "c581ff", "51ffee"],
	["032337", "064987", "21dfc4", "d0ff67"],
	["360f32", "871444", "ff7658", "ffde43"],
	["1d163d", "552597", "78a6ff", "fb59fc"]
]
# Hysteresis is entirely inside the shared part of the two representations.
const LIMIT = .061
const EXIT = .204
const SHARE = .074
const FULL = .162
var support = Vector4(0, 0, 0, -16)
var returning = false
var speed_distance = 0.0
var pixel = .0018
var mat = ShaderMaterial.new()
var family = 0
var eye = Vector3.ZERO
var orient = Basis.IDENTITY
var velocity = Vector3.FORWARD
var angular = Vector2.ZERO
var clock = 0.
var phase = 0.
var width = .35
var clearance = .35
var scale_index = 0
var bank = 0.
var world_seed = 0
var elapsed = 0.
var shift = Vector3.ZERO
var outer = Vector3.ZERO
var grand = Vector3.ZERO
var plane = Vector4(0, 0, 0, -16)
var depth = 0
var history: Array = []
var travel = Vector3.ZERO
var noise = RandomNumberGenerator.new()


func _init():
	mat.shader = REEF


static func wrap_cell(p: Vector3) -> Vector3:
	return p - (p * .5).round() * 2.


func begin(style: int, k: int):
	family = style
	world_seed = k
	noise.seed = k
	phase = noise.randf_range(0., TAU)
	width = noise.randf_range(.316, .373)
	if family == 1:
		width *= 1.08
	shift = Vector3(
		noise.randf_range(-.37, .37), noise.randf_range(-.37, .37), noise.randf_range(-.37, .37)
	)
	eye = Vector3(.081, .029, .14)
	var yaw = noise.randf_range(.23, .63) * (-1 if k % 2 == 0 else 1)
	orient = Basis.from_euler(
		Vector3(-noise.randf_range(.28, .62), yaw, noise.randf_range(-.58, .58))
	)
	velocity = -orient.z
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
	returning = false
	clearance = field()
	speed_distance = clearance
	mat.set_shader_parameter("family", family)
	mat.set_shader_parameter("width", width)
	mat.set_shader_parameter("shift", shift)
	mat.set_shader_parameter("phase", phase)


# This carving function is shared mathematically with reef.gdshader.
func carved(p: Vector3) -> float:
	var a = wrap_cell(p).abs()
	var mid = maxf(minf(a.x, a.y), minf(maxf(a.x, a.y), a.z))
	var lo = minf(a.x, minf(a.y, a.z))
	if family == 2:
		return width - mid
	if family == 1:
		return maxf(.958 - a.length(), width - sqrt(mid * mid + lo * lo))
	return maxf(
		width - maxf(mid, .72 * (mid + lo)), (.83 - maxf(a.x, maxf(a.y, a.z)) - .31 * mid) * .95
	)


func field() -> float:
	var d = plane.w
	if depth >= 2:
		d = maxf(d, carved(grand) * 9.)
		# After pulling back, restore the exact coarse field over the overlap.
		if returning:
			d = lerpf(support.w, d, smoothstep(SHARE, FULL, clearance))
	if depth >= 1:
		d = maxf(d, carved(outer) * 3.)
	var p = eye
	var unit = 1.
	for i in 6:
		d = maxf(d, unit * carved(p))
		unit /= 3.
		if d >= unit:
			break
		p = p * 3. + shift
	return d


func advance(delta: Vector3):
	travel += delta
	eye = wrap_cell(eye + delta)
	outer = wrap_cell(outer + delta / 3.)
	grand = wrap_cell(grand + delta / 9.)
	plane.w += Vector3(plane.x, plane.y, plane.z).dot(delta)


# Transport the same tangent on both sides of a crossing. Filtering the normal
# avoids instant switches between two faces at a corner. Its height at the
# camera remains the actual signed distance.
func update_support(dt: float):
	if depth < 2:
		support = plane
		return
	if returning:
		if clearance < FULL:
			return
		returning = false
	var h = carved(grand) * 9.
	var n = Vector3(plane.x, plane.y, plane.z)
	if h > plane.w:
		var r = .0025
		for axis in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
			n += (
				axis
				* ((carved(grand + axis * r) - carved(grand - axis * r)) / (2. * r) - n.dot(axis))
			)
	var prev = Vector3(support.x, support.y, support.z)
	n = prev.lerp(n.limit_length(1.), 1. - exp(-dt * 13.))
	support = Vector4(n.x, n.y, n.z, maxf(h, plane.w))


func magnify():
	history.append([eye, outer, grand, plane, travel, depth])
	if history.size() > 96:
		history.pop_front()
	plane = support
	plane.w = maxf(-16., plane.w * 3.)
	speed_distance *= 3.
	support = plane
	returning = false
	travel = Vector3.ZERO
	grand = outer
	outer = eye
	eye = wrap_cell(eye * 3. + shift)
	depth = mini(depth + 1, 2)
	scale_index += 1


func withdraw():
	var inherited = plane
	inherited.w /= 3.
	speed_distance /= 3.
	var snapshot = history.pop_back()
	var delta = travel / 3.
	eye = snapshot[0]
	outer = snapshot[1]
	grand = snapshot[2]
	plane = snapshot[3]
	travel = snapshot[4]
	depth = snapshot[5]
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


func integrate(dt: float, stick: Vector2, pace: float, hero: int):
	elapsed += dt
	var motion = clampf(pace, .16, 2.7)
	clock += dt * sqrt(motion)
	var target = stick * [1.32, 1.18, 1.57][hero]
	angular = angular.lerp(target, 1. - exp(-dt * (4.65 if stick.length() > .04 else 4.15)))
	var roll = -.39 * angular.x + .13 * sin(clock * .3 + phase)
	bank = lerpf(bank, roll, 1. - exp(-dt * 2.85))
	# No waypoint, target correction or obstacle avoidance. Releasing the stick
	# damps angular velocity and the pilot continues along the chosen heading.
	orient = (orient * Basis.from_euler(Vector3(angular.y, -angular.x, 0.) * dt)).orthonormalized()
	velocity = velocity.lerp(-orient.z, 1. - exp(-dt * 3.1))
	var step_size = minf(.26, dt * .89 * motion)
	speed_distance = lerpf(speed_distance, clearance, 1. - exp(-dt * 8. * motion))
	var delta = velocity * clampf(speed_distance, clearance * .8, clearance * 1.2) * step_size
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


func draw(aspect: float, pace: float):
	# When crossing the threshold, both simulation states render in precisely
	# the same coordinates. Detail, fog and pattern wavelengths follow distance.
	var shared = clearance <= SHARE
	var parent = plane
	if shared:
		parent = support
		parent.w = maxf(-16., parent.w * 3.)
	var distance = clearance * (3. if shared else 1.)
	mat.set_shader_parameter("eye", wrap_cell(eye * 3. + shift) if shared else eye)
	mat.set_shader_parameter("frame", orient * Basis(Vector3.BACK, bank))
	mat.set_shader_parameter("aspect", aspect)
	mat.set_shader_parameter("aperture", (.81 + .06 * (pace - 1.)) / maxf(1., aspect * .78))
	mat.set_shader_parameter("clearance", distance)
	mat.set_shader_parameter("outer", eye if shared else outer)
	mat.set_shader_parameter("grand", outer if shared else grand)
	mat.set_shader_parameter("depth", mini(2, depth + 1) if shared else depth)
	mat.set_shader_parameter("plane", parent)
	mat.set_shader_parameter("support", support)
	mat.set_shader_parameter("coarse", smoothstep(SHARE, FULL, distance))
	mat.set_shader_parameter("pixel", pixel)
	mat.set_shader_parameter("drift", clock)
	var step_id = int(clock / 22.)
	var a = (family + step_id * 2) % 6
	var b = (a + 2) % 6
	var k = smoothstep(.08, .98, fmod(clock / 22., 1.))
	for i in 4:
		var c = Color(PALETTE[a][i]).lerp(Color(PALETTE[b][i]), k)
		mat.set_shader_parameter(["sky", "body", "lit", "ember"][i], Vector3(c.r, c.g, c.b))

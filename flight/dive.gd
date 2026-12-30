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
const LIMIT = .061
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
	clearance = field()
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


func magnify():
	history.append([eye, outer, grand, plane, travel, depth])
	if history.size() > 96:
		history.pop_front()
	# The nearest two ancestors retain exact geometry. More distant features
	# become a local supporting plane to avoid losing precision at large scales.
	if depth >= 2 and carved(grand) * 9. > plane.w:
		var step = .0005
		var n = Vector3.ZERO
		for axis in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
			n += axis * (carved(grand + axis * step) - carved(grand - axis * step)) / (2. * step)
		plane = Vector4(n.x, n.y, n.z, carved(grand) * 9.)
	plane.w = maxf(-16., plane.w * 3.)
	travel = Vector3.ZERO
	grand = outer
	outer = eye
	eye = wrap_cell(eye * 3. + shift)
	depth = mini(depth + 1, 2)
	scale_index += 1


func withdraw():
	var snapshot = history.pop_back()
	var delta = travel / 3.
	eye = snapshot[0]
	outer = snapshot[1]
	grand = snapshot[2]
	plane = snapshot[3]
	travel = snapshot[4]
	depth = snapshot[5]
	advance(delta)
	scale_index -= 1


func step(dt: float, stick: Vector2, pace: float, hero: int):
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
	advance(velocity * clearance * step_size)
	clearance = field()
	if clearance < LIMIT:
		magnify()
		clearance = field()
	elif clearance > .58 and not history.is_empty():
		withdraw()
		clearance = field()


func draw(aspect: float, pace: float):
	mat.set_shader_parameter("eye", eye)
	mat.set_shader_parameter("frame", orient * Basis(Vector3.BACK, bank))
	mat.set_shader_parameter("aspect", aspect)
	mat.set_shader_parameter("aperture", (.81 + .084 * (pace - 1.)) / maxf(1., aspect * .78))
	mat.set_shader_parameter("clearance", clearance)
	mat.set_shader_parameter("outer", outer)
	mat.set_shader_parameter("grand", grand)
	mat.set_shader_parameter("depth", depth)
	mat.set_shader_parameter("plane", plane)
	mat.set_shader_parameter("drift", clock)
	var step_id = int(clock / 22.)
	var a = (family + step_id * 2) % 6
	var b = (a + 2) % 6
	var k = smoothstep(.08, .98, fmod(clock / 22., 1.))
	for i in 4:
		var c = Color(PALETTE[a][i]).lerp(Color(PALETTE[b][i]), k)
		mat.set_shader_parameter(["sky", "body", "lit", "ember"][i], Vector3(c.r, c.g, c.b))

extends Node3D

# A cell has three permanent child apertures and a smaller, dormant fourth one.
# On entry the selected child becomes the new origin. Coordinates never accumulate.
const LENGTH = 34.0
const REDUCTION = 0.305
const HIDDEN = 0.145
const PALETTES = [
	["22c999", "ffbf5c", "06414b"], ["eb4359", "ffb329", "431536"], ["9c68fe", "35ffee", "211159"]
]
const SITES = [
	["Sunwell", "Crown of Glass", "Vault of Echoes"],
	["Coral Heart", "Amber Bloom", "Fire Lily"],
	["Prism Eye", "Infinite Key", "Violet Lattice"]
]
const STONE = preload("res://stone.gdshader")
var world_key: int
var aura: MeshInstance3D
var haze_color: Vector3
static var hall_bank = {}
static var gate_bank = {}
var hall_seed: int
var style: int
var level: int
var portals: Array[Vector2] = []
var children_keys: Array[int] = []
var styles: Array[int] = []
var site: Vector2
var has_site: bool
var site_name: String
var awake = false
var discovered = false
var opening = 0.0
var shrine: Node3D
var seal: Node3D
var accents: Node3D
var material: ShaderMaterial
var rng = RandomNumberGenerator.new()
var pieces: Array[Transform3D] = []
var colors: Array[Color] = []
var base: Mesh
var cube: Mesh
var gem: Mesh


func piece(
	at: Vector3, axes: Basis, dims: Vector3, value: float, hue: float, bright = false, live = false
):
	pieces.append(Transform3D(axes.scaled_local(dims), at))
	colors.append(Color(1.0 if bright else 0.0, value, hue, 1.0 if live else 0.0))


func commit(parent: Node3D, shape: Mesh) -> MultiMeshInstance3D:
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = shape
	mm.instance_count = pieces.size()
	for i in pieces.size():
		mm.set_instance_transform(i, pieces[i])
		mm.set_instance_custom_data(i, colors[i])
	pieces.clear()
	colors.clear()
	var inst = MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = material
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inst)
	return inst


func setup(k: int, s: int, d: int, box: Mesh, orb: Mesh):
	world_key = k
	style = s
	level = d
	cube = box
	gem = orb
	base = gem if s == 1 else cube
	rng.seed = k
	var rot = rng.randf_range(-PI, PI)
	var cross = rng.randi_range(0, 2) if rng.randf() < 0.28 else -1
	for i in 4:
		var v = Vector2.from_angle(rot + i * TAU / 3.0) * 4.57 if i < 3 else Vector2.ZERO
		portals.append(v)
		children_keys.append(rng.randi_range(1, 2147483646))
		styles.append((s + 1 + rng.randi_range(0, 1)) % 3 if i == 3 or i == cross else s)
	site = Vector2.from_angle(rng.randf_range(0, TAU)) * rng.randf_range(0.55, 2.3)
	has_site = d == 0 or (d % 3 == 2 and rng.randf() < .86) or d % 6 == 4
	site_name = SITES[s][rng.randi_range(0, 2)]
	material = ShaderMaterial.new()
	material.shader = STONE
	material.set_shader_parameter("kind", float(s))
	var pal = PALETTES[s]
	var shift = rng.randf_range(-.063, .063)
	for i in 3:
		var color = Color(pal[i])
		color.h = fposmod(color.h + shift, 1.)
		material.set_shader_parameter(
			["rock", "glint", "mist"][i], Vector3(color.r, color.g, color.b)
		)
	haze_color = material.get_shader_parameter("mist")
	hall_seed = style * 10 + rng.randi_range(0, 2)
	var angle = rng.randf_range(0., TAU)
	var hall = Node3D.new()
	add_child(hall)
	hall.rotation.z = angle
	if hall_bank.has(hall_seed):
		reuse(hall, hall_bank[hall_seed])
	else:
		rng.seed = hall_seed * 76865 + 37
		hall_bank[hall_seed] = build_hall(hall).multimesh
	rng.seed = k + 73
	build_gates()
	if has_site:
		build_shrine()


# Self-similar trees of architraves, budding lobes or perforated square slabs.
func branch(at: Vector3, axes: Basis, w: float, depth: int, hue: float):
	var organic = style == 1
	var size = Vector3(w, w * (.91 if organic else .63), w * (1.1 if organic else 1.28))
	piece(at, axes, size, .55 + depth * .12, hue)
	if depth == 0:
		return
	var count = 3 if style != 2 else 4
	for j in count:
		var a = TAU * j / count + (.5 if organic else 0.)
		var dir = Vector3(cos(a), .0, sin(a))
		var center = at + axes * (dir * w * .45 + Vector3.UP * w * .39)
		var b = axes.rotated(axes.y, .47 if organic else .0)
		if organic:
			b = b.rotated(b.x, cos(a) * .34)
		branch(center, b, w * (.49 if organic else .405), depth - 1, hue * .85 + .05 * j)
	if style == 0:
		piece(
			at + axes.y * w * .32,
			axes,
			Vector3(.33, .19, .55) * w,
			.8,
			.78,
			depth == 2 and hue > .76
		)


func reuse(parent: Node3D, batch: MultiMesh):
	var copy = MultiMeshInstance3D.new()
	copy.multimesh = batch
	copy.material_override = material
	copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(copy)
	return copy


func light(parent: Node3D, where: Vector3, r: float, color: Vector3, strength: float, sigil: float):
	var node = MeshInstance3D.new()
	var plane = QuadMesh.new()
	plane.size = Vector2.ONE * r * 3.5
	node.position = where
	node.mesh = plane
	var glow = ShaderMaterial.new()
	glow.shader = preload("res://light.gdshader")
	glow.set_shader_parameter("color", color)
	glow.set_shader_parameter("strength", strength)
	glow.set_shader_parameter("sigil", sigil)
	node.material_override = glow
	parent.add_child(node)
	return node


func build_hall(hall):
	var turn = rng.randf_range(-.22, .22)
	var spin = rng.randf_range(0, TAU)
	var count = 14 if style != 2 else 12
	var sections = 9
	for row in sections:
		var z = -row * 4.15
		for j in count:
			var a = spin + j * TAU / count + turn * row
			var axes = Basis(Vector3.BACK, a)
			var radial = -axes.y
			var radius = rng.randf_range(10.45, 11.85)
			if style == 2:
				axes = Basis(Vector3.BACK, spin + floor(float(j) / 3.0) * PI * .5)
				radial = -axes.y + axes.x * (j % 3 - 1) * .69
				radius = 10.4
			var at = radial * radius + Vector3.BACK * z
			var w = rng.randf_range(3.25, 4.9) if style != 2 else 5.15
			var hue = rng.randf()
			if style == 1:
				axes = axes.rotated(axes.z, rng.randf_range(-.29, .29))
			if style == 2:
				# A Menger face with a real void in the middle.
				for x in range(-1, 2):
					for y in range(-1, 2):
						if x == 0 and y == 0:
							continue
						var foot = (
							at + axes * Vector3(x * 2.22, rng.randf_range(-.55, .6), y * 1.48)
						)
						piece(foot, axes, Vector3(2.17, 3, 1.45), .7, hue * .78)
						piece(foot + axes.y * 1.6, axes, Vector3(1.33, .6, .92), .6, hue)
						if j % 3 == 0:
							piece(foot + axes.y * 1.91, axes, Vector3(.35, .06, .32), .7, hue, true)
			else:
				branch(at, axes, w, 2, hue)
				if style == 0:
					piece(at + axes.y * 1.86, axes, Vector3(.24, .18, 4.5), .86, .88, j % 5 == 1)
					piece(at + axes.y * 1.56, axes, Vector3(.62, .5, 4.64), .64, .36)
			if rng.randf() < .42:
				piece(at + axes.y * 3.27, axes, Vector3(.12, .16, .12), .9, hue, true)
	return commit(hall, base)


func rim(at: Vector3, r: float, magic: bool, solid: bool):
	var count = 32 if style != 1 else 22
	for i in count:
		var a = TAU * i / count
		var axes = Basis(Vector3.BACK, a)
		var dir = axes.y
		var spot = at + dir * r
		if solid:
			branch(spot - dir * .12, axes, r * .39, 1, rng.randf())
			piece(spot, axes, Vector3(.28, .23, .56) * r, .62, .52)
		piece(
			spot - dir * .132 * r,
			axes,
			Vector3(.162 if magic else .083, .034, .054) * r,
			1.,
			.86,
			magic or i % 4 == 0
		)


func gate_mesh():
	# All fork shapes share one local orientation and one instanced batch per style.
	for i in 3:
		var p = Vector2.from_angle(TAU * i / 3.0) * 4.57
		rim(Vector3(p.x, p.y, 0.), 3.22, false, true)
		for j in 12:
			var ax = Basis(Vector3.BACK, j * TAU / 12.)
			piece(Vector3(p.x, p.y, -2.6) + ax.y * 3.0, ax, Vector3(1.5, .6, 5.2), .37, .34)
		var axes = Basis(Vector3.BACK, p.angle() + PI * .5)
		for j in 4:
			branch(axes.y * (2.3 + j * 2.), axes, 1.22 + j * .48, 2, .62)
	return commit(self, base)


func build_gates():
	var fork: MultiMeshInstance3D
	if gate_bank.has(style):
		fork = reuse(self, gate_bank[style])
	else:
		rng.seed = 961 + style
		fork = gate_mesh()
		gate_bank[style] = fork.multimesh
	fork.position.z = -LENGTH
	fork.rotation.z = portals[0].angle()
	for i in 3:
		var p = portals[i]
		var col = Vector3(.25, .92, 1.) if style != 1 else Vector3(1., .4, .29)
		if styles[i] != style:
			col = Vector3(1., .63, .14)
		light(
			self,
			Vector3(p.x, p.y, -LENGTH + 1.1),
			2.64,
			col,
			.85 if styles[i] != style else .43,
			.2
		)
	seal = Node3D.new()
	add_child(seal)
	seal.position.z = -LENGTH
	for i in 8:
		var local = Basis(Vector3.BACK, i * TAU / 8.)
		piece(local.y * .92, local, Vector3(.86, 1.48, 1.22), .5, .38)
	piece(Vector3.ZERO, Basis.IDENTITY, Vector3(.95, .95, 1.55), .56, .88)
	commit(seal, base)
	if not has_site:
		return
	accents = Node3D.new()
	add_child(accents)
	accents.visible = false
	rim(Vector3(0, 0, -LENGTH), 1.48, true, false)
	commit(accents, gem)
	light(accents, Vector3(0, 0, 1.25 - LENGTH), 1.27, Vector3(1., .56, .07), 1.25, 1.)


func build_shrine():
	shrine = Node3D.new()
	add_child(shrine)
	shrine.position = Vector3(site.x, site.y, -15.)
	for j in 12:
		var a = TAU * j / 12.
		var ax = Basis(Vector3.BACK, a)
		var b = ax.rotated(ax.z, .23)
		piece(ax.y * 2.22, b, Vector3(.32, 1.02, .33), 1., .91, true, true)
		piece(ax.y * 2.88, b, Vector3(.56, 1.02, .64), .85, .97, false, true)
		for side in [-1, 1]:
			piece(
				ax.y * 2.43 + ax.x * side * .32,
				ax.rotated(ax.z, side * .4),
				Vector3(.12, .68, .18),
				.75,
				.94,
				true,
				true
			)
	for j in 48:
		var ax = Basis(Vector3.BACK, TAU * j / 48.)
		piece(ax.y * 1.72, ax, Vector3(.192, .046, .05), 1., .99, true, true)
	commit(shrine, gem)
	aura = light(shrine, Vector3(0, 0, .36), 1.9, Vector3(1., .59, .11), 1.41, 1.)


func project_view(unit: float):
	material.set_shader_parameter("distance_unit", unit)
	material.set_shader_parameter("room_origin", position)
	material.set_shader_parameter("room_scale", scale.x)


func move_site(dt: float, distance: float):
	if not has_site:
		return
	var passing = smoothstep(15., 18.2, distance)
	shrine.visible = passing < 1.
	material.set_shader_parameter("dissolve", passing)
	aura.material_override.set_shader_parameter("strength", 1.41 * (1. - passing))
	shrine.rotate_z(dt * (.23 + opening * .68))
	if awake and opening < 1.:
		opening = minf(1., opening + dt * 1.38)
		var v = smoothstep(0., 1., opening)
		shrine.scale = Vector3.ONE * (1. + v * .98)
		seal.scale = Vector3.ONE * maxf(.001, 1. - v)
		seal.visible = v < 1.
		accents.visible = true
		material.set_shader_parameter("growth", v)

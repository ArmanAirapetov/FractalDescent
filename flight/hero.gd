extends Node3D

# Each rigid part is one batched, vertex-coloured mesh. Local -Z points
# toward the helmet. Elbows, shoulders, hips and knees have separate pivots.
const SHELL = "e8f7ff"
const LINING = "264665"
const DARK = "101f36"
const GOLD = "ffa43c"
const ICE = "57ffe5"
const RED = "ed5937"
var material = ShaderMaterial.new()
var body = Node3D.new()
var suit: int
var shoulders: Array[Node3D] = []
var forearms: Array[Node3D] = []
var hips: Array[Node3D] = []
var shins: Array[Node3D] = []
var mesh = SurfaceTool.new()


func begin():
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)


func finish(parent: Node3D):
	var m = MeshInstance3D.new()
	m.mesh = mesh.commit()
	m.material_override = material
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	mesh.clear()


func joint(parent: Node3D, offset: Vector3):
	var node = Node3D.new()
	parent.add_child(node)
	node.position = offset
	return node


func vertex(p: Vector3, n: Vector3, c: Color):
	mesh.set_color(c)
	mesh.set_normal(n)
	mesh.add_vertex(p)


# Sweep elliptical cross-sections along a tapered curve. Rings are defined by
# a centre, two radii, and the material of the segment starting at that ring.
func loft(rings: Array, along_x = false, slices = 12):
	var previous: Array = []
	for j in rings.size():
		var ring = rings[j]
		var row = []
		var pre = rings[maxi(0, j - 1)]
		var post = rings[mini(rings.size() - 1, j + 1)]
		var tangent: Vector3 = post[0] - pre[0]
		var a = Vector3.BACK if along_x else Vector3.RIGHT
		var b = Vector3.UP
		var axis = Vector3.RIGHT if along_x else Vector3.BACK
		for i in slices:
			var angle = i * TAU / slices
			var cs = cos(angle)
			var sn = sin(angle)
			var centre: Vector3 = ring[0]
			var point = centre + a * (ring[1] * cs) + b * (ring[2] * sn)
			var normal = (a * cs / maxf(.001, ring[1]) + b * sn / maxf(.001, ring[2])).normalized()
			var along = tangent + a * cs * (post[1] - pre[1]) + b * sn * (post[2] - pre[2])
			var slope = normal.dot(along) / maxf(.0001, absf(along.dot(axis)))
			normal = (normal - axis * slope * signf(tangent.dot(axis))).normalized()
			row.append([point, normal])
		if j:
			var col = Color(pre[3])
			col.a = pre[4] if pre.size() > 4 else .0
			for i in slices:
				var next = (i + 1) % slices
				for v in [previous[i], previous[next], row[i], row[i], previous[next], row[next]]:
					vertex(v[0], v[1], col)
		previous = row


func ellipsoid(p: Vector3, r: Vector3, c: String, emission = 0., count = 9):
	var sections = []
	for i in count + 1:
		var a = PI * float(i) / count
		sections.append([p - Vector3.BACK * r.z * cos(a), r.x * sin(a), r.y * sin(a), c, emission])
	loft(sections, false, 16)


func torso():
	var main = SHELL if suit == 0 else RED
	begin()
	loft(
		[
			[Vector3(0, 0, -.43), .04, .04, DARK],
			[Vector3(0, 0, -.38), .127, .105, main],
			[Vector3(0, 0, -.283), .225, .135, main],
			[Vector3(0, 0, -.18), .204, .135, LINING],
			[Vector3(0, 0, -.14), .197, .133, main],
			[Vector3(0, 0, .04), .142, .111, LINING],
			[Vector3(0, 0, .105), .138, .105, GOLD],
			[Vector3(0, 0, .127), .141, .111, DARK],
			[Vector3(0, 0, .234), .146, .102, DARK],
			[Vector3(0, 0, .283), .06, .038, DARK]
		],
		false,
		18
	)
	# Raised dorsal fairing, harness and light strips.
	loft(
		[
			[Vector3(0, .125, -.34), .055, .018, LINING],
			[Vector3(0, .136, -.246), .126, .05, DARK],
			[Vector3(0, .133, -.119), .104, .063, LINING],
			[Vector3(0, .113, .058), .058, .039, DARK],
			[Vector3(0, .09, .113), .025, .015, DARK]
		]
	)
	for side in [-1., 1.]:
		loft(
			[
				[Vector3(.052 * side, .172, -.274), .014, .007, ICE, 1.],
				[Vector3(.067 * side, .186, -.224), .016, .011, ICE, 1.],
				[Vector3(.035 * side, .177, -.069), .009, .008, ICE, .82],
				[Vector3(.018 * side, .151, .042), .002, .004, ICE]
			]
		)
	ellipsoid(Vector3(0, .062, -.436), Vector3(.127, .126, .144), DARK)
	ellipsoid(Vector3(0, .092, -.472), Vector3(.138, .135, .155), SHELL)
	ellipsoid(Vector3(0, .129, -.52), Vector3(.137, .114, .123), "be5c24")
	ellipsoid(Vector3(0, .157, -.51), Vector3(.129, .094, .12), GOLD, .18)
	ellipsoid(Vector3(0, .226, -.475), Vector3(.046, .025, .069), "fff0be", .46)
	for side in [-1., 1.]:
		ellipsoid(Vector3(side * .129, .10, -.46), Vector3(.024, .067, .058), LINING)
		ellipsoid(Vector3(side * .145, .125, -.451), Vector3(.014, .033, .028), ICE, .8)
	finish(body)


func leg(side: float):
	var hip = joint(body, Vector3(side * .084, 0, .176))
	var knee = joint(hip, Vector3(0, 0, .342))
	hips.append(hip)
	shins.append(knee)
	begin()
	loft(
		[
			[Vector3(0, 0, -.05), .035, .038, DARK],
			[Vector3(0, 0, .045), .086, .091, LINING],
			[Vector3(0, 0, .116), .087, .09, SHELL if suit == 0 else RED],
			[Vector3(0, 0, .22), .073, .078, DARK],
			[Vector3(0, 0, .32), .062, .061, DARK],
			[Vector3(0, 0, .37), .038, .036, DARK]
		]
	)
	finish(hip)
	begin()
	loft(
		[
			[Vector3(0, 0, -.045), .048, .04, LINING],
			[Vector3(0, 0, .042), .065, .068, SHELL],
			[Vector3(0, .011, .13), .065, .063, SHELL],
			[Vector3(0, .018, .223), .045, .046, GOLD],
			[Vector3(0, .019, .252), .047, .048, LINING],
			[Vector3(0, .026, .317), .055, .055, DARK],
			[Vector3(0, -.022, .394), .059, .063, DARK],
			[Vector3(0, -.047, .436), .013, .022, DARK]
		]
	)
	ellipsoid(Vector3(0, .068, .318), Vector3(.035, .018, .039), ICE, .8)
	finish(knee)


func arm(side: float):
	var joint_root = joint(body, Vector3(side * .17, 0., -.266))
	var elbow = joint(joint_root, Vector3(side * .347, .008, .021))
	shoulders.append(joint_root)
	forearms.append(elbow)
	begin()
	loft(
		[
			[Vector3(-.077 * side, 0., 0), .054, .053, LINING],
			[Vector3(.023 * side, 0., 0), .127, .111, SHELL],
			[Vector3(.106 * side, 0., .013), .103, .094, GOLD],
			[Vector3(.144 * side, 0., .013), .083, .076, LINING],
			[Vector3(.175 * side, 0., .013), .08, .069, SHELL if suit == 0 else RED],
			[Vector3(.305 * side, .01, .02), .066, .062, DARK],
			[Vector3(.389 * side, .01, .02), .049, .042, DARK]
		],
		true
	)
	if suit == 0:
		loft(
			[
				[Vector3(-.057 * side, -.03, .24), .339, .039, LINING],
				[Vector3(.14 * side, -.036, .24), .294, .044, "4daaa8"],
				[Vector3(.28 * side, -.02, .18), .219, .041, LINING],
				[Vector3(.45 * side, 0., .14), .154, .032, LINING]
			],
			true
		)
	finish(joint_root)
	begin()
	loft(
		[
			[Vector3(-.042 * side, 0., 0.), .041, .037, DARK],
			[Vector3(.031 * side, 0., 0.), .074, .067, SHELL],
			[Vector3(.214 * side, 0., .037), .055, .051, RED],
			[Vector3(.262 * side, 0., .047), .047, .039, DARK],
			[Vector3(.323 * side, 0., .069), .057, .041, SHELL],
			[Vector3(.406 * side, 0., .082), .015, .015, SHELL]
		],
		true
	)
	if suit == 0:
		feathers(side)
	finish(elbow)


func feathers(side: float):
	# Layered ceramic primary feathers, each a separate cambered solid.
	for i in 5:
		var root = .015 - i * .018
		var reach = 1.0 - .132 * i
		var z = .012 + i * .086
		var y = .072 - .018 * i
		var tip = .29 + i * .092
		loft(
			[
				[Vector3(side * root, y, z), .085, .029, LINING],
				[
					Vector3(side * .09, y + .018, z + .01),
					.093,
					.031,
					SHELL if i % 2 == 0 else "9fd4df"
				],
				[
					Vector3(side * reach * .52, y + .085, lerpf(z, tip, .30)),
					.087 - .007 * i,
					.035,
					"6fc6d0" if i % 2 == 0 else SHELL
				],
				[Vector3(side * reach * .78, y + .125, lerpf(z, tip, .56)), .063, .024, DARK],
				[
					Vector3(side * reach * .815, y + .136, lerpf(z, tip, .61)),
					.057,
					.022,
					GOLD if i == 0 or i == 3 else ICE,
					.56
				],
				[Vector3(side * reach, y + .20, tip), .001, .002, ICE]
			],
			true,
			10
		)
	loft(
		[
			[Vector3(-.23 * side, .083, -.074), .043, .033, SHELL],
			[Vector3(.051 * side, .125, -.055), .058, .044, SHELL],
			[Vector3(.48 * side, .182, .023), .035, .024, ICE, .8],
			[Vector3(.8 * side, .207, .145), .009, .009, ICE]
		],
		true
	)


func manta():
	begin()
	for side in [-1., 1.]:
		loft(
			[
				[Vector3(0., 0., .043), .568, .138, "1d3d73"],
				[Vector3(side * .215, .0, .021), .519, .126, "4068ac"],
				[Vector3(side * .45, .023, .014), .357, .082, "6666e4"],
				[Vector3(side * .82, .063, .069), .224, .048, "57b6ea"],
				[Vector3(side * 1.10, .103, .139), .161, .043, ICE, .35],
				[Vector3(side * 1.29, .125, .206), .107, .029, "efffff", .55],
				[Vector3(side * 1.52, .166, .377), .001, .001, ICE]
			],
			true,
			22
		)
		loft(
			[
				[Vector3(side * .11, .032, -.76), .003, .002, ICE, .7],
				[Vector3(side * .185, .058, -.555), .043, .048, "60dae6"],
				[Vector3(side * .19, .053, -.287), .065, .077, "4556a7"]
			]
		)
		for i in 3:
			var offset = i * .117
			loft(
				[
					[Vector3(side * .093, .13, -.271 + offset), .012, .01, ICE, .92],
					[Vector3(side * .198, .137, -.12 + offset), .028, .016, "63efff", .88],
					[Vector3(side * .44, .107, .006 + offset), .017, .014, "72eaff", .7],
					[Vector3(side * (1.06 - i * .12), .126, .103 + offset * .63), .003, .003, ICE]
				],
				true,
				6
			)
		for i in 9:
			var x = .27 + i * .098
			var z = -.295 + .046 * i
			ellipsoid(
				Vector3(side * x, .123 + sin(x * 7.) * .016, z),
				Vector3(.022, .009, .023),
				"bffffb",
				.84,
				5
			)
		ellipsoid(Vector3(side * .24, .1, -.375), Vector3(.052, .046, .067), DARK)
		ellipsoid(Vector3(side * .24, .139, -.38), Vector3(.025, .014, .031), GOLD, 1.)
	loft(
		[
			[Vector3(0, .056, -.32), .08, .079, "395485"],
			[Vector3(0, .057, .12), .126, .112, "4576ad"],
			[Vector3(0, .041, .484), .068, .075, "52c4db"],
			[Vector3(0, .036, .655), .028, .036, ICE, .78],
			[Vector3(0, .024, .889), .018, .018, ICE, .84],
			[Vector3(0, .018, 1.237), .012, .013, ICE, .87],
			[Vector3(0, .011, 1.53), .005, .005, ICE]
		],
		false,
		10
	)
	finish(body)


func build(which: int):
	suit = which
	material.shader = preload("res://suit.gdshader")
	material.set_shader_parameter("aquatic", suit == 2)
	add_child(body)
	if suit == 2:
		manta()
	else:
		torso()
		for side in [-1., 1.]:
			arm(side)
			leg(side)


func pose(t: float, steer: Vector2, brake: float, flip: float, speed: float = 1.):
	var sweep = clampf((speed - 1.) / 3., -.32, 1.)
	var tuck = pow(sin(PI * clampf(flip, 0., 1.)), 2.)
	var beat = sin(t * 2.15)
	var s = steer.x
	rotation.z = -s * .61
	body.rotation.x = (
		.59 + steer.y * .18 + brake * .43 - .14 * sweep + .035 * beat + TAU * smoothstep(.03, .97, flip)
	)
	body.rotation.y = -s * .28
	if suit == 2:
		material.set_shader_parameter("wave", t)
		material.set_shader_parameter("flex", s * .19)
		material.set_shader_parameter("fold", maxf(tuck, .35 * sweep))
		return
	for i in 2:
		var side = 2. * i - 1.
		var lean = side * s
		shoulders[i].rotation.z = side * (.025 * beat + .20 * brake - .33 * tuck - .14 * lean)
		shoulders[i].rotation.y = -side * (.92 * tuck + .28 * sweep + .06 - .088 * brake)
		forearms[i].rotation.y = -side * (.08 + .225 * brake + .35 * tuck + .11 * lean)
		forearms[i].rotation.z = side * (.032 * sin(t * 2.15 - .54) + .27 * brake - .16 * tuck)
		hips[i].rotation.y = side * (.12 + brake * .17 + .065 * lean)
		hips[i].rotation.x = .11 + .95 * tuck + .045 * sin(t * 1.76 + side)
		shins[i].rotation.x = -.41 - .62 * brake - 1.58 * tuck - .07 * lean

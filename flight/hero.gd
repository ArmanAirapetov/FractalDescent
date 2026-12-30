extends Node3D

# The camera looks down -Z. The two mirrored, hinged airfoils are built as
# triangular facets so their silhouette and color changes read at phone scale.
var wings: Array[Node3D] = []
var suit: int
var body: Node3D
var colors = {}


func paint(c: String):
	if not colors.has(c):
		var mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(c)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		colors[c] = mat
	return colors[c]


func bead(parent: Node3D, pos: Vector3, dims: Vector3, c: String, lean = 0.0):
	var m = MeshInstance3D.new()
	var s = SphereMesh.new()
	s.radial_segments = 10
	s.rings = 5
	m.mesh = s
	m.material_override = paint(c)
	m.scale = dims
	m.position = pos
	m.rotation.z = lean
	parent.add_child(m)


func wing(node: Node3D, side: float):
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array
	var faces: Array
	if suit == 0:
		points = [
			Vector3(.08, .03, -.21),
			Vector3(.52, .13, -.12),
			Vector3(1.18, .26, .16),
			Vector3(.72, .04, .14),
			Vector3(.4, -.1, .34),
			Vector3(.09, -.09, .41),
			Vector3(.27, .17, -.01),
			Vector3(.72, .15, .32)
		]
		faces = [
			[0, 1, 6, "faffff"],
			[1, 2, 3, "bbfff8"],
			[6, 1, 3, "89c7d9"],
			[6, 3, 4, "397793"],
			[0, 6, 5, "d9fbff"],
			[5, 6, 4, "75dbce"],
			[3, 7, 4, "ffb34d"],
			[2, 7, 3, "fff1a1"]
		]
	else:
		points = [
			Vector3(0, .08, -.52),
			Vector3(.43, .18, -.2),
			Vector3(1.25, .15, .04),
			Vector3(1.03, .0, .21),
			Vector3(.68, .01, .21),
			Vector3(.34, .08, .49),
			Vector3(.0, .0, .72),
			Vector3(.12, .26, -.06),
			Vector3(.56, .13, .04)
		]
		faces = [
			[0, 1, 7, "c6fffe"],
			[1, 2, 8, "5be1ff"],
			[2, 3, 8, "feffda"],
			[8, 3, 4, "26c0b3"],
			[7, 1, 8, "8c96ff"],
			[7, 8, 5, "7363cf"],
			[5, 8, 4, "50ffdb"],
			[7, 5, 6, "acdcff"],
			[0, 7, 6, "38639e"]
		]
	for f in faces:
		for i in 3:
			st.set_color(Color(f[3]))
			var p: Vector3 = points[f[i]]
			p.x *= side
			st.add_vertex(p)
	var m = MeshInstance3D.new()
	m.mesh = st.commit()
	var mat = paint("ffffff").duplicate()
	mat.vertex_color_use_as_albedo = true
	m.material_override = mat
	node.add_child(m)


func build(which: int):
	suit = which
	body = Node3D.new()
	add_child(body)
	for sign_x in [-1., 1.]:
		var pivot = Node3D.new()
		body.add_child(pivot)
		wings.append(pivot)
		if suit != 1:
			wing(pivot, sign_x)
		if suit == 1:
			bead(
				pivot,
				Vector3(sign_x * .45, .02, .03),
				Vector3(.81, .07, .18),
				"fff4d4",
				sign_x * -.12
			)
			bead(pivot, Vector3(sign_x * .86, -.02, .06), Vector3(.2, .055, .145), "ff925d")
		if suit != 2:
			bead(body, Vector3(sign_x * .109, -.074, .41), Vector3(.139, .079, .70), "6d95ae")
			bead(body, Vector3(sign_x * .112, -.07, .65), Vector3(.125, .07, .24), "f4fffe")
		else:
			bead(body, Vector3(sign_x * .19, .2, -.18), Vector3(.06, .035, .085), "fff490")
	if suit == 2:
		bead(body, Vector3(0, -.02, .75), Vector3(.062, .029, 1.22), "8bfde9")
	else:
		bead(body, Vector3(0, 0, .065), Vector3(.335, .138, .75), "daeaf7")
		bead(body, Vector3(0, .125, .093), Vector3(.222, .06, .46), "214669")
		bead(body, Vector3(0, .19, .097), Vector3(.072, .018, .28), "ffe392")
		bead(body, Vector3(0, .108, -.29), Vector3(.287, .148, .31), "fff5d4")
		bead(body, Vector3(0, .171, -.264), Vector3(.25, .103, .26), "ffab4d")
		bead(body, Vector3(0, .253, -.24), Vector3(.135, .029, .17), "fffccd")


func pose(t: float, steer: Vector2, brake: float, flip: float):
	var tuck = sin(flip * PI)
	rotation.z = -steer.x * .48
	body.rotation.x = .60 + steer.y * .14 + brake * .52 + TAU * smoothstep(0., 1., flip)
	body.rotation.y = -steer.x * .27
	for i in 2:
		var side = 2. * i - 1.
		wings[i].rotation.z = (
			side * (sin(t * 3.) * (.2 if suit == 2 else .055) + .25 * brake - .73 * tuck)
		)
		wings[i].rotation.y = -side * (.83 * tuck - .16 * brake)

extends Node3D

# Local +Z travels from threshold to threshold. Shear only the visuals;
# physics gets exact convex prisms with vertical ends and a single walk plane.
const STONE := Color('565761')
const ASH := Color('777574')
const MORTAR := Color('26252c')
const IRON := Color('393637')
const BRASS := Color('ac7b42')
const SPAN := 30.0
var _cube := BoxMesh.new()
var _rng := RandomNumberGenerator.new()
var _parts: Array[Transform3D] = []
var _colors := PackedColorArray()
var _grade := 0.0
var _root: Node3D

func make(rooms: Array, links: Array) -> void:
	if is_instance_valid(_root):
		_root.free()
	_root = Node3D.new()
	_root.name = 'Underpasses'
	add_child(_root)
	_cube.material = _weathering()
	var used := {}
	for pair: Vector2i in links:
		var a: Vector3 = rooms[pair.x]
		var b: Vector3 = rooms[pair.y]
		var axis := ((b - a) * Vector3(1, 0, 1)).normalized()
		if used.has(a + axis):
			continue
		used[a + axis] = true
		used[b - axis] = true
		_rng.seed = 143 + pair.x * 97 + pair.y
		_grade = (b.y - a.y) / SPAN
		var body := _start(a, axis)
		_passage(body)
		_batch(body)
	_grade = 0.0
	for center: Vector3 in rooms:
		for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			if not used.has(center + side):
				var body := _start(center, side)
				_seal(body)
				_batch(body)

func _start(center: Vector3, axis: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.transform = Transform3D(Basis(Vector3.UP.cross(axis), Vector3.UP, axis), center + axis * 13.0)
	_root.add_child(body)
	return body

func _point(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y + z * _grade, z)

func _solid(body: StaticBody3D, x: float, bottom: float, width: float, height: float, depth: float) -> void:
	var corners := PackedVector3Array()
	for dx: float in [-width * 0.5, width * 0.5]:
		for y: float in [bottom, bottom + height]:
			for z: float in [0.0, depth]:
				corners.append(_point(x + dx, y, z))
	var hull := ConvexPolygonShape3D.new()
	hull.points = corners
	hull.margin = 0.002
	var shape := CollisionShape3D.new()
	shape.shape = hull
	body.add_child(shape)

func _block(x: float, y: float, z: float, w: float, h: float, d: float, tint: Color, angle := 0.0) -> void:
	var frame := Basis(Vector3.RIGHT, Vector3.UP, Vector3(0, _grade, 1))
	frame = frame * Basis(Vector3.BACK, angle) * Basis.from_scale(Vector3(w, h, d))
	_parts.append(Transform3D(frame, _point(x, y, z)))
	_colors.append(tint)

func _stone() -> Color:
	return STONE.lerp(ASH, _rng.randf()).darkened(_rng.randf_range(0, 0.25))

func _passage(body: StaticBody3D) -> void:
	_solid(body, 0, -0.86, 6, 0.86, SPAN)
	_block(0, -0.49, 15, 6, 0.74, SPAN, MORTAR)
	for row in 25:
		var z := 0.6 + row * 1.2
		var seam := _rng.randf_range(-0.55, 0.55)
		for s in [-1, 1]:
			_block((seam + s * 3.0) / 2, -0.074, z, 2.974 - s * seam, 0.148, 1.18, _stone())
	for s: int in [-1, 1]:
		_solid(body, s * 3.25, -0.65, 0.5, 3.85, SPAN)
		_block(s * 3.46, 0.43, 15, 0.36, 2.55, SPAN, MORTAR)
		for i in 20:
			var z := 0.75 + i * 1.5
			var courses := _rng.randi_range(4, 7)
			for j in courses:
				_block(s * 3.32, j * 0.55 - 0.275, z, 0.62, 0.533, 1.476, _stone())
			if courses > 4:
				_block(s * 3.34, courses * 0.55 - 0.45, z, 0.72, 0.2, 1.49, ASH)
		_block(s * 2.92, 1.06, 15, 0.14, 0.125, SPAN, BRASS)
		_block(s * 2.92, 0.54, 15, 0.08, 0.08, SPAN, IRON)
		_block(s * 1.94, 0.004, 15, 0.052, 0.012, SPAN, BRASS)
		for i in 15:
			var z := 1.0 + i * 2.0
			_block(s * 2.92, 0.56, z, 0.105, 1.12, 0.11, IRON)
			_block(s * 2.92, 1.14, z, 0.15, 0.15, 0.16, BRASS, PI / 4)
			_block(s * 2.98, 0.2, z, 0.25, 0.38, 0.28, STONE)
	for i in 5:
		var z := 1.0 + i * 7.0
		_arch(z)
		if i % 2 == 0:
			_sconce(body, z, 1 if i == 2 else -1)

func _arch(z: float) -> void:
	for s: int in [-1, 1]:
		for j in 6:
			_block(s * 3.34, 0.3 + j * 0.6, z, 0.76, 0.588, 0.78, _stone())
		_block(s * 3.34, 3.48, z, 0.96, 0.25, 1.0, ASH)
		_block(s * 3.34, 3.29, z, 0.85, 0.09, 0.87, BRASS)
		_block(s * 2.95, 2.15, z, 0.1, 2.1, 0.28, IRON)
	# Radial voussoirs, inset gilt archivolt and dropped keystone.
	for i in 19:
		var a := (i - 9) * PI / 19.0
		var key := i == 9
		_block(-sin(a) * 3.34, 3.6 + cos(a) * 3.34, z, 0.55, 1.05 if key else 0.71, 1.0 if key else 0.72, _stone(), a)
		_block(-sin(a) * 2.98, 3.6 + cos(a) * 2.98, z, 0.49, 0.088, 0.81, BRASS, a)
	_block(0, 6.72, z, 0.38, 0.38, 1.06, BRASS, PI / 4)

func _sconce(body: StaticBody3D, z: float, s: int) -> void:
	_block(s * 2.72, 2.04, z, 0.56, 0.12, 0.17, IRON)
	_block(s * 2.53, 2.19, z, 0.22, 0.39, 0.22, BRASS)
	_block(s * 2.53, 2.38, z, 0.46, 0.16, 0.46, IRON)
	_block(s * 2.53, 2.47, z, 0.48, 0.055, 0.48, BRASS)
	for i in 3:
		_block(s * (2.41 + i * 0.12), 2.48, z, 0.18, 0.9 if i == 1 else 0.56, 0.19, Color(1, 0.45, 0.09, 0), (1 - i) * 0.24)
	var light := OmniLight3D.new()
	light.position = _point(s * 2.17, 2.78, z)
	light.light_color = Color('ff994b')
	light.light_energy = 4.2
	light.omni_range = 7.8
	light.distance_fade_enabled = true
	light.distance_fade_begin = 32
	light.distance_fade_length = 10
	body.add_child(light)

func _seal(body: StaticBody3D) -> void:
	_solid(body, 0, 0, 6, 16, 0.8)
	_block(0, 8, 0.62, 6, 16, 0.36, MORTAR)
	for row in 20:
		var count := 3 + row % 2
		var w := 6.0 / count
		for i in count:
			_block(-3 + (i + 0.5) * w, 0.4 + row * 0.8, 0.35, w - 0.025, 0.777, _rng.randf_range(0.39, 0.47), _stone())
	for s in [-1, 1]:
		_block(s * 2.69, 8, 0.1, 0.6, 16, 0.2, STONE)
		_block(s * 1.88, 4, 0.085, 0.13, 8, 0.13, IRON)
		_block(0, 3.6 + s * 0.63, 0.02, 0.13, 1.83, 0.04, BRASS, s * PI / 4)
	_block(0, 3.6, 0.085, 2.15, 2.15, 0.12, IRON, PI / 4)
	for y in [0.28, 7.94, 15.72]:
		_block(0, y, 0.06, 5.94, 0.45, 0.12, MORTAR)

func _batch(body: StaticBody3D) -> void:
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_colors = true
	mesh.mesh = _cube
	mesh.instance_count = _parts.size()
	for i in _parts.size():
		mesh.set_instance_transform(i, _parts[i])
		mesh.set_instance_color(i, _colors[i])
	var visual := MultiMeshInstance3D.new()
	visual.multimesh = mesh
	body.add_child(visual)
	_parts.clear()
	_colors.clear()

func _weathering() -> ShaderMaterial:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.043
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.noise = noise
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
render_mode ensure_correct_normals;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
varying vec3 world;
void vertex() {
    if (COLOR.a < 0.5 && VERTEX.y > 0.0) {
        VERTEX.xz *= 0.06;
        VERTEX.x += 0.44 * sin(TIME * 8.0 + MODEL_MATRIX[3].x * 12.0);
        VERTEX.y += 0.13 * sin(TIME * 12.0 + MODEL_MATRIX[3].z);
    }
    world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
    vec2 p = world.xz + world.y * vec2(0.73, -0.92);
    float n = texture(grit, p * 0.28).r;
    float grain = texture(grit, p * 3.2).r;
    vec2 uv = min(UV, 1.0 - UV);
    float edge = smoothstep(0.0, 0.024, min(uv.x,uv.y) + 0.025 * (grain - 0.5));
    ALBEDO = pow(COLOR.rgb, vec3(2.2)) * (0.38 + n * 0.85 + grain * 0.42) * mix(0.48, 1.0, edge);
    METALLIC = COLOR.r - COLOR.b > 0.2 ? 0.66 : 0.0;
    ROUGHNESS = 0.68 + n * 0.26 - 0.42 * METALLIC;
    if (COLOR.a < 0.5) { EMISSION = vec3(4.5, 1.05, 0.07) * (1.0 + UV.y); }
}
"""
	mat.set_shader_parameter('grit', texture)
	return mat

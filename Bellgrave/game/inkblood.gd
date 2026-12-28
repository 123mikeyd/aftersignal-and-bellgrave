extends Node3D
## World-space brush strokes. One airborne batch and one persistent floor batch per hit.

const MAX_STAINS := 40
const MAX_BURSTS := 20
const GRAVITY := 19.0
const INK := Color("26030b")
const CARMINE := Color("ae0619")
const STEEL := Color("8290a2")

class Stroke:
	var velocity: Vector3
	var radius: float
	var delay: float
	var landing: float
	var length: float
	var armor := false
	var landed := false

class Burst:
	var air: MultiMeshInstance3D
	var floor_marks: MultiMeshInstance3D
	var strokes: Array[Stroke] = []
	var age := 0.0
	var life := 0.0
	var fatal: bool
	var cut: Basis
	var heading: Basis

var _rng := RandomNumberGenerator.new()
var _active: Array[Burst] = []
var _stains: Array[MultiMeshInstance3D] = []
var _nib: Mesh
var _blot: Mesh
var _serial := 0

func _ready() -> void:
	set_process(not _active.is_empty())

func wound(pos: Vector3, dir: Vector3, fatal: bool) -> void:
	if not _nib:
		_make_brushes()
	if _active.size() >= MAX_BURSTS:
		# Resolve the oldest impact before recycling its airborne budget.
		var old: Burst = _active.pop_front()
		_advance(old, old.life)
		old.air.queue_free()
	if _stains.size() >= MAX_STAINS:
		var expired: MultiMeshInstance3D = _stains.pop_front()
		# A high launch may outlive dozens of shorter, later impacts.
		for pending in _active:
			if pending.floor_marks == expired:
				pending.air.queue_free()
				_active.erase(pending)
				break
		expired.queue_free()

	var aim := dir.normalized() if not dir.is_zero_approx() else Vector3.FORWARD
	var flat := Vector3(aim.x, 0, aim.z).normalized()
	if flat.is_zero_approx():
		flat = Vector3.FORWARD
	var side := flat.cross(Vector3.UP)
	var b := Burst.new()
	b.fatal = fatal
	b.heading = Basis(side, Vector3.UP, -flat)
	b.cut = _along((flat + Vector3.UP * _rng.randf_range(0.45, 1.1)).normalized())
	var drops := 98 if fatal else 32
	var count := drops + (14 if fatal else 0)
	b.air = _batch(_nib, count + 3, pos)
	_serial = (_serial + 1) % MAX_STAINS
	b.floor_marks = _batch(_blot, drops + 1, Vector3(pos.x, 0.006 + _serial * 0.00012, pos.z))
	_stains.append(b.floor_marks)
	var air := b.air.multimesh
	var stains := b.floor_marks.multimesh
	for i in 3:
		air.set_instance_color(count + i, Color.WHITE)
	stains.set_instance_color(drops, Color("490412"))
	stains.set_instance_transform(drops, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3.ZERO))
	for i in count:
		var s := Stroke.new()
		s.armor = i >= drops
		var fountain := fatal and i < 54
		var heavy := i % 5 == 0
		s.delay = _rng.randf_range(0.0, 0.22 if fountain else 0.035)
		s.radius = _rng.randf_range(0.045, 0.095) if heavy else _rng.randf_range(0.009, 0.038)
		s.length = _rng.randf_range(0.48, 1.15) if heavy else _rng.randf_range(0.06, 0.35)
		var color := INK.lerp(CARMINE, pow(_rng.randf(), 2.0))
		if s.armor:
			s.velocity = flat.rotated(Vector3.UP, _rng.randf_range(-PI, PI)) * _rng.randf_range(1.8, 4.8)
			s.velocity.y = _rng.randf_range(2.0, 6.5)
			s.radius = _rng.randf_range(0.05, 0.135)
			s.length = _rng.randf_range(0.17, 0.41)
			color = STEEL.darkened(_rng.randf_range(0.0, 0.64))
		elif fountain:
			s.velocity = flat * _rng.randf_range(-1.1, 2.4) + side * _rng.randf_range(-1.6, 1.6)
			s.velocity.y = _rng.randf_range(5.6, 10.2)
			s.length *= 1.65
		else:
			s.velocity = aim * _rng.randf_range(1.5, 7.2) + side * _rng.randf_range(-2.1, 2.1)
			s.velocity.y += _rng.randf_range(-1.7, 3.1)
		var vy := s.velocity.y
		s.landing = (vy + sqrt(vy * vy + 2.0 * GRAVITY * maxf(pos.y, 0.0))) / GRAVITY
		b.life = maxf(b.life, s.delay + s.landing + 0.01)
		air.set_instance_color(i, color)
		if not s.armor:
			stains.set_instance_color(i, color.darkened(0.19))
			stains.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3.ZERO))
		b.strokes.append(s)
	b.life = maxf(b.life, 1.45 if fatal else 0.4)
	_active.append(b)
	_advance(b, 0.0)
	set_process(true)

func _process(delta: float) -> void:
	for i in range(_active.size() - 1, -1, -1):
		var b := _active[i]
		b.age += delta
		_advance(b, b.age)
		if b.age >= b.life:
			b.air.queue_free()
			_active.remove_at(i)
	if _active.is_empty():
		set_process(false)

func _advance(b: Burst, age: float) -> void:
	var air := b.air.multimesh
	var stains := b.floor_marks.multimesh
	var drops := stains.instance_count - 1
	var flash := maxf(0.0, 1.0 - age / 0.125)
	if flash > 0.0:
		for j in 3:
			var cut := b.cut.rotated(b.cut.x, [0.0, 1.37, -0.09][j])
			var width := flash * [0.068, 0.032, 0.017][j] as float
			var span := (3.6 if b.fatal else 2.5) * (1.1 - 0.3 * flash) * (1.0 if j == 0 else 0.58)
			var offset := b.cut.y * (0.13 if j == 2 else 0.0)
			air.set_instance_transform(b.strokes.size() + j, Transform3D(cut.scaled_local(Vector3(width, width, span)), offset))
	else:
		air.visible_instance_count = b.strokes.size()
	var spread := clampf(age / (1.45 if b.fatal else 0.4), 0.0, 1.0)
	var pool := (1.18 if b.fatal else 0.18) * (0.04 + 0.96 * (1.0 - pow(1.0 - spread, 3)))
	stains.set_instance_transform(drops, Transform3D(b.heading.scaled_local(Vector3(pool * 0.74, 1, pool)), Vector3.ZERO))
	for i in b.strokes.size():
		var s := b.strokes[i]
		if s.landed:
			continue
		var t := age - s.delay
		if t < 0.0 or t >= s.landing:
			air.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3.ZERO))
			if t < 0.0:
				continue
			s.landed = true
			if not s.armor:
				var drift := Vector3(s.velocity.x, 0, s.velocity.z)
				var stamp := Basis(Vector3.UP, atan2(drift.x, drift.z))
				var r := s.radius * 1.55
				stamp = stamp.scaled_local(Vector3(r, 1, r * (1.0 + drift.length() * 0.32)))
				var center := drift * s.landing + Vector3.UP * (0.00002 * (i + 1))
				stains.set_instance_transform(i, Transform3D(stamp, center))
			continue
		var point := s.velocity * t + Vector3.DOWN * (0.5 * GRAVITY * t * t)
		var velocity := s.velocity + Vector3.DOWN * GRAVITY * t
		var frame := _along(velocity.normalized())
		var size := Vector3(s.radius, s.radius, minf(s.length, 0.035 + velocity.length() * minf(t, 0.13)))
		if s.armor:
			frame = frame.rotated(Vector3(0.6, 0.8, 0), i + t * 16.0)
			size = Vector3(s.radius, 0.019, s.length)
		air.set_instance_transform(i, Transform3D(frame.scaled_local(size), point))

func _along(axis: Vector3) -> Basis:
	return Basis.looking_at(axis, Vector3.RIGHT if absf(axis.y) > 0.98 else Vector3.UP)

func _batch(mesh: Mesh, count: int, at: Vector3) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.top_level = true
	add_child(node)
	node.global_position = at
	return node

func _make_brushes() -> void:
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode cull_disabled;
void fragment() {
    bool metal = COLOR.b > COLOR.r;
    bool flash = COLOR.g > 0.9;
    ALBEDO = COLOR.rgb;
    ROUGHNESS = metal ? 0.34 : 0.19;
    METALLIC = metal ? 0.78 : 0.0;
    EMISSION = COLOR.rgb * (flash ? 2.0 : (metal ? 0.24 : 0.48));
    if (!FRONT_FACING) NORMAL = -NORMAL;
}"""
	var paint := ShaderMaterial.new()
	paint.shader = shader
	# Off-center shoulders give the airborne nib a long tail and a sharp leading edge.
	var brush := SurfaceTool.new()
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	brush.set_material(paint)
	for i in 6:
		var a := Vector3(cos(i * TAU / 6), sin(i * TAU / 6), -0.28)
		var c := Vector3(cos((i + 1) * TAU / 6), sin((i + 1) * TAU / 6), -0.28)
		for v in [a, c, Vector3.FORWARD * 0.5, c, a, Vector3.BACK * 0.5]:
			brush.add_vertex(v)
	brush.generate_normals()
	_nib = brush.commit()
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	brush.set_material(paint)
	var rim := PackedVector3Array()
	for i in 48:
		var angle := i * TAU / 48
		var radius := 0.89 + 0.11 * sin(5 * angle) + 0.09 * cos(9 * angle) + _rng.randf_range(-0.09, 0.09)
		rim.append(Vector3(cos(angle), 0, sin(angle)) * radius)
	for i in rim.size():
		brush.set_normal(Vector3.UP)
		brush.add_vertex(Vector3.ZERO)
		brush.add_vertex(rim[i])
		brush.add_vertex(rim[(i + 1) % rim.size()])
	_blot = brush.commit()

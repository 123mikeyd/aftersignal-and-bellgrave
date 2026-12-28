extends Node3D

var kind = 0

const U = Vector3.UP
const Z = Vector3.BACK
const X = Vector3.RIGHT
const IRON = Color("283044")
const BRASS = Color("c89451")
const BLUE = Color("228aff")
const ICE = Color("7beaff")
const BLOOD = Color("fa2334")
const JADE = Color("53ffc3")
const STONE = Color("69657a")

var _solid := SurfaceTool.new()
var _lit := SurfaceTool.new()
var _spirits: Array[Node3D] = []
var _time := 0.0
var _light := OmniLight3D.new()

func _ready() -> void:
	_solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lit.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		1: _standard()
		2: _vigil()
		_: _gate()
	for batch in [_solid, _lit]:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 0.64
		if batch == _lit:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color(2.3, 2.3, 2.3)
		batch.set_material(mat)
		var body := MeshInstance3D.new()
		body.mesh = batch.commit()
		add_child(body)
	_solid = null
	_lit = null
	_light.light_color = BLOOD if kind == 1 else (JADE if kind == 2 else BLUE)
	_light.position.y = 1.7 if kind else 0.85
	_light.omni_range = 3.6
	add_child(_light)
	_process(0.0)

func _process(delta: float) -> void:
	_time += delta
	_light.light_energy = 1.65 + 0.19 * sin(_time * 7.0) + 0.09 * sin(_time * 13.0)
	for i in _spirits.size():
		var a := _time * 1.2 + TAU * i / 3.0
		_spirits[i].position = _rad(a) * (0.91 + 0.13 * sin(3.0 * a + _time)) + U * (1.9 + 0.72 * sin(2.0 * a + _time * 0.39))

func _rad(a: float) -> Vector3:
	return Vector3(sin(a), 0, cos(a))

# Flat-shaded metalwork and inlays share two draw surfaces.
func _tri(a: Vector3, b: Vector3, c: Vector3, color: Color, glow := false) -> void:
	var batch := _lit if glow else _solid
	var n := (c - a).cross(b - a).normalized()
	batch.set_color(color)
	batch.set_normal(n)
	batch.add_vertex(a)
	batch.add_vertex(b)
	batch.add_vertex(c)

func _rod(a: Vector3, b: Vector3, r: float, tip: float, color: Color, glow := false, sides := 8) -> void:
	var axis := (b - a).normalized()
	var right := axis.cross(Z if absf(axis.z) < 0.9 else X).normalized()
	var front := axis.cross(right)
	var v := right
	for i in sides:
		var t := TAU * (i + 1) / sides
		var w := right * cos(t) + front * sin(t)
		if r > 0:
			_tri(a, a + v*r, a + w*r, color, glow)
			_tri(a + v*r, b + v*tip, a + w*r, color, glow)
		if tip > 0:
			_tri(b, b + w*tip, b + v*tip, color, glow)
			_tri(a + w*r, b + v*tip, b + w*tip, color, glow)
		v = w

func _gem(p: Vector3, r: float, h: float, color: Color, glow := true) -> void:
	_rod(p - U*h, p, 0, r, color, glow, 6)
	_rod(p, p + U*h, r, 0, color, glow, 6)

func _hoop(p: Vector3, right: Vector3, up: Vector3, radius: float, width: float, color: Color, glow := false) -> void:
	var prev := p + right * radius
	for i in 48:
		var a := TAU * (i + 1) / 48
		var q := p + radius * (right*cos(a) + up*sin(a))
		_rod(prev, q, width, width, color, glow, 6)
		prev = q

func _gate() -> void:
	var center := U*1.21
	_hoop(center, X, U, 0.92, 0.115, IRON)
	_hoop(center, X, U, 0.8, 0.034, BLUE, true)
	_hoop(center, X, U, 0.75, 0.008, ICE, true)
	_hoop(center, X, U, 1.035, 0.014, BLUE, true)
	for side: float in [-1.0, 1.0]:
		_hoop(center + Z*side*0.107, X, U, 0.93, 0.017, BRASS)
		for i in 24:
			var d := X*cos(i*TAU/24) + U*sin(i*TAU/24)
			var q := center + Z*side*0.116 + d*0.92
			_rod(q - d*0.055, q + d*0.055, 0.019, 0.002, ICE, true)
		var x := X*side
		for sign_z: float in [-1.0, 1.0]:
			var z := Z*sign_z
			var root := U*1.89 + x*0.48
			var fork := U*2.37 + x*0.68 + z*0.32
			var elbow := U*2.57 + x*0.98 + z*0.44
			_rod(root, fork, 0.103, 0.072, IRON)
			_rod(fork, elbow, 0.073, 0.05, IRON)
			_rod(elbow, elbow + U*0.42 - x*0.09, 0.052, 0, ICE, true)
			_rod(fork, fork + U*0.47 - x*0.14 + z*0.16, 0.059, 0, Color("5196bc"))
			_rod(elbow, elbow + x*0.24 + U*0.24, 0.04, 0, IRON)
			var pendant := elbow - U*(0.53 + 0.09*sign_z*side)
			_rod(elbow, pendant, 0.011, 0.011, BRASS)
			_gem(pendant, 0.067, 0.13, BRASS, false)
			_gem(pendant - U*0.14, 0.036, 0.079, ICE)
	_hoop(U*0.14, X, Z, 0.81, 0.13, IRON)
	_hoop(U*0.25, X, Z, 0.8, 0.027, BLUE, true)
	for i in 12:
		var v := _rad(TAU*i/12)
		_rod(v*0.89, v*0.72 + U*0.41, 0.15, 0.025, IRON)
		_gem(v*0.91 + U*0.19, 0.042, 0.095, ICE)
	_fire(self, BLUE, 0.64, 15)
	_fire(self, ICE, 0.37, 9)

# Each flame is a bent, tapering tube. Its root stays fixed as the tip whips.
func _fire(parent: Node3D, tint: Color, radius: float, count: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var base := _rad(i*TAU/count) * radius
		for j in 8:
			for k in 6:
				for d: int in [0, 1, 2, 2, 1, 3]:
					var h := (j + (d % 2)) / 8.0
					var offset := _rad((k + (d >> 1))*TAU/6)*0.17*pow(1.0-h, 0.77)
					st.set_uv(Vector2(i*4.7 + _spirits.size()*1.75, h))
					st.add_vertex(base + offset + U*h)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """shader_type spatial;
	render_mode unshaded, cull_disabled;
	uniform vec3 tint : source_color;
	void vertex(){
		float t = TIME*5.0 + UV.x;
		float h = UV.y;
		VERTEX.y *= 0.85 + 0.21*sin(t) + 0.18*cos(1.63*t);
		VERTEX.xz += h*vec2(0.16*sin(t-h*5.0),0.13*cos(t*0.7-h*6.0));
	}
	void fragment(){ ALBEDO = mix(tint*2.5, tint.bgr*0.02 + tint*0.38, UV.y); }
	"""
	mat.set_shader_parameter("tint", tint)
	st.set_material(mat)
	var flame := MeshInstance3D.new()
	flame.mesh = st.commit()
	flame.position.y = 0.19 if parent == self else 0.0
	parent.add_child(flame)

func _standard() -> void:
	_rod(Vector3.ZERO, U*0.44, 0.49, 0.14, IRON)
	_rod(U*0.4, U*2.84, 0.092, 0.05, BRASS)
	_gem(U*2.87, 0.127, 0.37, BRASS, false)
	for i in 3:
		var f := _rad(i*TAU/3)
		var x := U.cross(f)
		var top := U*2.54 + f*0.42
		_rod(top - x*0.93, top + x*0.93, 0.056, 0.056, BRASS)
		_rod(U*2.72, top, 0.09, 0.07, IRON)
		for s: float in [-1.0, 1.0]:
			_gem(top + x*s*0.89, 0.081, 0.26, IRON, false)
			_gem(top + x*s*0.89, 0.093, 0.083, BLOOD)
		# Pleated, torn pennants; the crimson outer strips frame a black field.
		for j in 20:
			var l := (j - 10)*0.072
			var r := l + 0.072
			var a := top + x*l + f*(0.03*sin(j*2.2))
			var b := top + x*r + f*(0.03*sin((j+1)*2.2))
			var hem := 2.09 - absf(l)*0.82 + sin(j*12.1)*0.16
			var c := a - U*hem + f*0.1
			var d := b - U*(hem - 0.14) + f*0.1
			var col := Color("a70b23") if absf(l+0.036)>0.43 else Color("240f1b")
			_tri(a,b,c,col)
			_tri(c,b,d,col)
			if j in [1,4,15,18]: _rod(a+f*0.03,c+f*0.03,0.016,0.004,BLOOD,true)
		var p := top - U*0.62 + f*0.17
		_hoop(p, x, U, 0.47, 0.022, BLOOD, true)
		# Death mask: hollow lids, high cheekbones, long nose and sealed lips.
		var bone := Color("dcbd94")
		var nose := p + f*0.285 - U*0.1
		var chin := p - U*0.43 + f*0.09
		var lip := p - U*0.23 + f*0.18
		for s: float in [-1.0, 1.0]:
			var side := x*s
			var temple := p + side*0.29 + U*0.14
			var brow := p + U*0.05 + f*0.2
			var cheek := p + side*0.235 - U*0.113 + f*0.11
			var jaw := p + side*0.154 - U*0.32 + f*0.09
			var crown := p + U*0.37 + f*0.106
			_tri(crown,temple,brow,bone)
			_tri(brow,temple,cheek,IRON)
			_tri(brow,cheek,nose,bone)
			_tri(nose,cheek,lip,bone)
			_tri(lip,cheek,jaw,bone)
			_tri(lip,jaw,chin,bone)
			_rod(brow+side*0.035-U*0.047+f*0.02, temple-side*0.04-U*0.062+f*0.095,0.029,0.009,BLOOD,true)
			_rod(lip,lip+side*0.095-f*0.029-U*0.01,0.014,0.004,IRON)
			_rod(temple, temple+side*0.11+U*0.45,0.073,0,BRASS)
			_rod(cheek,chin-U*0.48,0.022,0.004,BLOOD,true)
		_gem(crown_point(p,f),0.05,0.142,BLOOD)
		_gem(chin-U*0.51,0.082,0.29,BRASS,false)

func crown_point(p: Vector3, f: Vector3) -> Vector3:
	return p + f*0.18 + U*0.25

func _vigil() -> void:
	_rod(Vector3.ZERO,U*0.25,0.74,0.63,STONE)
	_rod(U*0.25,U*0.36,0.65,0.54,BRASS)
	_rod(U*0.36,U*1.98,0.55,0.47,STONE)
	_rod(U*1.98,U*2.56,0.49,0,STONE)
	_gem(U*2.69,0.132,0.31,JADE)
	for i in 4:
		var f := _rad(PI*0.25+i*PI*0.5)
		var x := U.cross(f)
		var p := U*1.41 + f*0.49
		var apex := p + U*0.76
		var foot := p - U*0.97 + f*0.05
		for s: float in [-1.0,1.0]:
			var edge := p + x*s*0.21 + U*0.36
			var low := foot + x*s*0.21
			_tri(apex,p,edge,IRON)
			_tri(p,low,edge,IRON)
			_tri(p,foot,low,IRON)
			_rod(low,edge,0.06,0.03,BRASS)
			_rod(edge,apex,0.033,0.015,BRASS)
			_rod(p + x*s*0.15 + U*0.24 + f*0.04,p + f*0.04,0.013,0.019,JADE,true)
			_rod(p + x*s*0.15 - U*0.21 + f*0.04,p + f*0.04,0.013,0.019,JADE,true)
		_rod(p-U*0.67+f*0.056,p+U*0.41+f*0.03,0.009,0.016,JADE,true)
		_gem(p+f*0.043,0.067,0.118,JADE)
		_rod(f*0.92,f*0.92+U*0.19,0.35,0.31,STONE)
		_rod(f*0.92+U*0.19,f*0.92+U*0.217,0.28,0.26,IRON)
	for i in 3:
		var spirit := Node3D.new()
		add_child(spirit)
		_spirits.append(spirit)
		_fire(spirit,JADE,0.095,5)
		spirit.scale = Vector3(0.57,0.46,0.57)
		var wick := OmniLight3D.new()
		wick.light_color = JADE
		wick.omni_range = 1.15
		wick.light_energy = 0.78
		spirit.add_child(wick)

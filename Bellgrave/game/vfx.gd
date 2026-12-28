extends Node3D

# Each emission uses one cached mesh; only the normalized clock is animated.
const FX_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float age = 0.0;
uniform vec3 tint : source_color;
varying float energy;
void vertex() {
    float t = age;
    energy = 1.0 - smoothstep(0.35, 1.0, t);
    if (UV2.x < 0.5) {
        float head = 0.19 + t * 2.7 - UV2.y * 0.09;
        energy *= smoothstep(-0.04, 0.04, head - UV.x) * (1.0 - smoothstep(0.5, 1.55, head - UV.x));
        energy *= 1.0 - UV2.y * 0.25;
    } else if (UV2.x < 1.5) {
        float wave = clamp(t * 1.8 - UV2.y * 0.14, 0.0, 1.0);
        VERTEX.xz *= 1.0 - pow(1.0 - wave, 3.0);
        energy *= (1.0 - smoothstep(0.44, 0.96, t)) * (1.0 - 0.24 * UV2.y);
    } else {
        float seed = UV2.y;
        float life = clamp(t * (1.0 + seed * 0.6), 0.0, 1.0);
        float travel = life * (2.0 - life);
        float width = (0.045 + seed * 0.072) * (1.0 - life);
        vec3 path = VERTEX;
        if (UV2.x < 2.5) {
            VERTEX *= travel * (0.62 + UV.x * 0.38);
            VERTEX.y -= 0.82 * life * life;
            path.y -= 1.64 * life;
        } else if (UV2.x < 3.5) {
            float a = 4.0 * life;
            VERTEX.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xz;
            VERTEX.y *= life;
            VERTEX.y += (UV.x - 0.5) * width * 4.0;
            path = vec3(0.0, 1.0, 0.0);
            energy *= smoothstep(0.0, 0.19, life);
        } else if (UV2.x < 4.5) {
            vec2 size = VERTEX.xy * (0.65 + t);
            VERTEX = transpose(mat3(MODELVIEW_MATRIX)) * vec3((UV - 0.5) * size, 0.0);
            energy *= 1.0 - smoothstep(0.0, 0.51, t);
            width = 0.0;
        } else {
            life = clamp((t - seed * 0.34) * 1.6, 0.0, 1.0);
            path = vec3(-VERTEX.z, seed - 0.5, VERTEX.x);
            VERTEX += path * life * (0.19 + UV.x * 0.09);
            energy = smoothstep(0.0, 0.05, life) * (1.0 - life);
        }
        vec2 slope = (mat3(MODELVIEW_MATRIX) * path).xy;
        vec2 side = vec2(-slope.y, slope.x) / max(length(slope), 0.001);
        VERTEX += transpose(mat3(MODELVIEW_MATRIX)) * vec3(side * width * (UV.y - 0.5), 0.0);
        energy *= 1.0 - life * life;
    }
}
void fragment() {
    float d = abs(UV.y - 0.82);
    float line = exp(-d * 28.0);
    float glow = exp(-d * 5.0);
    ALBEDO = tint * (glow + line * 2.0) + vec3(line * line * 1.3);
    if (UV2.x > 1.5) {
        vec2 q = UV * 2.0 - 1.0;
        float r = dot(q, q);
        float spark = max(0.0, 1.0 - r);
        if (abs(UV2.x - 4.0) < 0.5) {
            spark = exp(-r * 6.0) * (0.45 + 2.0 * exp(-r * 38.0));
        }
        ALBEDO = tint * spark * 2.5 + vec3(0.5 * spark * spark);
    }
    ALPHA = energy;
}
"""

# Duration, hue, particle count, spread in meters.
const STYLES := {
	"light": [0.30, "80eaff", 24, 3.0],
	"heavy": [0.42, "ff9037", 40, 3.0],
	"hit": [0.34, "ff5931", 26, 1.45],
	"kill": [0.71, "ff163b", 58, 2.35],
	"parry": [0.42, "ffdb78", 56, 2.15],
	"cast": [0.85, "ff0928", 120, 6.0],
	"slam": [0.73, "ff6d20", 90, 6.0],
	"roll": [0.39, "9caaa7", 15, 1.15],
	"heal": [1.05, "63ffbe", 43, 1.0],
	"rest": [1.68, "ffc359", 64, 1.65],
	"death": [1.82, "d43159", 83, 2.1],
	"bolt": [0.50, "a281ff", 38, 1.75],
}

var _vertices := 0
var _shader := Shader.new()
var _meshes: Dictionary[String, ArrayMesh] = {}

func _init() -> void:
	_shader.code = FX_SHADER

func emit(id: String, pos: Vector3, dir: Vector3) -> void:
	if not STYLES.has(id):
		return
	var style: Array = STYLES[id]
	if not _meshes.has(id):
		var st := SurfaceTool.new()
		_vertices = 0
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_build(st, id, style[2], style[3])
		_meshes[id] = st.commit()
	var fx := MeshInstance3D.new()
	fx.extra_cull_margin = 1.5
	fx.mesh = _meshes[id]
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("tint", Color(style[1]))
	fx.material_override = mat
	fx.top_level = true
	add_child(fx)
	var forward := Vector3(dir.x, 0, dir.z).normalized()
	if forward.is_zero_approx():
		forward = Vector3.FORWARD
	fx.global_transform = Transform3D(Basis.looking_at(forward), pos)
	var clock := fx.create_tween()
	clock.tween_method(func(t: float): mat.set_shader_parameter("age", t), 0.0, 1.0, style[0])
	clock.tween_callback(fx.queue_free)

func _pair(st: SurfaceTool, index: int, u: float, inner: Vector3, outer: Vector3, data: Vector2) -> void:
	st.set_uv2(data)
	st.set_uv(Vector2(u, 0))
	st.add_vertex(inner)
	st.set_uv(Vector2(u, 1))
	st.add_vertex(outer)
	_vertices += 2
	if index > 0:
		var n := _vertices - 4
		for offset in [0, 1, 2, 2, 1, 3]:
			st.add_index(n + offset)

func _sweep(st: SurfaceTool, heavy: bool) -> void:
	for layer in 3:
		for i in 65:
			var u := i / 64.0
			var angle := (u - 0.5) * (-3.1 if heavy else 2.6)
			var ray := Vector3(sin(angle), 0, -cos(angle))
			var h := 1.1 + (u - 0.5) * (-1.66 if heavy else 0.76)
			var edge := ray * (3.0 - layer * 0.26) + Vector3.UP * (h + layer * 0.09)
			var width := (1.38 if heavy else 0.93) if layer == 0 else 0.19
			_pair(st, i, u, edge - ray * width * sin(PI * u), edge, Vector2(0, layer))
# UV2.x selects sweep, ripple, ballistic spark, rising mote, flare or blade fleck.
# Particle quads expand in the vertex shader; no per-particle nodes or updates.
func _quad(st: SurfaceTool, point: Vector3, kind: int, seed_value: float) -> void:
	var data := Vector2(kind, seed_value)
	_pair(st, 0, 0, point, point, data)
	_pair(st, 1, 1, point, point, data)

func _build(st: SurfaceTool, id: String, count: int, radius: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()
	var blade := id in ["light", "heavy"]
	var rising := id in ["heal", "rest", "death"]
	var quake := id in ["cast", "slam"]
	if blade:
		_sweep(st, id == "heavy")
	elif id != "roll":
		var size := minf(radius * 1.4, 5.0)
		_quad(st, Vector3(size, size, 0), 4, 0)
		if not rising:
			_quad(st, Vector3(minf(radius * 1.8, 5.8), 0.22, 0), 4, 0)
		if quake or rising or id == "parry":
			_rings(st, id, radius)
	for i in count:
		var k := rng.randf()
		var a := TAU * i / count + rng.randf_range(-0.06, 0.06)
		var ray := Vector3(sin(a), 0, -cos(a))
		var point := ray * radius * rng.randf_range(0.32, 0.97)
		if blade:
			var heavy := id == "heavy"
			a = (k - 0.5) * (-3.1 if heavy else 2.6)
			point = Vector3(sin(a), 0, -cos(a)) * rng.randf_range(2.35, 2.97)
			point.y = 1.1 + (k - 0.5) * (-1.66 if heavy else 0.76) + rng.randf_range(-0.15, 0.15)
			_quad(st, point, 5, k)
		elif rising:
			point *= 0.75
			point.y = rng.randf_range(1.4, 3.3) * (1.5 if id == "death" else 1.0)
			_quad(st, point, 3, k)
		else:
			point.y = rng.randf_range(-0.55, 1.0) * radius
			if quake:
				point.y = rng.randf_range(0.36, 3.6 if id == "cast" else 1.3)
			elif id == "roll":
				point.z = absf(point.z) + 0.45
				point.y = rng.randf_range(0.32, 0.72)
			elif id in ["hit", "kill"]:
				point.z -= radius * 0.55
			_quad(st, point, 2, k)

func _rings(st: SurfaceTool, id: String, radius: float) -> void:
	for layer in 3:
		for i in 129:
			var u := i / 128.0
			var a := TAU * u
			var ray := Vector3(sin(a), 0, cos(a))
			var outer := ray * radius * (1.0 - 0.12 * layer)
			outer.y = 0.06 + layer * 0.045
			var inner := outer - ray * radius * (0.18 if layer == 0 else 0.048)
			if layer == 1 and id in ["slam", "cast"]:
				inner.y += (0.12 + pow(absf(sin(a * 19.0)), 6.0)) * (1.2 if id == "cast" else 0.55)
			if id == "parry":
				inner = inner.rotated(Vector3.RIGHT, PI / 2.0)
				outer = outer.rotated(Vector3.RIGHT, PI / 2.0)
			_pair(st, i, u, inner, outer, Vector2(1, layer))

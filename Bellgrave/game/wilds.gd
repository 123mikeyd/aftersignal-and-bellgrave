extends Node3D
## World-space terrain. Place at identity. North is -Z. The extra 12 m on each
## side keeps the playable boundary inside the physics and normal samples.
const EDGE := 512
const STEP := 2
const SIDE := 513
const TILE := 64
static var _field := PackedFloat32Array()
static var _hills := FastNoiseLite.new()

static func _anchor(x: float, z: float) -> float:
	return 32.0 * smoothstep(0.0, 480.0, -z) + 10.0 * smoothstep(50.0, 450.0, z) + 5.0 * sin(x * 0.011 + z * 0.007) + 3.0 * sin(x * 0.006 - z * 0.019)

# Ease in/out over 18 m; constant grade in the middle avoids a steep crest.
static func _ramp(distance: float) -> float:
	var t := clampf(distance - 31.0, 0.0, 138.0)
	if t < 18.0:
		return t*t / 4320.0
	if t > 120.0:
		return 1.0 - (138.0-t)*(138.0-t) / 4320.0
	return (t-9.0) / 120.0

static func _sample(x: float, z: float) -> float:
	# Interpolate a low-frequency grade between plateaus. Leave a triangle's
	# clearance beyond each pad so interpolated samples inside 28 m stay flat.
	var a := floorf(x / 200.0) * 200.0
	var b := floorf(z / 200.0) * 200.0
	var u := _ramp(x - a)
	var v := _ramp(z - b)
	var grade := lerpf(lerpf(_anchor(a,b), _anchor(a+200,b), u), lerpf(_anchor(a,b+200), _anchor(a+200,b+200), u), v)
	var dx := absf(x - clampf(roundf(x / 200.0), -2, 2) * 200.0)
	var dz := absf(z - clampf(roundf(z / 200.0), -2, 2) * 200.0)
	var road := minf(maxf(dx,absf(z)-400.0), maxf(dz,absf(x)-400.0))
	var relief := smoothstep(6.0, 53.0, road) * smoothstep(31.0, 72.0, sqrt(dx*dx + dz*dz))
	return grade + relief * (13.0 + 4.0 * smoothstep(100,400,-z)) * _hills.get_noise_2d(x,z)

static func _bake() -> void:
	_hills.seed = 4137
	_hills.noise_type = FastNoiseLite.TYPE_PERLIN
	_hills.frequency = 0.0095
	_hills.fractal_octaves = 4
	_hills.fractal_gain = 0.32
	_field.resize(SIDE * SIDE)
	for j in SIDE:
		for i in SIDE:
			_field[j * SIDE + i] = _sample(i * STEP - EDGE, j * STEP - EDGE)

static func height(x: float, z: float) -> float:
	if _field.is_empty():
		_bake()
	var gx := clampf((x + EDGE) / STEP, 0, SIDE - 1)
	var gz := clampf((z + EDGE) / STEP, 0, SIDE - 1)
	var i := mini(floori(gx), SIDE - 2)
	var j := mini(floori(gz), SIDE - 2)
	var k := j * SIDE + i
	var u := gx - i
	var v := gz - j
	var a := _field[k]
	var d := _field[k + SIDE + 1]
	if u >= v:
		return a * (1.0-u) + _field[k+1] * (u-v) + d * v
	return a * (1.0-v) + _field[k+SIDE] * (v-u) + d * u

func _ready() -> void:
	if _field.is_empty():
		_bake()
	var body := StaticBody3D.new()
	add_child(body)
	var full := _indices(1)
	var lods := {0.12: _indices(2), 0.48: _indices(4)}
	var material := _material()
	for z in range(0, SIDE-1, TILE):
		for x in range(0, SIDE-1, TILE):
			_tile(x, z, body, material, full, lods)

# Coarse cells touching another chunk retain every boundary vertex. Each
# such cell fans from its center, independently of the adjacent LOD.
func _indices(stride: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var row := TILE + 1
	for z in range(0,TILE,stride):
		for x in range(0,TILE,stride):
			var a := z * row + x
			var b := a + stride
			var c := a + stride * row
			var d := c + stride
			if stride == 1 or (x > 0 and z > 0 and x+stride < TILE and z+stride < TILE):
				out.append_array(PackedInt32Array([a,b,d, a,d,c]))
				continue
			var center := (a+d) >> 1
			for side in [[a,1,z==0], [b,row,x+stride==TILE], [d,-1,z+stride==TILE], [c,-row,x==0]]:
				var segments := stride if side[2] else 1
				var delta: int = side[1] * (1 if side[2] else stride)
				var k: int = side[0]
				for n in segments:
					out.append_array(PackedInt32Array([center,k,k+delta]))
					k += delta
	return out

func _tile(x: int, z: int, body: StaticBody3D, mat: Material, indices: PackedInt32Array, lods: Dictionary) -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	for j in range(z,z+TILE+1):
		for i in range(x,x+TILE+1):
			var k := j * SIDE + i
			vertices.append(Vector3(i * STEP - EDGE, _field[k], j * STEP - EDGE))
			var dx := _field[k-int(i>0)] - _field[k+int(i<SIDE-1)]
			var dz := _field[k-SIDE*int(j>0)] - _field[k+SIDE*int(j<SIDE-1)]
			normals.append(Vector3(dx, STEP*2, dz).normalized())
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], lods)
	var patch := MeshInstance3D.new()
	patch.mesh = mesh
	patch.material_override = mat
	add_child(patch)
	var collision := CollisionShape3D.new()
	collision.shape = mesh.create_trimesh_shape()
	body.add_child(collision)

# Baked once in native code. These are scalar masks, not sRGB colours.
func _texture(cells: bool) -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.seed = 728 if cells else 189
	noise.frequency = 0.069 if cells else 0.026
	noise.fractal_octaves = 5
	noise.fractal_gain = 0.56
	if cells:
		noise.noise_type = FastNoiseLite.TYPE_CELLULAR
		noise.fractal_type = FastNoiseLite.FRACTAL_NONE
		noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		noise.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	var image := noise.get_seamless_image(512,512,false,false,0.12)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func _material() -> Material:
	var material := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = GROUND
	material.shader = shader
	material.set_shader_parameter("grain",_texture(false))
	material.set_shader_parameter("fracture",_texture(true))
	return material

const GROUND := """
shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fracture : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world;
varying float slope;
void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	slope = length(NORMAL.xz);
}
float noise_at(vec2 p){return texture(grain,p).r;}
void fragment(){
	vec2 p = world.xz;
	vec2 q = vec2(0.8*p.x+0.6*p.y,0.8*p.y-0.6*p.x);
	float broad = noise_at(p/810.0);
	float turf = noise_at(q/97.0);
	float patch = noise_at(p/19.0);
	float grit = noise_at(q/2.4);
	float micro = noise_at(p/0.53);
	float near_weight = 1.0-smoothstep(18.0,80.0,length(VERTEX));
	float fleck = noise_at(vec2(q.x*1.8,q.y*0.41)+vec2(grit,patch)*0.09);
	float plates = texture(fracture,(q + vec2(patch,turf)*0.65)/21.0).r;
	float gravel = texture(fracture,p/3.3+0.02*vec2(grit,micro)).r;
	float stone = smoothstep(0.34,0.51,gravel+grit*0.13);
	float field = broad*0.49 + turf*0.31 + patch*0.2;
	float climate = p.y + (field-0.5)*320.0 + (grit-0.5)*12.0;
	float frost = 1.0-smoothstep(-341.0,-178.0,climate-world.y*1.2);
	float iron = smoothstep(155.0,360.0,climate);
	float rock = smoothstep(0.21,0.39,slope + 0.36*(patch-0.45) + 0.32*(turf-0.5) + 0.16*(plates-0.2));
	float dry = smoothstep(0.51,0.70,field+0.18*(grit-0.5));
	// Bent wheel tracks stay on the graded strip. Stop each segment at its outer town.
	vec2 axis = clamp(round(p/200.0),vec2(-2.0),vec2(2.0))*200.0;
	vec2 bend = sin(p.yx*0.048+axis*0.017) * 1.25 + 0.48*sin(p.yx*0.102);
	vec2 delta = abs(p-axis-bend*smoothstep(vec2(8.0),vec2(38.0),abs(p.yx-axis.yx)));
	vec2 dist = max(delta,abs(p.yx)-400.0);
	float lane = min(dist.x,dist.y);
	float edge = lane + (patch-0.5)*1.35 + (grit-0.5)*0.91 + (turf-0.5)*1.4;
	float path = 1.0-smoothstep(1.64,2.85,edge);
	float rut = 1.0-smoothstep(0.10,0.36,abs(lane-0.91+(patch-0.5)*0.24));
	float median = (1.0-smoothstep(0.1,0.69,lane))*smoothstep(0.34,0.67,patch);
	vec3 soil = mix(vec3(0.086,0.046,0.028),vec3(0.33,0.219,0.114),grit);
	vec3 meadow = mix(vec3(0.024,0.066,0.030),vec3(0.179,0.222,0.056),smoothstep(0.29,0.65,field));
	meadow *= 0.42 + fleck*1.18;
	meadow = mix(meadow,soil,dry*0.78);
	vec3 wastes = mix(vec3(0.079,0.029,0.021),vec3(0.32,0.092,0.034),smoothstep(0.28,0.72,field));
	wastes *= 0.73 + 0.35*patch + 0.22*smoothstep(0.02,0.09,plates);
	vec3 bed = mix(meadow,wastes,iron);
	vec3 slate = mix(vec3(0.046,0.044,0.041), vec3(0.28,0.259,0.227),patch);
	slate *= 0.53+0.52*smoothstep(0.016,0.13,plates)+0.27*grit;
	bed = mix(bed,slate,rock);
	float snow = smoothstep(0.27,0.66,frost + (patch-0.5)*0.57 - rock*0.53);
	bed = mix(bed,vec3(0.405,0.50,0.61)*(0.78+0.37*turf),snow);
	vec3 trail = mix(soil*1.39,wastes*1.88,iron*0.74);
	trail = mix(trail,vec3(0.185,0.207,0.243),snow*0.69);
	trail *= 0.85+0.35*patch-0.34*rut;
	trail = mix(trail,bed,median*0.54);
	vec3 surface = mix(bed,trail,path);
	float chips = stone * near_weight * max(path,max(iron*0.54,rock*(1.0-snow))) * smoothstep(0.3,0.62,patch);
	surface = mix(surface,slate*1.12,chips*0.82);
	ALBEDO = surface*0.85*(0.38+0.64*grit+0.59*micro)*(0.64+0.72*broad);
	ROUGHNESS = clamp(0.96-0.18*rock-0.21*rut*path-0.12*snow+0.18*(micro-0.5),0.52,1.0);
	SPECULAR = 0.24;
	// Screen-space surface gradient: derivative of height in metres, no UV tangents.
	float bump = mix(0.009*fleck,0.009*grit,max(path,snow)) + 0.004*micro + 0.006*chips;
	bump += rock*(1.0-snow)*0.035*smoothstep(0.0,0.22,plates) - 0.018*path*rut;
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	vec3 a = cross(dy,NORMAL), b = cross(NORMAL,dx);
	float det = dot(dx,a);
	vec3 gradient = (a*dFdx(bump)+b*dFdy(bump))*sign(det)/max(abs(det),1e-9);
	NORMAL = normalize(NORMAL-gradient*near_weight);
}
"""

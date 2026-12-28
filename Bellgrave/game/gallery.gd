extends Node3D

# One indexed surface per link. Local +Z is horizontal run, not slope length.
const STONE := [Color('75665f'), Color('505361'), Color('536565'), Color('796c75')]
const TRIM := [Color('b38251'), Color('737c86'), Color('b59969'), Color('e4ba65')]
const GLASS := [Color('ee4927'), Color('61a2eb'), Color('31dbbd'), Color('b256f0')]
const IRON := Color('272631')
var _material := ShaderMaterial.new()
var _built: Array[MeshInstance3D] = []
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _idx := PackedInt32Array()
var _grade: float
var _bay: float
var _theme: int

func _init() -> void:
	# Alpha tags: stone, dressed detail, luminous glass/fire. Analytic pools of
	# torchlight avoid per-sconce lights, shadow maps and per-frame node work.
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
void vertex(){ p = vec3(VERTEX.x, UV.x, VERTEX.z); }
void fragment(){
	vec3 base = COLOR.rgb;
	if (COLOR.a < 0.25) {
		bool floor_tile = p.y < 0.01;
		vec2 grid = floor_tile ? p.xz / vec2(1.6,1.25) : vec2(p.z, p.y + abs(p.x)*0.42) / vec2(1.55,0.62);
		grid.x += mod(floor(grid.y),2.0)*0.5;
		vec2 edge = abs(fract(grid)-0.5);
		float joint = max(edge.x,edge.y);
		float aa = max(0.002, fwidth(joint));
		float noise = fract(52.982 * fract(dot(floor(grid),vec2(0.06711,0.00584))));
		base *= (0.72+0.35*noise)*(1.0-0.57*smoothstep(0.477-aa,0.492+aa,joint));
	}
	float dz = (fract(p.z/UV.y+0.26)-0.5)*UV.y;
	vec3 delta = vec3(abs(p.x)-4.05,p.y-2.55,dz);
	float fire = max(0.0,1.0-dot(delta,delta)/27.0);
	float pulse = 0.94+0.06*sin(TIME*8.0+floor(p.z/UV.y)*3.0);
	ALBEDO = base;
	ROUGHNESS = 0.88;
	EMISSION = COLOR.a > 0.8 ? base*1.85 : base*(vec3(0.10,0.12,0.18)+vec3(1.9,0.59,0.13)*fire*fire*pulse);
}
"""
	_material.shader = shader

func make(rooms: Array, heights: Array, links: Array) -> void:
	for old in _built:
		if is_instance_valid(old): old.free()
	_built.clear()
	var seen := {}
	for pair: Vector2i in links:
		var key := Vector2i(mini(pair.x,pair.y), maxi(pair.x,pair.y))
		if seen.has(key): continue
		seen[key] = true
		var a: Rect2 = rooms[pair.x]
		var b: Rect2 = rooms[pair.y]
		var axis := (b.get_center()-a.get_center()).sign()
		var start := a.get_center() + axis*a.size*0.5
		var finish := b.get_center() - axis*b.size*0.5
		var run := (finish-start).dot(axis)
		if run <= 0.0: continue
		_grade = (heights[pair.y]-heights[pair.x])/run
		_theme = floori(pair.x/6.0)
		var bays := maxi(1,roundi(run/7.5))
		_bay = run/bays
		_floor(run)
		for i in bays:
			_section(i, pair.x*7+pair.y+i, bays)
		var part := _commit()
		part.name = 'Gallery_%d_%d' % [pair.x,pair.y]
		var forward := Vector3(axis.x,0,axis.y)
		part.transform = Transform3D(Basis(Vector3.UP.cross(forward),Vector3.UP,forward),Vector3(start.x,heights[pair.x],start.y))
		add_child(part)
		_built.append(part)

func _commit() -> MeshInstance3D:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _v
	data[Mesh.ARRAY_NORMAL] = _n
	data[Mesh.ARRAY_COLOR] = _c
	data[Mesh.ARRAY_TEX_UV] = _uv
	data[Mesh.ARRAY_INDEX] = _idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.surface_set_material(0,_material)
	var part := MeshInstance3D.new()
	part.mesh = mesh
	_v.clear(); _n.clear(); _c.clear(); _uv.clear(); _idx.clear()
	return part

func _face(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color,tag := 0.5) -> void:
	var k := _v.size()
	var ab := b-a
	var ac := c-a
	ab.y += ab.z*_grade
	ac.y += ac.z*_grade
	var normal := ac.cross(ab).normalized()
	var tint := Color(col.srgb_to_linear(),tag)
	for p: Vector3 in [a,b,c,d]:
		_uv.append(Vector2(p.y,_bay))
		p.y += p.z*_grade
		_v.append(p); _n.append(normal); _c.append(tint)
	_idx.append_array(PackedInt32Array([k,k+1,k+2,k,k+2,k+3]))

func _box(x: float,y: float,z: float,w: float,h: float,d: float,col: Color,tag := 0.5) -> void:
	var a := Vector3(x-w*0.5,y,z-d*0.5)
	var b := a+Vector3.RIGHT*w
	var c := b+Vector3.BACK*d
	var e := a+Vector3.BACK*d
	var u := Vector3.UP*h
	_face(a,b,b+u,a+u,col,tag); _face(c,e,e+u,c+u,col,tag)
	_face(e,a,a+u,e+u,col,tag); _face(b,c,c+u,b+u,col,tag)
	_face(a+u,b+u,c+u,e+u,col,tag); _face(e,c,b,a,col,tag)

func _floor(run: float) -> void:
	# Flush inlay strips share edges; no second surface or stepped flags.
	var edges := [-4.0,-3.48,-3.39,-1.56,-1.48,1.48,1.56,3.39,3.48,4.0]
	for i in edges.size()-1:
		var col: Color = STONE[_theme].lightened(0.12)
		if i%2 == 1: col = TRIM[_theme]
		elif i == 4 and _theme == 3: col = Color('772437')
		elif i == 0 or i == 8: col = IRON
		_face(Vector3(edges[i],0,0),Vector3(edges[i+1],0,0),Vector3(edges[i+1],0,run),Vector3(edges[i],0,run),col,0.5 if i%2 else 0.0)

func _arch(t: float, radius: float, z: float) -> Vector3:
	return Vector3(radius*sin(t),5.35+radius*cos(t),z)

func _section(i: int, variant: int, count: int) -> void:
	var z := i*_bay
	var end := z+_bay
	var stone: Color = STONE[_theme]
	var trim: Color = TRIM[_theme]
	var depth := minf(0.42,_bay*0.10)
	for j in 16:
		var a := PI*(j/16.0-0.5)
		var b := a+PI/16.0
		_face(_arch(a,4.55,z),_arch(b,4.55,z),_arch(b,4.55,end),_arch(a,4.55,end),stone.darkened(0.23),0.0)
		for s in ([z,end-depth] if i==count-1 else [z]):
			var r := 4.03 if j in [7,8] else 4.13
			var tint := trim if j in [7,8] else stone.lightened(0.08+0.08*(j%2))
			_face(_arch(a,r,s),_arch(b,r,s),_arch(b,r,s+depth),_arch(a,r,s+depth),tint)
			for cap in [s,s+depth]:
				_face(_arch(a,r,cap),_arch(b,r,cap),_arch(b,4.55,cap),_arch(a,4.55,cap),tint)
	for side: float in [-1.0,1.0]:
		var ruined := variant%4==0 and side==1.0 or variant%4==2 and side==-1.0
		_box(side*4.51,-0.35,z+_bay*0.5,1.02,1.47,_bay,stone,0.0)
		_box(side*4.45,1.12,z+_bay*0.5,0.9,0.15,_bay,trim)
		for s in ([z+depth*0.5,end-depth*0.5] if i==count-1 else [z+depth*0.5]):
			_box(side*4.49,1.27,s,0.87,4.08,depth,stone.lightened(0.12))
			_box(side*4.5,4.96,s,1.0,0.39,depth,trim)
		if ruined:
			for k in 5:
				var height := 0.30+0.23*((variant+k*3)%5)
				_box(side*4.55,1.27,z+_bay*(0.1+k*0.2),0.85,height,_bay*0.115,stone,0.0)
			_box(side*4.59,1.27,z+_bay*0.24,0.73,2.18,_bay*0.15,stone,0.0)
		else:
			_box(side*4.75,1.27,z+_bay*0.5,0.42,4.08,_bay,stone,0.0)
			_window(side,z+_bay*0.62,minf(0.56,_bay*0.16))
		_torch(side,z+_bay*0.24,minf(0.19,_bay*0.06))

func _window(side: float,z: float,w: float) -> void:
	var x := side*4.48
	var trim: Color = TRIM[_theme]
	var glass: Color = GLASS[_theme]
	_box(x,1.59,z,0.18,0.16,w*2.75,trim)
	for sign_z in [-1,1]:
		_box(x,1.75,z+sign_z*w*1.07,0.16,2.48,w*0.18,trim)
	for row in 5:
		var y := 1.78+row*0.48
		for col in [-1,1]:
			var tint := glass if (row+col+1)%3 else Color('578ace')
			_box(x,y,z+col*w*0.49,0.09,0.43,w*0.89,tint,1.0)
		var u := side*4.38
		_face(Vector3(u,y,z),Vector3(u,y+0.21,z+w*0.32),Vector3(u,y+0.43,z),Vector3(u,y+0.21,z-w*0.32),trim,1.0)
	_face(Vector3(x,4.17,z-w),Vector3(x,4.93,z),Vector3(x,4.17,z+w),Vector3(x,4.15,z),glass,1.0)
	if _theme == 1:
		for bar in [-0.6,0.0,0.6]: _box(side*4.31,1.75,z+w*bar,0.12,2.49,w*0.14,IRON)
	elif _theme == 2:
		for k in 7: _box(side*4.26,1.27,z+w*(k-3)*0.25,0.29,0.23+0.03*(k%3),w*0.22,trim.darkened(0.14*(k%4)))
	elif _theme == 3:
		for k in [-1,0,1]: _box(side*4.29,4.67,z+w*k*0.55,0.14,0.28 if k else 0.52,w*0.25,trim)
	else:
		for k in [-1,1]:
			var t: float = z+w*k*1.52
			_face(Vector3(x,4.36,t-w*0.27),Vector3(x,4.36,t+w*0.27),Vector3(x,2.49,t+w*0.27),Vector3(x,2.09,t-w*0.27),Color('922c26'))

func _torch(side: float,z: float,w: float) -> void:
	_box(side*4.41,1.90,z,0.48,0.16,w*1.24,IRON)
	_box(side*4.21,1.81,z,0.13,0.51,w*0.83,IRON)
	_box(side*4.21,2.25,z,0.39,0.16,w*2.06,TRIM[_theme])
	for k in 6:
		var a := TAU*k/6.0
		var b := a+TAU/6.0
		var p := Vector3(side*4.21,2.41,z)
		var l := Vector3(0.16*cos(a),0,w*sin(a))
		var r := Vector3(0.16*cos(b),0,w*sin(b))
		var tip := Vector3(-side*0.11,0.67,w*0.48)
		_face(p+l,p+r,p+r*0.13+tip,p+l*0.13+tip,Color('ff7314') if k%2 else Color('ffbc35'),1.0)

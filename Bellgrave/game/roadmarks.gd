extends Node3D
## Assign before add_child(). Ground is y=0; heraldry faces -Z.
var kind := 0

const IRON := Color("282437")
const GOLD := Color("e6af57")
const BONE := Color("efdbb7")
const LIGHTS := [Color("ff2038"), Color("388dff"), Color("ff620d"), Color("ffcd40"), Color("20ffc4"), Color("ffcb32"), Color("ff1740")]
const WALLS := [Color("673844"), Color("424f82"), Color("593831"), Color("875633"), Color("28655f")]
static var _meshes := {}
var _stone := SurfaceTool.new()
var _fire := SurfaceTool.new()
var _light: Color

func _ready() -> void:
	kind = clampi(kind, 0, 6)
	if not _meshes.has(kind):
		_light = LIGHTS[kind]
		for st in [_stone, _fire]:
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_smooth_group(-1)
		if kind == 5:
			_chest()
		elif kind == 6:
			_sign()
		else:
			_gate()
		var mesh := ArrayMesh.new()
		for st in [_stone, _fire]:
			var mat := StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.vertex_color_is_srgb = true
			if st == _fire:
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mat.emission_enabled = true
				mat.emission = _light
				mat.emission_energy_multiplier = 0.45
			st.set_material(mat)
			st.generate_normals()
			st.index()
			st.commit(mesh)
		_meshes[kind] = mesh
	_stone = null
	_fire = null
	var body := MeshInstance3D.new()
	body.mesh = _meshes[kind]
	add_child(body)

# Tapered masonry, ribs and finials share one flat-shaded geometry builder.
func _beam(a: Vector3, b: Vector3, r: float, t: float, color: Color, sides := 4, depth := 1.0) -> void:
	var st := _fire if color == _light else _stone
	st.set_color(color)
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.BACK).normalized() if absf(axis.z) < 0.99 else Vector3.RIGHT
	var v := u.cross(axis) * depth
	var start := PI / sides
	var prev := u + v * tan(start)
	for i in sides:
		var angle := (i+1.5) * TAU / sides
		var next := (u*cos(angle) + v*sin(angle)) / cos(start)
		var p := a + prev*r
		var q := a + next*r
		var h := b + prev*t
		var k := b + next*t
		if r > 0:
			for point in [p,q,k]: st.add_vertex(point)
		if t > 0:
			for point in [p,k,h]: st.add_vertex(point)
		if i > 0 and i < sides-1:
			if r > 0:
				for point in [a+(u+v*tan(start))*r,q,p]: st.add_vertex(point)
			if t > 0:
				for point in [b+(u+v*tan(start))*t,h,k]: st.add_vertex(point)
		prev = next

func _post(x: float, z: float, low: float, high: float, r: float, t: float, c: Color, n := 8, depth := 1.0) -> void:
	_beam(Vector3(x,low,z), Vector3(x,high,z),r,t,c,n,depth)

func _gem(p: Vector3, w: float, h: float, c: Color) -> void:
	_beam(p,p+Vector3.UP*h,w,0,c,6)
	_beam(p,p-Vector3.UP*h,w,0,c,6)

func _ring(p: Vector3, radius: float, width: float, color: Color, n := 16) -> void:
	var last := p + Vector3.UP*radius
	for i in n:
		var a := TAU*(i+1)/n
		var end := p + Vector3(sin(a),cos(a),0)*radius
		_beam(last,end,width,width,color)
		last = end

func _gate() -> void:
	var stone: Color = WALLS[kind]
	var trim := BONE if kind in [1,2,4] else GOLD
	for s in [-1.0,1.0]:
		var x: float = s*3.88
		_post(x,0,0,0.45,1.38,1.34,IRON)
		_post(x,0,0.45,1.6,1.33,1.01,stone)
		_post(x,0,1.6,10.8,1.02,0.84,stone)
		for y in [1.55,5.1,8.75,10.6]:
			_post(x,0,y-0.23,y+0.15,1.05,1.17,IRON)
			_post(x,0,y+0.15,y+0.25,1.18,1.12,trim)
		for dx in [-0.64,0.64]:
			_post(x+dx,-0.76,1.6,9.2,0.21,0.14,trim,6)
			_post(x+dx,-0.76,9.2,11.8,0.24,0,stone,6)
		_post(x,-0.98,2,8.5,0.46,0.39,IRON,4,0.28)
		_post(x,-1.13,2.2,7.6,0.28,0.28,_light,4,0.15)
		_post(x,-1.13,7.6,8.48,0.28,0,_light,4,0.15)
		_gem(Vector3(x,5.16,-1.26),0.38,0.81,trim)
		_gem(Vector3(x,5.16,-1.55),0.16,0.42,_light)
		_post(x,0,10.83,15.56,1.07,0.05,stone)
		_post(x,0,11.6,11.79,0.98,0.91,trim)
		_post(x,0,14.08,15.6,0.42,0.04,trim)
		_gem(Vector3(x,15.36,0),0.18,0.64,_light)
		for j in [-1,1]:
			var bx: float = x+j*0.92
			_post(bx,0,10.6,13.1,0.29,0,trim,6)
		# Layered pointed archivolts, with a continuous luminous inner seam.
		_post(s*2.74,0,0,5.1,0.23,0.23,trim,6)
		_post(s*2.68,-0.27,0,5.1,0.12,0.12,_light)
		var last := Vector3(s*3.14,5.1,0)
		for j in range(1,10):
			var f := j/9.0
			var pt := Vector3(s*3.14*(1-f*f),5.1+4.25*f,0)
			_beam(last,pt,0.69,0.69,stone if j%2 else stone.lightened(0.09),4,1.24)
			for band in [-0.46,0.48]:
				var off := Vector3(s*band,band,-0.88)
				var end := pt+off
				if j == 9: end.x = 0
				_beam(last+off,end,0.115,0.115,trim if band>0 else _light)
			last = pt
		_beam(Vector3(x,8.9,0),Vector3(0,11,0),0.26,0.25,trim)
		_beam(Vector3(x,10.5,0),Vector3(0,8.9,0),0.16,0.14,stone)
		_wings(s,x,stone)
	_post(0,0,10.7,14.1,0.58,0,trim)
	_beam(Vector3(0,10.46,0),Vector3(0,10.46,-1.04),1.57,1.57,IRON,16)
	_ring(Vector3(0,10.46,-1.07),1.52,0.13,trim)
	_ring(Vector3(0,10.46,-1.1),1.31,0.06,_light)
	_crest(Vector3(0,10.46,-1.29),trim)

func _wings(s: float, x: float, stone: Color) -> void:
	match kind:
		0: # Forked war standards
			_beam(Vector3(x,9.32,0),Vector3(x+s*2.48,9.32,0),0.09,0.09,GOLD)
			for i in 5:
				var xx: float = x+s*(1.19+i*0.26)
				_post(xx,0,5.4-absf(i-2)*0.56,9.31,0.13,0.13,Color("b20e2e"),4,0.3)
			_gem(Vector3(x+s*1.71,7.44,-0.08),0.28,0.8,_light)
		1: # Satellite belfries
			var b := x+s*1.41
			_post(b,0,0,6.8,0.64,0.5,stone)
			_post(b,0,6.8,8.5,0.43,0.43,_light)
			_post(b,0,8.5,11.9,0.68,0,BONE)
			for j in [-1,1]: _post(b+j*0.43,-0.22,6.7,8.6,0.1,0.1,IRON)
		2: # Swept ribs and tusks
			for i in 5:
				var root := Vector3(x,2+i*1.66,0)
				var elbow := root+Vector3(s*(1.55+i*0.12),0.7,0)
				_beam(root,elbow,0.53,0.29,BONE,6)
				_beam(elbow,elbow+Vector3(0,1.6,0),0.32,0,BONE,6)
		3:
			for i in 3:
				var b: float = x+s*(1.21+0.49*i)
				var y := 10.2-i*1.72
				_post(b,0,0,y,0.32,0.23,GOLD)
				_gem(Vector3(b,y,0),0.33,1.32,_light)
		4:
			for i in 6:
				var base := Vector3(x+s*0.6,0.32,-0.38*(i%3))
				var tip := base+Vector3(s*(0.38+i*0.225),7.8-i*0.98,0)
				_beam(base,tip,0.45,0.26,BONE if i%2 else stone,6)
				_beam(tip,tip+(tip-base).normalized()*1.22,0.26,0,_light,6)

func _crest(p: Vector3, trim: Color) -> void:
	match kind:
		0:
			for s in [-1,1]:
				var d := Vector3(s*0.68,0.73,0)
				var h := Vector3(-d.y,d.x,0)*0.39
				_beam(p-d*1.16,p+d*1.24,0.15,0.04,_light)
				_beam(p-d*0.66+h,p-d*0.66-h,0.09,0.09,trim)
		1:
			for j in 8:
				var a := TAU*j/8
				_ring(p+Vector3(sin(a),cos(a),0)*0.77,0.32,0.065,_light,8)
			_gem(p,0.32,0.52,trim)
		2:
			_gem(p,0.87,1.09,BONE)
			for j in [-1,1]:
				_gem(p+Vector3(j*0.39,0,-0.68),0.24,0.32,_light)
				_beam(p+Vector3(j*0.42,0.3,0),p+Vector3(j*0.91,1.13,0),0.27,0,BONE)
			for j in 5: _post((j-2)*0.18,-1.6,9.54,10.13,0.074,0.074,BONE,4)
		3:
			_post(0,p.z,9.83,10.22,0.71,0.85,GOLD,4,0.18)
			for j in [-1,0,1]:
				_beam(p+Vector3(j*0.56,-0.26,0),p+Vector3(j*0.96,1.04-absf(j)*0.44,0),0.31,0,_light)
		4:
			_gem(p,0.47,1.21,_light)
			for j in [-1,1]: _gem(p+Vector3(j*0.78,0,0),0.17,0.57,trim)

func _chest() -> void:
	_post(0,0,0,0.73,0.93,0.93,Color("6d3023"),4,0.6)
	for y in [0.08,0.69]: _post(0,0,y-0.06,y+0.06,0.98,0.98,GOLD,4,0.61)
	_beam(Vector3(-0.94,0.72,0),Vector3(0.94,0.72,0),0.54,0.54,IRON,12)
	for x in [-0.74,0.0,0.74]:
		_beam(Vector3(x-0.08,0.72,0),Vector3(x+0.08,0.72,0),0.578,0.578,GOLD,12)
		_post(x,0,0.06,0.75,0.08,0.08,GOLD,4,7.4)
	_post(0,0,0.72,0.77,0.99,0.99,_light,4,0.61)
	_gem(Vector3(0,0.69,-0.66),0.18,0.26,_light)
	_ring(Vector3(0,1.72,0),0.37,0.033,GOLD)
	_gem(Vector3(0,1.72,0),0.17,0.42,_light)
	for j in [-1,1]: _gem(Vector3(j*0.51,1.61,0),0.045,0.22,_light)

func _sign() -> void:
	_post(0,0,0,0.54,0.44,0.27,IRON)
	_post(0,0,0.5,2.96,0.15,0.14,Color("774431"))
	for j in [-1,1]:
		var y: float = 2.11+j*0.28
		var tip := Vector3(j*1.03,y,-0.24)
		_beam(Vector3(-j*0.64,y,-0.24),tip,0.2,0.2,IRON,4,0.41)
		_beam(tip,tip+Vector3(j*0.51,0,0),0.32,0,GOLD,4,0.32)
		_beam(Vector3(0,y,-0.34),Vector3(j*0.99,y,-0.34),0.04,0.04,_light)
		_gem(Vector3(-j*0.39,y,-0.34),0.072,0.13,GOLD)
	_post(0,0,2.76,2.93,0.21,0.45,GOLD)
	_post(0,0,2.93,3.57,0.32,0.36,_light)
	for j in [-1,1]: _post(j*0.28,-0.23,2.91,3.62,0.037,0.037,IRON)
	_post(0,0,3.57,3.94,0.49,0.05,IRON)
	_gem(Vector3(0,3.88,0),0.09,0.12,GOLD)

extends Node3D
## Set kind before adding to the tree. The entrance faces local +Z.
@export_enum("Iron Juggernaut", "Blood Duelist", "Frost Ranger", "Plague Surgeon", "Storm Knight", "Grave Monk") var kind: int = 0

const HUES := ["ff681e", "ff164d", "48eaff", "9fff32", "7962ff", "e188ff"]
const GOLD := Color("ffbd40")
const UP := Vector3.UP
const FRONT := Vector3.BACK
var stone := StandardMaterial3D.new()
var brass := StandardMaterial3D.new()
var silver := StandardMaterial3D.new()
var fire := StandardMaterial3D.new()
var silk := StandardMaterial3D.new()
var relic := Node3D.new()
var vortex := Node3D.new()
var flames: Array[Node3D] = []
var lamp := OmniLight3D.new()
var elapsed := 0.0
var conquered := false
var batches := {}

func _ready() -> void:
	kind = clampi(kind, 0, 5)
	stone.albedo_color = Color("323447")
	brass.albedo_color = Color("bc884f")
	brass.metallic = 0.5
	silver.albedo_color = Color("d3ddeb")
	silver.metallic = 0.33
	for mat in [brass, silver]:
		mat.roughness = 0.29
	for mat in [silk, fire]:
		mat.emission_enabled = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	silk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	silk.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	lamp.position = Vector3(0, 2.12, 1.02)
	lamp.omni_range = 4.6
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 19.0
	lamp.distance_fade_length = 8.0
	add_child(lamp)
	_palette()
	_architecture()
	add_child(relic)
	_artifact()
	_flush(relic)
	add_child(vortex)
	_ribbons()
	_flush(vortex)
	_process(0.0)

func consecrate() -> void:
	if conquered:
		return
	conquered = true
	_palette()

func _palette() -> void:
	var hue := GOLD if conquered else Color(HUES[kind])
	lamp.light_color = hue
	lamp.light_energy = 0.24 if conquered else 3.2
	fire.albedo_color = hue
	fire.emission = hue
	fire.emission_energy_multiplier = 1.1 if conquered else 2.6
	silk.albedo_color = Color(hue, 0.19 if conquered else 0.41)
	silk.emission = hue
	if conquered:
		silver.albedo_color = Color("ffda79")
		brass.albedo_color = GOLD
		stone.albedo_color = Color("56422b")
		for mat in [brass, silver]:
			mat.emission_enabled = true
			mat.emission = GOLD
			mat.emission_energy_multiplier = 0.22

func _process(delta: float) -> void:
	elapsed += delta * (0.48 if conquered else 1.0)
	var t := elapsed + kind * 1.7
	relic.position = Vector3(0, 2.48 + sin(t * 1.85) * 0.105, 0.24)
	relic.rotation = Vector3(0.05 * cos(t), 0.38 * sin(t), 0.055 * sin(t * 1.4))
	vortex.rotation.y = t * (0.51 + kind * 0.055)
	for i in flames.size():
		flames[i].scale.y = (0.56 if conquered else 1.0) * (1.0 + 0.15 * sin(11*t+i) + 0.1 * sin(17*t-i))
		flames[i].rotation.y = t * 2.6 + i
	if not conquered:
		lamp.light_energy = 3.2 + 0.36 * sin(4*t) + 0.14 * sin(17*t)

# Bake all stationary facets together; only moving assemblies get their own mesh.
func _tri(mat: Material, a: Vector3, b: Vector3, c: Vector3) -> void:
	if not batches.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(mat)
		batches[mat] = st
	var surface: SurfaceTool = batches[mat]
	surface.set_normal((c-a).cross(b-a).normalized())
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)

func _quad(mat: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(mat,a,b,c)
	_tri(mat,a,c,d)

func _flush(parent: Node3D) -> void:
	var mesh := ArrayMesh.new()
	for st in batches.values():
		st.commit(mesh)
	batches.clear()
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(model)

func _shaft(mat: Material, a: Vector3, b: Vector3, r: float, end: float = -1.0, sides: int = 8) -> void:
	if end < 0: end = r
	var axis := (b-a).normalized()
	var u := axis.cross(FRONT if absf(axis.z) < 0.9 else UP).normalized()
	var v := axis.cross(u)
	var prev := u
	for i in range(1,sides+1):
		var ang := TAU*i/sides
		var next := u*cos(ang) + v*sin(ang)
		if r > 0:
			_tri(mat,a,a+prev*r,a+next*r)
			_tri(mat,a+prev*r,b+prev*end,a+next*r)
		if end > 0:
			_tri(mat,b,b+next*end,b+prev*end)
			_tri(mat,a+next*r,b+prev*end,b+next*end)
		prev = next

func _gem(mat: Material, p: Vector3, r: float, h: float) -> void:
	_shaft(mat,p,p+UP*h,r,0,5)
	_shaft(mat,p,p-UP*h,r,0,5)

func _ring(mat: Material, p: Vector3, r: float, width: float, count: int = 40) -> void:
	for i in count:
		var a := TAU*i/count
		var b := TAU*(i+1)/count
		_shaft(mat,p+Vector3(cos(a),sin(a),0)*r,p+Vector3(cos(b),sin(b),0)*r,width,width,5)

func _architecture() -> void:
	_shaft(stone,Vector3.ZERO,UP*0.18,1.94,1.86,12)
	_shaft(brass,UP*0.18,UP*0.23,1.84,1.78,12)
	_shaft(stone,UP*0.23,UP*0.39,1.74,1.62,12)
	_shaft(stone,UP*0.39,UP*0.87,0.71,0.46)
	_shaft(brass,UP*0.86,UP*1.04,0.46,0.76)
	_shaft(fire,UP*1.04,UP*1.07,0.64)
	for i in 16:
		var p := Vector3(cos(i*PI/8),0,sin(i*PI/8))
		_shaft(brass,p*0.75+UP*0.39,p*1.5+UP*0.39,0.027,0.006,4)
		_gem(fire,p*0.64+UP*1.07,0.045,0.14 if i%2==0 else 0.065)
	var center := Vector3(0,2.49,-0.41)
	_ring(brass,center,1.16,0.046)
	_ring(fire,center,1.09,0.014)
	for i in 32:
		var ray := Vector3(cos(i*PI/16),sin(i*PI/16),0)
		_shaft(brass,center+ray*1.16,center+ray*(1.51 if i%4==0 else 1.29),0.058,0,4)
	for side in [-1,1]:
		var base := Vector3(side*1.32,0,-0.41)
		_shaft(stone,base+UP*0.3,base+UP*0.94,0.33,0.26)
		_shaft(stone,base+UP*0.94,base+UP*3.41,0.23,0.18)
		for h in [0.88,1.03,2.95,3.08,3.39]:
			_shaft(brass,base+UP*h,base+UP*(h+0.075),0.27,0.29)
		for j in [-1,1]:
			var rib := base+Vector3(j*0.135,0,0.14)
			_shaft(brass,rib+UP,rib+UP*3.42,0.043)
			_shaft(brass,rib+UP*3.42,rib+UP*3.94,0.095,0)
		_shaft(fire,base+UP*1.18+FRONT*0.22,base+UP*2.84+FRONT*0.19,0.026)
		_shaft(stone,base+UP*3.45,base+UP*4.27,0.23,0)
		_gem(brass,base+UP*4.14,0.077,0.28)
		var last := base+UP*3.06
		for j in range(1,11):
			var f := j/10.0
			var point := Vector3(side*1.32*(1-f*f),3.06+1.5*f,-0.41)
			_shaft(stone,last,point,0.158)
			_shaft(brass,last+FRONT*0.15,point+FRONT*0.15,0.047)
			_shaft(fire,last-UP*0.16,point-UP*0.16,0.021)
			if j%2==1: _gem(brass,point+UP*0.15,0.075,0.15)
			last = point
		var bowl := Vector3(side*1.16,0,0.92)
		_shaft(stone,bowl+UP*0.23,bowl+UP*1.18,0.24,0.12)
		_shaft(brass,bowl+UP*1.1,bowl+UP*1.34,0.125,0.32)
		_shaft(stone,bowl+UP*1.34,bowl+UP*1.42,0.33)
		for j in 8:
			_gem(brass,bowl+UP*1.42+Vector3(cos(j*PI/4),0,sin(j*PI/4))*0.286,0.052,0.18)
	_gem(brass,Vector3(0,4.52,-0.41),0.21,0.48)
	_gem(fire,Vector3(0,4.52,-0.21),0.09,0.21)
	_flush(self)
	for side in [-1,1]:
		var flame := Node3D.new()
		add_child(flame)
		flames.append(flame)
		flame.position = Vector3(side*1.16,1.4,0.92)
		for i in 5:
			var offset := Vector3(cos(i*2.4),0,sin(i*2.4))*0.12
			_shaft(fire,offset,offset*1.6+UP*(0.26+i*0.074),0.125,0,5)
		_shaft(silk,Vector3.ZERO,UP*0.77,0.28,0)
		_flush(flame)

func _ribbons() -> void:
	for strand in 2:
		var last := Vector3.ZERO
		var edge := Vector3.ZERO
		for i in 57:
			var f := i/56.0
			var a := strand*PI + f*TAU*0.84
			var p := Vector3(cos(a),0,sin(a))*(0.65+0.68*sin(f*PI)) + UP*(0.56+3.45*f+0.12*sin(a*3))
			var tip := p+UP*(0.085*sin(f*PI))
			if i>0: _quad(silk,last,p,tip,edge)
			if i%4==1: _gem(fire,p,0.017,0.049)
			last = p
			edge = tip

func _artifact() -> void:
	match kind:
		0: # Furnace maul with flanged striking faces
			_shaft(brass,-UP,UP*0.88,0.092)
			for i in 7: _shaft(stone,UP*(-0.91+i*0.13),UP*(-0.83+i*0.13),0.116)
			_gem(fire,-UP*0.97,0.15,0.17)
			var head := UP*0.44
			_shaft(silver,head-Vector3.RIGHT*0.63,head+Vector3.RIGHT*0.63,0.41)
			for s in [-1,1]:
				var d: Vector3 = Vector3.RIGHT*s
				_shaft(stone,head+d*0.44,head+d*0.78,0.48,0.52)
				_shaft(fire,head+d*0.54,head+d*0.61,0.51)
				_shaft(brass,head+d*0.78,head+d*0.88,0.52,0.44)
			_gem(brass,head+FRONT*0.41,0.34,0.53)
			_gem(fire,head+FRONT*0.65,0.17,0.29)
		1: # Crossed rapiers and suspended blood drop
			for s in [-1,1]:
				var d := Vector3(0.61*s,0.79,0)
				var h := Vector3(0,0,0.092*s)
				_shaft(silver,h-d*0.67,h+d*1.29,0.123,0,4)
				_shaft(brass,h-d*1.15,h-d*0.64,0.057)
				_gem(fire,h-d*1.15,0.089,0.12)
				var guard := Vector3(d.y,-d.x,0)*0.34
				_shaft(brass,h-d*0.65-guard,h-d*0.65+guard,0.062)
				_ring(brass,h-d*0.79,0.18,0.033,16)
			_shaft(fire,UP*0.32,UP*1.03,0.23,0)
			_shaft(fire,UP*0.32,UP*0.12,0.23,0.09)
		2: # Ice recurve with drawn arrow
			for s in [-1,1]:
				var last := Vector3(0.47,0,0)
				for j in range(1,10):
					var f := j/9.0
					var p := Vector3(0.47-0.97*smoothstep(0.1,0.91,f)+0.17*f**12,s*f*1.15,0)
					_shaft(silver,last,p,0.094,0.074)
					if j%3==0: _shaft(fire,p,p+Vector3(0.23,s*0.21,0),0.103,0,4)
					last = p
				_shaft(fire,last,Vector3(-0.94,0,0),0.015)
			_shaft(brass,Vector3.LEFT,Vector3.RIGHT*0.8,0.044)
			_shaft(fire,Vector3.RIGHT*0.67,Vector3.RIGHT*1.18,0.21,0,4)
		3: # Stoppered poison phial with apothecary cross
			_shaft(silver,-UP*0.86,-UP*0.46,0.39,0.7,12)
			_shaft(fire,-UP*0.46,UP*0.13,0.7,0.64,12)
			_shaft(silver,UP*0.13,UP*0.53,0.64,0.23,12)
			_shaft(brass,UP*0.52,UP*0.96,0.22,0.29)
			_shaft(stone,UP*0.64,UP*0.77,0.37)
			var seal := Vector3(0,-0.14,0.69)
			_shaft(stone,seal-FRONT*0.14,seal,0.42,0.41,12)
			for d in [UP,Vector3.RIGHT]: _shaft(fire,seal-d*0.28,seal+d*0.28,0.084,0.084,4)
			for i in 5: _gem(fire,Vector3(sin(i*5)*0.57,0.58+i*0.13,0),0.055,0.077)
		4: # Winged thunderbrand
			_shaft(brass,UP*0.51,UP*1.08,0.083)
			_gem(fire,UP*1.03,0.14,0.2)
			_shaft(silver,UP*0.5,-UP*1.23,0.268,0,4)
			for s in [-1,1]:
				for j in 3:
					_shaft(brass,UP*(0.29+j*0.09),Vector3(s*(0.55+j*0.15),0.38+j*0.24,0),0.144,0,4)
				var p := Vector3(s*0.87,0.51,0)
				for v in [Vector2(0.49,-0.19),Vector2(0.75,-0.11),Vector2(0.29,-0.91)]:
					var q := Vector3(v.x*s,v.y,0)
					_shaft(fire,p,q,0.076,0.029,4)
					p = q
			_gem(fire,Vector3(0,0.37,0.21),0.16,0.31)
		5: # Funeral bell, prayer beads and hanging clapper
			_ring(brass,UP*0.84,0.24,0.067,18)
			_shaft(silver,UP*0.4,UP*0.71,0.47,0.23,16)
			_shaft(brass,-UP*0.37,UP*0.4,0.59,0.47,16)
			_shaft(silver,-UP*0.61,-UP*0.37,0.82,0.59,16)
			_shaft(fire,-UP*0.66,-UP*0.61,0.82,0.82,16)
			_gem(fire,-UP*0.82,0.185,0.29)
			for i in 21:
				var a := PI*i/20
				_gem(fire if i%4==0 else silver,Vector3(0.92*cos(a),0.93*sin(a)-0.06,0),0.065,0.095)
			_gem(stone,FRONT*0.55,0.22,0.39)
			_gem(fire,FRONT*0.73,0.095,0.21)

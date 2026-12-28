extends Node3D
## Set before adding to the world. The host owns collision and pathfinding.
var zone = 0

# (x, exclusion radius, z). Keep the full disk clear, including pillar margins.
static func obstacles(z: int) -> Array:
	match z:
		0: return [Vector3(-3, 2.4, -15), Vector3(0, 2.35, -26), Vector3(6, 2.6, -33), Vector3(-2, 2.7, -40), Vector3(1, 2.3, -50)]
		1: return [Vector3(-4, 2.3, -13), Vector3(7, 2.2, -14), Vector3(0, 1.8, -22), Vector3(4, 2.5, -33), Vector3(-3, 2.4, -41), Vector3(6, 2.1, -46)]
		2: return [Vector3(0, 2.7, -16), Vector3(-1.8, 2, -27), Vector3(8, 2.3, -34), Vector3(-1, 2.6, -40), Vector3(-8, 2, -47)]
		3: return [Vector3(2, 2.2, -16), Vector3(0, 2.2, -25), Vector3(-8, 2.4, -32), Vector3(7, 2.4, -32), Vector3(-1, 2.3, -37), Vector3(0, 2.7, -48)]
		4: return [Vector3(-4, 2.4, -14), Vector3(0, 1.8, -22), Vector3(6, 2.7, -30), Vector3(-4, 2.6, -38), Vector3(8, 2, -44), Vector3(0, 2.1, -49)]
	return []

const GOLD = "d69a41"
const EDGE = "ffdf8d"
const DARK = "27222a"
const BRONZE = "84512b"
const STONE = "69616a"
const IVORY = "e1d3bb"
const TEAR = "65e7ff"
const COAL = "ff5120"
const U = Vector3.UP
const F = Vector3.BACK
const X = Vector3.RIGHT
var _st: SurfaceTool
var _variant: int

func _ready() -> void:
	var shader := Shader.new()
	shader.code = """
	shader_type spatial;
	void fragment() {
		ALBEDO = COLOR.rgb;
		METALLIC = UV.x;
		ROUGHNESS = 0.84 - UV.x * 0.72;
		EMISSION = COLOR.rgb * UV.y;
	}
	"""
	var finish := ShaderMaterial.new()
	finish.shader = shader
	var layout := obstacles(zone)
	for i in layout.size():
		_variant = i
		var disk: Vector3 = layout[i]
		_st = SurfaceTool.new()
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		match zone:
			0: _barricade()
			1: _saint()
			2: _carcass()
			3: _lion()
			4: _salt()
		_st.index()
		var cluster := MeshInstance3D.new()
		cluster.mesh = _st.commit()
		cluster.material_override = finish
		cluster.position = Vector3(disk.x, 0, disk.z)
		cluster.rotation.y = -signf(disk.x) * 0.42 + sin(i * 4.0) * (0.85 if zone % 2 == 0 else 0.18)
		cluster.scale = Vector3.ONE * disk.y / 2.5
		add_child(cluster)
	_st = null

# Faceted lofts, all in a 2.5 m reference disk. One indexed surface per cluster.
func _tri(a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (c-a).cross(b-a)
	if n.length_squared() < 0.0000000001: return
	_st.set_normal(n.normalized())
	_st.add_vertex(a)
	_st.add_vertex(b)
	_st.add_vertex(c)

func _shaft(a: Vector3, b: Vector3, r: float, tip: float, paint: String, sides := 8, stretch := 1.0, phase := 0.0) -> void:
	var axis := (b-a).normalized()
	var x := axis.cross(F if absf(axis.z)<0.95 else U).normalized()
	var z := x.cross(axis) * stretch
	_st.set_color(Color(paint).srgb_to_linear())
	_st.set_uv(Vector2(0.64 if paint in [EDGE,GOLD,BRONZE] else 0.0, 2.1 if paint in [TEAR,COAL] else 0.0))
	var p := x*cos(phase)+z*sin(phase)
	for j in range(1,sides+1):
		var t := phase+TAU*j/sides
		var q := x*cos(t)+z*sin(t)
		_tri(a+p*r,a+q*r,b+q*tip)
		_tri(a+p*r,b+q*tip,b+p*tip)
		_tri(a,a+q*r,a+p*r)
		_tri(b,b+p*tip,b+q*tip)
		p = q

func _oval(p: Vector3, rx: float, ry: float, rz: float, col: String) -> void:
	for j in 5:
		var a := PI*j/5.0
		var b := PI*(j+1)/5.0
		_shaft(p-U*ry*cos(a),p-U*ry*cos(b),rx*sin(a),rx*sin(b),col,10,rz/rx)

func _hoop(p: Vector3, radius: float, width: float, col: String, spokes := false) -> void:
	for j in 24:
		var a := X.rotated(F, TAU*j/24.0)
		var b := X.rotated(F, TAU*(j+1)/24.0)
		_shaft(p+a*radius,p+b*radius,width,width,col,6)
		if spokes and j%3==0: _shaft(p,p+a*radius,0.085,0.055,"a26638",5)

func _barricade() -> void:
	# Split ashwood bed, axle fallen into the mud; stakes behind the cargo.
	var wood := ["734027","955a31","583329"]
	for j in 9:
		var x := (j-4)*0.43
		var foot := Vector3(x,0,-1.32+0.13*x*x)
		var peak := foot+Vector3(0.16*sin(j),2.25+0.68*sin(j*4.3+_variant),-0.22)
		_shaft(foot,peak,0.245,0.2,wood[j%3])
		_shaft(peak,peak+U*0.49,0.2,0,"c48c55")
		_shaft(peak-U*0.21,peak-U*0.08,0.216,0.216,DARK)
	for j in 6:
		var p := Vector3(0,0.67,j*0.27-0.48)
		_shaft(p-X*1.65-U*0.36,p+X*1.55+U*0.36,0.19,0.19,wood[j%3],4,0.57,PI/4)
	for j in 4:
		var p := Vector3(0,0.84+j*0.245,0.99)
		_shaft(p-X*(1.62-j*0.28)-U*0.34,p+X*1.58+U*0.34,0.16,0.16,wood[j%3],4,1.15,PI/4)
	for side: int in [-1,1]:
		var at := Vector3(0.89*side,0.76,1.36)
		_hoop(at,0.76,0.118,DARK,true)
		_hoop(at+F*0.07,0.71,0.077,"a76b40")
		_shaft(at-F*0.58,at+F*0.22,0.2,0.17,BRONZE)
		_shaft(at+F*0.23,at+F*0.27,0.1,0.1,EDGE)
	_shaft(Vector3(1.2,0,-0.44),Vector3(1.06,3.62,-0.44),0.077,0.057,BRONZE)
	for j in 7:
		var p := Vector3(1.04-j*0.145,3.53,-0.4+sin(j)*0.066)
		_shaft(p-U*(1.21-j*0.1+0.18*sin(j*3.7)),p,0.111,0.111,"922332" if j!=3 else GOLD,4,0.33,PI/4)

func _plinth() -> void:
	_shaft(U*-0.06,U*0.26,2.49,2.31,DARK,12)
	_shaft(U*0.26,U*0.39,2.27,2.22,GOLD,12)
	_shaft(U*0.39,U*1.04,2.16,1.86,STONE,12)
	_shaft(U*1.04,U*1.16,1.94,1.94,EDGE,12)
	for j in 12:
		var v := F.rotated(U,(j+0.5)*TAU/12)
		_shaft(v*2.09+U*0.41,v*1.83+U*1.03,0.115,0.058,BRONZE,4)

func _saint() -> void:
	_plinth()
	_shaft(U*1.16,U*4.43,1.73,0.83,"aaa0a0",16,0.84)
	for j in 18:
		var v := F.rotated(U,j*TAU/18)
		_shaft(v*1.48+U*1.16,v*0.6+U*4.51,0.31,0.18,"c7bcad" if j%2 else IVORY,6)
	_oval(U*4.67,1.17,0.74,0.79,IVORY)
	var head := U*5.65+F*0.19
	_hoop(head-F*0.57,1.26,0.084,GOLD)
	_hoop(head-F*0.57,1.08,0.032,EDGE)
	for j in 13:
		var v := X.rotated(F,j*PI/12)
		_shaft(head-F*0.57+v*1.2,head-F*0.57+v*(1.58 if j%3 else 1.92),0.086,0,EDGE,4)
	_oval(head,0.87,1.03,0.76,"aea7aa")
	_oval(head+F*0.43-U*0.08,0.63,0.8,0.49,DARK)
	_oval(head+F*0.57-U*0.16,0.52,0.67,0.43,IVORY)
	_shaft(head+F*1.03-U*0.32,head+F*0.97,0.088,0.035,"bbab9a",4)
	for side: int in [-1,1]:
		var v := X*side
		_shaft(U*4.87+v*0.85,U*3.52+v*1.24+F*0.52,0.44,0.59,"b4aba2")
		_shaft(U*3.68+v*1.21+F*0.49,U*4.32+v*0.32+F*1.13,0.44,0.21,IVORY)
		_shaft(U*4.28+v*0.34+F*1.13,U*4.83+v*0.06+F*1.28,0.18,0.091,EDGE)
		var eye := head+v*0.22+F*0.96-U*0.13
		_shaft(eye-v*0.13,eye+v*0.13+U*0.045,0.045,0.028,DARK)
		_shaft(eye,eye-U*0.65,0.037,0.014,TEAR)
		_oval(eye-U*0.74,0.052,0.105,0.052,TEAR)
		_shaft(head+v*0.64+F*0.31,U*4.41+v*0.86+F*0.63,0.2,0.29,IVORY)

func _carcass() -> void:
	_shaft(-U*0.1,U*0.34,2.46,1.83,"392429",13)
	for j in 7:
		var d := (j-3)*0.49
		var spine := F*d+U*0.47
		_oval(spine,0.49,0.38,0.37,"796055")
		_shaft(spine,spine+U*0.65,0.21,0.04,"b79170",5)
		for side: int in [-1,1]:
			var v := X*side*(1.0-0.13*d*d)
			var h := U*(1.0-0.11*d*d+0.09*sin(j+_variant))
			var points := [spine,spine+v*1.22,spine+v*1.91+h*0.66,spine+v*2.04+h*1.57,spine+v*1.62+h*2.43,spine+v*0.66+h*2.94]
			var end := 3 if (j+side+_variant)%4==0 else 5
			for k in end:
				var r := 0.226-0.023*k
				_shaft(points[k],points[k+1],r,0.018 if k==end-1 else r-0.016,["33252b","59423f","91634f","b99978","e3c5a3"][k],7)
			var p := spine+v*1.22
			_shaft(p,p+v*0.12+h*0.12,0.235,0.221,COAL)
	for j in 24:
		var v := F.rotated(U,j*TAU/24)
		_shaft(v*1.8,v*2.14+U*(0.41+0.26*sin(j*2.6)),0.28,0.13,DARK,5)

func _lion() -> void:
	_plinth()
	_oval(U*2.25-F*0.36,1.04,1.37,1.27,GOLD)
	var head := U*3.81+F*0.39
	_oval(head,1.39,1.52,1.01,BRONZE)
	for j in 23:
		var v := X.rotated(F,j*TAU/23)
		_shaft(head+v*0.89+F*0.4,head+v*(1.41+0.11*sin(j*4.2))-U*0.41,0.31,0.02,GOLD if j%2 else BRONZE,6)
	_oval(head+F*0.62,0.96,0.99,0.77,GOLD)
	_oval(head+F*1.22-U*0.51,0.55,0.42,0.37,DARK)
	for side: int in [-1,1]:
		var v := X*side
		_oval(v*0.86+U*1.92-F*0.57,0.66,0.79,0.9,BRONZE)
		_shaft(v*0.7+U*1.29+F*0.99,v*0.66+U*3.04+F*0.39,0.3,0.42,GOLD)
		_oval(v*0.7+U*1.4+F*1.09,0.44,0.32,0.54,GOLD)
		for j in range(-1,2):
			_oval(v*0.7+X*j*0.21+U*1.34+F*1.46,0.13,0.18,0.28,EDGE)
		_oval(head+v*0.84+U*0.77+F*0.6,0.32,0.36,0.22,GOLD)
		_oval(head+v*0.84+U*0.77+F*0.74,0.21,0.23,0.11,BRONZE)
		var eye := head+v*0.39+F*1.32+U*0.16
		_oval(eye,0.16,0.117,0.09,DARK)
		_oval(eye+F*0.065,0.073,0.07,0.051,COAL)
		_shaft(eye-v*0.22+U*0.06,eye+v*0.34+U*0.24-F*0.18,0.13,0.15,EDGE,5)
		_oval(head+v*0.27+F*1.41-U*0.24,0.36,0.29,0.34,EDGE)
		_shaft(head+v*0.34+F*1.6-U*0.39,head+v*0.29+F*1.65-U*0.77,0.095,0,IVORY)
	_shaft(head+F*1.71-U*0.27,head+F*1.63,0.078,0.28,DARK,5)
	_hoop(head+F*1.65-U*0.95,0.38,0.083,EDGE)

func _salt() -> void:
	_shaft(-U*0.08,U*0.51,2.48,1.75,"345366",11)
	for j in 32:
		var v := X.rotated(U,j*2.4+_variant)
		var t := sqrt(j/32.0)
		var p := v*t*1.65
		var height := 0.71+4.65*(1.0-t)+0.61*sin(j*1.75+_variant)
		var axis := (U+v*t*0.39).normalized()
		var r := 0.21+0.54*(1.0-t)
		var top := p+axis*height
		var belt := p+axis*height*0.62
		var sides := 5+j%3
		_shaft(p, belt, r*1.18,r,"3f8296" if j%2 else "6589a6",sides)
		_shaft(belt,belt+axis*0.047,r,r,TEAR,sides)
		_shaft(belt+axis*0.047,top,r,r*0.93,"9bd7d9" if j%2 else "acc2de",sides)
		_shaft(top,top+axis*r*1.24,r*0.93,0,"e1fcff",sides)

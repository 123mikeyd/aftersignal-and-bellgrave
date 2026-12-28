extends Node3D
## Local X runs along the crossing, with zero at midspan. Each theme is one
## shared surface. Only the rise varies per instance; piers stay plumb.
const PALETTE = [
	["755138", "362720", "b3956a", "ffab53"],
	["656975", "262936", "ad8660", "ff6430"],
	["9995a3", "383348", "d4b98a", "6be5ff"],
	["493243", "211526", "ebb543", "ffce48"]
]
const SURFACE = """
shader_type spatial;
instance uniform float grade = 0.0;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool dock;
uniform vec3 fire : source_color;
varying vec3 p;
varying flat vec3 axis;
void vertex(){
 p = VERTEX;
 axis = abs(NORMAL);
 VERTEX.y += clamp(p.x,-24.,24.)*grade;
 if(abs(p.x)<24.01) NORMAL = normalize(vec3(NORMAL.x-grade*NORMAL.y,NORMAL.yz));
}
void fragment(){
 bool top = axis.y>max(axis.x,axis.z);
 vec2 uv = top ? p.xz : (axis.z>axis.x ? p.xy : p.zy);
 bool road = top && abs(p.y)<0.01 && abs(p.z)<=5.01;
 bool timber = dock && top;
 vec2 g = timber ? uv*vec2(1.5,.095) : uv*.22;
 float n = texture(grain,g).r;
 float grit = texture(grain,g*5.3).r;
 vec2 tile = timber ? uv.yx/vec2(5.,.375) : uv/vec2(1.6,.8);
 tile.x += mod(floor(tile.y),2.)*.5;
 vec2 cell = floor(tile);
 float tint = fract(sin(dot(cell,vec2(43.3,17.7)))*4321.);
 vec2 seam = abs(fract(tile+.012*(grit-.5))-.5);
 vec2 aa = max(fwidth(uv),vec2(.003));
 if(timber) aa = aa.yx/vec2(5.,.375);
 vec2 joints = smoothstep(vec2(.478)-aa*.5,vec2(.493)+aa*.5,seam);
 float joint = max(joints.x,joints.y)*(1.-smoothstep(.07,.32,max(aa.x,aa.y)));
 float metal = step(.24,COLOR.a)*(1.-step(.65,COLOR.a));
 float lit = step(.75,COLOR.a);
 vec3 c = pow(COLOR.rgb,vec3(1.65))*(.32+.75*n+.36*grit+.34*tint);
 c *= 1.-joint*.58*(1.-metal);
 if(road){
  float z = abs(p.z);
  float border = abs(z-4.13);
  float line = 1.-smoothstep(.028,.05+aa.y,min(abs(border-.18),abs(border-.32)));
  float diamond = abs(abs(mod(p.x+2.,4.)-2.)+border-.18);
  c = mix(c,c*.36,1.-smoothstep(.25,.33,border));
  c = mix(c,vec3(.54,.32,.105)*(.55+n),max(line,1.-smoothstep(.025,.048,diamond))*(dock ? .0 : .82));
  if(dock){
   vec2 pin = vec2(mod(p.x,.375)-.1875,abs(z-4.55));
   c *= .28+.72*smoothstep(.035,.058+aa.x,length(pin));
  }
  c *= 1.-.38*smoothstep(3.9,5.,z);
  float pool = length(vec2(mod(p.x+8.,16.)-8.,z-5.4));
  EMISSION = fire*c*.93*exp(-pool*.63);
 }
 ALBEDO = c;
 ROUGHNESS = clamp(.85-.37*metal-.27*n+.2*joint,.22,1.);
 METALLIC = metal*.62;
 EMISSION += fire*lit*3.;
}
"""
var _st: SurfaceTool
var _stone: Color
var _dark: Color
var _trim: Color
var _flame: Color
var _kind: int
var _spans: Array[Node3D] = []

func make(edges: Array) -> void:
	for span in _spans:
		span.free()
	_spans.clear()
	if edges.is_empty():
		return
	var noise := FastNoiseLite.new()
	noise.frequency = 0.044
	noise.fractal_octaves = 5
	var image := noise.get_seamless_image(256, 256)
	image.generate_mipmaps()
	var grain := ImageTexture.create_from_image(image)
	var shader := Shader.new()
	shader.code = SURFACE
	var meshes := {}
	for edge in edges:
		var a: Vector3 = edge[0]
		var b: Vector3 = edge[1]
		var kind: int = edge[2]
		if not meshes.has(kind):
			meshes[kind] = _build(kind, shader, grain)
		var along := ((b-a)*Vector3(1,0,1)).normalized()
		var grade := (b.y-a.y)/48.0
		var span := MeshInstance3D.new()
		span.mesh = meshes[kind]
		span.transform = Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), (a+b)*0.5)
		span.set_instance_shader_parameter("grade", grade)
		span.extra_cull_margin = absf(b.y-a.y)*0.5
		add_child(span)
		_spans.append(span)
		_collision(span, grade)

# Use the same clamped grade for the deck and both inner guard faces.
func _collision(span: Node3D, grade: float) -> void:
	var faces := PackedVector3Array()
	for bounds in [Vector2(-26,-24), Vector2(-24,24), Vector2(24,26)]:
		var a := Vector3(bounds.x, clampf(bounds.x,-24,24)*grade,-5)
		var b := Vector3(bounds.y, clampf(bounds.y,-24,24)*grade,-5)
		var c := b+Vector3.BACK*10
		var d := a+Vector3.BACK*10
		var h := Vector3.UP*1.25
		faces.append_array([a,b,c,a,c,d])
		if bounds.x == -24:
			faces.append_array([b,a,a+h,b,a+h,b+h, d,c,c+h,d,c+h,d+h])
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var body := StaticBody3D.new()
	span.add_child(body)
	body.shape_owner_add_shape(body.create_shape_owner(body),shape)

func _build(kind: int, shader: Shader, grain: Texture2D) -> ArrayMesh:
	_kind = kind
	var palette: Array = PALETTE[kind]
	_stone = Color(palette[0],0.0)
	_dark = Color(palette[1],0.0)
	_trim = Color(palette[2],0.5)
	_flame = Color(palette[3],1.0)
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain",grain)
	mat.set_shader_parameter("dock",kind==0)
	mat.set_shader_parameter("fire",_flame)
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st.set_material(mat)
	for section in [Vector2(-25,2),Vector2(0,48),Vector2(25,2)]:
		_box(section.x,-.48,0,section.y,.96,10,_stone)
	for side in [-1.0,1.0]:
		var z: float = side*5.5
		_box(0,-.68,z,48,1.78,1,_dark)
		_box(0,-1.25,z,48,.23,1.4,_trim)
		_box(0,.23,z,48,.19,.94,_stone)
		_box(0,1.19,z,48,.19,.46,_trim)
		for i in 13:
			var x := -24.0+i*4
			_box(x,0,z,.65,3.04,.71,_dark)
			_box(x,1.44,z,.84,.18,.85,_trim)
			if i%4==2:
				_lamp(x,z)
			elif kind>=2:
				_taper(x,1.53,z,.55,.05,1.1 if kind==2 else 1.86,_trim)
			if i==12:
				continue
			if kind==0:
				for j in 4:
					_beam(Vector2(x+j,.8-.25*sin(j*PI/4)),Vector2(x+j+1,.8-.25*sin((j+1)*PI/4)),z,.11,.12,_trim)
				_beam(Vector2(x,-5),Vector2(x+4,-1),z,.44,.51,_stone)
				_beam(Vector2(x,-1),Vector2(x+4,-5),z,.44,.51,_stone)
			elif kind==1:
				_box(x+2,.68,z,3.5,.85,.64,_stone)
				_box(x+2,1.47,z,1.7,.58,.75,_dark)
				_box(x+2,1.8,z,1.85,.13,.8,_stone)
			else:
				for j in 4:
					var u := x+j+0.5
					_beam(Vector2(u-.5,.27),Vector2(u,1.2),z,.12,.21,_trim)
					_beam(Vector2(u+.5,.27),Vector2(u,1.2),z,.12,.21,_trim)
	for x in [-24,-8,8,24]:
		_box(x,-36,0,3.1,69,10.3,_dark)
		for side in [-1,1]:
			var z: float = side*5.52
			_box(x,-36,z,2.5,70,2.35,_stone)
			_box(x,-36,z+side*1.13,1.15,69,.91,_dark)
			for y in [-2,-16,-19,-39,-60]:
				_box(x,y,z,3.25,.67,3.36,_stone)
				_box(x,y+.34,z,3.36,.14,3.47,_trim)
			if kind>=2:
				_taper(x,-17,z+side*1.6,.86,.04,13,_trim)
	for center in [-16,0,16]:
		_arch(center)
	_st.index()
	var result := _st.commit()
	_st = null
	return result

func _lamp(x: float,z: float) -> void:
	_box(x,2,z,.36,1.3,.36,_dark)
	_taper(x,2.47,z,.45,.94,.34,_trim)
	_taper(x,2.81,z,.54,.68,1.02,_flame)
	for dx in [-.32,.32]:
		for dz in [-.32,.32]:
			_box(x+dx,3.33,z+dz,.074,1.12,.074,_dark)
	_box(x,3.89,z,1,.15,1,_trim)
	_taper(x,3.96,z,.93,.06,1.58 if _kind>=2 else .65,_dark)
	if _kind==3:
		for side in [-1,1]:
			_beam(Vector2(x,2.3),Vector2(x+side*1.35,4.1),z,.18,.24,_trim)
			_beam(Vector2(x+side*1.35,4.1),Vector2(x,6.4),z,.18,.24,_trim)

# Two elliptical shoulders meet in a cusp. Open spandrels on the timber span.
func _arch(center: float) -> void:
	for sign_x in [-1,1]:
		var prev := Vector2(center+sign_x*6.65,-17)
		for i in range(1,11):
			var t := i*.1
			var next := Vector2(center+sign_x*6.65*(1-t*t),-17+14*t)
			var a := Vector2(prev.x,-1.0)
			var b := Vector2(next.x,-1.0)
			if _kind!=0:
				_prism(prev,next,b,a,0,9.9,_dark)
			for side in [-1,1]:
				var z: float = side*5.27
				_beam(prev,next,z,1.16,1.64,_stone if i%2 else _stone.lightened(.09))
				_beam(prev,next,z+side*.86,.25,.21,_trim)
				if i%2==0:
					_beam(next,b,z,.26,.63,_stone)
			prev = next
	for side in [-1,1]:
		_taper(center,-4.45,side*5.63,.46,1.21,3.24,_trim)

func _box(x: float,y: float,z: float,w: float,h: float,d: float,col: Color) -> void:
	var a := Vector2(x-w*.5,y-h*.5)
	var b := a+Vector2(w,0)
	_prism(a,b,b+Vector2(0,h),a+Vector2(0,h),z,d,col)

func _beam(a: Vector2,b: Vector2,z: float,w: float,d: float,col: Color) -> void:
	var n := (a-b).orthogonal().normalized()*w*.5
	_prism(a-n,b-n,b+n,a+n,z,d,col)

func _prism(a: Vector2,b: Vector2,c: Vector2,d: Vector2,z: float,depth: float,col: Color) -> void:
	if (b-a).cross(c-a)<0:
		var swap := a
		a = c
		c = swap
	var front := z+depth*.5
	_shell([Vector3(a.x,a.y,front),Vector3(b.x,b.y,front),Vector3(c.x,c.y,front),Vector3(d.x,d.y,front)],Vector3.FORWARD*depth,1,col)

func _taper(x: float,y: float,z: float,base: float,tip: float,h: float,col: Color) -> void:
	var r := base*.5
	_shell([Vector3(x-r,y,z-r),Vector3(x+r,y,z-r),Vector3(x+r,y,z+r),Vector3(x-r,y,z+r)],Vector3.UP*h,tip/base,col)

func _shell(ring: Array,offset: Vector3,ratio: float,col: Color) -> void:
	var mid: Vector3 = (ring[0]+ring[2])*.5
	var back := []
	for v in ring:
		back.append(mid+(v-mid)*ratio+offset)
	_st.set_color(col)
	_quad(ring[0],ring[1],ring[2],ring[3])
	_quad(back[3],back[2],back[1],back[0])
	for i in 4:
		_quad(ring[i],ring[i-1],back[i-1],back[i])

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	_st.set_normal((b-a).cross(c-a).normalized())
	for v in [a,c,b,a,d,c]:
		_st.add_vertex(v)

extends Node3D
## One opaque surface per island. All coordinates are local; no route geometry.
const STONE := Color("504759")
const SHALE := Color("312e40")
const BONE := Color("b9ab96")
const GOLD := Color(0.82,0.55,0.26,0.5)
const IRON := Color(0.31,0.34,0.42,0.5)
const LIGHTS := ["8bffbb","ffe097","ff8558","ff123d","8ceaff","c273ff","ffac45","ff4256"]
const Y := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
var _st: SurfaceTool
var _fire: Color
var _rng := RandomNumberGenerator.new()
var _built: Array[MeshInstance3D] = []

func make(points: Array) -> void:
	for old in _built:
		if is_instance_valid(old): old.free()
	_built.clear()
	var mat := _masonry()
	for i in mini(points.size(),8):
		_rng.seed = 8321+i
		_fire = Color(LIGHTS[i],0.0)
		_st = SurfaceTool.new()
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st.set_smooth_group(-1)
		_palace(i)
		_st.generate_normals()
		_st.index()
		var quarter := _st.commit()
		_st.clear()
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st.set_smooth_group(-1)
		_foundation()
		_st.generate_normals()
		_st.index()
		for j in 4:
			var rot := Basis(Y,PI*0.25+j*PI*0.5)
			_st.append_from(quarter,0,Transform3D(rot,rot*Z*25.0))
		var island := MeshInstance3D.new()
		island.mesh = _st.commit()
		island.material_override = mat
		island.position = points[i]
		add_child(island)
		_built.append(island)
	_st = null

func _masonry() -> ShaderMaterial:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.042
	noise.fractal_octaves = 5
	var grain := NoiseTexture2D.new()
	grain.noise = noise
	grain.seamless = true
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 n;
void vertex(){p=VERTEX; n=NORMAL;}
void fragment(){
 vec3 a=abs(n);
 vec2 uv=a.y>max(a.x,a.z)?p.xz:vec2(a.x>a.z?p.z:p.x,p.y);
 float ore=texture(grain,uv*0.063).r;
 float grit=texture(grain,uv*0.52).r;
 vec2 block=uv*vec2(0.52,1.25)+(ore-.5)*.046;
 block.x+=floor(block.y)*.5;
 float joint=min(.5-abs(fract(block.x)-.5),.5-abs(fract(block.y)-.5));
 float patina=.44+.65*ore+.36*grit;
 float metal=1.-step(.75,COLOR.a);
 float fire=1.-step(.25,COLOR.a);
 if(p.y> -3.0 && metal<.5){
  float w=max(fwidth(joint),.004);
  patina*=.56+.44*smoothstep(.012-w,.022+w,joint);
  patina+=texture(grain,floor(block)*.071).r*.22;
 }
 vec3 tint=COLOR.rgb;
 if(abs(p.y)<.001 && a.y>.99){
  float r=length(p.xz); float t=atan(p.z,p.x+.00001);
  float petal=abs(r-11.-7.*cos(t*8.));
  float line=min(min(abs(r-19.),abs(r-18.65)),min(petal,abs(petal-.29)));
  float filigree=1.-smoothstep(.03,.065+fwidth(r),line);
  tint=mix(tint,vec3(.52,.28,.10),filigree); metal=filigree;
 }
 ALBEDO=tint*patina; METALLIC=metal*.72;
 ROUGHNESS=mix(.87,.23,metal)+.19*(grit-.5);
 EMISSION=tint*fire*(1.5+ore);
 if(!FRONT_FACING){NORMAL=-NORMAL;}
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain",grain)
	return mat

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color) -> void:
	_st.set_color(col)
	_st.add_vertex(a)
	_st.add_vertex(b)
	_st.add_vertex(c)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color) -> void:
	_tri(a,b,c,col)
	_tri(a,c,d,col)

func _rad(t:float) -> Vector3:
	return X*cos(t)+Z*sin(t)

func _foundation() -> void:
	var last := PackedVector3Array()
	for layer in 8:
		var ring := PackedVector3Array()
		for j in 80:
			var r:float = [28,28,27.4,27.4,24,19,10,0][layer]
			var h:float = [0,-0.65,-0.94,-2.5,-6,-14,-28,-45][layer]
			if layer in [4,5,6]:
				r += _rng.randf_range(-3,3)
				h += _rng.randf_range(-4,2)
			ring.append(_rad(TAU*j/80+layer*0.06 if layer>3 else TAU*j/80)*r+Y*h)
		for j in 80:
			if layer==0:
				_tri(Vector3.ZERO,ring[j-1],ring[j],STONE)
			elif layer==7:
				_tri(last[j],last[j-1],ring[j],SHALE)
			else:
				var col := GOLD if layer==2 else SHALE.lightened(_rng.randf_range(0,0.12))
				_quad(last[j],last[j-1],ring[j-1],ring[j],col)
		last = ring
	for j in 36:
		var v := _rad(j*TAU/36)
		_rod(v*23-Y*5,v*20-Y*_rng.randf_range(11,33),3.1,0,SHALE,5)

# Tapered ribs, shafts, finials and stone shards share a faceted profile.
func _rod(a:Vector3,b:Vector3,r:float,end:float,col:Color,sides:int=6) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(X if absf(axis.x)<0.9 else Z).normalized()
	var v := u.cross(axis)
	var prev := u
	for j in range(1,sides+1):
		var t := TAU*j/sides
		var d := u*cos(t)+v*sin(t)
		_tri(a,a+d*r,a+prev*r,col)
		_tri(a+prev*r,a+d*r,b+d*end,col)
		if end>0:
			_tri(a+prev*r,b+d*end,b+prev*end,col)
			_tri(b,b+prev*end,b+d*end,col)
		prev = d

func _box(p:Vector3,w:float,h:float,d:float,col:Color) -> void:
	var a := p-X*w/2-Z*d/2
	var b := a+X*w
	var c := b+Z*d
	var e := a+Z*d
	var up := Y*h
	_quad(a,e,c,b,col)
	_quad(a+up,b+up,c+up,e+up,col)
	_quad(a,b,b+up,a+up,col)
	_quad(b,c,c+up,b+up,col)
	_quad(c,e,e+up,c+up,col)
	_quad(e,a,a+up,e+up,col)

func _loop(p:Vector3,u:Vector3,v:Vector3,r:float,col:Color,segments:int=24,missing:int=0) -> void:
	var prev := p+u
	for j in range(1,segments+1-missing):
		var t := TAU*j/segments
		var q := p+u*cos(t)+v*sin(t)
		_rod(prev,q,r,r,col,4)
		prev = q

func _spire(p:Vector3,h:float) -> void:
	_rod(p,p+Y*h,2.05,1.18,STONE,8)
	for f in [0.0,0.13,0.58,0.94,1.0]:
		var a:Vector3 = p+Y*h*f
		var r:float = 2.39-f*.84
		_rod(a,a+Y*.51,r,r-.2,IRON,8)
		_rod(a+Y*.5,a+Y*.64,r-.16,r-.16,GOLD,8)
	for j in 6:
		var v := _rad(j*TAU/6)
		var foot := p+v*2.06
		_rod(foot,p+v*1.45+Y*h,.37,.19,SHALE,5)
		var sill := p+v*1.77+Y*h*.62
		_rod(sill,sill+Y*h*.28-v*.38,.21,0,_fire,4)
		_rod(p+v*1.45+Y*h,p+v*1.7+Y*(h+4),.37,0,GOLD,5)
	var tip := p+Y*h
	for j in 5:
		var next := p+Y*(h+(j+1)*2.25)+_rad(j*.92)*(j+1)*.55
		_rod(tip,next,1.57-j*.31,1.26-j*.31,SHALE if j<4 else GOLD,8)
		tip = next

func _palace(i:int) -> void:
	var h:float = [15,19,13,17,16,22,14,27][i]
	for s in [-1.0,1.0]:
		_spire(Vector3(s*9.6,0,1),h)
		# Paired pointed archivolts in a raised arcade behind each relic.
		for k in 2:
			var a := Vector3(s*(9.5-k*.74),h*.54,2.5)
			for j in range(1,9):
				var f := j/8.0
				var b := Vector3(s*(9.5-k*.74)*(1-f*f),h*(.54+.62*f)-k,2.5)
				_rod(a,b,.59 if k==0 else .19,.59 if k==0 else .19,STONE if k==0 else GOLD)
				a = b
		for j in 3:
			var p := Vector3(s*(6.1+j*1.55),0,-1.9)
			_rod(p,p+Y*(4+j*2),.81,.33,STONE)
			_rod(p+Y*(4+j*2),p+Y*(7+j*2),.53,0,GOLD)
			_rod(p+Y*.8-Z*.65,p+Y*(4+j*2)-Z*.4,.12,0,_fire,4)
	_box(Vector3(0,0,.2),14,.58,6.5,SHALE)
	_box(Vector3(0,.58,.2),13,.18,6,GOLD)
	_box(Vector3(0,.76,.2),12,.45,5.8,STONE)
	match i:
		0: _garden()
		1,7: _throne(i==7)
		2: _banquet()
		3: _fountain()
		4: _graves()
		5: _eye()
		6: _chains()

func _garden() -> void:
	var hub := Y*7+Z*.85
	_rod(hub-Y*1.5,hub,1,4.3,STONE,12)
	_rod(hub,hub+Y*.9,4.3,4.45,GOLD,12)
	for j in 12:
		var v := _rad(TAU*j/12)
		var a := hub+v*4.05
		_rod(a,a+v*.54+Y*(4 if j%2 else 6),1,0,GOLD,5)
		_rod(a+v*.46+Y*.6,a+v*.61+Y*2,.27,0,_fire)
		var b := a
		for k in 5:
			var c := b-Y*_rng.randf_range(.5,1.11)+_rad(k+j)*.33
			_rod(b,c,.12,.09,Color("326453"),4)
			_rod(c,c+v*.38-Y*.53,.18,0,_fire,4)
			b = c
	for s: int in [-1,1]:
		_rod(hub+X*s*4,X*s*9+Y*13,.12,.12,GOLD)
		for j in 5:
			var a := hub+Y*(1+j*.98)
			var b := a+X*s*(4-j*.52)+Y*2
			_rod(a,b,.49,.08,Color("416453"))
			_rod(b-Y*.65,b+Y*1.33,.83,0,_fire)
	_rod(hub,hub+Y*9,1,0,BONE)

func _throne(swords:bool) -> void:
	var h := 15 if swords else 9
	_box(Y*1.21,7,2.2,5,SHALE)
	_box(Y*3.41,6,.5,4.8,Color("802442"))
	_box(Y*3+Z*1.9,6,h,1,IRON)
	for j in range(-3,4):
		var p := X*j*.86+Z*1.24+Y*4
		_rod(p,p+Y*(h+3-absi(j)*1.4),.6,0,GOLD)
	for s: int in [-1,1]:
		_box(X*s*3+Y*3,1,2,5,GOLD)
		_rod(X*s*3+Y*5-Z*2,X*s*3+Y*7-Z*2,.58,0,_fire)
		if swords:
			var a := X*s*5+Y*1.2-Z*1.5
			var b := X*s*6+Y*19-Z*1.5
			_rod(b,a,1.31,0,BONE,4)
			_rod(b-Z*1.3,a,.15,0,_fire,4)
			_rod(b-X*2.7,b+X*2.7,.41,.41,GOLD)
			_rod(b,b+Y*5,.48,.34,IRON)
			_rod(b+Y*5,b+Y*7,.91,0,GOLD)
		else:
			for j in 10:
				var a := X*s*2+Y*(4+j*.55)
				var b := X*s*(10.2-j*.4)+Y*(6+j*1.42)-Z*1.2
				_rod(a,b,1.02,0,BONE if j%2 else GOLD,5)
				_rod(a-Z*.91,b,.13,0,_fire,4)

func _banquet() -> void:
	_box(Y*3,14,.55,3.6,GOLD)
	_box(Y*1.21,11,1.79,2.9,Color("702138"))
	for j in range(-2,3):
		var a := X*j*2.66+Y*3.55-Z
		_rod(a,a+Y*1.4,.24,.14,GOLD)
		_rod(a+Y*1.4,a+Y*2,.15,.67,GOLD)
		var m := X*j*2.66+Y*(10-absi(j)*1.36)
		_rod(m+Y*1.4,m-Y*2,1.44,.32,BONE,8)
		for s: int in [-1,1]:
			_rod(m-Z*1.12,m+X*s*1.12+Y*.57-Z*.89,.27,0,_fire,4)
			_rod(m+X*s*.88+Y,m+X*s*1.46+Y*3,.53,0,GOLD)
		_rod(m-Z,m-Y-Z*.92,.32,0,GOLD,4)
		_rod(m-Y*1.33-Z*.55,m-Y*3-Z*.55,.14,0,_fire)

func _fountain() -> void:
	_rod(Y,Y*13,1.32,.44,IRON)
	for j in 3:
		var a := Y*(2.8+4*j)
		var r := 4.6-j*1.38
		_rod(a-Y*1.53,a,.86,r,STONE,16)
		_rod(a,a+Y*.32,r,r,GOLD,16)
		_rod(a+Y*.32,a+Y*.44,r-.2,r-.2,_fire,16)
		for k in 10:
			var v := _rad(k*TAU/10+j*.29)
			var b := a+Y*4.44+v*maxf(.4,r-1.44)
			var c := a+v*(r-.64)+Y*3.66
			_rod(b,c,.18,.14,_fire,5)
			_rod(c,a+v*(r-.45),.14,.24,_fire,5)
	_rod(Y*13,Y*18,1.2,0,_fire)

func _graves() -> void:
	for j in range(-2,3):
		var p := X*j*2.71+Y*1.21
		var h := 12-absi(j)*2
		_box(p,2.51,h,1,IRON)
		_box(p-Z*.54,2.14,h-.3,.18,Color(.54,.81,.87,.5))
		_rod(p+Y*h,p+Y*(h+3),1.31,0,GOLD,4)
		var a := p+Y*h*.68-Z*.79
		_box(a-Y*2,.29,3,.26,SHALE)
		_box(a,1.63,.26,.26,SHALE)
		_loop(a,X*.83,Y*.83,.066,_fire,12)
		_box(p-Z*1.66,2,.64,3,STONE)
		_box(p-Z*1.66+Y*.64,2.11,.13,3.1,GOLD)

func _eye() -> void:
	var p := Y*12
	_loop(p,X*7.6,Y*7.6,.42,GOLD,36)
	_loop(p,X*6.8,Y*6.8,.14,_fire,36)
	_loop(p,X*3.9,Y*3.9,.6,_fire,32)
	_rod(p+Z,p-Z,3.83,3.55,Color("090413"),24)
	_rod(p-Y*3-Z*1.15,p-Z*1.15,0.04,.66,_fire)
	_rod(p-Z*1.15,p+Y*3-Z*1.15,.66,0,_fire)
	for j in 32:
		var v := X*cos(j*TAU/32)+Y*sin(j*TAU/32)
		_rod(p+v*7.6,p+v*(9 if j%2 else 10.7),.46,0,GOLD)
	for s: int in [-1,1]:
		var a := p-X*9
		for j in range(1,13):
			var b := p+X*(j*1.5-9)+Y*s*sin(PI*j/12)*4.8-Z*.55
			_rod(a,b,.36,.36,BONE)
			a = b

func _chains() -> void:
	for strand in range(-1,2):
		for s: int in [-1,1]:
			for j in 4:
				var p := Y*(9+strand*4.5+j*j*.51)+X*s*(1.85+2.31*j)-Z*strand
				var u := (X*s+Y*j*.38).normalized()
				var v := Vector3(-u.y,u.x,0) if j%2==0 else Z
				_loop(p,-u*1.94,v*1.04,.39,GOLD if strand==0 else IRON,14,3 if j==0 else 0)
				if j==0:
					_rod(p-u*1.94,p-u*1.94-Y*1.6,.39,0,_fire)

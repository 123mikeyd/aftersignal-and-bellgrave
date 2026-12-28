extends Node3D
## Set before entering the tree. Front is -Z, ground is local Y=0.
var kind = 0
var _spent := false
var _model: MeshInstance3D
var _light: OmniLight3D
var _st: SurfaceTool
static var _models := {}
static var _finish: ShaderMaterial

const IRON = Color("424052")
const EDGE = Color("928b84")
const GOLD = Color("e9ac50")
const OAK = Color("854225")
const DARK = Color("442028")
const WINE = Color("a31126")
const LINEN = Color("f3dda5")
const MINT = Color("67ffca", 0.48)
const FIRE = Color("ff771b", 0.48)
const UP = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK

func _ready() -> void:
	_model = MeshInstance3D.new()
	add_child(_model)
	_refresh()

func ruin() -> void:
	if _spent: return
	_spent = true
	if _model: _refresh()

func _refresh() -> void:
	if _light:
		_light.visible = false
	if not _spent and kind in [1,2]:
		_light = OmniLight3D.new()
		_light.light_color = MINT if kind == 1 else FIRE
		_light.light_energy = 2.3
		_light.omni_range = 3.3 if kind == 1 else 2.3
		_light.position = Vector3(0,1.55,-1.35) if kind == 1 else Vector3(-0.97,1.53,-0.91)
		add_child(_light)
	var key := Vector2i(kind, int(_spent))
	if not _models.has(key):
		_st = SurfaceTool.new()
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st.set_smooth_group(-1)
		match kind:
			0: _cage()
			1: _aid()
			2: _engine()
			3: _wagon()
			4: _bell()
			5: _standard()
		_st.generate_normals()
		_st.index()
		if not _finish: _make_finish()
		_st.set_material(_finish)
		_models[key] = _st.commit()
		_st = null
	_model.mesh = _models[key]
	_model.extra_cull_margin = 0.45 if kind == 5 else 0.0

# Vertex alpha tags: forged metal, luminous inlay, or wind-driven textile.
func _make_finish() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
void vertex(){
 local=VERTEX;
 if(COLOR.a<0.25){
  float u=clamp((VERTEX.x+0.94)/2.95,0.,1.);
  float wave=VERTEX.x*4.2-TIME*4.7+VERTEX.y*0.8;
  VERTEX.z+=u*(0.31*sin(wave)+0.09*sin(2.6*wave+TIME));
  VERTEX.y+=u*0.10*cos(wave);
 }
}
void fragment(){
 vec3 c=COLOR.rgb;
 float metal=step(0.65,COLOR.a)*(1.-step(0.9,COLOR.a));
 float glow=0.;
 if(COLOR.a<0.25){
  vec2 p=local.xy-vec2(0.22,3.43);
  float x=abs(p.x);
  float stripe=fract(15.*local.x);
  float drip=sin(floor(local.x*15.)*78.21);
  if(p.y< -0.8+0.28*drip-0.22*stripe || (drip>0.94 && p.y>0.52+stripe*0.3)) c*=0.29;
  // Winged sword, broken halo and embroidered seams.
  bool blade=x<0.085 && p.y> -0.8+x*3. && p.y<0.57;
  bool guard=x<0.33 && abs(p.y-0.27+x*0.3)<0.045;
  float wing=p.y-0.72*x;
  bool feathers=x>0.14 && x<0.84 && wing< -0.13 && wing> -0.76+0.48*x && fract(wing*7.)<0.71;
  if(blade || guard || feathers || (abs(length(p-vec2(0.,0.47))-0.23)<0.035 && x>0.09) || abs(p.y-0.87)<0.026 || local.x< -0.80){c=vec3(1.,0.63,0.22); glow=0.32;}
  c*=0.79+0.21*sin(local.x*4.2-TIME*4.7+local.y*0.8);
 }else if(COLOR.a<0.6){glow=1.65+0.25*sin(TIME*8.+local.y*6.);}
 ALBEDO=c;
 METALLIC=metal*0.52;
 ROUGHNESS=0.81-0.42*metal;
 EMISSION=c*glow;
}
"""
	_finish = ShaderMaterial.new()
	_finish.shader = shader

func _tri(a:Vector3,b:Vector3,c:Vector3,t:Color) -> void:
	if t == IRON or t == GOLD or t == EDGE: t.a = 0.78
	_st.set_color(t)
	_st.add_vertex(a)
	_st.add_vertex(b)
	_st.add_vertex(c)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,t:Color) -> void:
	_tri(a,b,c,t)
	_tri(a,c,d,t)

# Tapered sections around any axis, including square beams.
func _rod(a:Vector3,b:Vector3,r:float,t:Color,end:float=-1,n:int=8) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(Z if absf(axis.z)<0.98 else X).normalized()
	var v := axis.cross(u)
	if end < 0: end = r
	var prev := u
	for i in range(1,n+1):
		var angle := TAU*i/n
		var next := u*cos(angle)+v*sin(angle)
		var p := a+prev*r
		var q := a+next*r
		var h := b+next*end
		var j := b+prev*end
		_tri(a,p,q,t)
		_tri(p,j,q,t)
		if end>0:
			_tri(q,j,h,t)
			_tri(b,h,j,t)
		prev = next

func _box(p:Vector3,w:float,h:float,d:float,t:Color) -> void:
	var x := X*w*0.5
	var y := UP*h*0.5
	var z := Z*d*0.5
	for s in [-1,1]:
		var a:Vector3 = p+z*s
		_quad(a-x*s-y,a-x*s+y,a+x*s+y,a+x*s-y,t)
		a = p+x*s
		_quad(a+z*s-y,a+z*s+y,a-z*s+y,a-z*s-y,t)
		a = p+y*s
		_quad(a-x+z*s,a-x-z*s,a+x-z*s,a+x+z*s,t)

func _post(p:Vector3,y:float,h:float,r:float,t:Color,end:float=-1,n:int=10) -> void:
	_rod(p+y*UP,p+(y+h)*UP,r,t,end,n)

func _loop(p:Vector3,u:Vector3,v:Vector3,r:float,t:Color,n:int=10) -> void:
	# Continuous tubular ring: no buried caps between segments.
	var normal := u.cross(v).normalized()
	var last := PackedVector3Array()
	for i in range(n+1):
		var angle := TAU*i/n
		var center := p+u*cos(angle)+v*sin(angle)
		var outward := (-u*sin(angle)+v*cos(angle)).cross(normal).normalized()
		var ring := PackedVector3Array()
		for j in 6:
			var phase := TAU*j/6
			ring.append(center+r*(outward*cos(phase)+normal*sin(phase)))
		if i>0:
			for j in 6: _quad(last[j-1],last[j],ring[j],ring[j-1],t)
		last = ring


func _cage() -> void:
	for i in 9: _box(Vector3((i-4)*0.30,0.15,0),0.292,0.30,2.45,OAK.darkened(0.15*(i%2)))
	for s in [-1,1]:
		for f in [-1,1]:
			var p := Vector3(s*1.29,0,f*1.16)
			_post(p,0,2.83,0.142,IRON)
			_post(p,2.83,0.43,0.14,EDGE,0)
			for y in [0.3,2.58,2.8]: _post(p,y,0.08,0.16,GOLD)
			_rod(p+UP*2.69,UP*3.39,0.085,IRON)
		for y in [0.27,2.62]:
			_box(Vector3(0,y,s*1.16),2.65,0.21,0.18,IRON)
			_box(Vector3(s*1.29,y,0),0.18,0.21,2.4,IRON)
		for i in range(-4,5):
			_post(Vector3(s*1.29,0,i*0.237),0.3,2.32,0.047,IRON)
			if s==1 or not _spent or abs(i)>=3:
				_post(Vector3(i*0.26,0,s*1.16),0.3,2.32,0.056,IRON)
				_post(Vector3(i*0.26,0,s*1.16),2.23,0.21,0.095,EDGE,0)
			_rod(Vector3(i*0.26,2.68,s*1.16),UP*3.39,0.038,IRON)
		if not _spent:
			for i in 19:
				var pos := Vector3((i-9)*0.14,1.33+s*(i-9)*0.087+0.002*i*(i-18),-1.34+s*0.045)
				_loop(pos,Vector3(0.092,s*0.057,0),Vector3(-s*0.032,0.053,0.049*(-1 if i%2 else 1)),0.022,EDGE,8)
	_loop(UP*3.55,X*0.18,UP*0.2,0.048,GOLD)
	if not _spent:
		_loop(Vector3(0,1.24,-1.49),X*0.14,UP*0.18,0.044,GOLD)
		_box(Vector3(0,1.03,-1.5),0.46,0.39,0.19,GOLD)
		_box(Vector3(0,1.03,-1.6),0.074,0.19,0.025,DARK)

func _aid() -> void:
	var gem := LINEN if _spent else MINT
	for s in [-1,1]:
		var tip := Vector3(0,3.25,s*1.45)
		_tri(tip,Vector3(-1.53,1.72,1.45*s),Vector3(1.53,1.72,1.45*s),LINEN)
		for f in [-1,1]:
			var p := Vector3(1.48*f,0,1.39*s)
			_post(p,0,1.96,0.076,OAK)
			_post(p,1.96,0.22,0.09,GOLD,0)
			_rod(p+UP*1.72,tip,0.068,WINE)
		for i in 7:
			var a := Vector3(0,3.26,-1.52+i*0.434)
			var b := a+Vector3(1.56*s,-1.54,0)
			var c := Z*0.435
			_quad(a,b,b+c,a+c,LINEN if i not in [0,6] else WINE)
			_tri(b,b+c,b+c*0.5-UP*0.32,WINE)
		_box(Vector3(1.42*s,0.86,0),0.05,1.72,2.79,LINEN)
		_quad(Vector3(0,1.74,-1.46),Vector3(s*1.45,1.74,-1.46),Vector3(s*1.45,0,-1.46),Vector3(s*0.91,0,-1.46),LINEN)
		_box(Vector3(1.46*s,1,0),0.04,1.04,0.28,WINE)
		_box(Vector3(1.46*s,1,0),0.04,0.26,1.04,WINE)
		_post(Vector3(0.75*s,0,-1.53),0,0.62,0.085,OAK)
		_post(Vector3(0.75*s,0,-1.53),0.62,0.31,0.12,gem,0.05)
	_box(Vector3(0,0.86,1.38),2.85,1.72,0.07,LINEN)
	_box(Vector3(0,0.31,0.22),1.38,0.54,1.45,OAK)
	_box(Vector3(0,0.61,0.22),1.46,0.14,1.52,LINEN)
	_box(Vector3(0,0.69,0.22),0.33,0.04,1.52,WINE)
	var p := Vector3(0,2.26,-1.5)
	_rod(p,p-Z*0.09,0.51,WINE,-1,16)
	_box(p-Z*0.11,0.82,0.22,0.06,gem)
	_box(p-Z*0.11,0.22,0.85,0.06,gem)
	_post(Vector3.ZERO,3.2,0.54,0.07,GOLD)
	_post(Vector3.ZERO,3.62,0.4,0.13,gem,0)

func _wheels(width:float,depth:float,r:float) -> void:
	for s in [-1,1]:
		var a := Vector3(0,r,s*depth)
		_rod(a-X*width,a+X*width,0.115,IRON)
		for f in [-1,1]:
			var p:Vector3 = a+X*f*width
			_loop(p,UP*(r-0.09),Z*(r-0.09),0.09,OAK,16)
			_loop(p,UP*(r-0.03),Z*(r-0.03),0.03,IRON,16)
			for i in 5:
				var spoke := (UP*cos(i*PI/5)+Z*sin(i*PI/5))*(r-0.08)
				_rod(p-spoke,p+spoke,0.044,OAK,-1,5)
			_rod(p-X*0.15,p+X*0.15,0.135,GOLD)

func _engine() -> void:
	_wheels(0.78,0.91,0.53)
	_box(UP*0.73,1.36,0.34,2.66,OAK)
	for s in [-1,1]:
		_box(Vector3(0.53*s,0.76,0),0.15,0.44,2.76,IRON)
		_rod(Vector3(0.48*s,0.89,0.83),UP*(1.0 if _spent else 1.69),0.17,OAK)
	if _spent:
		for i in 6: _rod(Vector3(-0.7,0.96,i*0.21),Vector3(0.85,1.19,-1+i*0.28),0.12,DARK,0.02)
		return
	_post(Vector3.ZERO,0.83,0.74,0.36,IRON)
	_box(Vector3(0,1.58,0.11),0.51,0.34,3.49,OAK)
	_box(Vector3(0,1.72,-0.83),2.49,0.38,0.54,OAK)
	for s in [-1,1]:
		var p := Vector3(s*0.96,1.82,-0.83)
		_post(p,-0.55,1.1,0.235,LINEN)
		for y in [-0.61,-0.39,0.3,0.5]: _post(p,y,0.11,0.27,IRON)
		_post(p,0.61,0.36,0.17,GOLD,0)
		var elbow := Vector3(s*1.74,1.91,-0.64)
		var tip := Vector3(s*2.21,1.91,0.03)
		_rod(p,elbow,0.21,OAK,0.16)
		_rod(elbow,tip,0.16,OAK,0.086)
		_rod(tip,Vector3(0,1.91,1.41),0.036,LINEN)
		_box(Vector3(0.21*s,1.78,0.21),0.078,0.08,3.11,IRON)
		_tri(Vector3(0,1.92,1.41),Vector3(0,1.92,0.72),Vector3(s*0.24,2.12,1.41),WINE)
	_rod(Vector3(0,1.91,1.41),Vector3(0,1.91,-1.78),0.081,GOLD)
	_rod(Vector3(0,1.91,-1.7),Vector3(0,1.91,-2.34),0.23,EDGE,0,5)
	var keg := Vector3(-0.86,0.35,-1.38)
	_box(keg,1.03,0.17,0.86,OAK)
	_post(keg,0.07,0.95,0.409,WINE,-1,14)
	for y in [0.09,0.83]: _post(keg,y,0.13,0.43,IRON,-1,14)
	for y in [0.25,0.75]: _post(keg,y,0.045,0.42,FIRE,-1,14)
	for s in [-1,1]: _rod(keg+Vector3(s*0.17,0.34,-0.42),keg+Vector3(-s*0.17,0.7,-0.42),0.043,FIRE)
	_post(keg,1,0.23,0.06,DARK)
	for i in 7:
		var p := keg+Vector3(cos(i*2.4),0,sin(i*2.4))*0.13
		_rod(p+UP*1.14,p+UP*(1.54+0.26*sin(i*4.))+X*0.12,0.119,FIRE,0)
	_post(keg,1.16,0.67,0.135,Color("ffe272",0.48),0)

func _wagon() -> void:
	_wheels(1.11,0.87,0.62)
	_box(UP*0.76,2,0.23,2.86,DARK)
	for s in [-1,1]:
		for i in 3:
			var y := 0.95+i*0.21
			_box(Vector3(0.97*s,y,0),0.11,0.19,2.83,OAK.lightened(i*0.042))
			if i==0 or s>0: _box(Vector3(0,y,1.39*s),1.92,0.19,0.12,OAK)
		for f in [-1,1]:
			var p := Vector3(0.94*s,0,1.32*f)
			_post(p,0.65,1.04,0.105,IRON)
			_post(p,1.69,0.11,0.116,GOLD)
		_rod(Vector3(s*0.73,0.76,-1.26),Vector3(s*0.72,0.45,-2.12),0.095,OAK)
	if _spent: return
	for i in 6:
		var p := Vector3(0.43*(1-2*(i%2)),0.86,-0.88+0.86*(i/2))
		var cloth := LINEN.darkened(0.07*(i%4))
		var h := 0.55+0.085*i
		_post(p,0,0.24,0.33,cloth,0.45)
		_post(p,0.24,h,0.45,cloth,0.37)
		_post(p,h*0.6,0.044,0.45,WINE)
		if i in [0,3]:
			_post(p,h+0.24,0.12,0.37,GOLD,0.16)
			for j in 21:
				var offset := Vector3(cos(2.4*j),0,sin(2.4*j))*sqrt(j)*0.073
				_post(p+offset,h+0.31-0.004*j,0.115,0.055,LINEN if j%3 else GOLD,0.019,5)
		else:
			_post(p,h+0.24,0.17,0.37,cloth,0.09)
			_post(p,h+0.41,0.07,0.11,DARK)
			_post(p,h+0.48,0.13,0.075,cloth,0.17)
	for i in 11:
		var a := Vector3(-0.21,1.21,0.64)
		var b := Vector3(-0.29+0.079*i,2.64+0.17*sin(i*5.),0.78+0.26*cos(i*2.))
		_rod(a,b,0.028,GOLD,-1,5)
		_rod(b,b+(b-a)*0.24,0.078,LINEN,0,6)

func _bell() -> void:
	for i in 3:
		var p := Vector3(sin(i*TAU/3),0,cos(i*TAU/3))*1.99
		_post(p,0,0.28,0.23,IRON,0.18)
		_rod(p+UP*0.18,UP*4.12,0.155,OAK,0.11)
		for h in [0.12,0.69,0.86]:
			var a := (p+UP*0.18).lerp(UP*4.12,h)
			_rod(a,a+a.direction_to(UP*4.12)*0.14,0.175,IRON)
	_post(Vector3.ZERO,3.73,0.44,0.32,IRON,0.21)
	_post(Vector3.ZERO,4.17,0.43,0.16,GOLD,0)
	_loop(UP*3.41,X*0.16,UP*0.34,0.062,GOLD)
	var base := UP*(0.0 if _spent else 1.36)
	var bronze := Color("bd7334") if not _spent else Color("685044")
	var trim := GOLD if not _spent else EDGE
	_post(base,0,0.13,0.98,bronze,0.95,24)
	_post(base,0.13,0.28,0.95,bronze,0.71,24)
	_post(base,0.41,0.93,0.71,bronze,0.49,24)
	_post(base,1.34,0.23,0.49,bronze,0.22,24)
	_post(base,1.57,0.19,0.2,trim)
	for band in [Vector2(0.04,1),Vector2(0.37,0.79),Vector2(0.51,0.71),Vector2(1.18,0.55),Vector2(1.3,0.53)]:
		_post(base,band.x,0.062,band.y,trim,-1,24)
	for i in 14:
		var dir := Vector3(cos(TAU*i/14),0,sin(TAU*i/14))
		var p := base+dir*0.627+UP*0.84
		_rod(p,base+dir*0.69+UP*0.58,0.092,trim,0,4)
		_rod(p,base+dir*0.56+UP*1.14,0.092,trim,0,4)
	if not _spent:
		_post(Vector3.ZERO,0.81,0.59,0.07,IRON)
		_post(Vector3.ZERO,0.82,0.26,0.17,GOLD,0.11)
		_post(Vector3.ZERO,0.17,0.67,0.035,LINEN)
		_loop(UP*0.19,X*0.11,UP*0.15,0.032,WINE)

func _rag(i:int,j:int) -> Vector3:
	var u := i/36.0
	var v := j/24.0
	var notch := maxf(0,1-absf(v-0.49)*3.7)*0.66+0.19*absf(sin(j*7.7))
	var tear := (0.24*sin(i*3.9)+0.13*cos(i*1.8))*pow(v,10)
	return Vector3(-0.94+u*(3.05-notch*pow(u,5)),4.45-v*2.17-0.22*u+tear,0.07*sin(u*12.))

func _standard() -> void:
	var p := -X*0.97
	for i in 3: _post(p,i*0.18,0.18,0.68-0.14*i,IRON if i!=1 else EDGE,0.58-0.14*i)
	_post(p,0.54,0.65,0.22,GOLD,0.095)
	if _spent:
		_rod(p+UP*1.19,p+UP*1.48,0.092,OAK,0)
		_rod(p+UP*0.75,Vector3(1.96,0.09,0.4),0.082,OAK)
		for i in 8: _box(Vector3(0.43+i*0.15,0.1+0.061*sin(i*2.),0.13),0.18,0.072,1.52-0.07*i,WINE)
		return
	_post(p,1.19,3.59,0.083,OAK)
	for y in [1.3,2.32,2.61,4.21,4.45,4.69]: _post(p,y,0.11,0.119,GOLD)
	_loop(p+UP*4.97,X*0.24,UP*0.26,0.032,GOLD)
	_post(p,4.76,0.29,0.08,EDGE,0.16,5)
	_post(p,5.05,0.56,0.16,GOLD,0,5)
	for i in 36:
		for j in 24:
			if (j==19 and i>28) or (j==4 and i>31) or (i==26 and j in [9,10]): continue
			_quad(_rag(i,j),_rag(i+1,j),_rag(i+1,j+1),_rag(i,j+1),Color("e20c25",0.1))

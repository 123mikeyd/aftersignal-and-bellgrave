extends Node3D
## Shoreline only. The tide, roads and world lighting belong to the caller.
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const TAR = Color("30252a")
const OAK = Color("815039")
const IRON = Color("30404a")
const SALT = Color("c6b58c")
const RED = Color("be4627")
const JADE = Color("337569")
const FIRE = Color("ffb345")
const NAMES = ["Rushfen", "Kipper Row", "Harpoon Quay", "West Dyke", "Lock Nine", "The Sounding"]
var rng := RandomNumberGenerator.new()
var frame := Basis.IDENTITY
var parts := [[],[],[],[]]
var shapes := []
var grain: Texture2D

func make(points:Array) -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = .022
	noise.fractal_octaves = 5
	var im := noise.get_image(512,512)
	im.generate_mipmaps()
	grain = ImageTexture.create_from_image(im)
	var tube := CylinderMesh.new()
	tube.height = 1
	tube.radial_segments = 10
	tube.rings = 0
	var pebble := SphereMesh.new()
	pebble.radial_segments = 8
	pebble.rings = 4
	shapes = [BoxMesh.new(),tube,pebble]
	var finish := _shader(WEATHER)
	for shape in shapes: shape.material = finish
	var vapor := QuadMesh.new()
	vapor.material = _shader(HAZE)
	shapes.append(vapor)
	for i in mini(6,points.size()):
		rng.seed = 63802+i
		var sector := Node3D.new()
		sector.name = NAMES[i]
		sector.position = Vector3(points[i].x,0,points[i].z)
		add_child(sector)
		var soil := PlaneMesh.new()
		soil.size = Vector2(66,66)
		var mud := _shader(FLATS)
		mud.set_shader_parameter("silt",[Color("887038"),Color("87432b"),Color("684639"),Color("617267"),Color("52616c"),Color("78454a")][i])
		soil.material = mud
		var land := MeshInstance3D.new()
		land.mesh = soil
		sector.add_child(land)
		var bed := StaticBody3D.new()
		var collision := CollisionShape3D.new()
		var slab := BoxShape3D.new()
		slab.size = Vector3(66,1,66)
		collision.shape = slab
		collision.position.y = -.5
		bed.add_child(collision)
		sector.add_child(bed)
		for side in 4:
			frame = Basis(Y,side*PI*.5)
			_bank(i,side)
		_flush(sector)

func _shader(source:String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial;\nuniform sampler2D grit : repeat_enable, filter_linear_mipmap;\n"+source
	m.set_shader_parameter("grit",grain)
	return m

func _part(p:Vector3,size:Vector3,c:Color,kind:=0,b:=Basis.IDENTITY) -> void:
	parts[kind].append([Transform3D(frame*b*Basis.from_scale(size),frame*p),c])

func _spar(a:Vector3,b:Vector3,w:float,c:Color,kind:=1) -> void:
	_part((a+b)*.5,Vector3(w,a.distance_to(b),w),c,kind,Basis(Quaternion(Y,a.direction_to(b))))

func _flush(sector:Node3D) -> void:
	for k in shapes.size():
		if parts[k].is_empty(): continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = shapes[k]
		mm.instance_count = parts[k].size()
		for j in mm.instance_count:
			mm.set_instance_transform(j,parts[k][j][0])
			mm.set_instance_color(j,parts[k][j][1])
		var group := MultiMeshInstance3D.new()
		group.multimesh = mm
		if k == 3:
			group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			group.extra_cull_margin = 9
		sector.add_child(group)
		parts[k].clear()

func _bank(i:int,side:int) -> void:
	# Build the north face in metres, then turn it about the sector origin.
	var a := Vector3(20,0,-41)
	var b := Vector3(-20,0,-41)
	if side%2: a.x = -20; b.x = 20
	for f in 2:
		var sign_x := 1 if f else -1
		_part(Vector3(22*sign_x,2,-39),Vector3(30,4,1),Color.WHITE,3)
		for j in 27:
			var p := Vector3(sign_x*rng.randf_range(8,38),-.65,rng.randf_range(-37,-35.1))
			_part(p,Vector3(3,1.65,2.5),JADE.darkened(rng.randf_range(.25,.65)),2)
			if i==0 or j%5==0: _rush(p,i==0)
		for j in 7:
			var foot := Vector3(sign_x*(8+j*4),-1,-33.7)
			var h := rng.randf_range(2.5,5.2)
			_spar(foot,foot+Y*h,.42,TAR)
			_part(foot+Y*(h-.32),Vector3(.47,.32,.47),RED if j else FIRE,1)
			if j<6: _spar(foot+Y*2,foot+X*sign_x*4+Y*2,.13,OAK)
		# Low wrack only, no interior obstacles or colliders.
		for j in 42:
			var q := Vector3(sign_x*rng.randf_range(6.7,31.8),.01,-32+pow(rng.randf(),3)*24)
			_part(q,Vector3(rng.randf_range(.18,1.1),rng.randf_range(.03,.21),.18),[OAK,IRON,SALT,JADE][j%4],2,Basis(Y,rng.randf_range(-1,1)))
	match i:
		0:
			_house(a,3.1,JADE,false)
			_rig(b,8,true)
			for j in 22: _rush(b+Vector3(rng.randf_range(-10,10),-.8,rng.randf_range(-5,5)),true)
		1:
			_house(a,6+side%3,RED,true)
			_house(b,4.2+side,JADE,true)
		2:
			_rig(a,15+side,false)
			_ship(b)
		3:
			_wall(a); _wall(b)
			_mill(a)
			_house(b+Y*4,4.2,RED,false)
		4:
			_wall(a); _wall(b)
			_lock(a,19+side*2); _lock(b,12+side)
		5:
			_bones(a,1.0); _bones(b,.68+side*.065)

func _rush(base:Vector3,tall:bool) -> void:
	for j in 12:
		var p := base+Vector3(rng.randf_range(-.85,.85),0,rng.randf_range(-.55,.55))
		var tip := p+Vector3(rng.randf_range(-.37,.85),rng.randf_range(1.3,4.6 if tall else 2.2),.3)
		_spar(p,tip,.09,[Color("b89539"),Color("828330"),JADE][j%3],0)
		if j%4==0: _part(tip,Vector3(.2,.8,.2),Color("934018"),2)

func _pier(p:Vector3) -> void:
	for i in 24:
		_part(p+Vector3(i*.61-7,2.4,0),Vector3(.59,.36,11),OAK.darkened(rng.randf()*.35))
	for x in [-6,-2,2,6]:
		for z in [-5,5]:
			var t := p+Vector3(x,0,z)
			_spar(t-Y*3,t+Y*3,.55,TAR)
			_spar(t,t+Y*2.35-X*signf(x)*2,.28,OAK,0)

func _house(p:Vector3,h:float,c:Color,smoker:bool) -> void:
	_pier(p)
	var roof := p+Y*(2.6+h)
	_part(roof-Y*h*.5,Vector3(10,h,8),c)
	for k in 21:
		var x := (k-10)*.5
		var rise := (5-absf(x))*.78
		_part(roof+Vector3(x,(rise-h)*.5,4),Vector3(.47,h+rise,.19),c.darkened(rng.randf()*.34))
	for s in [-1,1]:
		var slope := Basis(Z,-s*.66)
		for j in 15:
			_part(roof+Vector3(3*s,1.58,(j-7)*.68),Vector3(7.7,.31,.67),IRON.lightened(rng.randf()*.13),0,slope)
		var window := roof+Vector3(s*3,-1.8,4.18)
		_part(window,Vector3(2,2,.16),TAR)
		for r in [-1,1]:
			_part(window+X*r*.39,Vector3(.64,1.55,.21),FIRE)
		_part(window+Z*.14,Vector3(2,.14,.13),TAR)
		_spar(roof+Vector3(5*s,-h,4.15),roof+Vector3(5*s,0,4.15),.31,TAR,0)
	_part(p+Vector3(0,4.05,4.18),Vector3(1.8,2.95,.27),TAR)
	_part(roof+Vector3(0,1.5,4.25),Vector3(1.2,1.2,.3),FIRE,1,Basis(X,PI/2))
	if smoker:
		var stack := roof+Vector3(3,0,-1)
		_part(stack+Y*12,Vector3(7,9,1),TAR,3)
		_spar(stack,stack+Y*8,1.65,TAR)
		for j in 4: _part(stack+Y*(3.2+j*1.5),Vector3(1.9,.35,1.9),RED,1)
		for j in 9:
			var fish := p+Vector3(-5+j*.46,3.95,5.32)
			_spar(fish-Y,fish+Y*1.5,.035,SALT)
			_part(fish,Vector3(.36,1.24,.28),SALT if j%2 else RED,2)
		_spar(p+Vector3(-5.5,5.45,5.32),p+Vector3(-1,5.45,5.32),.17,OAK)
		for x in [-5.5,-1]: _spar(p+Vector3(x,2.5,5.32),p+Vector3(x,5.45,5.32),.14,TAR)

func _rig(p:Vector3,h:float,net:bool) -> void:
	_pier(p)
	var top := p+Y*h
	for s in [-1,1]:
		_spar(p+X*s*4+Y*2.5,top, .69,OAK,0)
		_spar(top,p+Z*s*5+Y*2.5,.12,TAR)
	var hook := top+Vector3(8,-1,3)
	_spar(top-X*6-Y*4,hook,.46,RED,0)
	_spar(top+Y*3,hook,.11,SALT)
	_spar(top-Y*3,top+Y*3,.52,TAR)
	_spar(hook,hook-Y*(h-5),.12,TAR)
	_part(hook-Y*(h-5),Vector3(.72,1,.72),FIRE,2)
	if net:
		for j in 12:
			var t := p+Vector3(j*.8-5,3,4.8)
			_spar(t,t+X*2+Y*3,.055,SALT)
			_spar(t+X*2,t+Y*3,.055,SALT)
		_spar(p+Vector3(-5,6,4.8),p+Vector3(6,6,4.8),.17,OAK)

func _ship(p:Vector3) -> void:
	for j in 23:
		var t := (j-11)/11.0
		var q := p+Vector3(t*11,t*t*2,0)
		var width := 7-6*pow(absf(t),2.4)
		_part(q,Vector3(.99,4,width),TAR)
		_part(q+Y*1.58,Vector3(1,.31,width+.2),RED)
		_part(q+Y*2,Vector3(1,.2,width),OAK)
	_spar(p,p+Y*19,.55,OAK)
	_spar(p-X*7+Y*14,p+X*7+Y*14,.35,TAR)
	for s in [-1,1]: _spar(p+Y*18,p+X*10*s+Y*3,.095,SALT)
	for j in 11:
		_part(p+Vector3(j-5,11+.8*sin(j*.5),.42),Vector3(.99,6,.28),RED if j%4==0 else SALT)
	_part(p+X*6+Y*4,Vector3(4,3,4),JADE)

func _wall(p:Vector3) -> void:
	_part(p+Y,Vector3(26,10,8),IRON)
	for j in 9:
		var q := p+Vector3((j-4)*3,3,4)
		_part(q,Vector3(.8,7,1.4),JADE)
		_part(q+Y*3.3,Vector3(2.98,.55,1.8),SALT)
		_part(q+Y*2+Z*.75,Vector3(.28,.52,.2),FIRE)

func _mill(p:Vector3) -> void:
	for j in 10:
		var d := 8-j*.44
		_part(p+Y*(6+j*1.24),Vector3(d,2,d),SALT if j%4 else RED,1)
	_part(p+Y*19,Vector3(6,5,6),IRON,2)
	var hub := p+Vector3(0,16,5)
	_spar(hub-Z*4,hub+Z,1.26,TAR)
	for j in 4:
		var b := Basis(Z,.54+j*PI/2)
		_spar(hub,hub+b.y*10,.38,OAK,0)
		for r in 8:
			_part(hub+b.y*(2.55+r)+b.x,Vector3(2,.91,.2),SALT if r<6 else RED,0,b)
		_spar(hub+b.x*2+b.y*2,hub+b.x*2+b.y*10,.16,TAR)

func _lock(p:Vector3,h:float) -> void:
	for s in [-1,1]:
		var t: Vector3 = p+X*5*s
		_part(t+Y*h*.5,Vector3(3,h,6),IRON)
		for j in 5: _part(t+Y*(h-j*2),Vector3(3.5,.46,6.5),JADE)
		_spar(t+Z*3+Y*5,t+Z*3+Y*h,.75,RED)
	for j in 9: _part(p+Y*(6+j*.94),Vector3(8,.88,1),OAK)
	_part(p+Y*h,Vector3(15,2,7),TAR)
	_part(p+Y*(h+2),Vector3(9,2,5),FIRE)
	_part(p+Y*(h+3.4),Vector3(13,.86,7),JADE)
	for j in 7: _part(p+Vector3(j*1.5-4.5,h+2,2.55),Vector3(.3,2,.3),IRON)
	var axle := p+Vector3(0,h-1,4)
	for j in 20:
		var b := Basis(Z,j*TAU/20)
		_part(axle+b.y*3.35,Vector3(1.1,.49,.62),RED,0,b)
		if j%4==0: _spar(axle,axle+b.y*3.4,.26,IRON)
	_spar(axle-Z*4,axle+Z,1.25,JADE)

func _bones(p:Vector3,k:float) -> void:
	for j in 14:
		var root := p+Vector3((j-7)*1.35,.55,0)
		var size := k*(.44+.6*sin(j*.24))
		_part(root,Vector3(1.5,2,2)*size,SALT,2)
		for s in [-1,1]:
			var last := root
			for r in 7:
				var t := (r+1)*.41
				var tip := root+Vector3(-t,5*(1-cos(t)),s*5.6*sin(t))*size
				_spar(last,tip,(.96-r*.108)*size,SALT.lerp(OAK,r*.051))
				last = tip
	var skull := p+X*9+Y*2
	_part(skull,Vector3(6,5,8)*k,SALT,2)
	for s in [-1,1]:
		_part(skull+Z*3.36*s*k,Vector3(2,2,1.5)*k,TAR,2)
		_spar(skull+Z*s*2,skull+X*4-Y*2,1.13,SALT)

const HAZE = """
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
varying float phase;
void vertex(){
 phase=MODEL_MATRIX[3].x*.73+MODEL_MATRIX[3].z;
 vec3 v=VERTEX;
 v.x*=length(MODEL_MATRIX[0].xyz);
 v.y*=length(MODEL_MATRIX[1].xyz);
 v.x+=sin(phase+TIME*.42)*1.4;
 if(COLOR.r<.5) v.x+=3.0*(1.-UV.y);
 VERTEX=(inverse(MODELVIEW_MATRIX)*vec4((MODELVIEW_MATRIX*vec4(0.,0.,0.,1.)).xyz+v,1.)).xyz;
}
void fragment(){
 bool smoke=COLOR.r<.5;
 vec2 drift=smoke?vec2(-.036,.082):vec2(-.028,.003);
 float n=texture(grit,UV*.57+drift*TIME+phase).r;
 float r=length((UV-.5)*2.);
 ALPHA=(1.-smoothstep(.08,1.,r))*smoothstep(.19,.76,n)*(smoke?.82:.32);
 ALBEDO=smoke?vec3(.09,.075,.08):vec3(.61,.78,.72);
}
"""
const WEATHER = """
varying vec3 pos;
void vertex(){ pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
 vec2 uv=vec2(pos.x+pos.z*.79,pos.y*.42+pos.z*.15);
 float n=texture(grit,uv*.09).r;
 float dust=texture(grit,uv*.83).r;
 vec3 c=COLOR.rgb;
 float lamp=step(.96,c.r)*step(.55,c.g);
 vec3 base=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
 ALBEDO=mix(vec3(.035,.12,.095),base*(.38+n*.84+dust*.44),smoothstep(-.6,1.4,pos.y+n*1.8-1.));
 EMISSION=lamp*vec3(1.45,.39,.056);
 ROUGHNESS=.24+n*.5;
}
"""
const FLATS = """
uniform vec3 silt : source_color;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
void fragment(){
 float a=texture(grit,p*.029).r;
 float b=texture(grit,p*vec2(.086,.18)).r;
 float grit_n=texture(grit,p*.79).r;
 float muck=.53*a+.32*b+.15*grit_n;
 float wet=1.-smoothstep(.409,.454,muck);
 float path=1.-smoothstep(2.,3.6,min(abs(p.x),abs(p.y))+b*1.8);
 vec2 pl=abs(fract(vec2(max(abs(p.x),abs(p.y))*1.75,min(abs(p.x),abs(p.y))*.47))-.5);
 float gap=smoothstep(.435,.5,max(pl.x,pl.y));
 vec3 moss=OUTPUT_IS_SRGB?vec3(.39,.46,.17):vec3(.127,.18,.025);
 vec3 pool=OUTPUT_IS_SRGB?vec3(.11,.29,.31):vec3(.01,.068,.08);
 vec3 dirt=mix(silt,moss,smoothstep(.52,.7,muck))*(.22+b*.78+grit_n*.56);
 dirt=mix(dirt,silt*(.58+grit_n*.82-gap*.54),path);
 ALBEDO=mix(dirt*.68,pool*(.45+b),wet*(1.-path*.57));
 ROUGHNESS=mix(.68,.085,wet);
 SPECULAR=.65;
 vec2 slope=vec2(texture(grit,p*.28).r,texture(grit,p.yx*.28).r)-vec2(.5);
 NORMAL_MAP=vec3(.5+slope*.29+vec2(grit_n-.5,b-.5)*.14,1.);
}
"""

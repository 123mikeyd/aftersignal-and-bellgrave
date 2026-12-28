extends Node3D

# Each wing is drawn facing +Z, then quarter-turned around the court.
const INK = Color("120f20")
const SLATE = Color("344354")
const JADE = Color("397079")
const GILT = Color("c68c61")
const LIP = Color("962747")
const BONE = Color("f2dec0")
const TINT = [Color("74ffd9"),Color("ffac4e"),Color("ff325f"),Color("f5d2a1"),Color("57cbff"),Color("e29aff")]
enum {BLOCK, BEAD, SPIRE, SHAFT, ORB}
var _parts: Array = []
var _forms: Array[Mesh] = []
var _frame: Transform3D
var _dye: Color
var _rng := RandomNumberGenerator.new()

const ETCH = """
shader_type spatial;
render_mode specular_disabled;
uniform bool pavement = false;
uniform vec3 enamel : source_color;
varying vec3 pos;
varying vec4 dye;
void vertex(){
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 dye=INSTANCE_CUSTOM;
}
float hash21(vec2 v){
 vec3 q=fract(v.xyx*vec3(.1031,.1030,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float wash(vec2 p){
 vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+1.),f.x),f.y);
}
float stroke(float d,float w){
 return 1.-smoothstep(w,w+max(.005,fwidth(d)),abs(d));
}
void fragment(){
 vec2 p=pos.xz+pos.y*vec2(.49,.91);
 float grain=wash(p*.57)*.55+wash(p*3.8)*.3+wash(p*19.)*.15;
 float cut=sin((p.x+p.y*.65)*65.+grain*8.);
 float hatch=mix(1.,.53,step(.38,cut)*(1.-smoothstep(.035,.13,length(fwidth(p)))));
 float value=(.29+grain*1.2)*hatch;
 float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
 if(pavement){
  vec2 u=(UV-.5)*66.;
  float r=length(u), a=atan(u.y,u.x+.00001);
  float wave=grain-.5;
  vec2 tile=vec2(r*.56,a*floor(r*.56+1.)*6./6.2831853);
  tile+=wave*.07;
  vec2 joint=abs(fract(tile)-.5);
  float grout=smoothstep(.44,.49,max(joint.x,joint.y));
  float petal=abs(cos(a*6.));
  float filigree=stroke(r-4.-6.*petal,.052)+stroke(r-10.7,.08)+stroke(r-11.2,.026);
  filigree+=stroke(r-24.-2.*cos(24.*a),.056)+stroke(r-26.6,.13)+stroke(r-27.1,.04);
  filigree+=stroke(abs(min(abs(u.x),abs(u.y))-4.3)-.16,.036)*smoothstep(11.,13.,r);
  float vein=stroke(wave+.06*sin(2.*p.x+p.y),.009);
  vec3 stone=mix(vec3(.025,.042,.067),enamel*.15,grain*.68);
  stone*= (.72+.45*hash21(floor(tile)))*(1.-.84*grout);
  ALBEDO=(stone+filigree*vec3(.34,.22,.14)+vein*.034)*value;
  EMISSION=(filigree*.104+vein*.016)*enamel*value+stone*.13;
  float flute=stroke(sin(a*48.+sin(r*1.8)*.84),.075)*smoothstep(11.4,12.,r)*(1.-smoothstep(22.,23.,r));
  float rune=stroke(abs(fract(a*24./6.2831853)-.5)+abs(r-14.)*.31-.38,.024);
  ALBEDO*=1.-.78*flute;
  EMISSION+=vec3(.22,.096,.038)*(rune+.21*flute)*value;
  vec2 edge=vec2(min(abs(u.x),abs(u.y)),max(abs(u.x),abs(u.y)));
  vec2 delta=(edge-vec2(8.,30.))*vec2(.48,.15);
  EMISSION+=vec3(.25,.071,.016)*exp(-dot(delta,delta))*grain*(1.-grout);
  ROUGHNESS=.86;
  SPECULAR=0.;
 }else{
  vec3 nacre=mix(dye.rgb,dye.rgb*vec3(.58,1.27,1.4),rim);
  ALBEDO=nacre*value*(1.-smoothstep(.78,.94,rim));
  float channel=stroke(sin(p.x*4.+sin(pos.y*1.7)*1.6),.14);
  ALBEDO*=mix(.52,.93,grain)*(1.-.54*channel);
  ROUGHNESS=.74+grain*.23;
  SPECULAR=.035;
  EMISSION=nacre*(.09*value+dye.a*(.72+.24*sin(TIME*1.8+pos.y*.34)+.58*rim));
 }
}
"""

func make(points: Array) -> void:
	_rng.seed = 8612
	var shader := Shader.new()
	shader.code = ETCH
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var cube := BoxMesh.new()
	var small := SphereMesh.new()
	small.radial_segments = 10
	small.rings = 5
	var thorn := CylinderMesh.new()
	thorn.height = 1
	thorn.top_radius = 0
	thorn.radial_segments = 8
	thorn.rings = 0
	var post := thorn.duplicate() as CylinderMesh
	post.top_radius = .5
	var moon := SphereMesh.new()
	moon.radial_segments = 40
	moon.rings = 22
	_forms = [cube,small,thorn,post,moon]
	var leviathan := _carapace()
	var aura := ShaderMaterial.new()
	aura.shader = Shader.new()
	aura.shader.code = HALO
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(66,66)
	var slab := BoxShape3D.new()
	slab.size = Vector3(66,1,66)
	for i in mini(points.size(),6):
		var court := StaticBody3D.new()
		court.name = ["Nacre","Lures","Choir","Stalls","Regalia","BlackPearl"][i]
		court.position = points[i]
		add_child(court)
		var hit := CollisionShape3D.new()
		hit.shape = slab
		hit.position.y = -.5
		court.add_child(hit)
		_dye = TINT[i]
		var paving := mat.duplicate() as ShaderMaterial
		paving.set_shader_parameter("pavement",true)
		paving.set_shader_parameter("enamel",_dye)
		var stone := MeshInstance3D.new()
		stone.mesh = floor_mesh
		stone.material_override = paving
		stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		court.add_child(stone)
		_parts = [[],[],[],[],[]]
		for face in 4:
			var turn := Basis(Vector3.UP,face*PI*.5)
			_frame = Transform3D(turn,turn*Vector3(0,0,-32))
			_arcade(court,aura,i,face)
			_frame = Transform3D(turn,turn*Vector3(41,0,-41))
			_belfry(i,face)
			for side in [-1,1]:
				_frame = Transform3D(turn,turn*Vector3(side*20,0,-41))
				_wing(i,face,side)
				if _guarded(i,face,side):
					_frame = Transform3D(turn,turn*Vector3(side*19,8.4,-39))
					_guardian(court,leviathan,side,i)
		_flush(court,mat)
	_parts.clear()
	_forms.clear()

func _flush(parent: Node3D, mat: Material) -> void:
	for k in _parts.size():
		var items: Array = _parts[k]
		if items.is_empty(): continue
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = _forms[k]
		batch.instance_count = items.size()
		for j in items.size():
			batch.set_instance_transform(j,items[j][0])
			batch.set_instance_custom_data(j,items[j][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.material_override = mat
		node.visibility_range_end = 165
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)

func _put(k:int, p:Vector3, size:Vector3, tint:Color, glow:=0., roll:=0.) -> void:
	var b := Basis(Vector3.BACK,roll).scaled_local(size)
	var pigment := tint.srgb_to_linear()
	pigment.a = glow
	_parts[k].append([_frame*Transform3D(b,p),pigment])

func _rod(a:Vector3,b:Vector3,w:float,c:Color,g:=0.,tip:=false) -> void:
	var d := b-a
	_put(SPIRE if tip else SHAFT,(a+b)*.5,Vector3(w,d.length()+.05,w),c,g,atan2(-d.x,d.y))

func _belfry(i:int, face:int) -> void:
	var h := 21.+4.*sin(i+face*1.7)+i*1.5
	_put(SHAFT,Vector3.UP*(h*.5-2),Vector3(12,h+4,12),INK)
	for j in 14:
		var a := j*TAU/14.
		var p := Vector3(sin(a),0,cos(a))*5.9
		var y := h+cos(j*PI)*3.
		_put(SHAFT,p+Vector3.UP*y*.5,Vector3(1.8,y,1.8),SLATE)
		_put(SPIRE,p+Vector3.UP*(y+6),Vector3(1.9,12,1.9),JADE)
		_put(BEAD,p*1.15+Vector3.UP*(h-5),Vector3(.48,5,.48),_dye,.8)
	for y in [3.,h-9.,h-8.,h-1.]:
		_put(SHAFT,Vector3.UP*y,Vector3(14,.46,14),GILT)
	_put(SPIRE,Vector3.UP*(h+7),Vector3(10,23,10),INK)

func _guarded(i:int,face:int,side:int) -> bool:
	return i==5 or (side==-1 and (face==0 or (i>=2 and face==2)))

func _wing(i:int, face:int, side:int) -> void:
	var h := _rng.randf_range(10,19)
	_put(BLOCK,Vector3(0,-1,0),Vector3(27,5,15),INK)
	_put(BLOCK,Vector3(0,1.55,0),Vector3(27,.35,15),JADE)
	for j in range(-6,7):
		var x := j*2.
		var y := h*(.65+.36*cos(x*.24))+_rng.randf_range(0,4)
		_put(SHAFT,Vector3(x,y*.5,-5),Vector3(2.6,y,3),SLATE)
		_put(SPIRE,Vector3(x,y+3,-5),Vector3(2.6,6,3),INK)
		_put(BLOCK,Vector3(x,y*.55,-3.46),Vector3(.14,y*.65,.24),_dye,.5)
		_put(SPIRE,Vector3(x,2.6,6),Vector3(.65,2.7,1),GILT)
	for s in [-1,1]:
		var pole := Vector3(11*s,0,2)
		_put(SHAFT,pole+Vector3.UP*h*.5,Vector3(2.8,h,3),SLATE)
		for y in [2.,3.,h-1.,h]:
			_put(SHAFT,pole+Vector3.UP*y,Vector3(3.7,.42,3.7),GILT)
		_put(SPIRE,pole+Vector3.UP*(h+4),Vector3(3.4,8,3.4),JADE)
		_put(BEAD,pole+Vector3(0,h-2.5,1.5),Vector3(.74,1.8,.74),_dye,1.3)
		for j in 9:
			var a := Vector3(s*(9+_rng.randf_range(-1.8,1.8)),1.5,5)
			var b := a+Vector3(_rng.randf_range(-2,2),_rng.randf_range(1,5),0)
			_rod(a,b,.43,JADE,0,true)
			_put(BEAD,b,Vector3.ONE*.26,_dye,.86)
	# Satellite wings carry smaller variations of the principal relic.
	if _guarded(i,face,side): return
	var scale_factor := 1. if face==0 and side==1 else _rng.randf_range(.7,.94)
	_frame = _frame.translated_local(Vector3.UP*1.6).scaled_local(Vector3(scale_factor,scale_factor,1))
	match i:
		0: _garden()
		1: _lures()
		2: _choir()
		3: _theatre()
		4: _throne(face==0 and side==1)

func _garden() -> void:
	for j in range(-9,10):
		var a := j*.137
		var ray := Vector3(sin(a),cos(a),0)
		var length := 8.+4.*cos(a)+.46*cos(a*23.)
		_put(BEAD,ray*length*.5,Vector3(2.1,length,1.3),BONE if j%2 else JADE,.17,-a)
		_put(BEAD,ray*length+Vector3.BACK,Vector3.ONE*.57,_dye,1.)
	for j in range(-4,5):
		var x := j*2.
		var p := Vector3(x,1.3+4.*exp(-x*x*.1),3)
		var r := 1.2 if j else 4.8
		_put(ORB if j==0 else BEAD,p,Vector3.ONE*r,Color("ffcfeb"),.48)
		for s in [-1,1]:
			_put(BEAD,p+Vector3(.55*s,-1,1),Vector3(.7,3,.68),JADE,.05,-s*.7)

func _lures() -> void:
	for j in range(-2,3):
		var h := 18.-absi(j)*4.+_rng.randf_range(-1,1)
		var x := 4.2*j
		var prev := Vector3(x-1.8,0,1)
		for k in 15:
			var a := PI*k/14.
			var p := Vector3(x-1.8*cos(a),h-4.+sin(a)*4.,1)
			_rod(prev,p,.67-k*.028,JADE)
			if k%3==0: _rod(p,p+Vector3(-.8,1,0),.35,GILT,0,true)
			prev = p
		var bulb := prev-Vector3.UP*2.3
		_rod(prev,bulb,.14,GILT)
		_put(BEAD,bulb,Vector3(2.3,3.4,2.3),_dye,2.8)
		for s in [-1,1]:
			_put(BEAD,bulb+Vector3(s,0,.6),Vector3(.38,3.3,.5),INK)
		for k in 3:
			var p := bulb+Vector3((k-1)*.53,-1,0)
			_rod(p,p+Vector3(.37,-_rng.randf_range(1,3),0),.12,GILT,.25,true)

func _choir() -> void:
	for s in [-1,1]:
		for k in 3:
			var heel := Vector3(s*(8.+k),11,0)
			_rod(Vector3(heel.x,0,0),heel,.83,JADE)
			_rod(heel,Vector3(0,20+k,0),.74,GILT)
	_mouth(Vector3(0,8,1),7.,6.)
	for s in [-1,1]: _mouth(Vector3(5*s,15,1),2.24,2.7)

func _mouth(p:Vector3,w:float,h:float) -> void:
	_put(ORB,p,Vector3(w*2.3,h*2.32,3),LIP,.17)
	_put(ORB,p+Vector3.BACK,Vector3(w*2,h*2,2.2),INK)
	_put(BEAD,p+Vector3.BACK*2.2,Vector3(w*.57,h*.44,.66),_dye,1.)
	_put(BEAD,p+Vector3.BACK*2.5,Vector3(w*.11,h*.41,.3),INK)
	for j in 32:
		var a := j*TAU/32.
		var d := Vector3(w*cos(a),h*sin(a),0)
		var q := p+Vector3.BACK*2.1
		_rod(q+d,q+d*_rng.randf_range(.38,.78),w*.127,BONE,.16,true)

func _theatre() -> void:
	for row in 4:
		for j in range(-7,8):
			var a := j*.19
			var y := row*3.+1.25+2.*(1.-cos(a))
			var p := Vector3(j*1.38,y,4.9-row*2.+1.-cos(a))
			_put(BLOCK,p-Vector3.UP*1.55,Vector3(1.45,3.,2.1),LIP)
			_put(BLOCK,p,Vector3(1.46,.21,2.3),GILT,.26)
			_put(SPIRE,p+Vector3.UP*1.55,Vector3(1.26,3.9+row*.6,1.36),BONE,.12,-a*.31)
	for j in range(-10,11):
		var y := 15.+4.*absf(sin(j*.29))
		_put(BEAD,Vector3(j,y+2,1),Vector3(1.6,7,2),LIP if j%2 else INK,.1)
		_put(SPIRE,Vector3(j,y-2,1),Vector3(.88,4,1),BONE,.15,PI)

func _throne(royal:bool) -> void:
	if not royal:
		for j in range(-4,5):
			var h := 12.-absi(j)*1.85
			_put(SPIRE,Vector3(j*2,h*.5,0),Vector3(2,h,2),JADE,.14,-j*.066)
			_put(BEAD,Vector3(j*2,h*.58,1),Vector3(.58,.93,.46),_dye,.94)
		return
	for j in 5:
		_put(BLOCK,Vector3(0,j*.57,-j*.4),Vector3(19-j*2,.61,15-j*.8),SLATE)
	for j in range(-8,9):
		var d := Vector3(sin(j*.093),cos(j*.093),0)
		_rod(Vector3(0,4,-2),Vector3(0,4,-2)+d*(16.+3.*cos(j*PI)),1.34,GILT,.16,true)
	_put(BLOCK,Vector3(0,10,-.9),Vector3(8,15,2),INK)
	_put(BEAD,Vector3(0,11,.1),Vector3(7.4,13,1.55),JADE)
	_put(BLOCK,Vector3(0,4,2),Vector3(9,2.6,6),LIP)
	for s in [-1,1]:
		_put(BLOCK,Vector3(4.4*s,5,2),Vector3(1.6,5,7),GILT)
		_put(ORB,Vector3(4.4*s,8,4.8),Vector3.ONE*2.2,_dye,1.)
	for j in range(-2,3):
		_put(SPIRE,Vector3(j*1.04,13,1.3),Vector3(1.3,4.-abs(j),1),GILT,.42,-j*.25)

const HALO = """
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, fog_disabled, cull_disabled;
void vertex(){MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);}
void fragment(){
 float r=length(UV-.5)*2.;
 ALBEDO=vec3(1.,.34,.085);
 ALPHA=(.4*exp(-6.*r)+.07*exp(-3.*r))*(1.-smoothstep(.68,1.,r))*(.94+.06*sin(TIME*3.));
}
"""

func _arcade(court:Node3D,aura:Material,i:int,face:int) -> void:
	var iron := Color("263038")
	var brass := Color("946140")
	var veil := FogVolume.new()
	veil.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	veil.size = Vector3(67,25,24)
	veil.transform = _frame.translated_local(Vector3(0,6,-4))
	var haze := FogMaterial.new()
	haze.density = .042
	haze.albedo = Color("10404a")
	haze.emission = Color("08202c")
	haze.edge_fade = 1.4
	veil.material = haze
	court.add_child(veil)
	var drift := FogVolume.new()
	drift.shape = veil.shape
	drift.size = Vector3(62,4,26)
	drift.transform = _frame.translated_local(Vector3(0,.3,7))
	var silt := FogMaterial.new()
	silt.density=.065
	silt.albedo=Color("164054")
	silt.emission=Color("143943")
	silt.edge_fade=1.5
	drift.material=silt
	court.add_child(drift)
	# Suspended pearl and chased iron bezel above the crossing.
	var seal := Vector3(0,11.6,.5)
	_put(ORB,seal,Vector3.ONE*3.7,INK)
	for k in 36:
		var a := k*TAU/36.
		var d := Vector3(cos(a),sin(a),0)
		var next := Vector3(cos(a+TAU/36.),sin(a+TAU/36.),0)
		_rod(seal+d*2.04,seal+next*2.04,.21,brass,.34)
		_rod(seal+d*2.12,seal+d*(3.32 if k%3==0 else 2.57),.26,brass,.19,true)
		_put(BEAD,seal+d*1.69+Vector3.BACK*.8,Vector3.ONE*.13,_dye,.88)
	for s in [-1,1]:
		var foot := Vector3(8*s,0,0)
		_put(SHAFT,foot+Vector3.UP*5,Vector3(2.2,10,2.2),INK)
		for k in 10:
			var a := k*TAU/10.
			_put(SHAFT,foot+Vector3(sin(a),5,cos(a)),Vector3(.47,10,.47),iron)
		for y in [.3,.9,2.,6.7,7.,9.]:
			_put(SHAFT,foot+Vector3.UP*y,Vector3(2.94,.4,2.94),iron)
			_put(SHAFT,foot+Vector3.UP*(y+.22),Vector3(3,.085,3),brass,.14)
		var prev := foot+Vector3.UP*7
		for k in range(1,17):
			var a := k*PI/32.
			var p := Vector3(8*s*cos(a),7+6*sin(a)+3*pow(1.-cos(a),3.),0)
			_rod(prev,p,1.6,iron)
			_rod(prev+Vector3.BACK*.8,p+Vector3.BACK*.8,.16,brass,.18)
			_put(BEAD,p+Vector3.BACK*.84,Vector3(.28,.47,.23),brass,.23,a*s)
			if k%2==0: _put(SPIRE,p+Vector3.UP,Vector3(.7,3,.68),iron)
			prev=p
		# Caged lamps project toward the court; the bridge stays clear.
		var lamp := foot+Vector3(0,4,1.8)
		_put(ORB,lamp,Vector3(.79,1.56,.79),Color("ffab53"),2.4)
		for sign_y in [-1,1]:
			_put(SPIRE,lamp+Vector3.UP*sign_y,Vector3(1.1,.99,1.1),brass,.12,PI if sign_y<0 else 0.)
			_put(SHAFT,lamp+Vector3.UP*.61*sign_y,Vector3(1,.15,1),iron)
		for k in 6:
			var a := k*TAU/6.
			_put(SHAFT,lamp+Vector3(sin(a),0,cos(a))*.42,Vector3(.064,1.32,.064),iron)
		var glow := MeshInstance3D.new()
		var card := QuadMesh.new()
		card.size=Vector2(10,10)
		glow.mesh=card
		glow.material_override=aura
		glow.position=_frame*(lamp+Vector3.BACK*.52)
		glow.visibility_range_end=112
		glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		court.add_child(glow)
		var light := OmniLight3D.new()
		light.position=glow.position
		light.light_color=Color("ff993e")
		light.light_energy=4.2
		light.omni_range=8
		light.light_specular=0
		light.distance_fade_enabled=true
		light.distance_fade_begin=55
		court.add_child(light)
		for k in 24:
			var t := k/23.
			var chain := Vector3(s*(8.+18.*t),10.+4.*t-4.8*sin(t*PI),-12. if _guarded(i,face,s) else -.4)
			_put(BEAD,chain,Vector3(1.32,.33,.32),brass,.06,s*(.22-.72*cos(t*PI)))
			if k%3==1:
				var length := 1.+.8*sin(i+face+k)
				_put(SPIRE,chain-Vector3.UP*length*.5,Vector3(.23,length,.23),brass,.15,PI)

# Concentric sections run out of the gullet, over the lips and back along the skull.
func _jaw(a:float) -> Vector3:
	var y := sin(a)
	return Vector3(5.9*cos(a)*(1.-.28*y),4.65*y+.44*cos(2.*a),0)

func _carapace() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radii := [0.,.31,.48,.59,.66,.78,.84,.95,1.,1.045,1.08,1.16,1.24,1.39,1.59,1.68,1.49,.82,0.]
	var depths := [.2,.9,1.2,2.3,2.,3.1,2.9,4.,4.55,4.66,4.29,4.43,4.,3.9,2.9,.4,-2.,-4.,-5.]
	var palette := ['06040e','14091c','270919','59132b','1b0914','58132a','320e24','611027','ac5747','744033','231526','537078','192337','394d59','1a303c','385057','202736','112031','131426']
	for j in radii.size():
		for k in 144:
			var a := k*TAU/144.
			var fold := sin(31*a+sin(9*a)+j*.47)*.13+.06*sin(53*a+j)
			var p := _jaw(a)*float(radii[j])
			p.y+=maxf(0.,j-11.)*.47
			p.z=depths[j]+fold+cos(2*a)*.33
			surface.set_color(Color(palette[j]).srgb_to_linear()*(1.+fold*2.))
			surface.add_vertex(p)
			if j>0:
				var n := j*144+k
				var m := j*144+(k+1)%144
				for index in [n-144,m-144,n,m-144,m,n]: surface.add_index(index)
	surface.generate_normals()
	var flesh := StandardMaterial3D.new()
	flesh.vertex_color_use_as_albedo=true
	flesh.cull_mode=BaseMaterial3D.CULL_DISABLED
	flesh.roughness=.63
	flesh.metallic_specular=.13
	surface.set_material(flesh)
	return surface.commit()

func _guardian(court:Node3D,mesh:ArrayMesh,side:int,i:int) -> void:
	_frame.basis = _frame.basis*Basis(Vector3.UP,-side*.29)*Basis(Vector3.BACK,side*.13)
	var skull := MeshInstance3D.new()
	skull.mesh=mesh
	skull.transform=_frame
	skull.visibility_range_end=150
	court.add_child(skull)
	for k in 79:
		var a := TAU*k/79.
		var root := _jaw(a)
		var tooth := Vector3(-root.x*.37,-root.y,0).normalized()*(.64+1.6*absf(sin(a)))*(.85+.32*cos(51*a))
		var p := root+Vector3.BACK*(4.55+.33*cos(2*a))
		_rod(p,p+tooth,.22,Color("c6ad8b"),.12,true)
		p=root*.82+Vector3.BACK*3.16
		_rod(p,p+tooth*.73,.12,Color("ac7967"),.08,true)
	for s in [-1,1]:
		var eye := Vector3(4.68*s,4.4,3.62)
		_put(ORB,eye,Vector3(3.3,2.55,2.7),INK)
		_put(ORB,eye+Vector3.BACK*1.15,Vector3(1.42,1.31,.8),Color("f07829"),1.15)
		_put(ORB,eye+Vector3.BACK*1.4,Vector3(.79,.96,.39),INK)
		_put(BEAD,eye+Vector3(-.28,.24,1.58),Vector3.ONE*.15,BONE,1.)
		for k in 4:
			_put(ORB,eye+Vector3(.24*s,.61+k*.46,1.08-.26*k),Vector3(4.4-k*.4,.69,1.4),SLATE if k%2 else Color("243541"),.04,s*.39)
		for k in 11:
			var a := k*.23-.85
			var fin := Vector3(s*7.6*cos(a),1.5+6.*sin(a),2.6)
			_rod(fin,fin+Vector3(s*(3.2+sin(k)),3.*sin(a),0),1.04,SLATE,0.,true)
			_put(BEAD,fin+Vector3.BACK*.83,Vector3(.25,.4,.25),_dye,1.1)
	var prev := Vector3(0,6,5)
	for k in 24:
		var a := k*PI/23.
		var point := Vector3(side*(1.6-1.6*cos(a)),6.+4.*sin(a),5.)
		_rod(prev,point,.37-.009*k,JADE)
		prev=point
	_put(ORB,prev,Vector3(.64,1.13,.72),TINT[i],1.85)

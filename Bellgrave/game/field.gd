extends Node3D
## The Forfeit Road — all geometry is local, static except the torn standards.
const U = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const ASH = Color("736365")
const SLATE = Color("403c49")
const IRON = Color("39323a")
const OAK = Color("513329")
const BRASS = Color("c88c49")
const STEEL = Color("b4aeb0")
var rng := RandomNumberGenerator.new()
var batch := SurfaceTool.new()
var fabric := SurfaceTool.new()
var grain: ImageTexture
var solids: ShaderMaterial

func _ready() -> void:
	rng.seed = 482971
	var noise := FastNoiseLite.new()
	noise.frequency = 0.027
	noise.fractal_octaves = 6
	var image := noise.get_seamless_image(512,512)
	image.generate_mipmaps()
	grain = ImageTexture.create_from_image(image)
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	var plane := PlaneMesh.new()
	plane.size = Vector2(160,220)
	plane.center_offset = Vector3(0,0,-65)
	ground.mesh = plane
	ground.material_override = _material(MUD)
	add_child(ground)
	solids = _material(PATINA)
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	fabric.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in [-22,-55]:
		for x in [-7,7]:
			_pillar(Vector3(x,0,z),rng.randi_range(5,10))
	var saved_state := rng.state
	for side in [-1,1]:
		_arcade(side,-22,true)
		_arcade(side,-55,false)
	_watchers_seal(Vector3(0,10.3,-22.4))
	rng.state = saved_state
	_finish(batch,solids,"Martyrs")
	_castle()
	_finish(batch,solids,"Citadel")
	for side in [-1,1]:
		_ridge(side)
		_finish(batch,solids,"Ravine")
		for section in 4:
			_wreckage(side,12.-section*32.)
			if section<3 and (side==1)==(section%2==0):
				var state := rng.state
				_engine(Vector3(side*19,0,-14-section*32),side)
				rng.state = state
			_finish(batch,solids,"Shambles")
	for section in 6:
		_scatter(10.-section*20.)
		_finish(batch,solids,"Chaff")
	_finish(fabric,_material(SILK),"Standards")

func _material(code:String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = code
	mat.set_shader_parameter("grain",grain)
	return mat

func _finish(st:SurfaceTool,mat:Material,label:String) -> void:
	var m := MeshInstance3D.new()
	m.name = label
	m.mesh = st.commit()
	m.material_override = mat
	add_child(m,true)
	st.clear()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func _r(a:float,b:float) -> float:
	return rng.randf_range(a,b)

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color) -> void:
	batch.set_color(col)
	batch.set_normal((c-a).cross(b-a).normalized())
	batch.add_vertex(a)
	batch.add_vertex(b)
	batch.add_vertex(c)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color) -> void:
	_tri(a,b,c,col)
	_tri(a,c,d,col)

# Clockwise when seen from outside; planar end caps on exposed ends.
func _rod(a:Vector3,b:Vector3,r:float,t:float,col:Color,n:int=6) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(X if absf(axis.x)<0.9 else Z).normalized()
	var v := axis.cross(u)
	var prev := u
	for j in range(1,n+1):
		var angle := TAU*j/n
		var next := u*cos(angle)+v*sin(angle)
		var p := a+r*prev
		var q := a+r*next
		var s := b+t*prev
		var w := b+t*next
		_tri(p,s,q,col)
		if t>0:
			_tri(q,s,w,col)
			_tri(b,w,s,col)
		_tri(a,p,q,col)
		prev = next

func _box(p:Vector3,size:Vector3,col:Color,rot:Basis=Basis.IDENTITY) -> void:
	var a := rot.x*size.x*0.5
	var b := rot.y*size.y*0.5
	var c := rot.z*size.z*0.5
	for k in 3:
		_quad(p+c-a-b,p+c-a+b,p+c+a+b,p+c+a-b,col)
		_quad(p-c-a-b,p-c+a-b,p-c+a+b,p-c-a+b,col)
		var tmp := a
		a = b
		b = c
		c = tmp

func _pillar(p:Vector3,count:int) -> void:
	_rod(p,p+U*.36,1.6,1.55,SLATE,12)
	_rod(p+U*.36,p+U*.68,1.54,1.24,ASH,12)
	for j in count:
		var q := p+U*(.68+j*.58)
		_rod(q,q+U*.58,1.17,1.15,ASH.darkened(_r(.04,.32)),12)
		_rod(q,q+U*.045,1.19,1.19,IRON,12)
		if j==1 or j==count-2:
			_rod(q+U*.06,q+U*.24,1.28,1.28,SLATE,12)
			_rod(q+U*.24,q+U*.29,1.26,1.25,BRASS,12)
	var crown := p+U*(.68+.58*count)
	for i in 9:
		var a := TAU*i/9
		var foot := crown+.74*Vector3(cos(a),0,sin(a))
		_rod(foot,foot+U*_r(.09,1.45),.42,_r(.05,.33),ASH.darkened(_r(.05,.38)),5)
	for i in 12:
		var radial := Z.rotated(U,(i+.5)*TAU/12)
		_rod(p+radial*1.09+U*.65,crown+radial*1.09,.125,.12,ASH,5)

const PATINA = """
shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
 vec2 uv=p.xz+vec2(.38,.81)*p.y;
 vec3 face=abs((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
 if(face.y<.85){uv=vec2(face.x>face.z?p.z:p.x,p.y);}
 float stain=texture(grain,uv*.105).r;
 float grit=texture(grain,uv*.95).r;
 ALBEDO=pow(COLOR.rgb,vec3(OUTPUT_IS_SRGB?1.:1.43))*(.34+stain*.65+grit*.62)*mix(.52,1.,smoothstep(0.,1.2,p.y));
 float seep=texture(grain,uv*vec2(.48,.043)).r;
 ALBEDO*=.65+.66*seep;
 ROUGHNESS=.94-.29*seep;
 if(COLOR.b>COLOR.r && COLOR.r>.19 && face.y<.8){
   vec2 course=uv*vec2(.88,2.15)+.041*(grit-.5);
   course.x+=.5*mod(floor(course.y),2.);
   vec2 edge=.5-abs(fract(course)-.5);
   float joint=min(edge.x*2.,edge.y);
   float block=texture(grain,floor(course)*.031).r;
   ALBEDO*=mix(.4,.72+.54*block,smoothstep(.006,.06,joint));
 }
 if(COLOR.r>.93 && COLOR.b<.24){EMISSION=vec3(2.6,.53,.065);}
}
"""
const MUD = """
shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
void fragment(){
 float field=texture(grain,p*.028).r;
 float clod=texture(grain,p*.22+field*.055).r;
 float grit=texture(grain,p*1.4).r;
 float dust=texture(grain,p*5.1).r;
 float n=.45*field+.35*clod+.2*grit;
 vec2 q=p+vec2(0.,95.);
 float radius=length(q);
 float road=abs(p.x+sin(p.y*.13)*1.35+.4*(field-.5));
 float rut=1.-smoothstep(.05,.23,abs(road-1.32)+.14*(grit-.5));
 float track=1.-smoothstep(2.,5.,road+3.*(clod-.5));
 vec3 soil=mix(vec3(.034,.021,.025),vec3(.255,.147,.087),smoothstep(.24,.8,n));
	soil=mix(soil,vec3(.068,.062,.067),smoothstep(.48,.71,field)*(.95-.65*track));
	soil*=.31+.73*grit+.61*dust+.24*track-.38*rut;
 // Broken basalt setts beneath the churned clay. Offset each course.
 vec2 stone=p*vec2(1.53,2.6)+vec2(grit,clod)*.085;
 stone.x+=.5*mod(floor(stone.y),2.);
 vec2 bevel=(.5-abs(fract(stone)-.5))*vec2(1.64,1.);
 float slab=texture(grain,floor(stone)*.068).r;
 float reveal=track*smoothstep(.42,.57,.43*slab+.33*clod+.24*field-.16*rut);
 float crown=smoothstep(.017,.105,min(bevel.x,bevel.y)+.055*(dust-.5));
 soil=mix(soil,vec3(.146,.13,.125)*(.48+.74*slab+.38*grit)*(.31+.69*crown),reveal);
 float wet=1.-smoothstep(.35,.401,n-.095*rut+.07*reveal*crown);
 float blood=smoothstep(.64,.75,texture(grain,p*vec2(.091,.045)+.32).r+.18*(grit-.5));
	soil=mix(soil,vec3(.135,.004,.008)*(.55+grit),blood*.91);
 float rings=min(abs(radius-11.5),min(abs(radius-11.12),abs(radius-8.5)));
 float seal=1.-smoothstep(.045,.115,rings+.09*(grit-.5));
	seal=max(seal,(1.-smoothstep(.04,.105,abs(sin(atan(q.y,q.x)*16.))))*step(8.5,radius)*step(radius,11.1));
	soil=mix(soil,vec3(.38,.19,.075),seal*smoothstep(.28,.57,clod));
 float foot=abs(p.x)-7.;
 float ao=length(vec2(foot,min(abs(p.y+22.),abs(p.y+55.))));
 ALBEDO=soil*(1.-wet*.44)*mix(.35,1.,smoothstep(1.45,2.55,ao))*(1.-.6*smoothstep(12.,19.,abs(p.x)));
 ROUGHNESS=mix(.92,.22,max(wet,blood*.8));
 float h=((grit*.019+clod*.048+dust*.004)*(1.-.65*reveal)+reveal*crown*.022-rut*.036)*(1.-wet*.88);
 vec3 a=dFdx(VERTEX),b=dFdy(VERTEX);
 vec3 s=cross(b,NORMAL),t=cross(NORMAL,a);
 float det=dot(a,s);
 NORMAL=normalize(max(abs(det),.0000001)*NORMAL-sign(det)*(dFdx(h)*s+dFdy(h)*t));
}
"""

const FIRE = Color("ff8a29")
const NIGHT = Color("191622")

func _tower(p:Vector3,r:float,h:float,spire:bool) -> void:
	var top := p+U*h
	_rod(p,top,r*1.12,r,SLATE,12)
	_rod(top-U*1.8,top,r,r*1.19,ASH,12)
	_rod(top,top+U*.8,r*1.19,r*1.19,SLATE,12)
	for j in 12:
		var angle := j*TAU/12
		var radial := Z.rotated(U,angle)
		_box(top+radial*r*1.05+U*1.23,Vector3(r*.29,1.42,r*.23),ASH,Basis(U,angle))
		if j%2==0:
			_rod(p+radial*r,top+radial*r,r*.146,r*.103,SLATE,5)
			if spire:
				_rod(top+radial*r+U*1.7,top+radial*r+U*r*1.19,.15*r,0,NIGHT,5)
		elif radial.z>-.1:
			for k in range(4,int(h)-1,5):
				var center := top-U*k+radial*r*(.981+.12*k/h)
				_box(center,Vector3(.48,2.25,.4),FIRE if rng.randf()<.48 else NIGHT,Basis(U,angle))
	if spire:
		var tip := top+U*r*3.9
		_rod(top+U*.76,tip,r,0,NIGHT,12)
		_rod(tip-U*1.7,tip+U*2.6,.19,.04,BRASS)
		_tri(tip+U*2.55,tip+U*.55,tip+X*r*1.7+U*.56,Color("9d0d25"))

func _wall(p:Vector3,w:float,h:float) -> void:
	_box(p+U*(h*.5),Vector3(w,h,4),SLATE)
	_box(p+U*(h-.9),Vector3(w,1,5),ASH)
	for i in int(w/2.):
		var q := p+X*(1.+2.*i-w*.5)
		_box(q+U*(h+.52),Vector3(1.18,1.32,4.6),SLATE)
		if i%3==0:
			_box(q+U*(h*.5-.8)+Z*2,Vector3(1.24,h-1,2),SLATE)
		else:
			_box(q+U*(h-3.35)+Z*2,Vector3(.38,1.6,.16),NIGHT)

func _castle() -> void:
	for side in [-1,1]:
		for i in 28:
			var foot := Vector3(side*(32+i*6),-8,_r(-289,-207))
			var peak := foot+U*_r(25,72)+X*_r(-23,23)
			var width := _r(23,52)
			var crag := _r(.3,3.1)
			var shoulder: Vector3 = foot.lerp(peak,.64)+X*side*5
			_rod(foot,shoulder,width,width*.46,SLATE,7)
			_rod(shoulder,peak,width*.46,crag,SLATE,7)
			_rod(foot+Z*9,peak-U*9+Z*4-X*8,width*.69,crag,IRON,5)
		for i in 36:
			var rock := Vector3(side*(16+i*2.8),-4,_r(-160,-141))
			_rod(rock,rock+U*_r(13,23),_r(7,14),_r(3,7),IRON,7)
		_wall(Vector3(side*60,12,-151),102,15)
		for i in 5:
			_tower(Vector3(side*(20+20*i),9,-149),5,_r(22,30),i%2==0)
		for i in 8:
			_tower(Vector3(side*_r(10,61),12,_r(-193,-164)),_r(3,6),_r(20,40),true)
		_tower(Vector3(side*12,0,-134),5.6,24,true)
		_wall(Vector3(side*36,0,-136),48,10)
		_tower(Vector3(side*34,0,-134),5,16,false)
		_banner(Vector3(side*11,0,-127),21,5)
		_banner(Vector3(side*7,0,-115),9,3.4)
		for i in 28:
			_stake(Vector3(side*_r(3,21),0,_r(-119,-112)))
	_tower(Vector3(0,10,-185),10,43,true)
	_wall(Vector3(0,0,-136),18,18)
	# Recessed iron gate with a fan of individually cut stones and a burning seam.
	var origin := Vector3(0,0,-133.66)
	_box(origin+U*4,Vector3(10,8,.75),NIGHT)
	_rod(origin+U*8,origin+U*8+Z*.4,5,5,NIGHT,32)
	for j in 19:
		var a := PI*(j+.5)/19
		_box(origin+U*8+Vector3(cos(a),sin(a),0)*5.62,Vector3(1.29,.885,1.26),ASH.darkened(_r(.04,.3)),Basis(Z,a))
	for i in range(-9,10):
		var h := 8+sqrt(25.-i*i*.25)
		_box(origin+X*i*.5+U*h*.5+Z*.45,Vector3(.19,h,.15),IRON)
	for i in 4:
		_box(origin+U*(1+i*2.2)+Z*.56,Vector3(10,.24,.12),IRON)
	_box(origin+U*6.45+Z*.46,Vector3(.09,12.9,.14),FIRE)
	for side in [-1,1]:
		for i in 8:
			_box(origin+X*side*5.62+U*(i+.5),Vector3(1.32,.97,1.23),ASH.darkened(_r(.08,.4)))

func _ridge(side:int) -> void:
	for i in 53:
		var p := Vector3(side*_r(32,42),-3,17-i*2.75)
		var h := _r(8,17)+6*cos(i*.31)
		_rod(p,p+U*h+X*side*3,12,_r(2,7),SLATE.darkened(_r(.0,.35)),7)
		var q := Vector3(side*_r(22.4,26),-1.6,p.z)
		_rod(q,q+U*_r(2.4,5.7),6,_r(1,3),ASH.darkened(_r(.3,.63)),6)
		if i%6==0:
			_tree(Vector3(side*_r(21.4,23.4),0,p.z),_r(5,11))
	for i in 8:
		var p := Vector3(side*_r(20,23),0,7-i*17+_r(-4,4))
		var rows := rng.randi_range(5,12)
		for j in rows:
			for k in range(-3,4):
				if j>rows-abs(k)*2+_r(-1,1): continue
				_box(p+U*(.48+j*.95)+Z*(k*1.6+(j%2)*.64),Vector3(2.5,.93,1.57),ASH.darkened(_r(.1,.42)),Basis(U,_r(-.04,.04)))
		_box(p+U*(rows*.46)-X*side*1.1,Vector3(1.8,rows*.92,1.72),SLATE)
	for i in 12:
		_banner(Vector3(side*18.32,0,10-i*10.75+_r(-1.8,1.8)),_r(5,10),_r(2,3.35))

func _tree(p:Vector3,h:float) -> void:
	var top := p+U*h+X*_r(-1,1)
	_rod(p,top,h*.067,.11,IRON,7)
	for i in 9:
		var a := p.lerp(top,_r(.34,.96))
		var dir := Z.rotated(U,_r(-PI,PI))
		var b := a+dir*h*.22+U*_r(.1,1.2)
		var c := b+U*h*.21+dir*.8
		_rod(a,b,.22,.12,IRON,5)
		_rod(b,c,.14,0,IRON,5)
		_rod(b.lerp(c,.37),b+dir*1.6+U*.6,.09,0,IRON,4)

func _banner(p:Vector3,h:float,w:float) -> void:
	var top := p+U*h
	_rod(p,top,.145,.085,OAK)
	_rod(top-U*.5,top+U*.84,.22,0,BRASS,4)
	_rod(top-X*w*.6,top+X*w*.6,.09,.09,BRASS)
	for j in 14:
		for k in 6:
			var uv := Vector2((j+[0,0,1,0,1,1][k])/14.,[0.,1.,1.,0.,1.,0.][k])
			var drop := 1.52+.38*sin(uv.x*PI)-.24*absf(sin(uv.x*57.+p.z))
			var pos := top+X*w*(uv.x-.5)-U*uv.y*w*drop+Z*(.14+.12*sin(uv.x*14.))
			fabric.set_uv(uv)
			fabric.set_normal(Z)
			fabric.add_vertex(pos)

const SILK = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
void vertex(){
 float phase=VERTEX.z+VERTEX.x*2.-TIME*2.7;
 VERTEX.z+=UV.y*(.43+.28*sin(phase));
 VERTEX.x+=UV.y*.26*sin(TIME*1.6+VERTEX.z);
}
void fragment(){
 vec2 q=vec2(abs(UV.x-.5),UV.y*1.6-.63);
 float weave=texture(grain,UV*vec2(1.,2.)).r;
 if(UV.y>.69 && weave<.16+(UV.y-.69)*.9)discard;
 float crossbar=abs(q.y+.09+q.x*.42);
 float sigil=min(abs(q.x+abs(q.y)*.6-.24),min(max(crossbar-.016,q.x-.29),q.x+.042*abs(q.y)-.024));
 float gold=step(sigil,.019)*step(abs(q.y),.56)+step(abs(q.x-.448),.012);
 vec3 dye=mix(vec3(.45,.002,.019),vec3(.88,.46,.112),clamp(gold,0.,1.));
 ALBEDO=dye*(.52+.48*weave+.19*sin(UV.x*19.));
 EMISSION=ALBEDO*.11;
 ROUGHNESS=.9;
}
"""

func _stake(p:Vector3) -> void:
	var q := p+Vector3(_r(-.49,.49),_r(1.1,3.6),_r(-1.6,1.6))
	var r := _r(.076,.183)
	_rod(p,q,r,r*.83,OAK.darkened(_r(.0,.48)),5)
	_rod(q,q+(q-p).normalized()*.54,r*.83,0,Color("b68b63"),5)
	if rng.randf()<.4:
		_rod(p.lerp(q,.77),p.lerp(q,.83),r*1.08,r*1.08,IRON,6)

func _wheel(p:Vector3) -> void:
	var frame := Basis(U,_r(-1.32,1.32))*Basis(X,_r(-.9,.9))
	var center := p+U*.71
	var split := rng.randi_range(9,15)
	for i in 16:
		var d := frame*X.rotated(Z,TAU*i/16.)
		var e := frame*X.rotated(Z,TAU*(i+1)/16.)
		if i<split:
			_rod(center+d,center+e,.122,.122,OAK,5)
			_rod(center+d*1.09,center+e*1.09,.049,.049,IRON,4)
		if i%2==0:
			_rod(center,center+d*(1. if i<split else .61),.072,.049,OAK,4)
	_rod(center-frame.z*.35,center+frame.z*.35,.22,.183,IRON,8)
	_rod(center+frame.z*.35,center+frame.z*.4,.104,.104,BRASS,6)

func _sword(p:Vector3,frame:Basis) -> void:
	var guard := p+frame.y*.94
	_box(p+frame.y*.47,Vector3(.124,.94,.037),STEEL,frame)
	_box(p+frame.y*.47+frame.z*.02,Vector3(.037,.94,.009),SLATE,frame)
	_box(guard,Vector3(.57,.073,.075),BRASS,frame)
	_rod(guard,guard+frame.y*.33,.055,.045,IRON,5)
	_rod(guard+frame.y*.33,guard+frame.y*.44,.074,.065,BRASS,6)

func _wreckage(side:int,z:float) -> void:
	for i in 52:
		_stake(Vector3(side*_r(17.1,20.2),-.22,z-_r(0,32)))
	for i in 4:
		var p := Vector3(side*17.55,0,z-i*8-_r(1,4))
		_wheel(p)
		for j in 5:
			_box(p+Vector3(_r(-.48,.48),.19,_r(.4,2)),Vector3(.22,.14,_r(1,3.4)),OAK,Basis(U,_r(-.35,.35))*Basis(X,_r(-.4,.4)))
	for i in 22:
		var p := Vector3(side*_r(16.5,18.2),0,z-_r(0,32))
		_sword(p,Basis(U,_r(-.6,.6))*Basis(X,_r(-.62,.62)))
		if i%3==0:
			var q := p+U*.38+Z*.5
			var axis := (X*-side+Z*.65+U*.44).normalized()
			_rod(q,q+axis*.1,.58,.58,BRASS,12)
			_rod(q+axis*.1,q+axis*.13,.526,.526,Color("761328"),12)
			_rod(q+axis*.13,q+axis*.26,.21,.075,IRON,8)
	for i in 115:
		var q := Vector3(side*_r(16.75,19.8),-.13,z-_r(0,32))
		_rod(q,q+U*_r(.23,1.24),_r(.25,.72),_r(.13,.44),ASH.darkened(_r(.13,.65)),5)

# The broken toll vault. Keep all new masonry on existing plinths or overhead.
func _arcade(side:int,z:float,broken:bool) -> void:
	var p := Vector3(side*7,0,z)
	var spring := p+U*6.4
	for j in 4:
		var rib := Vector3(side*.74,0,.74).rotated(U,j*PI*.5)
		_rod(p+rib+U*.5,spring+rib,.29,.24,SLATE,7)
	_rod(p+U*3.5,spring,1.08,1.09,SLATE,12)
	_rod(spring-U*.65,spring,1.1,1.58,ASH,12)
	_rod(spring,spring+U*.17,1.6,1.61,IRON,12)
	var inward := -X*side
	var center := spring+inward*7
	var count := (7 if side<0 else 5) if broken else 11
	for i in count:
		var angle := (i+.5)*PI/22.
		var rot := Basis(Z,side*angle)
		var q := center+rot.x*side*7
		_box(q,Vector3(2.03,1.04,1.84),SLATE.lightened(_r(.01,.17)),rot)
		for band in [-1,1]:
			_box(q+rot.x*band*.88+Z*.92,Vector3(.29,1.+band*side*.122,.31),ASH,rot)
		if i%2==0:
			_rod(q+U*.4,q+U*_r(1.6,3.3),.39,.018,NIGHT,5)
		if i==count-2 or i==2:
			_gibbet(q+Z*.46,_r(1.2,3.1))
	# Votive ironwork and a blood-lit lancet on the road face.
	var face := p+Z*1.33+U*1.24
	_box(face,Vector3(.78,4.25,.21),NIGHT)
	for k in [-1,1]:
		_rod(face+X*k*.38,face+X*k*.38+U*4.4,.083,.052,BRASS,4)
		_rod(face+X*k*.38+U*4.4,face+U*4.98,.078,.044,BRASS,4)
	_rod(face+Z*.12+U*.46,face+Z*.12+U*4.26,.024,.058,FIRE,4)
	_rod(face+Z*.14+U*3-X*.32,face+Z*.14+U*3+X*.32,.05,.05,FIRE,4)

# A chained black sun: the slit watches the approach through the fracture.
func _watchers_seal(p:Vector3) -> void:
	_rod(p,p+Z*.21,1.82,1.82,BRASS,32)
	_rod(p+Z*.2,p+Z*.29,1.69,1.59,NIGHT,32)
	for i in 32:
		var d := X.rotated(Z,TAU*i/32.)
		_rod(p+d*1.74,p+d*(2.58 if i%4==0 else 2.13),.117,0,IRON,4)
	for k in [-1,1]:
		for j in 14:
			var t := float(j)/14.
			var link := p+Vector3(k*(1.7+t*3.85),t*(1.8*t-1.22),0)
			_rod(link,link+Vector3(k*.32,(3.6*t-1.22)/14.,0),.072 if j%2 else .115,.071,IRON,5)
		for i in 12:
			var a := PI*i/12.
			var b := PI*(i+1)/12.
			_rod(p+Vector3(cos(a)*1.32,k*.53*sin(a),.32),p+Vector3(cos(b)*1.32,k*.53*sin(b),.32),.052,.052,FIRE,4)
		_rod(p+Z*.34,p+Z*.34+U*k*.95,.18,0,FIRE,6)

func _gibbet(anchor:Vector3,drop:float) -> void:
	var cage := anchor-U*drop
	_rod(anchor,cage,.052,.052,IRON,4)
	for i in 10:
		var d := X.rotated(U,TAU*i/10.)
		var a := cage+d*.48-U*.57
		var b := cage+d*.35-U*2.07
		_rod(cage,a,.033,.033,NIGHT,4)
		_rod(a,b,.028,.028,NIGHT,4)
		_rod(b,cage-U*2.48,.038,.024,IRON,4)
	for y in [.57,1.16,2.07]:
		var r:float=.57-y*.083
		_rod(cage-U*y,cage-U*(y+.081),r,r,IRON,10)
	var skull := cage-U*.94+Z*.08
	_rod(skull-U*.15,skull+U*.17,.114,.19,Color("d4b992"),7)
	_rod(skull-U*.15,skull-U*1.12,.26,.145,Color("3e101b"),7)
	for k in [-1,1]:
		_box(skull+X*k*.078+Z*.154,Vector3(.073,.052,.06),FIRE)
		_rod(skull+X*k*.18-U*.23,skull+X*k*.28-U*.92,.064,.038,ASH,5)

# Counterweighted siege thrower, outside the playable strip.
func _engine(p:Vector3,side:int) -> void:
	var forward := Vector3(-side*.45,0,-.893)
	var axle := forward.cross(U)
	var pivot := p+U*6.8
	var arm := forward*.79+U*.613
	var head := pivot+arm*10.7
	var tail := pivot-arm*3.6
	for k in [-1,1]:
		var foot:Vector3 = p+axle*k*1.56+U*.4
		var bearing:Vector3 = pivot+axle*k*1.56
		_rod(foot-forward*4.8,foot+forward*4.8,.46,.46,OAK,4)
		for j in [-1,1]:
			var root:Vector3 = foot+forward*j*4.32
			_rod(root,bearing,.39,.31,OAK,5)
			_rod(root.lerp(bearing,.76),root.lerp(bearing,.81),.38,.38,IRON,5)
			_rod(root,root-axle*k*1.56,.29,.29,IRON,5)
		_rod(foot,bearing+U*.6,.28,.28,OAK,4)
		_rod(bearing,bearing+axle*k*.62,.45,.35,IRON,8)
		_rod(tail+axle*k*.69,tail+axle*k*.69-U*1.7,.092,.092,IRON)
		_rod(head,head-U*4.7+axle*k*.49,.039,.039,OAK,4)
	_rod(head-U*4.7,head-U*5.3,.62,.21,IRON,7)
	_rod(pivot-axle*2,pivot+axle*2,.34,.34,IRON,8)
	_rod(tail,head,.5,.16,OAK,6)
	for j in 6:
		_box(tail-U*(1.37+j*.31),Vector3(2.04,.3,1.82),OAK if j%4 else IRON,Basis(U,side*.467))

func _scatter(z:float) -> void:
	for i in 340:
		var p := Vector3(_r(-16,16),-.014,z-_r(0,20))
		var size := _r(.035,.193)
		var tint := ASH.darkened(_r(.12,.69))
		var tip := p+U*size*.76+X*size*.3
		var a := X*size
		var b := -Z*size*.68
		_tri(p+a,tip,p+b,tint)
		_tri(p+b,tip,p-a,tint)
		_tri(p-a,tip,p-b,tint)
		_tri(p-b,tip,p+a,tint)
	for i in 430:
		var p := Vector3(_r(-16,16),0,z-_r(0,20))
		if absf(p.x)<4 or (p.z< -80 and absf(p.x)<12): continue
		var tint := Color("ae864a").darkened(_r(.1,.66))
		for j in 7:
			var delta := X.rotated(U,_r(0,TAU))
			var a := p+delta*_r(.02,.16)
			var b := a+Z.rotated(U,_r(0,TAU))*.051
			var tip := a+delta*.15+U*_r(.07,.4)
			_tri(a,b,tip,tint)
			_tri(b,a,tip,tint)
	for i in 19:
		var p := Vector3(_r(-15,15),.055,z-_r(0,20))
		var frame := Basis(U,_r(0,TAU))*Basis(X,PI*.5)
		if i%3==0:
			_sword(p,frame)
		else:
			_box(p,Vector3(_r(.05,.17),_r(.3,1.7),.117),OAK,frame)

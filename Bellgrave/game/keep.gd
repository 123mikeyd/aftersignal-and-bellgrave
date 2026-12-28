extends Node3D
## Istra's empty court. The host owns the chapter-zero sky and movement.
const U = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const IVORY = Color("d7c5ad")
const ASH = Color("918287")
const JET = Color("302939")
const GOLD = Color("e3a34c")
const BRONZE = Color("986132")
const WINE = Color("751631")
var rng := RandomNumberGenerator.new()
var batch := SurfaceTool.new()
var silk := SurfaceTool.new()
var grain: ImageTexture
var stone: ShaderMaterial

func _ready() -> void:
	rng.seed = 19308
	var noise := FastNoiseLite.new()
	noise.frequency = .022
	noise.fractal_octaves = 5
	var image := noise.get_seamless_image(384,384)
	image.generate_mipmaps()
	grain = ImageTexture.create_from_image(image)
	stone = _material(MARBLE)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(44,136)
	floor_mesh.center_offset = Vector3(0,0,-51)
	var ground := MeshInstance3D.new()
	ground.mesh = floor_mesh
	ground.name = "Ground"
	ground.material_override = _material(INLAY)
	add_child(ground)
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	silk.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in [-22,-55]:
		for x in [-7,7]:
			_column(Vector3(x,0,z),4.3 if x==7 and z==-22 else 10.5)
		_finish(batch,stone,"Reliquaries")
	for side:int in [-1,1]:
		for bay in 10:
			_gallery(side,bay)
			if bay%2==1:
				_finish(batch,stone,"Arcade")
	_box(Vector3(0,1.1,15),Vector3(40,2.2,2),JET)
	_box(Vector3(0,2.2,15),Vector3(40,.24,2.3),IVORY)
	for i in range(-4,5):
		_column(Vector3(i*4.4,0,15),_r(3,5))
	_throne()
	_finish(batch,stone,"Exile")
	_finish(silk,_material(PYRE),"Standards")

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

func _column(p:Vector3,h:float) -> void:
	_rod(p,p+U*.28,1.55,1.55,JET,16)
	_rod(p+U*.28,p+U*.71,1.53,1.12,IVORY,16)
	_rod(p+U*.71,p+U*h,1.1,.96,ASH,16)
	for i in 16:
		var d := Z.rotated(U,i*TAU/16)
		_rod(p+d*1.08+U*.8,p+d*.94+U*h,.12,.1,IVORY,5)
		if h<6:
			var q := p+d*.73+U*h
			_rod(q,q+U*_r(.12,1.8)+d*.13,.32,.04,IVORY,5)
	for y:float in [.7,1.12,h-1,h-.65]:
		var q := p+U*y
		_rod(q,q+U*.28,1.23,1.24,JET,16)
		_rod(q,q+U*.075,1.28,1.28,GOLD,16)
	if h>6:
		_rod(p+U*(h-.45),p+U*h,1.14,1.59,BRONZE,16)
		_box(p+U*h,Vector3(3.1,.34,3.1),IVORY)
		_angel(p+U*(h+.17),.83)

# Segmented archivolts, also used for the saints' nimbuses.
func _arc(p:Vector3,right:Vector3,r:float,w:float,depth:float,col:Color,n:int,turn:float=PI) -> void:
	for i in n:
		var a := turn*(i+.5)/n
		var d := right*cos(a)+U*sin(a)
		var tangent := right*sin(a)-U*cos(a)
		_box(p+d*r,Vector3(2*(r+w*.45)*tan(turn*.5/n),w,depth),col,Basis(tangent,d,tangent.cross(d)))

func _angel(p:Vector3,k:float) -> void:
	var u := U*k
	var x := X*k
	var z := Z*k
	_rod(p,p+u*2.8,.91*k,.38*k,BRONZE,12)
	for i in 13:
		var d := z.rotated(U,TAU*i/13)
		_rod(p+d*.86,p+u*2.8+d*.32,.133*k,.045*k,GOLD,5)
	_rod(p+u*2.55,p+u*3.65,.39*k,.64*k,GOLD,10)
	_rod(p+u*3.56,p+u*4.35+z*.13,.27*k,.48*k,BRONZE,9)
	_rod(p+u*4.35+z*.13,p+u*4.68,.48*k,.14*k,GOLD,9)
	_rod(p+u*3.83+z*.34,p+u*4.3+z*.41,.13*k,.26*k,JET,6)
	_arc(p+u*4.23-z*.3,X,.85*k,.078*k,.1*k,GOLD,24,TAU)
	for side:int in [-1,1]:
		var d := x*side
		var elbow := p+d*.86+u*2.8+z*.34
		_rod(p+d*.42+u*3.48,elbow,.28*k,.18*k,BRONZE)
		_rod(elbow,p+u*2.54+z*.93,.18*k,.14*k,GOLD)
		for i in 12:
			var a := p+d*(.32+.084*i)+u*(3.06+.105*i)-z*.31
			var b := p+d*(2.24+.105*i)+u*(1.3+i*.455)-z*(.6+.06*i)
			_rod(a,b,.4*k,.012*k,BRONZE if i%3==0 else GOLD,5)
			_rod(a+z*.28,a.lerp(b,.57)+z*.21,.22*k,.02*k,GOLD,5)
	_rod(p+z*.93,p+u*3.44+z*.93,.04*k,.13*k,IVORY,4)
	_box(p+z*.93+u*2.28,Vector3(1.3,.12,.15)*k,GOLD)

func _gallery(side:int,bay:int) -> void:
	var z := 8.-bay*12.
	var p := Vector3(side*18.5,0,z)
	var inward := X*(-side)
	var broken := (bay+side)%5==2
	var h := _r(3,6) if broken else 10.
	_box(p+U*h*.5,Vector3(2.6,h,2.7),ASH)
	for y:float in [.3,1.,h-.65,h]:
		_box(p+U*y,Vector3(3.55,.36,3.55),JET)
		_box(p+U*(y+.21),Vector3(3.6,.08,3.6),GOLD)
	for j:int in [-1,1]:
		var a := p+inward*1.29+Z*j*.78
		_rod(a,a+U*h,.38,.31,IVORY,8)
	var q := p-Z*6
	_box(q+U*.56,Vector3(2.,1.12,12),JET)
	_box(q+U*1.14,Vector3(2.3,.16,12),IVORY)
	# Broken springers retain a jagged fan of fractured voussoirs.
	var next_broken := (bay+1+side)%5==2 and bay<9
	if bay==9:
		_column(p-Z*12,10.)
	if not broken and not next_broken:
		_arc(q+U*10,Z,5.5,1.23,2.5,IVORY,16)
		_arc(q+U*10+inward*1.32,Z,5.12,.18,.24,GOLD,16)
		if bay%3!=0:
			_box(q+U*16.48,Vector3(3.4,.88,12),ASH)
			_box(q+U*17,Vector3(3.7,.22,12),GOLD)
	else:
		var end := p-Z*12 if broken else p
		var direction := Z if broken else -Z
		for i in 6:
			var a := end+direction*(.49*i)+U*(10.+i*.61)
			_box(a,Vector3(2.31,1.17,_r(.71,1.56)),IVORY,Basis(X,direction.z*.16*i))
			_rod(a,a+U*_r(.67,1.57),.47,.12,ASH,5)
	if not broken:
		_banner(p+inward*2.08)
	if bay in [0,3,6,9]:
		_angel(q+U*1.22,1.42)
	else:
		for i in 8:
			var grave := q+Z*_r(-4,4)+inward*_r(-.7,.7)+U*1.1
			var dir := U.rotated(X,_r(-.52,.52)).rotated(Z,_r(-.28,.28))
			var guard := grave+dir*_r(1.2,2.5)
			_rod(grave,guard,.063,.15,IVORY,4)
			_rod(guard,guard+dir*.65,.077,.07,JET)
			_rod(guard-(X+Z)*.34,guard+(X+Z)*.34,.055,.055,GOLD)
			_rod(guard+dir*.62,guard+dir*.78,.14,.06,GOLD)
	# Outer skyline seen through collapsed bays.
	var tower := q-inward*_r(18,37)
	var high := _r(13,38)
	_rod(tower-U*15,tower+U*high,5,4,ASH,8)
	_rod(tower+U*high,tower+U*(high+13),4.5,0,JET,8)
	for j in 3:
		var strip := tower+U*(high-j*5.)
		_rod(strip,strip+U*.48,4.52,4.68,BRONZE,8)
		for i in 8:
			var rot := Basis(U,(i+.5)*TAU/8)
			_box(strip-U*2.3+rot.z*(3.77+j*.14),Vector3(.61,2.98,.3),JET,rot)
	for i in 52:
		var size := _r(.04,.37)
		var a := q+inward*_r(1.5,6)+Z*_r(-6,6)
		if i<7:
			a.x = side*_r(16.95,17.3)
			size *= 2.25
		_box(a,Vector3(1,.55,1.6)*size,IVORY.darkened(_r(.07,.65)),Basis(U,_r(0,PI))*Basis(X,_r(-.5,.5)))

func _banner(p:Vector3) -> void:
	_rod(p+U*9.7-Z*1.68,p+U*9.7+Z*1.68,.09,.09,GOLD)
	for j in 24:
		for v in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,1),Vector2(1,0),Vector2(1,1)]:
			var t:float = (j+v.x)/24.
			silk.set_uv(Vector2(t,v.y))
			silk.set_normal(-X*signf(p.x))
			silk.add_vertex(p+Z*(t-.5)*2.98+U*(9.7-v.y*8.7)+X*.117*sin(t*26.))
	var fire := OmniLight3D.new()
	fire.position = p+U*3.15-X*signf(p.x)*1.45
	fire.light_color = Color("ff661b")
	fire.light_energy = 7
	fire.omni_range = 8.4
	fire.distance_fade_enabled = true
	fire.distance_fade_begin = 25
	fire.distance_fade_length = 14
	add_child(fire)

func _throne() -> void:
	for i in 18:
		var q := Vector3(0,.23*i,-110.55-.47*i)
		var w := 30.-i*.69
		_box(q,Vector3(w,.46,1),IVORY if i%3 else ASH)
		_box(q+Z*.49+U*.15,Vector3(w,.065,.065),GOLD)
		_box(q+U*.238,Vector3(5,.026,.52),WINE)
		_box(q+U*.11+Z*.502,Vector3(5,.24,.024),WINE)
	var p := Vector3(0,4.14,-120)
	_box(p-U*2.1,Vector3(20,4.2,4),JET)
	_box(p+U*.81,Vector3(4,1.6,3),BRONZE)
	_box(p+U*1.62,Vector3(3.65,.35,2.67),WINE)
	_box(p+U*4-Z,Vector3(3.92,7.3,.65),JET)
	_box(p+U*4-Z*.6,Vector3(3,6,.27),WINE)
	for j in range(-5,6):
		var a := p+X*j*.41-Z
		_rod(a+U*6,a+U*(11.8-absf(j)*.87),.34,0,GOLD,5)
	for side:int in [-1,1]:
		var d := X*side
		_box(p+d*1.72+U*2.07,Vector3(.59,1.35,3.12),GOLD)
		var a := p+d*8
		_rod(a,a+U*1.45,2.1,1.65,IVORY,12)
		_angel(a+U*1.45,2.06)
		for i in 5:
			var b := p+d*(16+i*4)-Z*5
			var h := _r(9,27)
			_rod(b-U*6,b+U*h,2.03,1.8,ASH,8)
			_rod(b+U*h,b+U*(h+6),2.4,0,GOLD,8)
	# The captain’s sword-and-ring seal survives on the vacant seat.
	var crest := p+U*5-Z*.39
	_arc(crest,X,1.08,.09,.12,GOLD,28,TAU)
	_rod(crest-U*2.28,crest+U*.85,.015,.18,GOLD,4)
	_rod(crest+U*.85,crest+U*1.69,.09,.09,BRONZE)
	_box(crest+U*.85,Vector3(1.54,.13,.19),GOLD)
	for side:int in [-1,1]:
		var post := p+X*side*1.74-Z*.54
		_rod(post,post+U*7.9,.22,.18,GOLD,8)
		_rod(post+U*7.9,post+U*9.3,.36,0,BRONZE,6)
		for i in 7:
			var q := p+X*side*(1.92+i*.96)+Z*1.88
			_rod(q,q+U*(.66+i*.32),.25,.23,JET,8)
			_rod(q+U*(.66+i*.32),q+U*(1.05+i*.32),.33,0,GOLD,6)
	var sun := p+U*7-Z*3
	for r in [6.2,6.6,7.45]:
		_arc(sun,X,r,.21,.49,GOLD,56,TAU)
	for i in 48:
		var d := U.rotated(Z,TAU*i/48)
		_rod(sun+d*6.45,sun+d*(11 if i%4==0 else 8.8),.32,0,BRONZE,4)
		_rod(sun+d*6.2,sun+d*4.91,.15,0,GOLD,4)

const MARBLE = """
shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 p;
void vertex(){ p=VERTEX.xz+VERTEX.y*vec2(.39,.81); }
void fragment(){
 float n=texture(grain,p*.083).r;
 float dust=texture(grain,p*.65).r;
 float vein=smoothstep(.01,.049,abs(n+.14*dust-.53));
 float brass=step(.07,COLOR.r-COLOR.g)*step(COLOR.b,COLOR.g);
 ALBEDO=COLOR.rgb*(.42+.58*dust+.42*n)*mix(.55+.45*vein,1.,brass);
 ROUGHNESS=.24+dust*.31;
 METALLIC=.68*brass;
}
"""

const INLAY = """
shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
float line(float d,float w){float aa=max(.002,fwidth(d)*.6);return 1.-smoothstep(w-aa,w+aa,abs(d));}
void fragment(){
 float x=abs(p.x);
 vec2 tile=vec2(p.x+p.y,p.x-p.y)*.55;
 vec2 cell=floor(tile);
 float seed=fract(dot(cell,vec2(.793,.435)));
 float n=texture(grain,p*.053+seed).r;
 float grit=texture(grain,p*.37).r;
 float vein=smoothstep(.004,.046,abs(n+.13*grit-.55));
 vec3 black=vec3(.037,.032,.057), gold=vec3(.78,.397,.094), bone=vec3(.56,.494,.42);
 vec3 c=mix(black,bone,mod(cell.x+cell.y,2.));
 if(x<3.16)c=vec3(.171,.018,.034);
 if(abs(x-3.53)<.39 || abs(x-12.)<.61)c=black;
 float metal=max(line(x-3.17,.044),max(line(x-3.89,.055),line(abs(x-12.)-.51,.042)));
 metal=max(metal,line(abs(x-3.53)+abs(fract(p.y*1.35)-.5)*.6-.284,.036));
 vec2 q=vec2(p.x,mod(p.y+10.,18.)-9.);
 if(p.y< -78.)q=vec2(p.x,p.y+95.)*.39;
 float r=length(q), a=atan(q.y,q.x+.00001);
 float star=abs(cos(8.*a));
 float petal=.85+2.36*pow(star,5.);
 if(r<4.){
  c=black;
  if(r<petal)c=mix(bone,vec3(.23,.06,.045),step(0.,sin(16.*a)));
  if(r<.76)c=vec3(.31,.036,.031);
  metal=max(line(r-petal,.033),max(line(r-.76,.059),line(r-3.95,.06)));
  metal=max(metal,max(line(r-3.29,.045),line(r-3.63-.23*cos(32.*a),.036)));
  if(r<.41)metal=1.;
 }
 vec2 seam=abs(fract(tile)-.5);
 float grout=line(max(seam.x,seam.y)-.5,.011);
 c=mix(c,gold,metal);
 float crack=1.-smoothstep(.001,.012,abs(texture(grain,p*.034).r+.054*grit-.49));
 ALBEDO=c*(.49+.35*n+.34*grit+.18*seed)*(.6+.4*vein)*(1.-grout*.74)*(1.-crack*.88);
 ROUGHNESS=.24+.29*grit+.22*crack;
 METALLIC=metal*.55;
}
"""

const PYRE = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying float phase;
void vertex(){phase=VERTEX.z*.31+VERTEX.x; VERTEX.x+=.32*sin(TIME*1.8+phase+UV.x*6.)*UV.y;}
void fragment(){
 vec2 uv=UV;
 float x=abs(uv.x-.5);
 float n=texture(grain,uv*vec2(.63,1.5)+phase).r;
 float flick=texture(grain,uv*vec2(.97,1.3)+vec2(phase,TIME*.48)).r;
 float hem=.91-.27*x+.38*(n-.5);
 float heat=uv.y-hem+.31*(flick-.5);
 if(uv.y>hem || (n<.25 && uv.y>.42))discard;
 float sigil=length(vec2(x,(uv.y-.34)*2.93));
 float edge=abs(x-.417);
 bool trim=edge<.017 || abs(sigil-.286)<.014 || x<.022 && abs(uv.y-.36)<.19 || abs(uv.y-.29)<.009 && x<.153;
 ALBEDO=(trim?vec3(.85,.49,.11):vec3(.37,.006,.022))*(.71+.29*sin(uv.x*26.+1.57))*(.47+n);
 EMISSION=vec3(6.,.55,.012)*smoothstep(-.143,.024,heat)+vec3(3.,2.,.13)*smoothstep(-.02,.079,heat);
 ROUGHNESS=.81;
}
"""

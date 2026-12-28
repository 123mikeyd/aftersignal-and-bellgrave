extends Node3D

# The Choir Below. One shared indexed surface; UV.x marks the hinged jaws,
# UV.y the free ends of the vestment. Alpha encodes iron and furnace heat.
const H := Vector3(0,3.27,-.28)
const F := Vector3.FORWARD
const U := Vector3.UP
const X := Vector3.RIGHT
const BONE := Color("b5977050")
const TOOTH := Color("edd5a150")
const WAX := Color("c3ad7850")
const SKIN := Color("57444040")
const GUM := Color("70202440")
const DARK := Color("190f1540")
const IRON := Color("71625ab0")
const GOLD := Color("c49148b0")
const RED := Color("82183140")
const FIRE := Color("ff720aff")
static var relic: ArrayMesh
static var finish: Shader
var mat: ShaderMaterial
var st: SurfaceTool
var tag := Vector2.ZERO
var count := 0

func _ready() -> void:
	if not relic:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_spine()
		_choir()
		for s:int in [-1,1]:
			_stole(s)
			_jaw(s)
		relic = st.commit()
		st = null
		finish = Shader.new()
		finish.code = """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 motion; // clock, slither, coil, bite
uniform vec2 wound;
varying vec3 rest;
mat2 spin(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
void vertex(){
 rest=VERTEX;
 float t=motion.x, run=motion.y, wind=motion.z, bite=motion.w;
 float hurt=wound.x, fall=wound.y;
 float h=smoothstep(.25,2.64,rest.y+UV.y*1.65);
 float wave=t*(1.85+run*3.)-rest.y*1.74;
 float breath=sin(t*2.5)*(1.-fall);
 vec3 v=rest;
 if(abs(UV.x)>.5){
  vec2 hinge=vec2(.54*UV.x,3.42);
  mat2 open=spin(UV.x*(.07*breath+.38*wind-.57*bite+.16*hurt));
  v.xy=hinge+open*(v.xy-hinge); NORMAL.xy=open*NORMAL.xy;
 }
 v.z+=UV.y*(1.-fall)*(.12*sin(t*3.+v.x*4.+UV.y*3.)+.45*bite+.26*run);
 v.x+=UV.y*(1.-fall)*.11*sin(t*2.+UV.y*4.);
 mat2 nod=spin(.055*breath+.24*wind-.56*bite+.36*hurt);
 vec2 neck=vec2(3.1,.04);
 v.yz=mix(v.yz,neck+nod*(v.yz-neck),h);
 NORMAL.yz=mix(NORMAL.yz,nod*NORMAL.yz,h);
 v.x+=h*((.135+.21*run)*sin(wave)*(1.-fall)-.27*wind+.25*hurt)+run*.09*sin(t*6.+v.z*4.);
 v.y+=h*(.053*breath+.13*wind-.14*run)-.98*bite*clamp((rest.y+UV.y*1.65-.45)/2.7,0.,1.);
 v.z+=h*(.52*wind-1.18*bite+.33*hurt+.08*cos(wave)*(1.-fall));
 mat2 roll=spin(-1.26*fall);
 vec2 root=vec2(0.,.46);
 v.xy=mix(v.xy,root+roll*(v.xy-root),smoothstep(.35,1.8,rest.y+UV.y*1.65));
 NORMAL.xy=mix(NORMAL.xy,roll*NORMAL.xy,h);
 VERTEX=v;
}
void fragment(){
 float m=step(.6,COLOR.a)*(1.-step(.82,COLOR.a));
 float fire=smoothstep(.8,1.,COLOR.a);
 float grit=fract(sin(dot(floor(rest*195.),vec3(12.7,33.2,17.1)))*27453.);
 float edge=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
 ALBEDO=COLOR.rgb*(.71+.46*grit);
 ROUGHNESS=.84-.49*m; METALLIC=.65*m;
 EMISSION=COLOR.rgb*(.055+edge*.17+fire*(2.7+motion.z*3.+.55*sin(motion.x*6.+rest.z*21.))*(1.-wound.y));
}
"""
	mat = ShaderMaterial.new()
	mat.shader = finish
	var body := MeshInstance3D.new()
	body.mesh = relic
	body.material_override = mat
	body.custom_aabb = AABB(Vector3(-2,-.6,-3.5),Vector3(6.5,5.6,5.5))
	add_child(body)
	animate("idle",0,0)

func animate(pose:String,p:float,t:float) -> void:
	if not mat: return
	p = clampf(p,0,1)
	var wind := smoothstep(0,1,p) if pose=="wind" else 0.
	var bite := 0.
	if pose=="strike":
		wind = 1.-smoothstep(0,.32,p)
		bite = smoothstep(0,.33,p)*(1.-smoothstep(.41,1,p))
	var hurt := sin(PI*pow(p,.61)) if pose=="hurt" else 0.
	var fall := smoothstep(0,1,p) if pose=="dead" else 0.
	mat.set_shader_parameter("motion",Vector4(t,float(pose=="run"),wind,bite))
	mat.set_shader_parameter("wound",Vector2(hurt,fall))

func _vert(v:Vector3,n:Vector3,c:Color) -> void:
	st.set_color(c.srgb_to_linear())
	st.set_normal(n)
	st.set_uv(tag)
	v.y = maxf(0.,v.y)
	st.add_vertex(v)
	count += 1

func _quad(a:int,b:int,c:int,d:int) -> void:
	st.add_index(a); st.add_index(b); st.add_index(c)
	st.add_index(a); st.add_index(c); st.add_index(d)

# Transport the cross-section along curved bones, chain links and sinews.
func _sweep(path:Array,r:Array,col:Color,n:=6) -> void:
	var x := Vector3.ZERO
	for i in path.size():
		var a := maxi(0,i-1)
		var b := mini(i+1,path.size()-1)
		var axis:Vector3 = path[b]-path[a]
		var dir := axis.normalized()
		if i==0: x = U if absf(dir.y)<.92 else X
		x = x.slide(dir).normalized()
		var y := dir.cross(x)
		var start := count
		var slope:float = (r[a]-r[b])/maxf(axis.length(),.001)
		for j in n:
			var angle := TAU*j/n
			var v := x*cos(angle)+y*sin(angle)
			_vert(path[i]+v*r[i],(v+dir*slope).normalized(),col)
			if i:
				var k := start+j
				var l := start+(j+1)%n
				_quad(k-n,k,l,l-n)

func _orb(o:Vector3,size:Vector3,c:Color,b:=Basis.IDENTITY,n:=8) -> void:
	for i in 6:
		var a := PI*(i*.2-.5)
		var start := count
		for j in n:
			var v := Vector3(cos(a)*cos(TAU*j/n),sin(a),cos(a)*sin(TAU*j/n))
			_vert(o+b*(size*v),b*(v/size).normalized(),c)
			if i:
				var k := start+j
				var l := start+(j+1)%n
				_quad(k-n,l-n,l,k)

func _skull(o:Vector3,b:Basis,k:float) -> void:
	var up := b*U*k
	var f := b*F*k
	var x := b*X*k
	_orb(o,Vector3(.132,.155,.135)*k,TOOTH,b,10)
	_orb(o-up*.105+f*.057,Vector3(.09,.079,.089)*k,BONE,b)
	for s:int in [-1,1]:
		_orb(o+x*.055*s+f*.115-up*.014,Vector3(.047,.049,.029)*k,DARK,b,7)
		_orb(o+x*.085*s+f*.093-up*.065,Vector3(.034,.028,.04)*k,TOOTH,b,6)
	_orb(o+f*.143-up*.073,Vector3(.019,.028,.012)*k,DARK,b,5)
	for j in 5:
		var a := o+x*.028*(j-2)+f*.127-up*.125
		_sweep([a,a-up*(.061+.013*sin(j*7.))],[.017*k,.011*k],TOOTH,4)

func _link(o:Vector3,along:Vector3,wide:Vector3) -> void:
	var points := []
	var radii := []
	for j in 11:
		var a := TAU*j/10.
		points.append(o+along*.102*cos(a)+wide*.055*sin(a))
		radii.append(.019)
	_sweep(points,radii,IRON,5)

func _spine() -> void:
	var path := [Vector3(-.69,.06,-.86),Vector3(-.26,.11,-1.02),Vector3(.48,.19,-.9),Vector3(1,.25,-.53),Vector3(1.12,.28,.07),Vector3(.86,.31,.72),Vector3(.28,.35,.98),Vector3(-.48,.4,.83),Vector3(-.86,.45,.32),Vector3(-.72,.47,-.19),Vector3(-.35,.53,-.33),Vector3(.09,.64,-.22),Vector3(.32,.86,.04),Vector3(.37,1.12,.26),Vector3(.24,1.4,.39),Vector3(-.02,1.68,.45),Vector3(-.26,1.96,.44),Vector3(-.36,2.24,.35),Vector3(-.31,2.52,.26),Vector3(-.14,2.83,.15),H]
	var radius := [.002,.108,.18,.244,.28,.31,.35,.39,.43,.44,.468,.49,.492,.47,.448,.41,.395,.39,.427,.48,.575]
	_sweep(path,radius,SKIN,18)
	for i in range(2,path.size()-1):
		var o:Vector3 = path[i]
		var r:float = radius[i]
		var axis:Vector3 = (path[i+1]-path[i-1]).normalized()
		var f := (F if i>=12 else U).slide(axis).normalized()
		var x := f.cross(axis)
		for s:int in [-1,1]:
			var side := x*s
			_sweep([o-f*r*.86,o+side*r*.88-f*r*.56,o+side*r*1.06,o+side*r*.8+f*r*.76-axis*.08,o+side*r*.23+f*r*1.07-axis*.17],[.082,.1,.076,.055,.003],BONE,7)
		if i in [4,8,12,16,19]:
			var links := roundi(TAU*(r+.07)/.143)
			for j in links:
				var a := TAU*j/links
				var radial := f*cos(a)+x*sin(a)
				_link(o+radial*(r+.072),x*cos(a)-f*sin(a),axis if j%2 else radial)
		elif i>=10:
			_skull(o+f*r,Basis(x,axis,-f),.84+.1*sin(i))
		if i>=12:
			_sweep([o-f*r*.74,o-f*r*1.34+axis*.08,o-f*r*1.64+axis*.35],[.12,.069,.001],BONE)

func _choir() -> void:
	_orb(H,Vector3(.69,.693,.62),SKIN,Basis.IDENTITY,20)
	# Concentric corrugated gullet, hotter toward the vanishing point.
	for i in 6:
		var r := .53-i*.085
		var o := H+F*(.72-i*.021)
		var ring := []
		var widths := []
		for j in 41:
			var a := TAU*j/40.
			var d := X*cos(a)+U*sin(a)
			var q := o+d*(r+.014*sin(7*a+i))
			ring.append(q)
			widths.append(.075+.012*cos(13*a))
			if i in [0,2] and j<40:
				_sweep([q,q+F*.085-d*.045,q+F*.13-d*(.155+.053*sin(j*13.))],[.036,.024,.001],TOOTH if not i else BONE,5)
		_sweep(ring,widths,[GUM,DARK,GUM,Color("bf3200ed"),FIRE,Color("ffcb4bff")][i],8)
	_orb(H+F*.61,Vector3(.11,.11,.051),FIRE)
	for j in 13:
		var a := (j-6)*.385
		var b := Basis(F,a)
		var d := b*U
		var o := H+d*.657+F*.54
		_sweep([o-F*.34,o,o+d*.12],[.17,.158,.045],WAX)
		_skull(o+F*.206+d*.053,b*Basis(X,.12),1.06+.27*cos(j*PI))
		if j%2==0:
			_sweep([o-F*.18,o+d*.18-F*.26,o+d*.27-F*.49],[.101,.056,.001],GOLD)
		for k in 2:
			var tip := o+F*.165+X*.07*k-U*(.29+.183*sin(j*4.+k))
			_sweep([o+F*.126,tip,tip-U*.04],[.056,.019,.001],WAX)

func _jaw(s:int) -> void:
	tag.x = s
	var side := X*s
	var a := H+side*.54+U*.15+F*.42
	var b := H+side*.875-U*.29+F*.8
	var c := H+side*.68-U*.69+F*1.09
	var tip := H+side*.23-U*.41+F*1.29
	_sweep([a,b,c,c-side*.24+U*.042+F*.13,tip],[.165,.13,.084,.053,.001],TOOTH,9)
	_sweep([a,b+side*.13,b+side*.29+U*.34+F*.16],[.12,.072,.001],BONE)
	for i in 6:
		var q := b.lerp(c,i*.17)
		_sweep([q,q-side*(.17+.04*sin(i))+U*.069+F*.08],[.042,.001],BONE)
	tag.x = 0

func _stole(s:int) -> void:
	var side := X*s
	var o := H+side*.51-U*.3
	for j in 12:
		var q := o+side*.23*sin(j*.25)-U*.139*j+F*.13
		_link(q,U,side if j%2 else F)
	_skull(o+side*.03-U*1.61+F*.13,Basis(U,-s*.34),.89)
	var cols := 12
	for i in 23:
		var h := i/22.
		tag.y = h*h
		for j in cols:
			var x := j/11.-.5
			var v := o+side*(.18+.25*sin(h*4.)+.37*x)-U*(h*(1.91+.16*s)+pow(h,15)*(.18+.18*sin(j*16.+s)))+F*(.04+.044*cos(x*14.)-.21*sin(h*5.))
			var crosswork := (j in [5,6] and i>=10 and i<=17) or (i==12 and j>=3 and j<=8)
			_vert(v,(F+side*sin(x*14.)).normalized(),GOLD if crosswork or j in [1,10] else RED)
			var k := count-1
			if i and j and not (i>18 and j==4): _quad(k-cols-1,k-cols,k,k-1)
	tag.y = 0
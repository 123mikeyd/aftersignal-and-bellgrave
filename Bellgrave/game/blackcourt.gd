extends Node3D
## The court is scenery. The caller owns the arena, clock and every verdict.
const VOW := ["The knife", "Mill hands", "Ferry family", "The wives", "Abbey sick", "Lark's wounded"]
const TIDE := ["The cage", "Blood ward", "Battery crew", "Pipe singers", "Unclaimed voices"]
var company: Array[MeshInstance3D] = []
var fetters: Array[MeshInstance3D] = []
var echoes: Array[MeshInstance3D] = []
var marks: Array[MeshInstance3D] = []
var seal: ShaderMaterial
var spirit: ShaderMaterial
var pilgrim
var sidelight := OmniLight3D.new()
var st := SurfaceTool.new()

# The old paving has its own worn rose a metre further north. Leave it
# visible through the cuts, with the live boundary precisely at thirteen.
const CUTS := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
uniform vec3 flame : source_color;
uniform float clock;
uniform float strength;
uniform vec2 foot;
varying vec2 slab;
void vertex(){ slab=VERTEX.xz; }
float cut(float x,float w,float aa){return 1.-smoothstep(w,w+aa,abs(x));}
void fragment(){
 vec2 p=(UV-.5)*28.; float r=length(p); float a=atan(p.x,p.y+.00001);
 float aa=clamp(length(fwidth(p))*.48,.003,.09);
 float b=mod(a+PI/12.,PI/6.)-PI/12.;
 vec2 q=vec2(abs(sin(b))*r,cos(b)*r);
 float edge=cut(r-13.,.055,aa);
 float braid=cut(abs(r-12.45)-.24,.019,aa);
 float teeth=cut(q.x+.34*abs(q.y-12.45)-.48,.033,aa)*smoothstep(10.9,11.4,r)*(1.-smoothstep(13.8,13.99,r));
 float nails=cut(q.x,.026,aa)*smoothstep(8.4,10.9,r)*(1.-smoothstep(13.,13.2,r));
 float ticks=cut(sin(72.*a)*.17,.017,aa)*cut(r-12.46,.113,aa);
 float blade=cut(abs(p.x)+.15*abs(r-1.65)-.26,.023,aa)*step(r,3.4);
 float gild=max(max(braid,ticks),max(nails,blade));
 float light=.72+.28*cos(a*6.+clock);
 float ink=max(edge,max(teeth,gild*.7));
 ALBEDO=flame*(.48+strength*(.5+light))*(.68+.32*edge);
 ALPHA=clamp(ink*(.56+.35*strength)+.22*strength*exp(-abs(r-13.)*5.),0.,1.);
 // Reflections cross the stone; the scratches stay fixed under the seal.
 vec2 d=slab-foot;
 float spill=1.-smoothstep(.15,15.,dot(d,d));
 if(spill>0.){
  vec2 uv=vec2(slab.x+.32*slab.y,slab.y-.32*slab.x)*vec2(1.9,13.);
  float h=fract(52.982*fract(dot(floor(uv),vec2(.06711,.00583))));
  vec2 nick=abs(fract(uv)-.5);
  float glint=smoothstep(.72,1.,h)*(1.-smoothstep(.04,.44,nick.x+nick.y*.96));
  float sheen=spill*spill*(.083+.38*glint+.027*h)*(1.-ALPHA);
  ALBEDO=(ALBEDO*ALPHA+vec3(.105,.26,.39)*sheen)/max(.0001,ALPHA+sheen);
  ALPHA+=sheen;
 }
}
"""

# Vertex red is the finish (ink, veil, bronze, hot metal, witness).
const VEIL := """
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec3 flame : source_color;
uniform float clock;
uniform float strength;
varying vec3 local;
void vertex(){
 local=VERTEX;
 if(COLOR.r>.12 && COLOR.r<.4){
  VERTEX.x+=.16*sin(clock*1.6+VERTEX.y*2.+VERTEX.x*4.)*(1.-smoothstep(.1,3.4,VERTEX.y));
 }
}
void fragment(){
 // Thin the nearest silhouettes when the chase camera swings outside the ring.
 float screen_noise=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00583))));
 if(screen_noise>smoothstep(1.4,5.8,length(VERTEX))) discard;
 float rim=pow(1.-abs(dot(NORMAL,VIEW)),2.);
 float l=.3+.7*abs(dot(NORMAL,normalize(vec3(.5,.84,.2))));
 float m=COLOR.r;
 vec3 ice=vec3(.23,.81,1.);
 vec3 c=vec3(.005,.006,.014);
 if(m>.12) c=vec3(.015,.036,.064)*l+ice*(.018+rim*.41)+flame*rim*.2*strength;
 if(m>.4) c=vec3(.23,.112,.052)*l*l+.4*rim*flame;
 if(m>.65) c=flame*(.8+strength*1.55);
 if(m>.9) c=ice*(.44+rim+strength*.39)+vec3(.13,.14,.14);
 // Frayed linen and oxidised metal share a vertically dragged grain.
 vec2 grain=floor(vec2(local.x+local.z*.6,local.y)*vec2(39.,14.));
 float patina=fract(52.982*fract(dot(grain,vec2(.06711,.00583))));
 if(m>.4 && m<.65) c=mix(c,vec3(.026,.108,.112),smoothstep(.56,.88,patina)*.84);
 if(m>.12 && m<.4){
  c*=.54+.58*patina;
  c+=ice*.052*smoothstep(.76,.98,patina);
  float mist=.5+.5*sin(18.*local.x+clock+local.y*2.);
  c+=ice*.24*mist*exp(-local.y*.95);
  if(screen_noise>local.y*.68+.64*(patina-.5)) discard;
 }
 ALBEDO=c;
}
"""

func _material(code: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	return m

func _put(label: String, mesh: Mesh, at: Vector3, yaw: float, size: float) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = label
	n.mesh = mesh
	n.material_override = spirit
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	add_child(n)
	return n

func _ready() -> void:
	sidelight.name = "Light off the drowned silver"
	sidelight.light_color = Color("95ceff")
	sidelight.light_energy = 2.6
	sidelight.light_specular = .36
	sidelight.omni_range = 4.1
	sidelight.shadow_enabled = false
	sidelight.visible = false
	add_child(sidelight)
	seal = _material(CUTS)
	spirit = _material(VEIL)
	var plane := PlaneMesh.new()
	plane.size = Vector2(28,28)
	_put("Execution seal",plane,Vector3.UP*.018,0,1).material_override = seal
	var prisoner := _figure(true)
	var witness := _figure(false)
	var chain := _chains()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loop(Vector3.ZERO,Vector3.RIGHT*.37,Vector3.UP*.56,.045,.52,20)
	_rod(Vector3.DOWN*.49,Vector3.UP*.49,.07,.015,.74)
	var debt := _finish()
	for i in 11:
		var side := -1 if i%2==0 else 1
		var at: Vector3
		var title: String
		if i<6:
			title = VOW[i]
			var seat := Vector3(side*14.55,0,-10.2+7.6*floori(i*.5))
			var yaw := atan2(-seat.x,-seat.z*.65)
			company.append(_put("Bound %d"%i,prisoner,seat,yaw,1.0))
			fetters.append(_put("Irons %d"%i,chain,seat,yaw,1.0))
			at = Vector3(side*13.73,0,seat.z+3.45)
		else:
			title = TIDE[i-6]
			var a := (i-8)*.333
			at = Vector3(sin(a),0,-cos(a))*14.45
		var facing := atan2(-at.x,-at.z)
		echoes.append(_put(title,witness,at,facing,.47 if i<6 else .57))
		marks.append(_put(title+" debt",debt,at,facing,1.0))
	prepare(null)
	pulse(0,0.)

func prepare(w) -> void:
	pilgrim = w
	for i in echoes.size():
		var records: Array = [] if w==null else (w.service if i<6 else w.seals)
		var k := i if i<6 else i-6
		var choice := int(records[k]) if k<records.size() else -1
		echoes[i].visible = choice==0
		marks[i].visible = choice==1

func pulse(stage:int,time:float) -> void:
	var foot := Vector3(100,0,100) if pilgrim==null else to_local(pilgrim.at)
	var camera := get_viewport().get_camera_3d()
	sidelight.visible = camera!=null and foot.length_squared()<289.
	if sidelight.visible:
		var right := camera.global_basis.x.slide(Vector3.UP).normalized()
		sidelight.position = foot+right*1.65+Vector3.UP*1.85+Vector3.UP.cross(right)*.83
	seal.set_shader_parameter("foot",Vector2(foot.x,foot.z))
	var broken := stage==3
	var tempo := time * [0.48,1.05,2.2,.62][stage] as float
	var power := float([.16,.63,1.14,.48][stage])*(.9+.1*sin(tempo*2.))
	var tint: Color = [Color("966347"),Color("ffab55"),Color("ff462c"),Color("88efff")][stage]
	for mat: ShaderMaterial in [seal,spirit]:
		mat.set_shader_parameter("flame",tint)
		mat.set_shader_parameter("clock",tempo)
		mat.set_shader_parameter("strength",power)
	for i in company.size():
		var lift := .11*sin(tempo+i*2.3)
		company[i].position.y = lift+(1.4 if broken else .28)
		fetters[i].position.y = lift+.28
		fetters[i].visible = not broken
	for i in echoes.size():
		var lift := .17*sin(tempo*1.4+i*2.4)
		echoes[i].position.y = lift+(2.3 if broken else .26)
		marks[i].position.y = 1.55+lift
		marks[i].rotation.z = .21*sin(tempo+i)
		marks[i].scale = Vector3.ONE*(.18 if broken else 1.)

# Bake each complete silhouette once; no per-link nodes or colliders.
func _finish() -> ArrayMesh:
	st.generate_normals()
	var mesh := st.commit()
	st.clear()
	return mesh

func _tri(a: Vector3,b: Vector3,c: Vector3,m: float) -> void:
	st.set_color(Color(m,0,0))
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func _rod(a: Vector3,b: Vector3,r: float,end: float,m: float,n:=6) -> void:
	var d := (b-a).normalized()
	var u := d.cross(Vector3.BACK if absf(d.z)<.9 else Vector3.UP).normalized()
	var v := d.cross(u)
	var x := u
	for j in n:
		var t := TAU*(j+1)/n
		var y := u*cos(t)+v*sin(t)
		_tri(a+r*x,b+end*x,a+r*y,m)
		_tri(a+r*y,b+end*x,b+end*y,m)
		x = y

func _loop(o: Vector3,u: Vector3,v: Vector3,r: float,m: float,n: int) -> void:
	var p := o+u
	for j in n:
		var t := TAU*(j+1)/n
		var q := o+u*cos(t)+v*sin(t)
		_rod(p,q,r,r,m,5)
		p = q

func _chains() -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: int in [-1,1]:
		var wrist := Vector3(s*1.92,5.2,.16)
		var d := Vector3(s*.28,1.,-.15).normalized()
		for i in 14:
			var u := Vector3.RIGHT.rotated(d,.97 if i%2 else -.28)
			_loop(wrist+d*(.21+i*.46),u*.153,d*.31,.057,.52,10)
		_rod(wrist+d*6.22,wrist+d*6.64,.19,.01,.74)
	return _finish()

func _figure(bound: bool) -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glow := .75 if bound else 1.
	var head := Vector3(0,4.97,0)
	_loop(head-Vector3.BACK*.35,Vector3.RIGHT*.89,Vector3.UP*.89,.043,glow,40)
	for i in 17:
		var a := (i-8)*.22
		var dir := Vector3(sin(a),cos(a),0)
		var p := head+dir*.94-Vector3.BACK*.35
		_rod(p,p+dir*(.23+.28*(i%2)+.51*int(i==8)),.056,.002,glow)
	# Pleated shroud, split at the hem into torn vanes.
	for i in 32:
		var rows: Array[Vector3] = []
		for j: int in [i,i+1]:
			var a: float = j*TAU/32.
			var d := Vector3(sin(a),0,cos(a)*.69)*(1.+.15*(j%2))
			rows.append(d*1.12+Vector3(0,.55+.46*sin(7.*a),-.32))
			rows.append(d*.57+Vector3.UP*2.98)
			rows.append(d*1.03+Vector3.UP*4.13)
			rows.append(d*.39+Vector3.UP*4.56)
		for k in 3:
			_tri(rows[k],rows[k+4],rows[k+1],.24)
			_tri(rows[k+1],rows[k+4],rows[k+5],.24)
	_rod(head-Vector3.UP*.54,head+Vector3.UP*.22,.49,.39,.24,12)
	_rod(head+Vector3.UP*.22,head+Vector3.UP*.54,.39,.035,.24,12)
	_rod(head+Vector3(0,-.48,.35),head+Vector3(0,.17,.34),.14,.34,.04,10)
	_rod(head+Vector3(0,.17,.34),head+Vector3(0,.32,.3),.34,.02,.04)
	for s: int in [-1,1]:
		_rod(head+Vector3(.05*s,-.06,.61),head+Vector3(.21*s,.01,.55),.035,.018,glow)
		var shoulder := Vector3(s*.92,4.12,0)
		var elbow := Vector3(s*1.51,3.86,.09) if bound else Vector3(s*.96,3.22,.34)
		var wrist := Vector3(s*1.92,5.2,.16) if bound else Vector3(s*.13,3.86,.98)
		var d := (wrist-elbow).normalized()
		_rod(shoulder,elbow,.39,.23,.24)
		_rod(elbow,wrist,.27,.15,.24)
		_rod(wrist-.24*d,wrist,.25,.24,.52)
		_rod(wrist-.09*d,wrist-.045*d,.26,.26,glow)
		_rod(wrist,wrist+.28*d,.147,.08,.24)
		for j in 3:
			var p := shoulder+Vector3(s*.135*j,-.14*j,.04)
			_rod(p-Vector3.UP*.13,p+Vector3.UP*.14,.48-.058*j,.31,.52,9)
			_rod(p+Vector3.UP*.14,p+Vector3(s*.34,.79-j*.17,0),.19,.006,.24)
		_tri(elbow+Vector3(.16*s,0,0),elbow+Vector3(-.28*s,.12,0),elbow+Vector3(s*.28,-2.12,-.39),.24)
		# Split funerary mask, layered gorget and ragged hanging sleeves.
		var brow := head+Vector3(.31*s,.14,.52)
		_rod(brow,head+Vector3(0,.08,.69),.086,.045,.52)
		_tri(brow,head+Vector3(.11*s,-.12,.61),head+Vector3(.16*s,-.54,.49),.52)
		for j in 3:
			var clasp := Vector3(0,3.48+.24*j,.84)
			var fold := Vector3(s*.62,3.72+.2*j,.7)
			_rod(shoulder+Vector3(0,.12+.09*j,.51),fold,.078,.054,.52,4)
			_rod(fold,clasp,.055,.035,glow if j==0 else .52,4)
			var cuff := elbow.lerp(wrist,.26*j)
			_tri(cuff+Vector3(-.19,0,.12),cuff+Vector3(.24,0,.14),cuff+Vector3(s*(.46+.16*j),-1.76+.23*j,-.15),.24)
		# Overlapping pointed panels leave dark slits between the shroud's folds.
		for j in 4:
			var hip := Vector3(s*(.1+.17*j),3.08,.54-.064*j)
			var tip := Vector3(s*(.22+.35*j),.34+.36*((j+int(s>0))%3),.76-.18*j)
			var ridge := hip.lerp(tip,.42)+Vector3(0,0,.16)
			for edge in [-1,1]:
				var corner := hip+Vector3(.15*edge,.08,.02)
				_tri(hip,ridge,corner,.24)
				_tri(corner,ridge,tip,.24)
			_rod(hip,ridge,.038,.018,.52,4)
	_loop(Vector3(0,3.45,.87),Vector3.RIGHT*.2,Vector3.UP*.26,.054,.52,12)
	_rod(Vector3(0,3.61,.91),Vector3(0,2.67,.75),.09,.005,glow)
	return _finish()

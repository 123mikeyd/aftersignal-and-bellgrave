extends Node3D
## The Bell Stag. Dimensions in metres; each movable piece is one surface.
const IRON = Color("333845")
const COAL = Color("16151e")
const EDGE = Color("87909b")
const GOLD = Color("b18951")
const BONE = Color("e3cda5")
const RED = Color("a91226")
const HIDE = Color("45272a")
const FIRE = Color("ff5014")
var hip: Node3D
var torso: Node3D
var helm: Node3D
var blade: Node3D
var flask: Node3D
var sigil: Node3D
var arms: Array[Node3D]
var elbows: Array[Node3D]
var hands_rig: Array[Node3D]
var legs: Array[Node3D]
var knees: Array[Node3D]
var feet: Array[Node3D]
var folds: Array[Node3D]
var surface: SurfaceTool
var finish: ShaderMaterial
var _weapon: MeshInstance3D
var _weapons: Array[ArrayMesh]
var _equipped := 0

# Swap only the surface; the hand pivot and its current pose never change.
func equip(index:int) -> void:
	if index < 0 or index >= _weapons.size() or index == _equipped: return
	_equipped = index
	_weapon.mesh = _weapons[index]

func regalia(index:int) -> void:
	if finish and index >= 0 and index <= 2:
		finish.set_shader_parameter("livery",index)


# Fourth layer: four cached surfaces on the existing pivots. No idle particles,
# pose writes, or changes to the shared equipment material.
var _frenzied := false
var _fury_parts: Array[MeshInstance3D]

func frenzy(active:bool) -> void:
	if active == _frenzied and not _fury_parts.is_empty(): return
	_frenzied = active
	if not blade: return
	if active and _fury_parts.is_empty(): _build_fury()
	for part in _fury_parts: part.visible = active

const SCAR = Color("ff1024")
const SOOT = Color("130f19")
const IVORY = Color("fff1cd")

func _build_fury() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
render_mode cull_disabled;
void vertex(){
	// UV.x: zero for rigid armour, negative for cloth, positive for cinders.
	if(UV.x>0.){
		float age=fract(UV.x+TIME*(.64+.32*UV.y));
		VERTEX.y+=age*.93;
		VERTEX.z+=age*age*.46;
		VERTEX.x+=age*.105*sin(age*7.+UV.x*45.);
		COLOR.rgb*=1.-smoothstep(.68,1.,age);
	}else if(UV.x<0.){
		float flutter=clamp(VERTEX.z-.096,0.,1.);
		VERTEX.y+=flutter*.075*sin(TIME*6.+VERTEX.z*10.+UV.y);
		VERTEX.x-=flutter*.046*sin(TIME*4.+VERTEX.z*8.);
	}
}
void fragment(){
	if(UV.x>0. && COLOR.r<.38) discard;
	vec3 c=COLOR.rgb;
	if(!OUTPUT_IS_SRGB) c=pow(c,vec3(2.2));
	ALBEDO=c;
	ROUGHNESS=.62;
	if(UV.x>0. || (COLOR.r>.98 && COLOR.g<.55)){
		EMISSION=c*(1.85+.45*sin(TIME*9.+VERTEX.y*16.));
	}else{ EMISSION=c*.19; }
}
"""
	for pivot in [helm,arms[0],arms[1],torso]:
		_begin(NEUTRAL)
		surface.set_uv(Vector2.ZERO)
		if pivot==helm: _death_mask()
		elif pivot==torso: _pyre()
		else: _briars(1 if pivot==arms[0] else -1)
		var part := _end(pivot)
		part.material_override = mat
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if pivot==torso: part.extra_cull_margin = 1.1
		_fury_parts.append(part)

func _death_mask() -> void:
	var brow := Vector3(0,.111,-.228)
	var crown := Vector3(0,.26,-.125)
	var ridge := Vector3(0,.041,-.326)
	var tip := Vector3(0,-.059,-.313)
	for s in [-1,1]:
		var temple := Vector3(.144*s,.198,-.093)
		var cheek := Vector3(.133*s,.074,-.108)
		var jaw := Vector3(.072*s,.01,-.174)
		var root := Vector3(.048*s,.073,-.212)
		var arch := Vector3(.074*s,.211,-.161)
		var rim := Vector3(.117*s,.155,-.145)
		_quad(brow,rim,arch,crown,IVORY)
		_tri(rim,temple,arch,BONE)
		_tri(arch,temple,Vector3(0,.256,.021),BONE.darkened(.2))
		_quad(brow,rim,cheek,root,SOOT)
		_tri(rim,temple,cheek,SOOT)
		_tri(Vector3(.024*s,.109,-.213),Vector3(.102*s,.141,-.162),Vector3(.059*s,.099,-.194),SCAR)
		_rod(Vector3(.052*s,.106,-.201),Vector3(.061*s,.122,-.196),.002,.004,Color("ff8033"),4)
		_quad(root,cheek,jaw,tip,BONE.darkened(.23))
		_tri(cheek,Vector3(.119*s,.112,-.149),jaw,IVORY)
		_tri(brow,root,ridge,IVORY)
		_tri(root,tip,ridge,BONE)
		_tri(root,root.lerp(ridge,.59),root.lerp(tip,.34)+Vector3(.003*s,0,0),SOOT)
		for i in 4:
			var tooth := jaw.lerp(cheek,i*.21)
			_rod(tooth,tooth+Vector3(-.011*s,-.043+.005*i,-.02),.011,0.,BONE,4)
		# Fracture follows the two planes of the bone brow.
		var split := brow.lerp(arch,.32 if s>0 else .55)+Vector3.FORWARD*.003
		var chip := split.lerp(crown,.26)
		_rod(brow.lerp(rim,.38),split,.003,.002,SOOT,3)
		_rod(split,chip,.002,.002,SOOT,3)
		_rod(chip,crown.lerp(arch,.54),.002,0.,SOOT,3)
		_rod(chip,brow.lerp(crown,.61),.0016,0.,SOOT,3)

func _briars(s:int) -> void:
	for i in 3:
		var a := Vector3(.044*s,.037,.066*i-.066)
		var b := Vector3((.178-.032*i)*s,.151+.025*i,.106*i-.049)
		var c := b+Vector3((.078-.063*i)*s,.083+.045*i,.065)
		var end := c+Vector3(-.038*s,.075+.045*i,.092)
		_rod(a,b,.063,.041,SOOT,6)
		_rod(b,c,.043,.021,Color("291c29"),5)
		_rod(c,end,.023,0.,SOOT,5)
		_rod(b, b+Vector3(.127*s,.044,.024),.033,0.,SOOT,5)
		var wound := b+Vector3(0,0,-.044)
		_rod(a+Vector3(0,0,-.064),wound,.003,.008,SCAR,4)
		_rod(wound,c+Vector3(0,0,-.025),.008,0.,SCAR,4)
		_rod(wound,b+Vector3(.091*s,.029,0),.005,0.,SCAR,4)
	var knot := Vector3(.066*s,-.022,-.168)
	_rod(Vector3(.116*s,.102,-.117),knot,.008,.005,SCAR,4)
	_rod(knot,Vector3(.013*s,-.083,-.181),.006,.002,SCAR,4)
	_rod(knot,Vector3(.131*s,-.058,-.133),.005,0.,SCAR,4)

func _pyre() -> void:
	for s in [-1,1]:
		surface.set_uv(Vector2.ZERO)
		var heart := Vector3(0,.291,-.25)
		var fork := Vector3(.099*s,.337,-.203)
		_rod(heart,fork,.011,.007,SCAR,4)
		_rod(fork,Vector3(.122*s,.379,-.183),.007,.005,SCAR,4)
		_rod(Vector3(.122*s,.379,-.183),Vector3(.218*s,.407,-.115),.006,0.,SCAR,4)
		_rod(fork,Vector3(.181*s,.315,-.154),.005,0.,SCAR,4)
		_rod(heart,Vector3(.023*s,.195,-.204),.007,.004,SCAR,4)
		_rod(Vector3(.023*s,.195,-.204),Vector3(.127*s,.079,-.147),.004,0.,SCAR,4)
		for i in 3:
			var a := Vector3(.108*s,.48-.026*i,.096)
			var b := a+Vector3(.074*s,.044,0)
			for j in range(1,7):
				var u := j/6.
				var c := Vector3(s*(.11+u*(.28+.13*i)),.48+u*(.19-.32*i),.096+u*(1.03-.16*i))
				var e := c+Vector3(s*.066,.061,.013)*(1.-u*.75)
				surface.set_uv(Vector2(-1.,i))
				_quad(a,b,e,c,Color("d00822") if (j+i)%2 else RED)
				if j>=4: _tri(b,e,e+Vector3(.048*s,.01,.153),RED)
				a=c
				b=e
	for i in 76:
		var phase := (i+.5)/76.
		var at := Vector3(.51*sin(i*2.4),-.16+.68*fmod(i*.37,1.),.08+.36*cos(i*2.4))
		surface.set_uv(Vector2(phase,fmod(i*.43,1.)))
		var length := .016+.058*fmod(i*.31,1.)
		_tri(at,at+Vector3(.011,0,.005),at+Vector3(.018,length,.024),SCAR if i%3 else Color("ff6726"))

func _ready() -> void:
	finish = ShaderMaterial.new()
	finish.shader = Shader.new()
	finish.shader.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 pos;
uniform int livery = 0;
// Surface role in vertex alpha: plate, shoulder, mantle, weapon or neutral.
void vertex(){
	pos=VERTEX;
	int role=int(round(COLOR.a*4.));
	vec3 c=COLOR.rgb;
	bool plate=c.b>c.r && c.b>.22 && c.b-c.r>.035;
	if(livery!=0 && role<=2){
		if(role==2 && c.g<.3){
			c=c.r*(livery==1 ? vec3(.11,.58,1.39) : vec3(.14,.15,.22));
		}else if(role==2){
			c=livery==1 ? vec3(.65,.85,1.) : vec3(1.,.72,.29);
		}else if(plate && livery==2){
			c=vec3(1.,.69,.25)*min(1.,c.b*2.+.19);
		}else if(plate && role==1){
			c=vec3(.82,.91,1.)*min(1.,c.b*1.4+.41);
		}
	}
	COLOR=vec4(c,role==3 || (livery==2 && role<=1 && plate) ? 1. : 0.);
}
float grain(vec3 a){
	a=fract(a*.1031); a+=dot(a,a.yzx+33.33); return fract((a.x+a.y)*a.z);
}
void fragment(){
	vec3 c=COLOR.rgb;
	bool fire=c.r>.98 && c.b<.1;
	bool gilt=COLOR.a>.5 && c.r>.45 && c.g>c.b*1.2;
	bool steel=(c.b>c.r && c.b>.15 && c.g>c.b*.62) || gilt;
	float pit=grain(floor(pos*320.));
	float score=grain(floor(vec3(pos.x*32.,(pos.y+pos.x*.37)*510.,pos.z*45.)));
	float wear=.86+.22*pit+.12*grain(floor(pos*48.));
	float rim=pow(1.-abs(dot(NORMAL,VIEW)),3.);
	float fine=1.-smoothstep(.003,.014,length(fwidth(pos)));
	if(steel){
		wear=mix(1.,wear+step(.972,score)*.42-step(.97,pit)*.38,fine);
		// Burin cuts and a thin bright lip along each chased ogee.
		if(UV.y>0.){
			float v=UV.y;
			float a=abs(fract(UV.x*12.+.5)-.5);
			float leaf=.46*pow(max(0.,sin(3.14159*v)),1.65);
			float cut=min(abs(a-leaf),abs(a-.6*leaf));
			float aa=max(.012,fwidth(cut)*.6);
			float ink=1.-smoothstep(.012,.012+aa,cut);
			float lip=1.-smoothstep(.008,.008+aa,abs(cut-.048));
			wear*=1.+fine*(lip*.76-ink*.79);
			wear*=.63+.37*smoothstep(0.,.19,v);
		}
		EMISSION=vec3(.115,.14,.17)*rim;
	}
	if(!OUTPUT_IS_SRGB){ c=pow(c,vec3(2.2)); }
	ALBEDO=c*wear;
	ROUGHNESS=steel ? .29+.18*pit : .68;
	METALLIC=steel ? .48 : .09;
	if(fire){ EMISSION=vec3(4.,.38,.025); }
}
"""
	hip = _joint(self,"Pelvis",Vector3(0,.946,0))
	_begin()
	_shell(0,-.11,.14,.19,.132,COAL)
	_shell(0,.035,.082,.194,.15,HIDE)
	_shell(0,.055,.045,.198,.154,GOLD)
	_gem(Vector3(0,.058,-.158),.044,RED)
	_end(hip)
	torso = _joint(hip,"Cuirass",Vector3(0,.082,0))
	_build_chest()
	helm = _joint(torso,"Visage",Vector3(0,.526,-.024))
	_build_mask()
	for s in [1,-1]:
		_build_limbs(s)
	_build_cloth()
	_build_sword()
	# Vestments mounts a separate surface over each covered joint. Fit the
	# kiln order on its own mounts so strip/dress still owns their lifetime.
	for joint in [torso,helm]+arms+folds:
		joint.child_entered_tree.connect(_fit_kiln.bind(joint.get_child(0)))
	if _frenzied: frenzy(true)
	animate("idle",0.,0.)

func _joint(parent:Node3D, label:String, at:Vector3) -> Node3D:
	var n = Node3D.new()
	n.name = label
	n.position = at
	parent.add_child(n,true)
	return n

const PLATE = 0
const SHOULDER = 1
const MANTLE = 2
const WEAPON = 3
const NEUTRAL = 4
var _role: int

func _begin(role:int=PLATE) -> void:
	_role = role
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_uv(Vector2.ZERO)

func _forge() -> ArrayMesh:
	surface.index()
	var mesh := surface.commit()
	surface = null
	return mesh

func _end(parent:Node3D) -> MeshInstance3D:
	var m = MeshInstance3D.new()
	m.mesh = _forge()
	m.material_override = finish
	parent.add_child(m)
	return m

func _tri(a:Vector3,b:Vector3,c:Vector3,tint:Color) -> void:
	var n = (c-a).cross(b-a).normalized()
	if n.length_squared()<.5: return
	surface.set_normal(n)
	surface.set_color(Color(tint,_role*.25))
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color) -> void:
	_tri(a,b,c,tint)
	_tri(a,c,d,tint)

# Cross sections: height, lateral and sagittal radii, depth offset, centre drop.
func _loft(x:float, rows:Array, colors:Array, sides:int=16) -> void:
	var prev := PackedVector3Array()
	for j in rows.size():
		var r:Array = rows[j]
		var ring := PackedVector3Array()
		for i in sides:
			var a := TAU*i/sides
			var f := cos(a)
			var drop:float = r[4] if r.size()>4 else 0.
			var z:float = r[3] if r.size()>3 else 0.
			ring.append(Vector3(x+r[1]*sin(a),r[0]-drop*pow(maxf(f,0),5),z-r[2]*f))
		for i in sides:
			var h := (i+1)%sides
			if j>0: _quad(prev[i],prev[h],ring[h],ring[i],colors[(j-1)%colors.size()])
			if j==0: _tri(ring[0],ring[h],ring[i],colors[0])
			if j==rows.size()-1: _tri(ring[0],ring[i],ring[h],colors[-1])
		prev = ring

func _shell(x:float,y:float,h:float,w:float,d:float,c:Color,z:float=0.,drop:float=0.) -> void:
	var b := minf(.012,h*.22)
	_loft(x,[[y,w*.89,d*.89,z,drop],[y+b,w,d,z,drop],[y+h-b,w*.93,d*.93,z],[y+h,w*.81,d*.81,z]],[c.lightened(.19),c,c.lightened(.1)],12)

func _rod(a:Vector3,b:Vector3,r:float,q:float,c:Color,n:int=7) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.RIGHT if absf(axis.x)<.85 else Vector3.UP).normalized()
	var v := axis.cross(u)
	var last := u
	for i in range(1,n+1):
		var e := u*cos(TAU*i/n)+v*sin(TAU*i/n)
		_quad(a+r*last,b+q*last,b+q*e,a+r*e,c)
		_tri(a,a+r*last,a+r*e,c)
		_tri(b,b+q*e,b+q*last,c)
		last = e

func _gem(at:Vector3,r:float,c:Color) -> void:
	_rod(at+Vector3.BACK*r*.6,at,r*.7,r,c,6)
	_rod(at,at+Vector3.FORWARD*r*.65,r,0,c.lightened(.08),6)

func _fit_kiln(item:Node,base:MeshInstance3D) -> void:
	if not item is MeshInstance3D or item.name != &"OrderHarness": return
	var mat := item.material_override as ShaderMaterial
	if not mat or mat.get_shader_parameter("order") != 0: return
	if item.get_parent()==helm:
		_begin(NEUTRAL)
		# A tarnished open coronet, its lancets swept back against the skull.
		for i in 12:
			var a := TAU*i/12.
			var ray := Vector3(sin(a),0,-cos(a))
			var root := ray*Vector3(.129,0,.157)+Vector3.UP*.165
			var side := ray.cross(Vector3.UP)*.034
			var peak := root-ray*.042+Vector3(0,.122 if i%3==0 else .072,.028)
			var boss := root+ray*.011+Vector3.UP*.019
			_tri(root-side,boss,peak,GOLD.darkened(.42))
			_tri(root+side,boss,peak,GOLD)
			_tri(root-side,root+side,boss,IRON)
			_rod(boss,peak,.003,.0003,BONE,4)
		item.mesh=_forge()
	else:
		item.mesh=base.mesh
	item.material_override=finish

const BLACKENED = Color("252936")
const STEEL = Color("4b5565")
const BRASS = Color("997349")

# A rolled edge, chased face and recessed upper return. Row data is
# [height, half-width, depth, front drop, side drop, z, x]. Independent
# drops let the same tool sweep a wing or point a fauld over the abdomen.
func _chase(rows:Array, shades:Array, ribs:float=.035) -> void:
	const N=48
	var rings:Array[PackedVector3Array]=[]
	for r in rows:
		var ring:=PackedVector3Array()
		for i in N:
			var a:=TAU*i/N
			var f:=cos(a)
			var side:=sin(a)
			var y:float=r[0]-r[3]*pow(maxf(f,0.),5)-r[4]*side
			var scale_r:=1.+ribs*(cos(12.*a)+1.8*pow(maxf(f,0.),18))
			ring.append(Vector3(r[6]+r[1]*side*scale_r,y,r[5]-r[2]*f*scale_r))
		rings.append(ring)
	for j in rows.size()-1:
		var bottom:=rings[j]
		var top:=rings[j+1]
		var tint:Color=shades[j]
		for i in N:
			var h:=(i+1)%N
			var n:=(top[i]-bottom[i]).cross(bottom[h]-bottom[i]).normalized()
			var m:=(top[i]-bottom[i]).cross(top[h]-top[i]).normalized()
			surface.set_color(Color(tint,_role*.25))
			for k in [0,1,2,0,2,3]:
				var upper:bool=k>=2
				var next:bool=k==1 or k==2
				var idx:=h if next else i
				var v:=float(j+int(upper))/(rows.size()-1)
				surface.set_uv(Vector2(float(i+int(next))/N,v))
				surface.set_normal(m if upper else n)
				surface.add_vertex(top[idx] if upper else bottom[idx])
			surface.set_uv(Vector2.ZERO)
			if j==0: _tri(bottom[i],bottom[0],bottom[h],COAL)
			if j==rows.size()-2: _tri(top[i],top[h],top[0],tint)

func _lame(x:float,y:float,w:float,d:float,h:float,beak:float,tilt:float,z:float=0.,trim:Color=EDGE) -> void:
	_chase([[y-.005,w*.91,d*.91,beak,tilt,z,x],
		[y,w,d,beak,tilt,z,x],[y+.005,w,d,beak,tilt,z,x],
		[y+.011,w*.98,d*.98,beak,tilt,z,x],
		[y+h*.64,w*.92,d*.92,beak*.62,tilt*.56,z,x*.87],
		[y+h,w*.79,d*.79,0.,0.,z,x*.64]],
		[COAL,trim,BLACKENED,IRON,BLACKENED])

func _build_chest() -> void:
	_begin()
	_loft(0,[[-.03,.164,.123],[.08,.151,.119],[.31,.209,.14],[.475,.143,.115]],[COAL])
	for i in 3:
		_lame(0,.034+i*.064,.177+i*.014,.132+i*.014,.112,.038+i*.011,0.,-.006,BRASS if not i else STEEL)
	_chase([[.232,.185,.153,.089,0.,-.01,0.],[.238,.21,.17,.089,0.,-.01,0.],
		[.244,.215,.171,.089,0.,-.01,0.],[.29,.234,.192,.061,0.,-.01,0.],
		[.348,.25,.198,.032,0.,-.007,0.],[.407,.238,.168,0.,0.,0.,0.],
		[.481,.151,.12,0.,0.,0.,0.]],[COAL,BRASS,BLACKENED,IRON,STEEL,IRON],.018)
	for s in [-1,1]:
		for i in 3:
			var a:=Vector3(0,.208+.039*i,-.211-.006*i)
			var b:=Vector3(.106*s,.273+.041*i,-.194+.004*i)
			var c:=Vector3(s*(.214-.021*i),.389+.022*i,-.089)
			_rod(a,b,.004,.01,STEEL,4)
			_rod(b,c,.01,.001,STEEL,4)
			_rod(b,b.lerp(c,.56)+Vector3(-s*.032,.031,-.024),.005,.0004,BRASS,4)
		_gem(Vector3(s*.17,.425,-.125),.038,GOLD)
		_gem(Vector3(s*.17,.425,-.147),.024,RED)
	_rod(Vector3(0,.158,-.19),Vector3(0,.297,-.226),.002,.011,BRASS,4)
	_gem(Vector3(0,.291,-.224),.03,GOLD)
	_gem(Vector3(0,.291,-.24),.018,RED)
	_role = MANTLE
	for i in 3:
		var h:=.439+.031*i
		var w:=.206-.022*i
		var d:=.175-.009*i
		_chase([[h,w,d,.056-.011*i,.027*cos(i*PI),0.,0.],[h+.019,w+.009,d+.006,.048-.011*i,.021*cos(i*PI),0.,0.],[h+.058,w*.78,d*.82,.012,0.,0.,0.]],[RED.darkened(.44),RED.darkened(.22+i*.09)],.012)
	_end(torso)

func _build_mask() -> void:
	_begin(NEUTRAL)
	_loft(0,[[.001,.078,.09,-.018],[.09,.124,.15],[.184,.121,.144],[.234,.082,.099],[.258,.024,.045]],[COAL,COAL,IRON,EDGE],24)
	_chase([[.03,.076,.119,.038,0.,-.028,0.],[.037,.084,.133,.038,0.,-.024,0.],
		[.073,.108,.15,.034,0.,-.018,0.],[.113,.124,.16,.026,0.,-.003,0.],
		[.119,.123,.16,.026,0.,-.002,0.]],[BRASS,BLACKENED,STEEL,EDGE],.014)
	_chase([[.148,.129,.164,.029,0.,0.,0.],[.154,.133,.168,.029,0.,0.,0.],
		[.163,.131,.166,.027,0.,0.,0.],[.203,.119,.147,.011,0.,0.,0.],
		[.243,.091,.113,0.,0.,.006,0.],[.264,.055,.074,0.,0.,.008,0.],
		[.274,.013,.022,0.,0.,.011,0.]],[BRASS,BLACKENED,IRON,STEEL,IRON,EDGE],.015)
	# Overlapping nape guards stop at the hinge; leave the eye slot open.
	for i in 3:
		var last:=Vector3.ZERO
		var lip:=Vector3.ZERO
		for j in 25:
			var a:float=(j-12)*.139
			var ray:=Vector3(sin(a),0,cos(a))
			var h:=.034+.036*i-.027*pow(maxf(0.,ray.z),6)
			var b:=Vector3.UP*h+ray*Vector3(.11+.011*i,0.,.14+.011*i)
			var t:=b+Vector3.UP*.064-ray*.011
			if j:
				_quad(last,b,t,lip,IRON if i%2 else BLACKENED)
				_rod(last,b,.002,.002,BRASS if i==0 else STEEL,4)
			last=b
			lip=t
	for s in [-1,1]:
		_rod(Vector3(0,.102,-.169),Vector3(.063*s,.121,-.15),.003,.006,FIRE)
		_rod(Vector3(.063*s,.121,-.15),Vector3(.11*s,.13,-.084),.006,.001,FIRE)
		var hinge:=Vector3(.127*s,.127,-.019)
		_rod(hinge*.87,hinge+Vector3(.011*s,0.,0.),.033,.027,BRASS,10)
		_rod(hinge,hinge+Vector3(.016*s,0.,0.),.022,.012,IRON,8)
		var cheek:=Vector3(.118*s,.088,-.069)
		var tip:=Vector3(.047*s,.002,-.146)
		_tri(hinge,cheek,tip,STEEL)
		_tri(hinge,Vector3(.089*s,.024,-.056),tip,BLACKENED)
		_rod(cheek,tip,.004,.0006,EDGE,4)
		for i in 4:
			var x:float = s*(.025+.017*i)
			_rod(Vector3(x,.084,-.166+i*.011),Vector3(x*.78,.026+i*.006,-.158+i*.008),.004,.002,COAL,4)
		var a := Vector3(.102*s,.179,.005)
		var b := Vector3(.195*s,.22,.039)
		var c := Vector3(.244*s,.302,.061)
		_rod(a,b,.041,.028,BONE.darkened(.27))
		_rod(a,a.lerp(b,.39),.048,.041,GOLD)
		_rod(b,c,.03,.018,BONE.darkened(.1))
		_rod(c,Vector3(.21*s,.415,.012),.02,.001,BONE)
		_rod(c,Vector3(.315*s,.37,.134),.015,.001,BONE)
		_rod(b,Vector3(.158*s,.359,-.048),.019,.001,BONE)
		_rod(a.lerp(b,.7),Vector3(.227*s,.235,-.103),.017,.001,BONE)
	_rod(Vector3(0,-.002,-.163),Vector3(0,.148,-.178),.003,.013,EDGE,4)
	_rod(Vector3(0,.148,-.178),Vector3(0,.241,-.115),.013,.008,BRASS,4)
	_rod(Vector3(0,.241,-.115),Vector3(0,.277,-.016),.008,.002,BRASS,4)
	_end(helm)

func _build_limbs(s:int) -> void:
	var thigh := _joint(hip,"Cuisses",Vector3(.113*s,0,0))
	legs.append(thigh)
	_begin()
	_loft(0,[[-.462,.061,.071],[-.392,.078,.083],[-.267,.084,.103],[-.151,.096,.122],[-.057,.102,.124],[.01,.083,.082]],[COAL])
	_lame(0,-.369,.084,.099,.23,.032,.017*s,-.01)
	for i in 3:
		_lame(.013*s,-.223+i*.065,.107+.005*i,.133+.004*i,.112,.052,.041*s,-.002,BRASS if not i else STEEL)
		_gem(Vector3(s*(.067+.003*i),-.246+i*.065,-.117-.004*i),.009,GOLD)
	_end(thigh)
	var shin := _joint(thigh,"Greave",Vector3(0,-.43,0))
	knees.append(shin)
	_begin()
	_chase([[-.431,.059,.068,0.,0.,0.,0.],[-.39,.064,.075,0.,0.,0.,0.],[-.371,.068,.082,.016,0.,0.,0.],[-.353,.058,.073,0.,0.,0.,0.],[-.285,.056,.072,0.,0.,.003,0.],[-.193,.073,.093,0.,0.,.015,.006*s],[-.129,.083,.103,0.,0.,.02,.007*s],[-.062,.07,.082,0.,0.,0.,0.],[.026,.073,.077,0.,0.,0.,0.]],[HIDE,BRASS,IRON,BLACKENED,IRON,IRON,BLACKENED,COAL],.02)
	_lame(0,-.107,.087,.089,.077,.044,.014*s,-.009)
	_chase([[-.055,.071,.073,.052,0.,-.021,0.],[-.046,.088,.091,.05,0.,-.021,0.],[-.011,.094,.114,.015,0.,-.024,0.],[.043,.088,.091,-.02,0.,-.021,0.],[.051,.081,.088,-.02,0.,-.02,0.]],[BRASS,IRON,STEEL,EDGE])
	_gem(Vector3(s*.082,.003,-.065),.017,GOLD)
	_end(shin)
	var foot := _joint(shin,"Sabatons",Vector3(0,-.412,0))
	feet.append(foot)
	_begin()
	_sabaton(s)
	_end(foot)
	var arm := _joint(torso,"Pauldron",Vector3(.254*s,.379,0))
	arms.append(arm)
	_begin(SHOULDER)
	_loft(0,[[-.355,.046,.055,.011],[-.304,.059,.063,.008],[-.241,.061,.077],[-.183,.073,.087,-.006],[-.131,.077,.08],[0,.094,.095],[.078,.063,.069]],[COAL,COAL,BLACKENED,IRON,COAL,COAL],20)
	for i in 3:
		_lame(.012*s,-.222+i*.061,.084+.018*i,.094+.016*i,.107,.018,.044*s,0.,BRASS if not i else STEEL)
		_gem(Vector3(.055*s,-.24+i*.061,-.083-.018*i),.008,GOLD)
	_chase([[-.045,.138,.141,.055,.034*s,0.,.023*s],[-.041,.148,.154,.055,.034*s,0.,.023*s],
		[-.035,.149,.154,.055,.034*s,0.,.023*s],[-.023,.145,.151,.055,.034*s,0.,.023*s],
		[.017,.138,.146,.04,.023*s,0.,.019*s],[.067,.112,.121,.02,.016*s,0.,.011*s],
		[.102,.077,.085,0.,.009*s,0.,0.],[.122,.038,.041,0.,0.,0.,-.013*s],
		[.126,.009,.011,0.,0.,0.,-.017*s]],[COAL,BRASS,BLACKENED,IRON,IRON,STEEL,IRON,BRASS],.023)
	# Swept leaf blades with a folded spine and discoloured cutting edges.
	for i in 3:
		var root:=Vector3(.028*s,.066,.059*i-.065)
		var heel:=Vector3(.16*s,-.058,.068*i-.07)
		var keel:=root+Vector3(.087*s,.037,.018)
		var peak:=Vector3((.163+.024*i)*s,.148-.03*i,.117*i-.012)
		for side in [-1,1]:
			var wing:=root+Vector3(.057*s,-.034,.041*side)
			_tri(root,wing,keel,STEEL)
			_tri(wing,keel,peak,IRON if side<0 else BLACKENED)
			_tri(wing,heel,peak,BLACKENED)
		_rod(keel,peak,.004,.0005,EDGE,4)
		_rod(heel,peak,.003,.0005,BRASS,4)
	_end(arm)
	var fore := _joint(arm,"Vambrace",Vector3(0,-.317,0))
	elbows.append(fore)
	_begin()
	_loft(0,[[-.306,.033,.036],[-.277,.043,.045],[-.173,.047,.052],[-.091,.063,.071],[-.011,.058,.067],[.041,.044,.041]],[COAL,HIDE,COAL,COAL,COAL])
	_chase([[-.259,.05,.054,0.,.02*s,0.,0.],[-.25,.055,.056,0.,.02*s,0.,0.],[-.222,.052,.055,0.,0.,0.,0.],[-.161,.063,.067,0.,0.,.003,.005*s],[-.104,.075,.079,0.,0.,.004,.007*s],[-.065,.075,.078,-.009,-.03*s,0.,.006*s],[-.059,.071,.074,-.009,-.03*s,0.,.006*s]],[BRASS,BLACKENED,IRON,IRON,STEEL,EDGE],.03)
	_lame(0,-.246,.056,.055,.062,.012,.012*s,0.,BRASS)
	_lame(.009*s,-.041,.074,.081,.092,.032,.026*s,.009)
	_rod(Vector3(.071*s,-.005,.013),Vector3(.091*s,.002,.013),.022,.011,BRASS,8)
	_end(fore)
	var fist := _joint(fore,"Gauntlet",Vector3(0,-.324,0))
	hands_rig.append(fist)
	_begin()
	_gauntlet(s)
	_end(fist)

# Longitudinal sections follow the arch. Keep both _plant contact points.
func _sabaton(s:int) -> void:
	var prev:Array=[]
	for r in [[.1,.032,.016],[.083,.059,.048],[.014,.066,.067],[-.046,.062,.066],[-.083,.063,.042],[-.086,.062,.033],[-.122,.074,.018],[-.126,.073,.009],[-.164,.077,.004],[-.168,.076,-.007],[-.199,.067,-.009],[-.203,.066,-.017],[-.235,.042,-.023],[-.25,.012,-.041]]:
		var row:Array=[]
		for v in [Vector2(-.89,-.104),Vector2(-1,-.079),Vector2(-.94,-.068),Vector2(-.82,-.039),Vector2(-.5,-.014),Vector2(0,0),Vector2(.5,-.014),Vector2(.82,-.039),Vector2(.94,-.068),Vector2(1,-.079),Vector2(.89,-.104)]:
			var y:float=v.y if absf(v.x)>.85 else r[2]+v.y*(1.+r[2]*8.)
			row.append(Vector3(v.x*r[1]-s*.009*smoothstep(.14,.25,-r[0]),y,r[0]))
		for i in row.size():
			var h:=(i+1)%row.size()
			if prev:
				var col:Color=[COAL,HIDE,BLACKENED,IRON,STEEL,IRON,IRON,BLACKENED,HIDE,COAL,COAL][i]
				if prev[i].z-r[0]<.006 and i in range(2,8):col=EDGE
				_quad(prev[i],prev[h],row[h],row[i],col)
			if not prev or r[0]==-.25:_tri(row[0],row[i],row[h],BLACKENED)
		prev=row

# The wrist solver maps local Y onto the haft. Curl each digit across XZ,
# with a dark leather joint between the three overlapping finger scales.
func _gauntlet(s:int) -> void:
	_loft(.039*s,[[-.054,.011,.021,.009],[-.043,.021,.039,.007],[-.018,.023,.052,.006],[.023,.024,.054,.004],[.047,.02,.044,0.],[.055,.012,.028,0.]],[COAL,BLACKENED,IRON,IRON,COAL],16)
	for i in 4:
		var y:=.041-.027*i
		var r:=.0145-.001*absf(i-.8)
		var prev:=PackedVector3Array()
		for j in 22:
			var t:=j/21.
			var angle:float=-.73+t*(3.2-.085*i)
			var radial:=Vector3(s*cos(angle),0.,-sin(angle))
			var at:=radial*(.043+.005*(1.-smoothstep(0.,.32,t)))+Vector3.UP*(y-.005*t)
			var width:float=r*[.91,1.03,1.,.97,.94,.94,.82][j%7]
			width*=1.-.84*smoothstep(.89,1.,t)
			var ring:=PackedVector3Array()
			for k in 12:
				var a:=TAU*k/12.
				var crown:=1.+.29*pow(maxf(cos(a),0.),8)
				ring.append(at+width*(radial*cos(a)*crown+Vector3.UP*sin(a)))
			if j:
				for k in 12:
					var h:=(k+1)%12
					var col:Color=[COAL,STEEL,IRON,IRON,IRON,STEEL,EDGE][j%7]
					if k in range(3,9):col=COAL
					_quad(prev[k],prev[h],ring[h],ring[k],col)
					if j==21:_tri(ring[k],ring[h],at,COAL)
			if j==5:
				_rod(ring[0],ring[0]+radial*.003,.004,.002,BRASS,8)
			prev=ring
	var base:=Vector3(.023*s,.041,.042)
	for at in [Vector3(-.022*s,.052,.032),Vector3(-.047*s,.038,.004),Vector3(-.048*s,.012,-.022)]:
		_rod(base,at,.018,.015,COAL,9)
		_rod(base,base.lerp(at,.78),.021,.018,IRON,9)
		_rod(base.lerp(at,.78),base.lerp(at,.87),.018,.016,STEEL,9)
		base=at

func _build_cloth() -> void:
	var parent := torso
	# Overlapping hems mask hinge gaps. Deep torn gores break up the last strip.
	for j in 6:
		var joint := _joint(parent,"Mantle",Vector3(0,.471,.194) if not j else Vector3(0,-.157,0))
		folds.append(joint)
		_begin(MANTLE)
		for i in 32:
			var overlap := Vector3.UP*.021 if j else Vector3.ZERO
			var a := _pleat(i,j)+overlap
			var b := _pleat(i+1,j)+overlap
			var c := _pleat(i+1,j+1)+Vector3.DOWN*.157
			var e := _pleat(i,j+1)+Vector3.DOWN*.157
			var dye := RED.darkened(.23+.073*j+.082*(i%3))
			# Embroidered forked thorn, mirroring the helm.
			if j<4 and i>=7 and i<=24:
				var m := absi(i*2-31)
				if (j==0 and m in [9,15]) or (j==1 and m in [5,7,9,11,13]) or (j==2 and m in [1,3]) or (j==3 and m==1):
					var mid := (a+b)*.5+Vector3.BACK*.005
					var end := (c+e)*.5+Vector3.BACK*.005
					if j==1:
						mid = a.lerp(e,.98-(m-5)*.072)+Vector3.BACK*.005
						end = b.lerp(c,.98-(m-5)*.072)+Vector3.BACK*.005
					_rod(mid,end,.006,.005,Color("ce995d"),4)
			if j==5 and i%3==0:
				_tri(a,b,e,dye)
			else:
				_quad(a,b,c,e,dye)
			if i==1 or i==30:
				_rod(a,e,.004,.004,Color("ae5939"),4)
		_end(joint)
		parent = joint

func _pleat(i:int,j:int) -> Vector3:
	var u := (i-16)/16.
	var tear := 0.
	if j==6: tear = .182*sin(i*7.6)-.09*absf(u)
	if j==5 and i%5==2: tear = .076
	var gather:=maxf(0.,1.-j*.58)
	var ripple:=.03*sin(19*u+.29*j)+.018*cos(u*9)+.029*u*u*j
	return Vector3(u*(.197+j*.032)+.011*j,tear+gather*(.023-.045*u*u),ripple-gather*(.058+.102*u*u))

func _build_sword() -> void:
	blade = _joint(elbows[0],"Cleaver",Vector3(0,-.324,0))
	_begin(WEAPON)
	_rod(Vector3(0,0,.298),Vector3(0,0,-.19),.028,.03,HIDE,10)
	for i in 12:
		var z := .264-i*.036
		_rod(Vector3(0,0,z),Vector3(0,0,z-.009),.031,.031,GOLD if i%4==0 else COAL)
	_gem(Vector3(0,0,.303),.061,GOLD)
	for s in [-1,1]:
		_rod(Vector3(0,0,-.158),Vector3(0,s*.191,-.124),.049,.024,IRON)
		_rod(Vector3(0,s*.185,-.124),Vector3(0,s*.233,-.183),.028,.003,GOLD)
	# A thick spine, recessed fuller and a ground silver edge with missing teeth.
	var last:Array = []
	for row in [[.16,.061],[.226,.104],[.295,.077],[.358,.113],[.493,.119],[.51,.088],[.517,.12],[.771,.127],[.783,.111],[.792,.128],[.808,.103],[.827,.129],[1.098,.146],[1.125,.099],[1.136,.148],[1.273,.158],[1.341,.153],[1.402,.124]]:
		var z:float = -row[0]
		var y:float = -row[1]
		var ring:Array = []
		for s in [1,-1]:
			var side := [Vector3(.02*s,.096,z),Vector3(.033*s,.074,z),Vector3(.024*s,.051,z),Vector3(.031*s,.034,z),Vector3(.024*s,y+.044,z),Vector3(.002*s,y,z)]
			if s<0: side.reverse()
			ring.append_array(side)
		if last:
			for i in 12:
				var h := (i+1)%12
				_quad(last[h],last[i],ring[i],ring[h],[EDGE,IRON,COAL,Color("59606c"),Color("cad0d4"),EDGE,Color("cad0d4"),Color("59606c"),COAL,IRON,EDGE,IRON][i])
		last = ring
	for i in 12: _tri(last[i],last[(i+1)%12],Vector3(0,.073,-1.453),EDGE)
	for s in [-1,1]:
		for i in 6:
			var z := -.268-i*.058
			_rod(Vector3(.032*s,.025,z),Vector3(.032*s,-.037,z-.02),.006,.002,GOLD,4)
			_rod(Vector3(.032*s,-.013,z-.01),Vector3(.032*s,.008,z-.034),.004,.002,GOLD,4)
		_rod(Vector3(.03*s,.009,-1.288),Vector3(.034*s,.009,-1.288),.046,.043,COAL,12)
	_weapon = _end(blade)
	_weapons.append(_weapon.mesh)
	_weapons.append(_crescent())
	_weapons.append(_flamberge())
	_weapons.append(_longsword())
	_weapons.append(_sacrificial_halberd())
	_weapons.append(_chain_mace())
	_weapons.append(_hook_scythe())
	_weapons.append(_rune_hammer())
	flask = _joint(elbows[1],"Vial",Vector3(0,-.322,0))
	_begin()
	_shell(0,-.078,.14,.072,.071,GOLD)
	_shell(0,-.052,.094,.076,.074,FIRE)
	_shell(0,.051,.073,.033,.033,GOLD)
	_end(flask)
	flask.hide()
	sigil = _joint(elbows[1],"Litany",Vector3(0,-.435,0))
	_begin()
	for i in 24:
		var a := TAU*i/24
		var b := a+TAU/24
		_rod(Vector3(cos(a),0,sin(a))*.16,Vector3(cos(b),0,sin(b))*.16,.004,.004,FIRE,4)
		if i%3==0: _rod(Vector3(cos(a),0,sin(a))*.21,Vector3(cos(a),0,sin(a))*.095,.009,.002,FIRE,4)
	_end(sigil)
	sigil.hide()

# Each blade station runs from one cutting edge to the other. Mirror the
# ground facets across the midplane, sharing a sharp edge at either end.
func _facets(previous:Array, row:Array, colors:Array) -> void:
	if previous.is_empty(): return
	for i in colors.size():
		var a:Vector3 = previous[i]
		var b:Vector3 = previous[i+1]
		var c:Vector3 = row[i+1]
		var d:Vector3 = row[i]
		var mirror := Vector3(-1,1,1)
		_quad(a,b,c,d,colors[i])
		_quad(d*mirror,c*mirror,b*mirror,a*mirror,colors[i])

func _haft(length:float,metal:Color) -> void:
	_rod(Vector3(0,0,.26),Vector3(0,0,-length),.029,.036,HIDE,10)
	for i in 13:
		var z := .22-i*.031
		_rod(Vector3(0,0,z),Vector3(0,0,z-.012),.033,.033,metal if i%4==0 else COAL,10)
	_gem(Vector3(0,0,.27),.057,metal)

func _crescent() -> ArrayMesh:
	_begin(WEAPON)
	_haft(1.27,GOLD)
	for z in [-.21,-.27,-.89,-.95,-1.08,-1.27]:
		_rod(Vector3(0,0,z),Vector3(0,0,z-.031),.043,.044,GOLD,10)
	for s in [-1,1]:
		_rod(Vector3(.031*s,0,-.6),Vector3(.037*s,0,-1.17),.005,.016,EDGE,5)
	# Socket, cheek bosses and a diamond-section back pick.
	_rod(Vector3(0,0,-1.11),Vector3(0,0,-1.27),.077,.077,IRON,10)
	_rod(Vector3(0,.02,-1.19),Vector3(0,.112,-1.19),.087,.062,EDGE,4)
	_rod(Vector3(0,.1,-1.19),Vector3(0,.32,-1.12),.063,0,Color("aec2d3"),4)
	for s in [-1,1]:
		_rod(Vector3(0,0,-1.19),Vector3(.083*s,0,-1.19),.072,.055,GOLD,8)
		_rod(Vector3(.082*s,0,-1.19),Vector3(.096*s,0,-1.19),.041,.017,COAL,8)
		# The two beards share a root, opening into a deep V at the edge.
		var last := []
		for i in 19:
			var t := i/18.
			var z:float = -1.19+s*.319*t
			var y := -.379+.192*t*t+.27*pow(maxf(0.,1.-i/4.),2)
			var back := -.009-.178*sqrt(t)
			var depth := y-back
			var w := .053*(1.-t)
			var row := [Vector3(0,back,z),Vector3(w,back+.16*depth,z),
				Vector3(w*.78,back+.29*depth,z),Vector3(w*.6,back+.33*depth,z),
				Vector3(w*.67,back+.37*depth,z),Vector3(w*.48,back+.79*depth,z),Vector3(0,y,z)]
			_facets(last,row,[EDGE,IRON,GOLD,COAL,Color("536477"),Color("def5ff")])
			last = row
	return _forge()

# Captain Istra's flamberge: scalloped golden arrises, a chased central
# channel and a ruby set between swept, forked quillons.
func _flamberge() -> ArrayMesh:
	_begin(WEAPON)
	var sun := Color("f8bb47")
	var gleam := Color("fff1a6")
	var bronze := Color("8e471f")
	_haft(.23,sun)
	for s in [-1,1]:
		var a := Vector3(0,s*.167,-.145)
		_rod(Vector3(0,0,-.2),a,.044,.023,sun,6)
		_rod(a,Vector3(0,s*.258,-.234),.027,0,gleam,5)
		_rod(a,Vector3(0,s*.208,-.066),.019,0,GOLD,5)
		_rod(Vector3(0,0,-.203),Vector3(.052*s,0,-.203),.084,.056,sun,6)
		_rod(Vector3(.052*s,0,-.203),Vector3(.072*s,0,-.203),.042,.018,RED,6)
	var last := []
	for i in 81:
		var t := i/80.
		var z := -.207-1.286*t
		var taper := (1.-.38*t)*(1.-smoothstep(.88,1.,t))
		var y := .032*sin(t*TAU*4.)*smoothstep(0.,.17,t)*taper
		var w := (.066+.026*exp(-t*25.))*taper
		var row := []
		for v in [Vector2(-1,0),Vector2(-.68,.012),Vector2(-.18,.024),Vector2(-.09,.016),Vector2(.09,.016),Vector2(.18,.024),Vector2(.68,.012),Vector2(1,0)]:
			row.append(Vector3(v.y*taper,y+w*v.x,z))
		_facets(last,row,[gleam,sun,bronze,gleam,bronze,Color("d98a26"),gleam])
		if i%5==2 and i<64:
			for s in [-1,1]:
				for side in [-1,1]:
					_rod(Vector3(s*.024*taper,y+side*w*.18,z),Vector3(s*.017*taper,y+side*w*.56,z-.024),.004,.001,bronze,4)
		last = row
	return _forge()

# Stations are [distance along shaft, upper edge, lower edge]. A dark
# recessed groove runs between the raised ribs on both sides of the steel.
const HONED = Color("c3d0d5")
const BLUE_STEEL = Color("485465")
func _ground(rows:Array, depth:float, inlay:Color) -> void:
	var last := []
	for r in rows:
		var span:float = r[1]-r[2]
		var w := minf(depth,span*.35)
		var row := []
		for v in [Vector2(0,0),Vector2(.14,.61),Vector2(.39,1),Vector2(.43,.74),Vector2(.57,.74),Vector2(.61,1),Vector2(.86,.61),Vector2(1,0)]:
			row.append(Vector3(w*v.y,r[1]-span*v.x,-r[0]))
		_facets(last,row,[HONED,IRON,inlay,SOOT,inlay,BLUE_STEEL,HONED])
		last = row

func _socket(at:float, radius:float, stone:Color) -> void:
	var hub := Vector3.FORWARD*at
	_rod(hub+Vector3.BACK*.08,hub+Vector3.FORWARD*.08,radius,radius,IRON,10)
	for s in [-1,1]:
		var axis := Vector3.RIGHT*float(s)
		var rim := hub+axis*radius*1.14
		_rod(hub,rim,radius*1.22,radius,GOLD,8)
		_rod(rim,rim+axis*.024,radius*.79,0,stone,6)

func _pole(length:float) -> void:
	_haft(length,GOLD)
	_rod(Vector3.BACK*.25,Vector3.BACK*.53,.031,.022,COAL,8)
	_rod(Vector3.BACK*.53,Vector3.BACK*.67,.039,0,EDGE,5)
	for d in [.26,.32,length-.29,length-.23,length-.14]:
		_rod(Vector3.FORWARD*d,Vector3.FORWARD*(d+.027),.042,.044,GOLD,10)
	for s in [-1,1]:
		_rod(Vector3(.03*s,0,-.41),Vector3(.035*s,0,-length),.006,.019,BLUE_STEEL,5)

func _longsword() -> ArrayMesh:
	_begin(WEAPON)
	_haft(.2,EDGE)
	_ground([[.17,.091,-.091],[.29,.091,-.091],[.34,.067,-.067],[.42,.078,-.078],[1.29,.048,-.048],[1.55,0,0]],.027,EDGE)
	for s in [-1,1]:
		var end := Vector3(0,.249*s,-.211)
		_rod(Vector3(0,0,-.17),end,.047,.018,IRON,6)
		_rod(end,Vector3(0,.284*s,-.311),.032,0,GOLD,5)
		_rod(Vector3(.021*s,0,-.26),Vector3(.021*s,0,-1.26),.005,.001,GOLD,4)
		for i in 7:
			var a := Vector3(.021*s,0,-.37-i*.093)
			for direction in [-1,1]:
				var b := a+Vector3(-.002*s,.042*direction,-.03)
				_rod(a,b,.005,.002,GOLD,4)
				_rod(b,a+Vector3.FORWARD*.065,.003,.001,SOOT,4)
	_socket(.18,.059,RED)
	return _forge()

func _sacrificial_halberd() -> ArrayMesh:
	_begin(WEAPON)
	_pole(1.29)
	_ground([[1.25,.04,-.04],[1.37,.085,-.085],[1.41,.054,-.054],[1.76,0,0]],.03,RED)
	# A recurved beard, barbed poll and blood channels converging on the ruby.
	_ground([[.78,-.21,-.21],[.97,-.166,-.326],[1.09,-.016,-.38],[1.28,.012,-.397],[1.39,-.131,-.363],[1.52,-.174,-.29],[1.58,-.19,-.19]],.044,RED)
	_ground([[.97,.26,.26],[1.15,.21,.123],[1.18,.19,0],[1.3,.12,0],[1.32,.035,.035]],.035,GOLD)
	for s in [-1,1]:
		for i in 5:
			var root := Vector3(.034*s,-.19,-1.1-.04*i)
			_rod(root,root+Vector3(-.005*s,-.14,.042),.008,.001,SOOT,4)
			_rod(root,root+Vector3(.009*s,.044,.021),.006,.002,GOLD,4)
	_socket(1.21,.081,RED)
	return _forge()

func _chain_mace() -> ArrayMesh:
	_begin(WEAPON)
	_haft(.69,EDGE)
	_socket(.67,.052,GOLD)
	# Alternating oval links, forged in the taut part of the swing.
	for i in 7:
		var center := Vector3.FORWARD*(.744+.087*i)
		var side := Vector3.RIGHT.rotated(Vector3.FORWARD,.63+PI*.5*i)*.038
		var a := center+side
		for j in range(1,13):
			var angle := TAU*j/12.
			var b := center+side*cos(angle)+Vector3.FORWARD*.066*sin(angle)
			_rod(a,b,.013,.013,EDGE if i%2 else BLUE_STEEL,5)
			a = b
	var head := Vector3.FORWARD*1.448
	for i in 8:
		var a := PI*i/8.
		var b := PI*(i+1)/8.
		_rod(head+Vector3.BACK*.202*cos(a),head+Vector3.BACK*.202*cos(b),.202*sin(a),.202*sin(b),GOLD if i in [2,5] else IRON,12)
	for tier in [-1,0,1]:
		for j in 8:
			var axis := Vector3(1,0,.89*tier).normalized().rotated(Vector3.FORWARD,TAU*j/8.+tier*.38)
			_rod(head+axis*.17,head+axis*.212,.06,.044,COAL,6)
			_rod(head+axis*.21,head+axis*.339,.043,0,HONED,5)
	_rod(head+Vector3.FORWARD*.175,head+Vector3.FORWARD*.34,.058,0,EDGE,6)
	return _forge()

func _hook_scythe() -> ArrayMesh:
	_begin(WEAPON)
	_pole(1.38)
	# Swept crescent with a retrorse tip and a short opposing talon.
	_ground([[.39,-.55,-.55],[.65,-.516,-.602],[.87,-.436,-.581],[1.08,-.318,-.518],[1.23,-.167,-.427],[1.31,.02,-.353],[1.41,.016,-.211],[1.46,-.058,-.058]],.037,GOLD)
	_ground([[1.27,0,0],[1.33,.122,-.05],[1.41,.19,-.04],[1.57,.239,.239]],.026,EDGE)
	for s in [-1,1]:
		for i in 5:
			var a := Vector3(.032*s,-.244-.059*i+.004*i*i,-1.26+.084*i)
			_rod(a,a+Vector3(-.009*s,-.096,.009),.008,.001,SOOT,4)
	_socket(1.351,.073,COAL)
	return _forge()

func _rune_hammer() -> ArrayMesh:
	_begin(WEAPON)
	_haft(1.24,GOLD)
	var z := -1.212
	_loft(0,[[-.19,.19,.19,z],[-.15,.211,.211,z],[.15,.211,.211,z],[.19,.19,.19,z]],[EDGE,IRON,EDGE],8)
	for s in [-1,1]:
		var end := Vector3(0,s*.19,z)
		_rod(end,Vector3(0,.236*s,z),.144,.153,GOLD,8)
		_rod(Vector3(0,.236*s,z),Vector3(0,.331*s,z),.214,.22,BLUE_STEEL,8)
		_rod(Vector3(0,.331*s,z),Vector3(0,.354*s,z),.222,.19,HONED,8)
		var face := Vector3(.215*s,0,z)
		_rod(Vector3(0,0,z),face,.148,.134,GOLD,8)
		_rod(face,face+Vector3(.006*s,0,0),.123,.12,COAL,8)
		for sign_y in [-1,1]:
			var tip := face+Vector3(.008*s,.104*sign_y,0)
			_rod(tip,face+Vector3(.008*s,0,0),.008,.009,FIRE,4)
			for sign_z in [-1,1]:
				var arm := face+Vector3(.008*s,.024*sign_y,.071*sign_z)
				_rod(tip,arm,.009,.006,FIRE,4)
				_rod(arm,arm+Vector3(0,.04*sign_y,0),.006,.002,GOLD,4)
	return _forge()

# Seekable poses. No transform depends on a previous frame or the actor's world yaw.
const Sword=preload('res://sword_yard.gd')
var shown_beat: String=''
var last_phase:float=-1.
var outgoing:Array=[]
var shown_heading:=Basis.IDENTITY
var exit_clock:=0.
func animate(pose:String,p:float,t:float) -> void:
	if not blade:return
	var dance:=Sword.DANCE.has(pose)
	if not dance and shown_beat=='' and outgoing.is_empty():
		_pose(pose,p,t,-1);shown_heading=global_basis.orthonormalized();return
	var bones=[hip,torso,helm,blade]+arms+elbows+hands_rig+legs+knees+feet+folds
	if (dance and (shown_beat!=pose or p<last_phase)) or (not dance and shown_beat!=''):
		outgoing.clear()
		for joint in bones:outgoing.append(joint.transform)
		outgoing[0]=Transform3D(global_basis.orthonormalized().inverse()*shown_heading,Vector3.ZERO)*outgoing[0]
		exit_clock=t
	if dance:
		_yard_pose(pose,p)
	else:_pose(pose,p,t,-1)
	if not outgoing.is_empty():
		var u:=smoothstep(0.,.28,p) if dance else smoothstep(0.,.14,t-exit_clock)
		if u<1.:
			for i in bones.size():bones[i].transform=outgoing[i].interpolate_with(bones[i].transform,u)
		else:outgoing.clear()
	shown_beat=pose if dance else '';last_phase=p;shown_heading=global_basis.orthonormalized()

func _yard_pose(action:String,p:float)->void:
	var contact:=float(Sword.BEATS[action][0])/float(Sword.BEATS[action][1]);var t:=.40*p/contact if p<contact else .4+.6*(p-contact)/(1.-contact)
	var q:=Sword.sample(action,t);var step:Array=Sword.STEPS[action]
	var stride:=smoothstep(.025,.38,t)*(1.-smoothstep(.70,.99,t));var lift:=sin(PI*smoothstep(.025,.38,t))+sin(PI*smoothstep(.70,.99,t))
	var spin:=TAU*smoothstep(.015,.505,t) if action=='turn' else 0.
	var pivot:=Vector3(-.161,0,-.066);hip.rotation=Vector3(0,-spin,0)
	hip.position=pivot-hip.basis*pivot+hip.basis*Vector3(-q[7],q[8]+.028,-.065*stride)
	torso.rotation=Vector3(deg_to_rad(q[6]),-deg_to_rad(q[5]),q[7]*1.15)
	helm.rotation=-torso.rotation*.55
	for k in 2:
		var side:=1.-2.*k;var boot:=Vector3(side*.161,.104,-side*.066)
		if k==int(step[0]):boot+=Vector3(-step[1]*stride,step[3]*lift,step[2]*stride)
		boot=pivot+hip.basis*(boot-pivot);_plant(k,boot,.17*lift if k==int(step[0]) else 0.,-spin+side*.09,hip.basis)
	var wing:=sin(PI*smoothstep(0.,.40,t))-sin(PI*smoothstep(.40,1.,t))
	var spread:float={'thrust':-28.,'return_cut':19.,'diagonal':-24.,'turn':18.,'sweep':-15.,'overhead':17.,'rise':-24.,'slam':22.}[action]
	var steel:=torso.basis.transposed()*Basis(Vector3.UP,deg_to_rad(q[3]+wing*spread))*Basis(Vector3.RIGHT,deg_to_rad(q[4]))
	var palm:=Vector3(-q[0]*1.45,q[1]+.13,q[2])-steel.z*Vector3(.17,.085,.16)
	_grip(palm,steel,1.,Vector3.ZERO);flask.visible=false;sigil.visible=false
	for i in folds.size():folds[i].rotation=Vector3(-.16-.24*stride,-torso.rotation.y*.25,.07*lift)


func technique(id:int,p:float,t:float) -> void:
	if id<0 or id>=8: return
	equip(id)
	_pose("technique",p,t,id)

# Coordinates relative to shoulder centre. Both hands constrain one rigid
# grip; project the grip into the intersection of the two reach spheres.
func _grip(at:Vector3,steel:Basis,hold:float,free:Vector3) -> void:
	var rear := steel.z*(.29 if _equipped in [4,6] else .174)
	for pass_index in 4:
		for i in 2:
			var center := arms[i].position-rear*float(i)
			at = center+(at-center).limit_length(.633)
	for i in 2:
		var target := at if i==0 else free.lerp(at+rear,hold)
		var reach := target-arms[i].position
		var axis := reach.normalized()
		var d := clampf(reach.length(),.05,.64)
		var along := (d*d+.317*.317-.324*.324)/(2.*d)
		var pole := Vector3(.92-1.84*i,-.89,.69).slide(axis).normalized()
		var elbow := axis*along+pole*sqrt(maxf(0.,.317*.317-along*along))
		var upper := Basis(Quaternion(Vector3.DOWN,elbow.normalized()))
		var lower := Basis(Quaternion(Vector3.DOWN,(axis*d-elbow).normalized()))
		arms[i].basis = upper
		elbows[i].basis = upper.transposed()*lower
		var grip := lower.transposed()*steel
		hands_rig[i].basis = Basis.IDENTITY.slerp(grip*Basis(Vector3.RIGHT,-PI*.5),1. if i==0 else hold)
		if i==0: blade.basis = grip

# A two-link leg with a forward/outward knee pole. The sabaton rotates
# about heel or toe, not the ankle, during its ground contact interval.
func _plant(i:int,ankle:Vector3,toe:float,yaw:float,support:Basis) -> void:
	var shoe := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,toe)
	var pivot := Vector3(0,-.104,.10 if toe>0 else -.25)
	ankle += pivot-shoe*pivot
	# Solve the crouch before applying the somersault or death rotation.
	var local := support.transposed()*(ankle-hip.position)-legs[i].position
	var axis := local.normalized()
	var d := clampf(local.length(),.08,.8419)
	var along := (d*d+.43*.43-.412*.412)/(2.*d)
	var pole := Vector3(.26-.52*i,0,-1).slide(axis).normalized()
	var knee := along*axis+pole*sqrt(maxf(0.,.43*.43-along*along))
	var x := axis.cross(pole).normalized()
	var y := -knee.normalized()
	legs[i].basis = Basis(x,y,x.cross(y))
	knees[i].rotation = Vector3(-acos(clampf((d*d-.43*.43-.412*.412)/(.86*.412),-1.,1.)),0,0)
	feet[i].basis = (hip.basis*legs[i].basis*knees[i].basis).transposed()*shoe

func _pose(pose:String,p:float,t:float,id:int) -> void:
	if not blade: return
	p = clampf(p,0.,1.)
	var breath := sin(t*2.85)
	var cycle := p*TAU
	var stride := 1. if pose=="run" else 0.
	var tuck := smoothstep(0.,.27,p)*(1.-smoothstep(.74,1.,p)) if pose=="roll" else 0.
	var fall := smoothstep(.04,.94,p) if pose=="dead" else 0.
	var flinch := (1.-smoothstep(.14,1.,p)) if pose=="hurt" else 0.
	var guard := 1. if pose=="block" else 0.
	var sip := smoothstep(0.,.31,p)*(1.-smoothstep(.68,1.,p)) if pose=="drink" else 0.
	var spell := smoothstep(0.,.33,p)*(1.-smoothstep(.71,1.,p)) if pose=="cast" else 0.
	var heavy := pose=="heavy" or id in [0,5,7]
	var attack := heavy or pose=="light" or id>=0
	var contact := .5 if id>=0 else .44
	var q := p-contact
	var load := smoothstep(0.,contact-.17,p) if attack else 0.
	var drive := smoothstep(-.235,.015,q)*load
	var settle := smoothstep(.145,1.-contact,q)
	var through := smoothstep(0.,.155,q)
	var wind := load-drive
	var effort := drive*(1.-settle)
	var sweep := effort*through
	var spin := TAU*smoothstep(.03,.5,p) if id==1 else 0.
	var thrust := id in [2,4] or (_equipped==4 and pose=="light")
	var slam := id==7
	var launch := id==0
	var pull := -1. if id==3 else 1.
	var cut := smoothstep(.14,.32,p)*(1.-smoothstep(.32,.48,p)) if id==3 else 0.
	var sway := sin(t*1.53)
	var footbeat := sin(2.*cycle+.28)*stride
	var rock := cos(cycle-.77)*stride
	var shift := .104*wind-(.238 if thrust else .154)*effort+.078*sweep
	var dip := .092*guard+.11*flinch+.068*wind+.136*effort+.026*sweep+.061*spell
	if launch: dip += .103*wind-.16*effort+.17*sweep
	if slam: dip += .099*effort-.065*wind
	if id==6: dip += .072*effort
	if id==4: dip += .064*effort
	var height := .909+.009*breath-dip-.037*stride-.054*footbeat
	hip.position = Vector3(.023*sway*(1.-stride)+.046*rock+.059*wind-.058*effort-.056*guard,lerpf(height,.62,tuck)-fall*.677,shift+.072*flinch-.04*guard)
	hip.position.y += .389*smoothstep(.21,.414,p)*(1.-smoothstep(.49,.633,p))*tuck+.158*sin(PI*fall)+.026*smoothstep(.04,.21,fall)*(1.-smoothstep(.29,.6,fall))
	var pivot := .164*stride*cos(cycle)-.19*wind+.18*effort+.13*sweep
	hip.rotation = Vector3(-TAU*smoothstep(.035,.965,p) if pose=="roll" else fall*1.53,spin+pivot*pull,-.067*rock+.034*wind-.047*effort)
	var lean := -.081+.023*breath-.235*stride-.042*footbeat-.91*tuck+.36*flinch-.164*guard-.207*effort-.12*sweep+.085*wind
	if thrust: lean -= .18*effort
	if slam: lean -= .265*effort
	if launch: lean += .35*effort-.32*wind-.38*sweep
	var torque := -.65*wind+.12*effort+.54*sweep
	if heavy: torque *= .39
	if thrust: torque = -.61*wind+.16*effort
	var turn := -.11+.045*sway-.315*stride*cos(cycle-.21)+pull*torque+.21*guard-.34*spell+.31*flinch-.99*cut
	torso.rotation = Vector3(lean,turn,.115*wind-.09*effort+.21*flinch+.064*rock-.077*guard)
	helm.rotation = Vector3(-.044-.016*breath-lean*.73+.34*sip-.68*tuck-.39*flinch-.17*guard,-turn*.83-.58*pivot*pull,.027*breath-.062*rock-.088*wind+.067*effort)
	for i in 2:
		var s := 1.-2.*i
		var step_out := smoothstep(-.29,-.045,q)*load*(1.-smoothstep(.19,1.-contact,q))
		var ankle := Vector3(s*(.176+.077*guard+.049*load*(1.-settle)),.104,s*(.114+.105*guard))
		var toe := 0.
		var yaw := -s*(.19+.19*guard)
		if i==1:
			ankle.z -= step_out*(.385 if thrust else .244)
			ankle.y += .108*sin(PI*step_out)
			toe = .22*sin(PI*step_out)
		else:
			toe = -(.54 if thrust else .26)*effort
		if launch:
			ankle.y += .097*(effort-sweep)
		if id==1:
			ankle = ankle.rotated(Vector3.UP,spin)
			ankle.y += .14*absf(sin(spin*.5+i*PI))
			yaw += spin
		if stride>0.:
			var u := fposmod(p+i*.5,1.)
			var reach := smoothstep(.37,.914,u)
			var lift := smoothstep(.218,.49,u)*(1.-smoothstep(.59,1.,u))
			var travel := 3.91*minf(u,.25)+.092*smoothstep(.25,.39,u)
			ankle = Vector3(.126*s,.104+.278*lift,-.358+travel-1.17*reach+.1005*smoothstep(.914,1.,u))
			toe = .29*(1.-smoothstep(0.,.092,u))-.97*smoothstep(.122,.419,u)+1.26*smoothstep(.55,.94,u)
			yaw = -.073*s
		_plant(i,ankle,toe,yaw,Basis.IDENTITY if tuck+fall>0. else hip.basis)
		if tuck+fall>0.:
			var folded := Vector3(2.13+.14*s,0,s*.063) if tuck>0. else Vector3(.13,0,s*.20)
			legs[i].basis = legs[i].basis.slerp(Basis.from_euler(folded),tuck+fall)
			knees[i].rotation.x = lerpf(knees[i].rotation.x,-2.19 if tuck>0. else -.19,tuck+fall)
			feet[i].basis = (legs[i].basis*knees[i].basis).inverse()*Basis(Vector3.UP,-s*.135)*Basis(Vector3.RIGHT,-.39*tuck-.24*fall-.143*sin(PI*fall))
	hip.position.y += .018*smoothstep(0.,.08,fall)*(1.-smoothstep(.2,.4,fall))
	# Hips lead the hands; the cutting edge follows through without pausing.
	var recover := smoothstep(.177,1.-contact,q)
	var arc := smoothstep(-.143,.143,q)*2.
	var power := load*(1.-recover)
	wind = power*maxf(1.-arc,0.)
	sweep = power*maxf(arc-1.,0.)
	var hit := power-wind-sweep
	var point := Vector3(.105+.016*sway,.112+.018*breath,-.434)
	var raised := Vector3(.21,.401,-.318)
	var strike := Vector3(.089,.487,-.592)
	var finish_at := Vector3(-.202,.245,-.357)
	if heavy:
		raised = Vector3(.094,.902,-.232)
		finish_at = Vector3(-.04,.264,-.513)
	if stride>0.:
		point += Vector3(.074+.092*rock,.081-.048*cos(2.*cycle),.06+.045*sin(cycle))
	if guard>0.: point = Vector3(.13,.338+.022*breath,-.496)
	var pitch := -.24+.035*breath+(.18 if _equipped in [1,4,5,6,7] else 0.)
	var angles := Vector3(pitch,-.54+.049*sway,.16)
	angles += stride*Vector3(.31+.106*sin(cycle-.64),-.33+.22*rock,.32)
	if guard>0.: angles = Vector3(.67+.045*breath,1.29+.087*sway,-.63)
	var cock := Vector3(.53,-1.99,-1.14)
	var edge := Vector3(.01,0,-1.21)
	var follow := Vector3(-.24,1.79,-1.37)
	if heavy:
		cock = Vector3(2.57,-.18,.09)
		edge = Vector3(-.075,0,0)
		follow = Vector3(-.23,.31,-.16)
	elif thrust:
		raised = Vector3(.286,.209,-.288)
		cock = Vector3(.16,-.24,.89)
		strike = Vector3(.068,.574,-.567)
		edge = Vector3(.089,0,1.21)
		finish_at = Vector3(.07,.53,-.54)
		follow = Vector3(.043,.056,1.78)
	elif _equipped in [1,5,7]:
		cock = Vector3(.84,-2.28,-.87)
		follow.y = 2.04
	elif _equipped==6:
		cock = Vector3(-.19,-1.88,-1.73)
		edge.x = -.12
		follow.x = .42
	elif _equipped==3:
		cock.x = 1.19
		edge.z = -.91
	match id:
		0: # Under the guard, then snap up over the crown.
			raised = Vector3(.212,.026,-.336)
			cock = Vector3(-.32,-1.03,2.81)
			strike = Vector3(.052,.34,-.605)
			edge = Vector3(.08,0,PI)
			finish_at = Vector3(.019,.91,-.206)
			follow = Vector3(2.22,.046,3.26)
		1:
			raised = Vector3(.22,.36,-.49)
			cock = Vector3(.21,-1.12,-1.57)
			edge.z = -PI*.5
		3: # Reverse the edge after the first diagonal.
			raised = Vector3(.23,.602,-.318)
			cock = Vector3(.86,-1.45,-.89).lerp(Vector3(.67,1.86,1.18),smoothstep(.16,.32,p))
			strike.x = -.013
			edge.z = 1.09
			follow = Vector3(-.34,-1.75,1.17)
			finish_at.x = .244
		4:
			raised.y = .052
			cock = Vector3(-.13,-.36,.22)
			edge = Vector3(.018,0,.12)
			follow = Vector3(.19,.038,.39)
		5: # Orbit above the helm and break down the centre.
			cock = Vector3(.91,-.28,0)
			edge.x = -.345
			follow.x = -.33
		6:
			raised.y = .069
			strike.y = .305
			edge = Vector3(-.228,0,-1.57)
			follow = Vector3(-.07,1.81,-1.82)
		7:
			cock.x = 2.94
			strike = Vector3(.08,.354,-.584)
			edge.x = -.322
			follow = Vector3(-.23,.05,0)
			finish_at.y = .39
	var hands := raised.lerp(strike,smoothstep(-.198,.02,q)).lerp(finish_at,through)
	point = point.lerp(hands,power).lerp(Vector3(-.19,.657,-.386),cut)
	angles = angles*(1.-power)+cock*wind+edge*hit+follow*sweep
	if id==5: angles.y += TAU*smoothstep(.01,.385,p)
	var release := maxf(maxf(sip,spell),maxf(flinch,fall))
	point = point.lerp(Vector3(.38,-.083,-.208),release).lerp(Vector3(.23,.385,-.39),tuck)
	angles = angles.lerp(Vector3(-.096,-1.14,.2),release).lerp(Vector3(0,-1.57,0),tuck+fall)
	var free := Vector3(-.48,-.157,-.048).lerp(Vector3(-.065,.53,-.321),sip).lerp(Vector3(-.141,.476,-.607),spell)
	var steel := (hip.basis if pose in ["roll","dead"] else Basis(Vector3.UP,spin))*Basis.from_euler(angles)
	_grip(point,(hip.basis*torso.basis).transposed()*steel,1.-release,free)
	flask.visible = sip>.06
	flask.basis = (torso.basis*arms[1].basis*elbows[1].basis).inverse()*Basis.from_euler(Vector3(1.52*sip,0,-.71*sip))
	sigil.visible = spell>.03
	sigil.rotation.y = t*4.
	sigil.scale = Vector3.ONE*maxf(.001,spell)
	for i in folds.size():
		var wave := sin(t*(4.+stride*5.)-i*.81)
		folds[i].scale.z = 1.-.77*fall
		var trail := smoothstep(-.2,.06,q-.033*i)*(1.-smoothstep(.08,.29,q-.033*i)) if attack else 0.
		var angle := -.41-.52*stride+lean*-.55-.37*trail if not i else .049-.047*trail
		wave += .73*stride*sin(2.*cycle-.82*i)+.56*trail*pull
		folds[i].rotation = Vector3(lerpf(lerpf(angle+.059*wave,-.72,tuck),.194 if not i else .011,sqrt(fall)),(-.09*turn+.028*wave)*(1.-fall),.041*sin(t*3.2-i*.56)*(1.-fall))
func ride():
	for i in 2:
		legs[i].rotation=Vector3(1.28,0.0,(-1.0 if i==0 else 1.0)*0.78)
		knees[i].rotation.x=-1.52
	hip.rotation.x=-0.13

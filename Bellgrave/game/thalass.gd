extends Node3D
## Undertow. Feet at zero, -Z forward. Rig recipes are authored face-on (+Z).
var kind = 0
static func V(x:float,y:float,z:float)->Vector3: return Vector3(x,y,z)
const K = Color('101020')
const H = Color('263447')
const SEA = Color('467174')
const SKIN = Color('91aea0')
const B = Color('eddbad')
const G = Color('c28b47')
const R = Color('872637')
const C = Color('f15e48')
const W = Color('663d65')
const E = Color(.36,1,.88,0)
const FIRE = Color(1,.34,.11,0)
const SIDES = [-1,1]
static var library := {}
static var ink: ShaderMaterial
static var brine: ShaderMaterial
var rig := {}
var rest := {}
var root: Node3D
var at: Vector3
var verts := PackedVector3Array()
var norms := PackedVector3Array()
var shades := PackedColorArray()
var idx := PackedInt32Array()

func _ready():
	root=Node3D.new()
	add_child(root)
	root.rotation.y=PI
	root.scale*= [1.,1.,1.,1.09,1.,1.,1.69,1.52,1.64,1.72,1.6][kind]
	if not ink:
		ink=ShaderMaterial.new()
		ink.shader=Shader.new()
		ink.shader.code="""shader_type spatial;
render_mode diffuse_toon,specular_toon;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 float facing=max(0.,dot(NORMAL,VIEW));
 float stroke=sin(450.*local.y+179.*local.x+48.*local.z);
 float edge=smoothstep(.1,.28,facing);
 float etch=step(.68,stroke)+.46*step(.72,sin(316.*local.y-265.*local.x));
 float plane=dot(NORMAL,normalize(vec3(-.56,.75,.42)));
 float wash=.36+.38*smoothstep(-.25,.06,plane)+.22*smoothstep(.53,.76,plane);
 ALBEDO=COLOR.rgb*wash*mix(.06,1.,edge)*(1.-.34*etch*(1.-smoothstep(.24,.76,plane)));
 ROUGHNESS=.66;
 SPECULAR=.23*edge;
 EMISSION=COLOR.rgb*((1.-COLOR.a)*2.4+.085*edge)+vec3(.02,.05,.065)*edge*(1.-facing);
}"""
	if kind>=6 and not brine:
		brine=ShaderMaterial.new()
		brine.shader=Shader.new()
		brine.shader.code="""shader_type spatial;
varying vec3 tissue;
void vertex(){ tissue=VERTEX; }
void fragment(){
 vec3 p=tissue*vec3(28.,43.,31.);
 float grain=dot(sin(p+2.1*sin(p.yzx*.58)),cos(p.zxy*.71))*.33;
 float folds=sin(p.y*2.1+grain*6.+p.x*.8);
 float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
 float metal=smoothstep(.18,.36,COLOR.r-COLOR.b)*step(.35,COLOR.g);
 float lamp=1.-COLOR.a;
 vec3 dye=COLOR.rgb*COLOR.rgb;
 float marbling=sin(3.2*p.z+4.7*p.x+6.*grain)*sin(4.*p.y+grain);
 ALBEDO=dye*(.54+.22*grain+.055*folds+.058*marbling);
 ROUGHNESS=.37+.09*grain+.038*folds+.05*marbling-.085*metal;
 SPECULAR=.49;
 METALLIC=.48*metal;
 CLEARCOAT=.39;
 CLEARCOAT_ROUGHNESS=.23;
 EMISSION=dye*(.08+lamp*2.1)+vec3(.035,.088,.096)*rim;
}"""
	if not library.has(kind):
		library[kind]=[]
		if kind in [1,4,9]: _beast()
		else: _upright()
		_flush()
	for item in library[kind]:
		var part=MeshInstance3D.new()
		part.mesh=item[3]
		part.name=item[0]
		var parent:Node3D=rig.get(item[1],root)
		parent.add_child(part)
		part.position=item[2]-rest.get(item[1],Vector3.ZERO)
		rest[item[0]]=item[2]
		rig[item[0]]=part
	animate('idle',0,0)

func _part(id:String,pivot:Vector3,parent='body'):
	_flush()
	if kind>=6 and parent=='body' and (id in ['head','pearl'] or id.begins_with('arm') or id.begins_with('fin') or (kind==7 and id.begins_with('eel'))):
		parent='spine'
	at=pivot
	library[kind].append([id,parent,at,null])

func _flush():
	if verts.is_empty(): return
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=verts
	data[Mesh.ARRAY_NORMAL]=norms
	data[Mesh.ARRAY_COLOR]=shades
	data[Mesh.ARRAY_INDEX]=idx
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.surface_set_material(0,brine if kind>=6 else ink)
	library[kind].back()[3]=mesh
	verts=PackedVector3Array()
	norms=PackedVector3Array()
	shades=PackedColorArray()
	idx=PackedInt32Array()

# Parallel-transport rings along each tendon. Elliptic radii permit flat fins,
# cheek planes and blade edges without separate materials or draw calls.
func _tube(path:Array,radii:Array,col:Color,n:=7,flat:=1.):
	var u:=Vector3.RIGHT
	var prev:=Vector3.ZERO
	for i in path.size():
		var a:Vector3=path[maxi(0,i-1)]
		var b:Vector3=path[mini(path.size()-1,i+1)]
		var d:Vector3=(b-a).normalized()
		if i==0 and absf(u.dot(d))>.86: u=Vector3.UP
		if i: u=Quaternion(prev,d)*u
		var v:=d.cross(u).normalized()
		u=v.cross(d)
		prev=d
		var slope:float=(radii[mini(i+1,path.size()-1)]-radii[maxi(0,i-1)])/maxf(.001,a.distance_to(b))
		var start=verts.size()
		for j in n:
			var theta=TAU*j/n
			var x=u*cos(theta)
			var y=v*sin(theta)
			verts.append(path[i]-at+(x+y*flat)*radii[i])
			norms.append((x+y/flat-d*slope).normalized())
			shades.append(col)
			if i:
				var h=start+j
				var k=start+(j+1)%n
				idx.append_array(PackedInt32Array([h-n,h,k,k,k-n,h-n]))

func _o(p:Vector3,r:Vector3,c:Color,n:=10):
	var axis=Vector3.UP*r.y
	_tube([p-axis,p-axis*.78,p-axis*.38,p+axis*.16,p+axis*.68,p+axis],[0,r.x*.63,r.x*.93,r.x,r.x*.74,0],c,n,r.z/r.x)

func _tip(a:Vector3,b:Vector3,r:float,c:Color,flat:=1.):
	_tube([a,a.lerp(b,.28),b],[r*.65,r,0],c,6,flat)

func _line(a:Vector3,b:Vector3,r:float,c:Color):
	_tube([a,b],[r,r],c,5)

func _ring(p:Vector3,x:float,y:float,r:float,c:Color):
	var points=[]
	var radii=[]
	for i in 21:
		var a=TAU*i/20
		points.append(p+V(x*cos(a),y*sin(a),0))
		radii.append(r)
	_tube(points,radii,c,6)

func _maw(p:Vector3,r:float):
	_o(p,V(r,r,r*.34),K)
	_ring(p,r,r,r*.16,R)
	for i in 16:
		var a=TAU*i/16
		var t=V(cos(a),sin(a),0)*r
		_tip(p+t*.96,p+t*(.42+.23*(i%2))+Vector3.BACK*r*.54,r*.135,B)

func _leg(s:int,j:int,hip:Vector3,w:float):
	_part('leg'+str(s)+str(j),hip)
	var knee=V(hip.x*1.24,hip.y*.53,hip.z+.105)
	var ankle=V(hip.x*1.43,.115,hip.z-.08)
	var c:Color=SEA if kind in [0,6,9] else H
	_tube([hip+Vector3.UP*.07,hip,hip.lerp(knee,.42),knee,knee.lerp(ankle,.34),ankle,ankle-Vector3.UP*.079],[0,w,w*1.07,w*.66,w*.88,w*.49,0],c,9)
	if kind>=6:
		var plate=G if kind==8 else H
		for side in SIDES:
			_curve([hip,knee+V(.57*side,0,.37)*w,ankle+V(.42*side,.31,.52)*w,ankle+V(.54*side,-.11,1.19)*w],[w*.31,w*.23,w*.15,0],plate)
		_tube([knee+V(0,.94,.18)*w,knee+V(0,.25,.63)*w,knee+V(0,-.38,.76)*w,knee+V(0,-1.31,.79)*w],[0,.72*w,.52*w,0],plate,10,.56)
		for i in 3:
			var p=ankle+V(0,.081+i*.051,.013)
			_tube([p+V(-w*.56,.02,0),p+V(0,0,w*.68),p+V(w*.56,.02,0)],[.011,.019,.011],G if kind==8 else SEA)
	else: _o(knee+Vector3.BACK*w*.43,V(.69,.84,.64)*w,G if kind==3 else K)
	_o(ankle+V(0,-.033,.066),V(w*.78,.095,w*1.45),K)
	for i in range(-1,2):
		_tip(ankle+V(i*w*.44,-.04,w),ankle+V(i*w*.67,-.095,w*1.94+.06-abs(i)*.05),w*.25,B)

func _beast():
	var organ=kind==9
	var wolf=kind==1
	var c:Color=R if wolf else (SEA if organ else W)
	_part('body',V(0,.67,0),'')
	_tube([V(0,.76,-.9),V(0,.71,-.62),V(0,.68,-.27),V(0,.76,.16),V(0,.83,.44),V(0,.88,.78)],[0,.29,.22,.37,.39,.1],c,14,1.28)
	for i in 7:
		var z=.45-i*.17
		var h=1.2-i*.051
		for s in SIDES:
			_tube([V(0,h,z),V(s*.26,h-.1,z),V(s*.34,h-.33,z-.07),V(s*.27,h-.51,z+.03)],[.03,.068,.049,0],G if wolf else B,6)
		if not organ: _tip(V(0,h-.1,z),V(0,h+.25-i*.02,z-.27),.083,K)
	if organ:
		_part('spine',V(0,.78,.08))
		_o(V(0,.91,.36),V(.41,.425,.47),SEA,16)
		for i in range(-5,6):
			var x=i*.145
			var top=V(x,2.28-absf(x)*.91+.15*(i%2),-.35)
			_tube([V(0,.8,0),V(x*.79,1.2,-.27),top-Vector3.UP*.14,top-Vector3.UP*.1,top],[.12,.063,.064,.089,.076],G,10)
			_o(top,V(.075,.018,.075),K)
			for j in 3:
				_ring(top+V(0,-.095-j*.043,.07),.043,.028,.008,H)
			_tube([V(0,.97,.16),V(x*.72,1.24,-.13),top+V(.024,-.33,.066),top+V(0,-.12,.085)],[.056,.036,.022,.004],R)
			_line(top-Vector3.UP*.32+Vector3.BACK*.065,top-Vector3.UP*.16+Vector3.BACK*.065,.019,FIRE)
			_tip(top+Vector3.FORWARD*.06,top+Vector3.UP*.22,.038,B)
	for s in SIDES:
		for j in 2: _leg(s,j,V(s*.24,.72,.39-j*.92),.159 if wolf else .13)
	_part('tail',V(0,.72,-.56))
	_tube([at,V(.06,.62,-.92),V(.21,.63,-1.28),V(.26,.91,-1.48),V(.13,1.13,-1.51)],[.174,.128,.093,.078,0],c,10)
	if organ:
		for s in SIDES: _tip(V(.21,.92,-1.45),V(.21+s*.62,1.25,-1.61),.17,SEA,.27)
	_part('head',V(0,.87,.49))
	if kind==4:
		_tube([at,V(0,.86,.79),V(0,.69,1),V(0,.71,1.22)],[.29,.25,.16,.29],W,14)
		for i in 5: _ring(V(0,.85-.034*i,.72+i*.09),.26-.014*i,.265-.014*i,.023,R)
		_maw(V(0,.71,1.23),.275)
	elif organ:
		_leviathan()
	else:
		_o(V(0,.9,.78),V(.35,.35,.39),H)
		_o(V(0,.82,1.065),V(.23,.156,.28),c)
		_o(V(0,.85,1.293),V(.153,.095,.084),K)
		for s in SIDES:
			_tip(V(.2*s,1,.65),V(.39*s,1.47,.43),.136,c,.64)
			for i in 3:
				_o(V(s*(.155+.061*i),.984+i*.024,1.086-i*.078),V(.05,.038,.04),FIRE)
				_tip(V(.18*s,1.063-i*.095,.95),V((.51+i*.06)*s,1.31-i*.16,.53),.119,c,.62)
			for i in 6: _tip(V(.167*s,.77,.82+i*.081),V(.153*s,.61-.081*float(i%3==2),.87+i*.081),.036,B)
		_part('jaw',V(0,.73,.78),'head')
		_o(V(0,.65,1),V(.208,.081,.31),K)
		for i in 7: _tip(V((i-3)*.043,.668,1.24),V((i-3)*.05,.76,1.28),.023,B)
	for s in SIDES:
		_part('fin'+str(s),V(s*.28,.81,.34))
		var q=V(s*.64,.73,.86)
		if wolf:
			_tube([at,V(s*.65,.52,.57),q],[.135,.084,.165],R)
			_o(q,V(.213,.193,.25),C)
			for j in SIDES:
				_tube([q,q+V(.17*j,.04,.17),q+V(.14*j,.11,.39),q+V(.034*j,.16,.57)],[.117,.101,.065,0],R)
				for i in 3: _tip(q+V(.135*j,.05,.2+i*.073),q+V(.04*j,.07,.23+i*.073),.026,B)
		elif organ:
			for i in 7:
				var ray=V(s*(1.31-i*.074),1.48-i*.166,.15-i*.217)
				var knuckle=V(s*.67,1-i*.063,.41-i*.145)
				_tube([at,knuckle,knuckle.lerp(ray,.54)+V(0,.14,0),ray],[.11,.142,.092,0],SEA if i%2 else H,9,.4)
				_tube([at,knuckle+V(0,.07,.07),knuckle.lerp(ray,.54)+V(0,.19,.04),ray],[.047,.038,.022,0],B)
		else:
			_tube([at,V(s*.48,.96,.72),V(s*.55,1.17,.97),V(s*.45,1.2,1.14)],[.107,.061,.05,.08],W)
			_maw(V(s*.45,1.2,1.14),.094)

func _upright():
	var w:float=[.29,0,.25,.36,0,.24,.48,.27,.4,0,.235][kind]
	var cloth:Color=[SEA,K,K,H,K,R,SEA,SKIN,H,K,W][kind]
	_part('body',V(0,.84,0),'')
	if kind>=6:
		_o(V(0,.913,0),V(w*.84,.26,w*.63),cloth,16)
		_part('spine',V(0,1.035,0))
		_tube([V(0,.91,0),V(0,1,0),V(0,1.18,0),V(0,1.39,0),V(0,1.49,0),V(0,1.61,.074)],[0,w*.62,w*.84,w,w*.84,.093],cloth,18,.74)
		_thorax(w)
	else:
		_tube([V(0,.67,0),V(0,.84,0),V(0,1,0),V(0,1.18,0),V(0,1.39,0),V(0,1.49,0),V(0,1.61,.074)],[0,w*.86,w*.62,w*.84,w,w*.84,.093],cloth,16,.74)
	for s in SIDES:
		for i in 5:
			var y=1.43-i*.08
			_tube([V(s*w*.71,y+.044,-w*.31),V(s*w*(1-i*.06),y,0),V(s*w*.64,y-.041,w*(.59-i*.027)),V(.01*s,y-.105,w*(.74-i*.033))],[.02,w*.095,w*.091,.008],B if kind in [6,7] else (G if kind==8 else H),6)
	if kind in [7,8,10]: _part('mantle',V(0,.98,0))
	for s in SIDES:
		if kind in [2,5,7,8,10]:
			for i in 6:
				var a=i*.5
				var d=V(s*sin(a),0,cos(a))
				_tube([V(0,1.1,0)+d*w*.46,V(0,.8,0)+d*w*.76,V(0,.54,-.065)+d*w,V(0,.17+.23*absf(cos(i*2)),-.21)+d*w*1.23],[.058,.105,.107,0],R if kind==8 else cloth,6,.53)
	match kind:
		0:
			# Torn diamond mesh, wrapped continuously over the back.
			for i in 12:
				for s in SIDES:
					var points=[]
					for j in 8:
						var a=i*PI/6+s*j*PI/12
						var r:float=[.17,.35,.36,.333,.303,.27,.308,.337][j]
						points.append(V(r*cos(a),1.56-j*.13+.04*sin(a*3),r*sin(a)*.82))
					_tube(points,[.012,.011,.009,.009,.009,.01,.01,.009],G,4)
				_o(points_end(i),V(.032,.056,.032),B,6)
		2:
			for s in SIDES:
				_tube([V(s*.19,1.52,0),V(s*.13,1.35,.19),V(.08*s,.8,.226),V(.14*s,.24,.3)],[.055,.08,.061,.026],R,6,.26)
				for i in 7: _line(V(s*.115,1.33-i*.131,.242),V(s*.05,1.33-i*.131,.242),.011,G)
		3:
			for s in SIDES:
				_o(V(s*.21,1.37,-.291),V(.152,.46,.164),G)
				_tube([V(.23*s,1.77,-.31),V(.46*s,1.88,-.13),V(.49*s,1.49,.09),V(.2*s,1.57,.18)],[.049,.05,.054,.065],K)
				for i in 6: _o(V(s*(.31-.019*i),1.44-.082*i,.17),V(.066,.061,.054),E if i%3==0 else SEA,7)
		6:
			for s in SIDES:
				_tube([V(0,1.26,-.2),V(.19*s,1.71,-.44),V(.52*s,1.98,-.65),V(.92*s,2.14,-.72)],[.238,.184,.171,0],SEA,10,.39)
		8:
			_part('sash',V(0,1.37,.28),'spine')
			for i in 5: _o(V(0,1.36-i*.078,.289-i*.017),V(.035,.035,.035),G,6)
		10:
			_part('halo',V(0,1.65,-.24),'spine')
			_ring(V(0,1.65,-.24),.59,.59,.019,G)
			for i in 24:
				var d=V(cos(i*PI/12),sin(i*PI/12),0)
				_tip(V(0,1.65,-.24)+d*.57,V(0,1.65,-.24)+d*(.68+.12*(i%2)),.031,B)
			_part('pearl',V(0,1.24,.39))
			_ring(at,.182,.182,.018,E)
			_o(at,V(.17,.17,.17),K,18)
			_o(at+V(.066,.083,.13),V(.03,.028,.024),E)
	_head()
	for s in SIDES:
		if kind!=10: _leg(s,0,V(w*.49*s,.844,0),w*.42)
		_arm(s,w,cloth)
		if kind in [7,10]:
			for i in 4:
				var y=1.36 if kind==7 else .86
				_part('eel'+str(s)+str(i),V(.13*s,y,-.07))
				var end=V(s*(.58+.19*sin(i)),2.02-i*.47,.46)
				var bend=V(s*(.77+.17*sin(i)),2.16-i*.54,-.17)
				if kind==10:
					bend=V(s*(.39+i*.083),.099,.59-i*.38)
					end=V(s*(.79+i*.145),.26+i*.39,.72-i*.4)
				var mid=bend.lerp(end,.51)+V(s*.22,-.062,0)
				var flesh=W if kind==10 else R
				var start=at
				if kind==10:
					bend.y=.19+i*.075
					mid=bend.lerp(end,.56)+V(s*.195,.04,.06)
				var bow=start.lerp(bend,.52)+V(.08*s,.085,-.18)
				var hinge=bend.lerp(mid,.31)
				_curve([start,bow,bend,hinge],[.123,.112,.094,.077],flesh)
				_o(hinge,V(.082,.082,.082),flesh)
				_part('whip'+str(s)+str(i),hinge,'eel'+str(s)+str(i))
				var curl=end+V(-s*.13,.12,.09)
				if kind==7:
					_curve([hinge,mid,end-V(0,0,.117),end],[.079,.074,.078,.091],flesh)
					_maw(end,.101)
					_ring(end+V(0,0,.011),.116,.114,.012,SKIN)
					for j in 6:
						var spot=mid.cubic_interpolate(end-V(0,0,.117),hinge,end,j*.17)
						_o(spot,V(.078,.078,.078),R if j%2 else Color('532032'),8)
				else:
					_curve([hinge,mid,end,curl,curl+V(-s*.086,-.11,.086)],[.079,.072,.054,.029,0],flesh)
					for j in 7:
						var cup=mid.cubic_interpolate(end,hinge,curl,j*.15)+V(s*.013*(1-2*(j%2)),0,.057)
						_o(cup,V(.027,.031,.018),SKIN,7)
						_o(cup+V(0,0,.014),V(.015,.018,.007),K,6)

func _arm(s:int,w:float,c:Color):
	_part('arm'+str(s),V(s*w,1.397,0))
	var elbow=at+V(.142*s,-.329,.014)
	var hand=elbow+V(-s*.03,-.265,.24)
	if kind==5:
		elbow=at+V(.136*s,-.122,.325)
		hand=V(.22,1.421,.709) if s==1 else V(.12,1.421,.37)
	elif kind==10: hand=V(.337*s,1.23,.41)
	elif kind==6: hand+=V(.14*s,-.22,.09)
	var r=w*.369
	_tube([at+V(0,.086,0),at,at.lerp(elbow,.55),elbow,elbow.lerp(hand,.35),hand],[0,r*1.33,r,r*.66,r*1.14,r*.65],c,10)
	if kind>=6:
		var flesh=SKIN if kind in [7,10] else H
		var wrist=elbow.lerp(hand,.78)
		_tube([wrist,hand,hand+V(0,-.76,.27)*r,hand+V(0,-1,.4)*r],[r*.77,r*.92,r*.81,0],flesh,10,.68)
		for j in 4:
			var d=(j-1.5)*s
			var knuckle=hand+V(d*.43,-.49,.39)*r
			var nail=knuckle+V(d*.16,-1.08+.18*abs(d),.58)*r
			if s==1 and kind==8: nail=hand+V(d*.39,-.16,.83)*r
			_curve([elbow+V(d*.24,0,.58)*r,wrist+V(d*.31,0,.72)*r,knuckle,knuckle+V(d*.11,-.46,.38)*r,nail],[.006,.011,.236*r,.184*r,.128*r],flesh)
			_curve([nail,nail+V(-s*.11,-.24,.16)*r,nail+V(-s*.27,-.41,-.14)*r],[.14*r,.11*r,0],B)
		_curve([hand,hand+V(-s*1.04,-.13,.03)*r,hand+V(-s*1.17,-.57,.54)*r,hand+V(-s*.7,-.72,.81)*r],[.37*r,.29*r,.19*r,0],flesh)
		for j in 3:
			var p=elbow.lerp(hand,.28+j*.154)
			_tube([p+V(-r,.042,0),p+V(0,-.02,r*1.15),p+V(r,.042,0)],[.015,.024,.015],G if kind in [6,8] else R)
		if kind==6:
			for j in 7:
				var p=wrist+V(s*(.094+.039*j),-.069*j,.075+.087*sin(j*.53))
				_ring(p,.047 if j%2 else .021,.067,.014,G if j==0 else H)
	else:
		_o(hand,V(r,r*1.16,r),SKIN if kind==0 else K)
		for j in range(-2,3):
			var p=hand+V(j*r*.34,-.025,r*.47)
			_tube([p,p+V(.01*j,-r,.048),p+V(-.02*s,-r*1.41,.09)],[.026,.021,0],B,5)
	if kind in [8,3]:
		for i in 3:
			_o(at+V(s*i*.047,.071-.081*i,0),V(.221,.126,.232),H if i!=1 else G)
			for j in 4: _tip(at+V(s*(.12+.034*j),.093,.15-.071*j),at+V(s*(.19+.07*j),.31-.048*j,.18-.086*j),.044,G)
	if kind==7: _tip(hand,hand+V(s*.16,.19,.58),.061,B,.28)
	if s<0: return
	match kind:
		0:
			_tube([hand,hand+V(.072,-.12,.39),hand+V(.064,-.086,.58),hand+V(.035,.116,.64),hand+V(0,.24,.46)],[.035,.044,.056,.047,0],B)
		2:
			var d=V(0,.36,.93)
			_line(hand-d*.821,hand+d*.944,.032,G)
			_tip(hand+d*.84,hand+d*1.31,.086,B,.56)
			for j in SIDES: _tip(hand+d*1.15,hand+d*.84+V(.144*j,0,0),.039,B)
		3:
			_o(hand,V(.205,.234,.226),G)
			for i in 10:
				var d=V(cos(i*PI/5),sin(i*PI/5),.39)
				_tip(hand+d*.172,hand+d*.341,.052,E)
		5:
			for j in SIDES:
				var end=hand+V(.124*j,.81*j,-.243)
				_tube([hand,hand+V(.08*j,.38*j,.036),end, end+V(0,j*.111,.05)],[.031,.055,.029,0],C)
				for i in 4: _tip(hand+V(.051*j,.14*i*j,0),hand+V(.22*j,(.13*i+.17)*j,.05),.029,R)
			for j in SIDES:
				var anchor=hand+V(.124*j,.81*j,-.243)
				_part('cord'+str(j),anchor,'arm1')
				_line(anchor,anchor+Vector3.BACK,.007,B)
			_part('dart',hand,'arm1')
			_line(hand-V(0,0,.334),hand+V(0,0,.474),.013,B)
			_tip(hand+V(0,0,.411),hand+V(0,0,.627),.046,E)
		8:
			_ring(hand,.148,.152,.028,G)
			_tube([hand,hand+V(.123,.18,.45),hand+V(.261,.39,.93),hand+V(.234,.699,1.19)],[.042,.076,.106,0],B,7,.34)
			_line(hand+V(-.19,0,.06),hand+V(.19,0,.06),.035,G)

# All pose channels are absolute: cinematics and distance culling can seek.
func animate(pose:String,p:float,t:float):
	if rig.is_empty(): return
	p=clampf(p,0,1)
	var dead=smoothstep(0,1,p) if pose=='dead' else 0.
	var hurt=sin(PI*sqrt(p)) if pose=='hurt' else 0.
	var wind=smoothstep(0,1,p) if pose=='wind' else 0.
	var hit=0.
	if pose=='strike':
		wind=1.-smoothstep(0,.32,p)
		hit=(1.-wind)*(1.-smoothstep(.42,1,p))
	var beast=kind in [1,4,9]
	var phase=t*(12 if beast else (7 if kind>=6 else 10))
	var step=sin(phase) if pose=='run' else 0.
	var breath=sin(t*2.74)*(1.-dead)
	var pitch=.034*breath-.18*wind+.21*hit-.32*hurt
	var twist=.07*step
	if kind in [0,8]: twist+=.56*wind-.68*hit
	if kind==5: pitch*=.2
	if kind==9: pitch=.16*wind-.32*hit+.03*breath
	var lift=.014*breath+.051*absf(step)-.04*wind
	if kind==4: lift+=.31*hit
	if kind==10: lift+=.09+.052*breath+.17*wind
	rig.body.position=rest.body+V(0,lift-dead*(.391 if beast else .62),.223*hit-.135*wind-.149*hurt)
	rig.body.rotation=V(pitch-(0 if beast else 1.48)*dead,twist,.14*hurt+(1.51 if beast else .098)*dead)
	rig.head.rotation=V(-pitch*.62+.09*hurt,-twist*.68,.059*breath)
	if rig.has('jaw'): rig.jaw.rotation.x=.12+.041*breath+.62*wind-.11*hit
	if beast: rig.tail.rotation.y=.34*breath+.46*step+.65*wind
	if kind==4: rig.head.scale.z=1.-.32*wind+.71*hit
	# Delayed waves are functions of attack time, not previous rendered frames.
	var lash=0.
	var settle=0.
	if pose=='strike' and kind>=6:
		lash=smoothstep(.19,.51,p)*(1.-smoothstep(.54,.9,p))
		settle=smoothstep(.53,.78,p)*(1.-smoothstep(.78,1.,p))
	if kind>=6:
		var recoil=.27*hurt+.17*settle
		var arc=.049*breath-.31*wind+.33*hit+.18*lash-recoil
		var coil=.085*step+.042*sin(t*2)*(1.-dead)
		var lean=.103*hurt
		match kind:
			6:
				arc*=.76
				lean+=.18*wind-.16*lash
				coil+=.33*wind-.29*hit
			7:
				coil+=-.39*wind+.46*hit-.21*settle
				lean+=-.28*wind+.22*hit
			8:
				arc*=.61
				coil+=.39*wind-.49*lash+.16*settle
				lean+=.23*wind-.19*hit
			9:
				arc=.054*breath+.21*wind-.19*hit+.29*lash-.13*settle
				coil+=.18*wind-.23*lash
				rig.tail.rotation.y+=.65*lash-.31*settle
			10:
				coil+=.46*wind-.28*hit
				lean+=.14*wind-.21*lash
				rig.halo.rotation.z=.09*breath-.45*wind+.66*lash
		rig.spine.rotation=V(arc+.18*dead,coil,lean)
		rig.head.rotation+=V(-.57*arc-.13*wind+.127*lash+.32*dead,-.72*coil,-.53*lean)
		var blink=smoothstep(.986,1.,sin(t*1.9+kind))*(1.-wind-hit)
		rig.eyes.scale.y=maxf(.035,1.-blink-.61*hurt+.46*wind-.27*hit-dead)
		rig.eyes.position.x=.009*sin(t*2.3)*(1.-wind-hit-dead)
		rig.jaw.rotation.x=.11+.056*breath+.54*wind+.17*hurt+.27*lash-.1*hit+.22*dead
		if rig.has('mantle'):
			rig.mantle.rotation=V(.14*wind-.22*lash+.08*settle,-.46*twist,.048*breath)
			rig.crest.rotation.x=.063*wind-.072*lash
	if kind==10:
		rig.pearl.position=rest.pearl-rest.spine+V(0,.05*breath-.21*wind,.46*hit+.23*wind)
		rig.pearl.scale=Vector3.ONE*(1.+.41*wind+.7*hit)
	for s in SIDES:
		var key=str(s)
		if kind!=10:
			for j in (2 if beast else 1):
				var stride=step*s*(1-2*j)
				rig['leg'+key+str(j)].rotation=V(.53*stride-pitch*(1-dead),-twist,.15*s*dead)
		if beast:
			var fin=rig['fin'+key]
			match kind:
				1: fin.rotation=V(-.77*wind,.67*s*(wind-hit),s*.05*breath)
				4: fin.rotation=V(.76*hit-.43*wind,s*(.25*breath-.47*hit),0)
				9: fin.rotation=V(.21*lash,s*(.48*wind-.94*hit-.28*lash),s*(.14*breath+.56*wind-.32*lash+.17*settle))
			continue
		var arm=rig['arm'+key]
		var rot=V(.41*s*step+.04*breath-.35*hurt,0,s*.066)
		match kind:
			0: rot+=V(-1.47*wind-.63*hit,s*(.63*wind-.42*hit),.28*s*wind)
			2: rot+=V(.41*wind-.39*hit,-s*.32*hit,.24*s*wind)
			3: rot+=V(-2.54*wind-.96*hit,s*.32*wind,.33*s*wind)
			5: rot=V(.36*(1-wind-hit),0,0) if s==1 else V(-.17*wind,.51*wind-.36*hit,.32*wind)
			6: rot+=V(-1.8*wind-.53*hit,0,s*(.82*wind-.16*hit))
			7: rot+=V(-.56*hit,s*(.79*wind-.76*hit),s*.86*wind)
			8: rot+=V(-.89*wind-.38*hit,.82*wind-.99*hit,s*.51*wind)
			10: rot+=V(-.6*wind,-.69*s*hit,s*(.16*breath+1.41*wind))
		if kind>=6: rot+=V(.33*lash-.16*settle,s*(.17*settle-.11*lash),s*.14*lash)
		arm.rotation=rot
		if kind in [7,10]:
			for i in 4:
				var wave=sin(t*3.1+i*1.8+s)*(1-dead)
				var trail=sin(t*3.1+i*1.8+s-1.2)*(1.-dead)
				var id=key+str(i)
				var reach=(.91-.105*i)*hit+.23*lash
				if kind==7: reach*=.65
				rig['eel'+id].rotation=V(.09*wave,s*(.37*wind-reach+.14*wave),s*(.083*wave+.24*wind-.08*hit))
				rig['whip'+id].rotation=V(.28*trail+.22*lash,s*(.32*trail+.53*wind-.76*lash+.37*settle),s*(.21*trail+.31*lash-.18*settle))
	if kind==5:
		var bow=rig.arm1
		var nock:Vector3=bow.transform.affine_inverse()*(rig['arm-1'].transform*(V(.12,1.421,.37)-rest['arm-1']))
		var grip:Vector3=rest.dart-rest.arm1
		nock=nock.lerp(grip,hit)
		for s in SIDES:
			var cord=rig['cord'+str(s)]
			var d:Vector3=nock-cord.position
			cord.basis=Basis(Quaternion(Vector3.BACK,d.normalized()))*Basis.from_scale(V(1,1,d.length()))
		rig.dart.position=grip.lerp(nock,.4)+V(0,0,.13*hit)
		rig.dart.visible=pose!='strike' or p<.29 or p>.92

func points_end(i:int)->Vector3:
	var a=i*PI/6+7*PI/12
	return V(.337*cos(a),.65+.04*sin(3*a),.276*sin(a))

# Sample the fleshy curves only on recipe creation. Motion uses cached pivots.
func _curve(path:Array,radii:Array,tint:Color):
	var pts=[]
	var widths=[]
	for i in range(path.size()-1):
		for j in 4:
			var f=j*.25
			pts.append(path[i].cubic_interpolate(path[i+1],path[maxi(i-1,0)],path[mini(i+2,path.size()-1)],f))
			widths.append(lerpf(radii[i],radii[i+1],f))
	pts.append(path.back())
	widths.append(radii.back())
	_tube(pts,widths,tint,9)

func _thorax(w:float):
	for s in SIDES:
		var collar=V(w*s*.91,1.49,0)
		_curve([V(0,1.31,w*.75),V(w*s*.46,1.42,w*.66),collar,V(w*s*.38,1.47,-w*.6)],[.013,.045,.063,.02],G if kind==8 else SKIN)
		for i in 4:
			var h=1.38-.082*i
			_tube([V(0,h,-.41*w),V(.4*w*s,h+.034,-.76*w),V(.94*w*s,h+.09,-.56*w),V(1.1*w*s,h+.15,-.86*w)],[.04,.049,.027,0],H if kind==8 else SEA)
		match kind:
			6:
				for i in 5:
					var blade=V(s*(.98-.079*i),2.2-.151*i,-.69)
					_curve([V(0,1.32,-.24),V(s*.35,1.61-i*.047,-.47),blade,blade+V(s*.073,.14,-.2)],[.118,.081,.033,0],SEA if i else SKIN)
			7:
				_curve([collar,V(s*.122,1.32,.19),V(s*.072,1.12,.191),V(s*.083,.94,.17)],[.061,.043,.028,0],R)
				for j in 7:
					_line(V(s*.066,1.29-j*.043,.205),V(-s*.01,1.24-j*.043,.211),.006,G)
			8:
				for j in 3:
					_curve([collar,V(s*.31,1.39,.22),V(s*.21,1.23-j*.047,.26),V(0,1.31-j*.038,.31)],[.024,.018,.013,.012],G)
				_curve([collar,V(s*.34,1.34,-.24),V(s*.53,.85,-.33),V(s*.59,.43,-.68)],[.12,.19,.15,0],R)
			10:
				for j in 4:
					_curve([collar,V(s*.26,1.6,.04-j*.03),V(s*(.34+.045*j),1.69-j*.07,-.07),V(s*.49,1.86-.096*j,-.17)],[.044,.045,.022,0],B if not j else W)
	for i in 6:
		_o(V(0,1.51-.087*i,-w*(.65-.029*i)),V(.055,.052,.071),G if kind==8 else B,8)

func _eyes(x:float,y:float,z:float,size:float,tint:Color):
	_part('eyes',V(0,y,z),'head')
	for s in SIDES:
		var p=at+V(s*x,0,0)
		_o(p,V(1,.62,.46)*size,tint,12)
		_o(p+V(0,0,.41*size),V(.22,.54,.12)*size,K,8)
		_o(p+V(.29,.25,.42)*size,V(.13,.13,.11)*size,E,6)

func _leviathan():
	_tube([at,V(0,.94,.73),V(0,.98,.95),V(0,.93,1.18),V(0,.86,1.31),V(0,.844,1.334)],[.32,.395,.38,.265,.08,0],H,18,.81)
	_o(V(0,.768,1.04),V(.328,.166,.32),K,16)
	for s in SIDES:
		for i in 4:
			var p=V(s*(.173+i*.051),1.021+i*.029,1.206-i*.112)
			_curve([p,V(s*(.39+i*.025),1.09,.88-i*.091),V(s*(.52+i*.054),1.33-i*.105,.55),V(s*(.51+i*.081),1.48-i*.11,.25)],[.067,.078,.043,0],SEA if i else B)
			_o(p,V(.064,.051,.055),K)
			if i: _o(p+V(s*.028,0,.035),V(.024,.021,.026),FIRE)
		for i in 10:
			var a=.082+i*.146
			var p=V(s*.309*sin(a),.844,.96+.356*cos(a))
			_tip(p,p+V(-s*.041,-.134-.075*(i%3),.116),.029,B)
		_curve([V(s*.29,.82,1.07),V(s*.465,.668,1.32),V(s*.68,.44,1.14),V(s*.65,.345,.91),V(s*.57,.412,.84)],[.045,.036,.026,.018,0],SEA)
	_eyes(.173,1.021,1.25,.05,FIRE)
	_part('jaw',V(0,.74,.72),'head')
	_o(V(0,.648,1.026),V(.32,.105,.359),SEA,16)
	_o(V(0,.724,1.043),V(.273,.052,.29),R,14)
	for i in range(-7,8):
		var p=V(i*.039,.694,1.34-.0038*i*i)
		_tip(p,p+V(-i*.003,.072+.063*float(i%3==0),.028),.022,B)

func _mask():
	var bone=Color('b7b39b') if kind!=8 else Color('587779')
	_tube([V(0,1.53,.14),V(0,1.611,.13),V(0,1.69,.09),V(0,1.783,.073),V(0,1.856,.063),V(0,1.888,.05)],[.051,.118,.162,.166,.115,0],bone,16,1.06)
	_o(V(0,1.595,.239),V(.083,.084,.045),K,14)
	for s in SIDES:
		_o(V(s*.067,1.703,.242),V(.068,.055,.03),K,12)
		_curve([V(0,1.724,.257),V(s*.068,1.745,.249),V(s*.141,1.76,.18),V(s*.186,1.821,.04)],[.019,.03,.027,0],bone)
		_curve([V(s*.13,1.683,.185),V(s*.096,1.652,.246),V(s*.087,1.591,.259),V(s*.04,1.533,.238)],[.042,.029,.013,0],B)
		_tip(V(s*.014,1.719,.229),V(s*.023,1.64,.295),.024,bone)
		for i in 4:
			var p=V(s*(.01+.017*i),1.636,.28-.002*i*i)
			_tip(p,p+V(-s*.005,-.037-.031*float(i==3),.008),.011,B)
			var q=V(s*.13,1.773-i*.043,.114)
			_curve([q,q+V(s*.066,.02,-.079),q+V(s*(.09+i*.04),-.05,-.152),q+V(s*(.076+.045*i),-.348,.02-.081*i),q+V(s*.11,-.5,-.211)],[.044,.039,.03,.022,0],H if kind!=10 else W)
		if kind==8:
			for i in 4:
				_curve([V(s*.063,1.634,.24),V(s*(.108+.027*i),1.605,.307),V(s*(.156+.016*i),1.489,.32),V(s*(.112+.026*i),1.321+.036*i,.417)],[.021,.032,.021,0],SEA)
		if kind==7:
			_curve([V(s*.06,1.665,.237),V(s*.074,1.614,.331),V(s*.047,1.531,.453),V(s*.012,1.409,.508)],[.043,.037,.024,0],B)
		if kind==10:
			for i in 4:
				_o(V(s*(.036+i*.026),1.753+i*.012,.24-.016*i),V(.011,.016,.011),G,7)
	_eyes(.067,1.704,.266,.034,FIRE if kind==7 else E)
	_part('jaw',V(0,1.613,.134),'head')
	_o(V(0,1.542,.21),V(.087,.047,.084),bone)
	_o(V(0,1.571,.236),V(.074,.031,.061),R)
	for i in range(-3,4):
		var p=V(i*.019,1.568,.295-.002*i*i)
		_tip(p,p+V(0,.034+.012*abs(i),-.01),.012,B)
	if kind==8:
		for i in range(-3,4):
			_curve([V(i*.021,1.56,.261),V(i*.031,1.47,.335),V(i*.035,1.31+.022*abs(i),.376),V(i*.036-.052,1.23+.028*abs(i),.3)],[.028,.027,.016,0],SEA)
	_part('crest',V(0,1.81,.09),'head')

func _head():
	_part('head',V(0,1.52,.076))
	if kind==6:
		_tube([V(0,1.6,-.34),V(0,1.75,.06),V(0,1.76,.48),V(0,1.69,.87),V(0,1.63,.98)],[.21,.538,.498,.36,0],H,18,.71)
		_o(V(0,1.51,.58),V(.468,.167,.46),K)
		for s in SIDES:
			_o(V(s*.421,1.753,.659),V(.106,.077,.104),K,14)
			_curve([V(s*.491,1.775,.467),V(s*.455,1.841,.686),V(s*.316,1.803,.887),V(s*.042,1.778,.97)],[.059,.071,.048,.022],SEA)
			for i in 6:
				var z=.481-i*.107
				_curve([V(s*.22,2.057,z),V(s*.484,1.892,z-.02),V(s*.536,1.712,z-.048),V(s*.399,1.551,z-.062)],[.009,.031,.025,0],SEA)
			for i in 8:
				var p=V(s*(.054+i*.041),1.857+.029*sin(i*3.7),.896-i*i*.0021)
				var r=.019+.014*(i%3)
				_o(p,V(r,r,r),SKIN,8)
				_o(p+V(0,.003,r*.82),V(.52,.52,.24)*r,H,6)
			for i in 12:
				var a=.056+i*.12
				var p=V(s*.45*sin(a),1.62,.62+.338*cos(a))
				_curve([p,p+V(.01*s,-.064,.058),p+V(-.01*s,-.171-.074*sin(i*4),.083),p+V(-.028*s,-.207-.073*sin(i*4),.063)],[.032,.026,.012,0],B)
		_eyes(.421,1.748,.744,.064,E)
		_part('jaw',V(0,1.47,.28),'head')
		_o(V(0,1.414,.581),V(.47,.119,.492),SKIN,16)
		_o(V(0,1.484,.601),V(.432,.088,.449),R,18)
		for i in range(-9,10):
			var p=V(.046*i,1.461,1.061-.004*i*i)
			_tip(p,p+V(-.004*i,.095+.034*cos(i*4),.023),.025,B)
		for i in range(-5,6): _line(V(i*.047,1.354,.99-.009*i*i),V(i*.039,1.295,.55),.014,H)
		return
	if kind==3:
		_o(V(0,1.69,.087),V(.294,.29,.295),G,16)
		_o(V(0,1.694,.314),V(.202,.192,.093),K)
		_ring(V(0,1.69,.36),.203,.192,.031,H)
		for i in range(-2,3): _line(V(i*.062,1.53,.407),V(i*.062,1.85,.407),.012,G)
		for s in SIDES: _o(V(s*.084,1.7,.4),V(.041,.047,.015),E)
		return
	if kind>=6: _mask()
	else: _crew_mask()
	_headdress()

func _crew_mask():
	_o(V(0,1.689,.091),V(.149,.201,.158),K if kind==2 else SKIN)
	for s in SIDES:
		_o(V(s*.062,1.69,.229),V(.059,.043,.023),K)
		if kind!=2: _o(V(s*.064,1.687,.248),V(.022,.011,.013),FIRE if kind in [5,7] else E)
		_tip(V(s*.121,1.739,.19),V(s*.012,1.702,.26),.031,H,.48)
		for j in 3: _tip(V(s*(.037+.022*j),1.669,.244-.008*j),V(s*(.045+.013*j),1.563+.032*j,.238),.008,R)
		_tip(V(s*.113,1.65,.192),V(s*.039,1.5,.24),.041,B)
		for i in 4:
			_tube([V(s*.097,1.81,.12-i*.042),V(s*.147,1.68,.087-i*.045),V(s*(.16+i*.039),1.42,.148-i*.11),V(s*(.14+i*.07),1.17+i*.047,.19-i*.16)],[.044,.05,.028,0],K)

func _headdress():
	match kind:
		0:
			_o(V(0,1.797,.072),V(.34,.055,.32),H)
			_o(V(0,1.82,.072),V(.19,.135,.19),SEA)
			for i in 7: _tip(V((i-3)*.021,1.598,.232),V((i-3)*.032,1.34+.074*sin(i),.257),.019,SEA)
		2:
			_tip(V(0,1.735,.063),V(0,2.293,-.043),.218,B,.75)
			_line(V(0,1.77,.235),V(0,2.23,.008),.024,G)
			for i in 3: _line(V(-.157,1.638+i*.035,.239),V(.157,1.678+i*.035,.239),.026,R)
		5,10:
			for s in SIDES:
				for i in 4:
					var x=s*(.058+i*.046)
					var h=2.17-.092*i
					_tube([V(.09*s,1.78,.053),V(x*1.7,h-.148,.04),V(x*2,h,-.08)],[.051,.032,0],C if kind==5 else G)
					_tip(V(x*1.7,h-.148,.04),V(x*2+s*.094,h-.024,.04),.024,B)
		7:
			_curve([V(0,1.678,.243),V(0,1.622,.331),V(0,1.575,.445),V(0,1.418,.541)],[.052,.071,.041,0],H)
			_ring(V(0,1.816,.215),.104,.104,.019,G)
			_o(V(0,1.816,.21),V(.104,.103,.022),H)
		8:
			_o(V(0,1.84,.07),V(.454,.081,.274),K)
			for s in SIDES:
				_tube([V(0,1.93,.115),V(s*.22,1.897,.118),V(s*.492,2.081,.012)],[.167,.114,0],H,8,.74)
				_line(V(0,1.779,.28),V(s*.463,1.897,.147),.022,G)
				for i in 4: _tip(V(.17*s,1.94,-.013),V((.22+i*.087)*s,2.29-.07*i,-.206),.062,R,.45)
			_o(V(0,1.926,.236),V(.074,.085,.039),G)

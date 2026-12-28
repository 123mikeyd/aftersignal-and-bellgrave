extends Node3D

# The levy of the salt road. Coordinates are in a common bind space, facing -Z.
var kind := 0
const SIZE = [1.12,1.15,1.06,1.29,1.13,1.19,2.31,2.22,2.29,2.47]
const U = Vector3.UP
const F = Vector3.FORWARD
const X = Vector3.RIGHT
const O = Vector3.ZERO
const INK = Color('14101b')
const HIDE = Color('59302a')
const IRON = Color('505060')
const STEEL = Color('a5a1a0')
const BONE = Color('e4cda6')
const SKIN = Color('a37368')
const BRASS = Color('906036')
const GOLD = Color('efb752')
const BLOOD = Color('891931')
const FIRE = Color('ff430500')
const SALT = Color('51ffe400')
const CLOTH = [Color('56232d'),HIDE,Color('37423e'),Color('342433'),Color('282338'),Color('641733'),Color('1d4951'),Color('542041'),Color('33292a'),Color('292136')]
static var cache := {}
static var mat: ShaderMaterial
static var patina: ShaderMaterial
var rig := {}
var rest := {}
var root: Node3D
var st: SurfaceTool
var joint: MeshInstance3D
var offset: Vector3
var parts := []
var ratchet_stop := 0.

func _ready():
	root=Node3D.new()
	add_child(root)
	root.scale=Vector3.ONE*SIZE[kind]
	if not mat:
		mat=ShaderMaterial.new()
		mat.shader=Shader.new()
		mat.shader.code="""
shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 vec3 n=normalize(NORMAL)*(FRONT_FACING?1.0:-1.0);
 NORMAL=n;
 float lit=step(COLOR.a,0.1);
 float grain=fract(sin(dot(floor(local*310.),vec3(57.1,91.7,14.4)))*13741.);
 float hatch=step(.76,fract(dot(local,vec3(85.,49.,31.))+grain*.17));
 float edge=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
 ALBEDO=COLOR.rgb*(.91+.22*grain-.27*hatch);
 ROUGHNESS=.69+.19*grain;
 EMISSION=COLOR.rgb*(.045+edge*.26+lit*3.4);
}
"""
	if kind>=6 and not patina:
		patina=ShaderMaterial.new()
		patina.shader=Shader.new()
		patina.shader.code="""
shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
float hash(vec3 q){
 q=fract(q*vec3(.1031,.103,.0973)); q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
void vertex(){p=VERTEX;}
void fragment(){
 vec3 n=NORMAL*(FRONT_FACING?1.:-1.);
 NORMAL=n;
 float grain=hash(floor(p*590.));
 float pits=hash(floor(p*274.));
 vec3 veins=sin(p.yzx*112.+sin(p.zxy*194.));
 float oxide=sin(p.x*79.+p.z*43.+sin(p.y*18.)+veins.x)*sin(p.z*91.-p.x*31.+p.y*14.+veins.y);
 float stain=smoothstep(.32,.92,oxide*.56+pits*.43+grain*.21);
 float metal=step(.22,COLOR.a)*(1.-step(.45,COLOR.a));
 float cloth=step(.82,COLOR.a);
 float fiber=step(.69,fract(dot(p,vec3(139.,61.,87.))+.12*grain));
 float rim=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
 vec3 base=mix(COLOR.rgb,vec3(.092,.025,.013),stain*(.39+.41*metal));
 base*=1.-.25*step(.95,veins.z)*step(.4,oxide);
 ALBEDO=base*(.79+.35*grain+.13*oxide-.22*cloth*fiber-.34*stain);
 METALLIC=metal*(.68-.5*stain);
 ROUGHNESS=.49+.21*grain+.23*cloth-.21*metal+.17*stain;
 EMISSION=COLOR.rgb*(.044+rim*.19+3.1*(1.-step(.1,COLOR.a)));
}
"""
	if cache.has(kind):
		for part in cache[kind]:
			_pivot(part[0],part[1],part[2])
			joint.mesh=part[3]
	else:
		if kind>=6:_capital()
		elif kind==1 or kind==4: _beast()
		else: _levy()
		_flush()
		cache[kind]=parts
		st=null # Keep only committed surfaces, not the final CPU staging buffer.
	animate('idle',0,0)

func _pivot(id,parent,at):
	joint=MeshInstance3D.new()
	joint.name=id
	rig[id]=joint
	rest[id]=at
	var holder:Node3D=rig.get(parent,root)
	holder.add_child(joint)
	joint.position=at-rest.get(parent,O)
	offset=at

func _flush():
	if st:
		parts.back().append(st.commit())
		joint.mesh=parts.back()[3]

func _part(id,parent,at):
	_flush()
	_pivot(id,parent,at)
	parts.append([id,parent,at])
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(patina if kind>=6 else mat)

func tri(a:Vector3,b:Vector3,c:Vector3,col:Color):
	var n=(c-a).cross(b-a).normalized()
	if n==O:return
	st.set_normal(n)
	var pigment=col.srgb_to_linear().darkened(.08+.065*sin(a.dot(Vector3(115,51,72))))
	# Surface alpha is a material tag, not transparency.
	if kind>=6 and col.a>.99:
		if col==BRASS or col==GOLD or col==IRON or col==STEEL:pigment.a=.3
		elif col==BONE or col==BLOOD or col==SKIN:pigment.a=.6
	st.set_color(pigment)
	st.add_vertex(a-offset)
	st.add_vertex(b-offset)
	st.add_vertex(c-offset)

func quad(a,b,c,d,col):
	tri(a,b,c,col)
	tri(c,d,a,col)

func rod(a:Vector3,b:Vector3,r:float,q:float,col,n:=7):
	var axis=(b-a).normalized()
	var v=axis.cross(X if abs(axis.y)>.91 else U).normalized()
	var w=axis.cross(v)
	var last=v
	for i in range(1,n+1):
		var k=v*cos(TAU*i/n)+w*sin(TAU*i/n)
		quad(a+last*r,b+last*q,b+k*q,a+k*r,col)
		if r:tri(a,a+last*r,a+k*r,col)
		if q:tri(b,b+k*q,b+last*q,col)
		last=k

func loop(c,a,b,r,col,n:=16):
	var prev=c+a
	for i in range(1,n+1):
		var pos=c+a*cos(TAU*i/n)+b*sin(TAU*i/n)
		rod(prev,pos,r,r,col,5)
		prev=pos

func loft(c,rows,col,n:=12,fold:=0.):
	var prev=[]
	for row in rows:
		var ring=[]
		for i in n:
			var angle=TAU*i/n
			ring.append(c+U*row[0]+(X*sin(angle)*row[1]+F*cos(angle)*row[2])*(1.-fold*(i%2)))
		if prev:
			for i in n:quad(prev[i-1],prev[i],ring[i],ring[i-1],col)
		prev=ring

func oval(c,w,h,d,col):
	loft(c,[[-h,0,0],[-h*.55,w*.83,d*.85],[h*.24,w,d],[h*.76,w*.7,d*.67],[h,0,0]],col,10)

func barb(a,b,span,col):
	var m=a.lerp(b,.34)
	var keel=(b-a).cross(span).normalized()*span.length()*.4
	for side in [-1,1]:
		quad(a,m+span*side,b,m+keel,col)
		quad(a,m-keel,b,m+span*side,col.darkened(.3))

func seal(c,r):
	rod(c,c+F*r*.23,r,r,BRASS,12)
	rod(c+F*r*.23,c+F*r*.31,r*.8,r*.8,BLOOD,10)
	var p=c+F*r*.35
	rod(p-U*r*.66,p+U*r*.62,r*.11,r*.11,BONE)
	rod(p-X*r*.42+U*r*.22,p+X*r*.42+U*r*.22,r*.1,r*.1,BONE)

# Continuous tapered sinews, pipes and hooked bones. No internal caps.
func _cord(path,radii,col,n:=6):
	var prev=[]
	var tangent:Vector3=path[1]-path[0]
	var v=tangent.cross(X if absf(tangent.normalized().x)<.88 else F).normalized()
	for i in path.size():
		tangent=(path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
		var w=tangent.cross(v).normalized()
		v=w.cross(tangent)
		var ring=[]
		for j in n:
			var a=TAU*j/n
			ring.append(path[i]+(v*cos(a)+w*sin(a))*radii[i])
		if i:
			for j in n:quad(prev[j-1],prev[j],ring[j],ring[j-1],col)
		prev=ring

const WAX=Color('c6b49399')
const DROWNED=Color('78948999')
const MUSCLE=Color('75332c99')
const SOOT=Color('31222399')
const GRACE=Color('e3baff00')
const LAMPS=[SALT,Color('ff9a2800'),FIRE,GRACE]

func _capital():
	var w:float=[.36,.455,.278,.225][kind-6]
	var d=w*.61
	var fabric=CLOTH[kind]
	var marrow=[DROWNED,SKIN,SOOT,WAX][kind-6]
	_part('body','',U*.93)
	loft(O,[[.81,.19,.15],[1,.192,.15],[1.19,w*.78,d],[1.41,w,d],[1.5,w*.91,d*.84],[1.58,.11,.085]],fabric,24,.09)
	loft(O,[[.92,.24,.18],[1.01,.216,.176],[1.06,.20,.15]],HIDE,18)
	loft(O,[[.982,.224,.18],[1,.224,.18]],BRASS,18)
	var c=U*1.72+F*(.19 if kind==6 else .11)
	rod(U*1.47,c,.113,.081,MUSCLE)
	var hub=U*1.29+F*(d+.058)
	if kind==7:
		hub=U*1.16+F*.417
		oval(U*1.127+F*.126,.449,.427,.302,MUSCLE)
		for i in 24:
			var a=TAU*i/24.
			var q=hub+X*.358*cos(a)+U*.315*sin(a)-F*(.158+.035*cos(i*5.))
			_coin(q,.063+.019*cos(i*4.))
	if kind==9:
		for j in 3:
			loft(U*(1.415+j*.049),[[0,.13,.13],[.062,.375-j*.024,.218],[.074,.175,.14]],WAX,48,.25)
	for s in [-1,1]:
		var side=X*s
		var clav=U*1.49+side*w*.84
		_cord([c+side*.077-U*.07,U*1.54+side*.104+F*.124,clav+F*.065,clav-side*.046-U*.225+F*d*.55],[.041,.055,.082,.023],marrow)
		for i in 5:
			var y=1.46-i*.081
			var base=U*y+side*(w*(.94-.06*i))
			var tip=U*(y-.105)+F*(d+.051)+side*(.048+.027*i)
			if kind==7:tip+=F*.064
			_cord([base-F*.048,base+F*d*.58,base-side*w*.32+F*d,tip,tip+U*.04-side*.046],[.041,.043,.033,.017,0],BRASS if i==2 or kind==7 else marrow)
		var flange=clav-F*.091
		var arch=flange+side*.154+U*(.32 if kind==6 else .195)
		if kind!=9:
			_cord([U*.95-F*.125,flange-U*.12,arch-side*.1,arch,clav+F*.107,hub+side*.11],[.025,.062,.057,.048,.038,.026],IRON if kind==6 else BRASS,8)
			for j in 4:
				var gland=arch.lerp(clav+F*.107,j*.22)
				rod(gland,gland+U*.024,.059,.059,STEEL if j%2 else HIDE)
		# Broken burial train pinned beneath the scapulae.
		for i in 9:
			var q=clav-side*i*w*.109-F*(.08+.018*i)
			var edge=q-side*w*.13
			var fall=U*(.45+.44*absf(sin(i*2.7+s))+.025*i)+F*.157-side*.126
			quad(q,edge,edge-fall*.5,q-fall*.52,fabric)
			tri(edge-fall*.5,q-fall*.52,q-fall,fabric.darkened((i%3)*.15))
			tri(edge-fall*.5,q-fall*.52,edge-fall*.81,HIDE if i%3==0 else fabric)
	seal(U*.977+F*.184,.061)
	if kind==8:_pyre()
	_mechanism(hub,c)
	_visage(c,marrow)
	for s in [-1,1]:
		_leg(s,0,U*.9+X*s*.133,.9)
		_shroud(s,w)
		for j in (5 if kind==9 else 1):_arm(s,j,w)

func _shroud(s,w):
	_part('rag'+str(s),'body',U*.96)
	var r=.19+w*.64
	var last=[]
	for i in 27:
		var a=PI*i/26.
		var v=X*s*sin(a)+F*cos(a)*.76
		var h=.103+.064*sin(i*2.7+s)+.135*maxf(0,cos(a*2))+.09*(i%2)
		var line=[U*1.003+v*.209,U*.795+v*(.275-.027*(i%2)),U*.52+v*(r*.87-.054*(i%2)),U*h+v*(r-.06*(i%2))]
		if i:
			var col=CLOTH[kind].darkened(.175*(i%2)) if i>4 else [DROWNED,BRASS,WAX,BLOOD][kind-6]
			for j in 3:
				if j==2 and i%6==3:continue
				quad(last[j],line[j],line[j+1],last[j+1],col.darkened(.11*j))
			var l=last[2].lerp(last[3],.68)+v*.006
			var b=line[2].lerp(line[3],.68)+v*.006
			quad(l,b,b+U*.016,l+U*.016,BRASS)
			tri(last[3],line[3],line[3].lerp(last[3],.68)-U*.095,col.darkened(.35))
			tri(l,l.lerp(b,.31),last[3]+v*.009,MUSCLE)
		last=line

func _mechanism(hub,c):
	var r:float=[.14,.255,.116,.345][kind-6]
	if kind==9:hub=c-F*.307
	else:
		rod(hub-F*.114,hub,r*1.14,r*1.08,IRON,24)
		rod(hub,hub+F*.017,r,r,INK,24)
		for i in 12:
			var a=TAU*i/12
			var v=U*cos(a)+X*sin(a)
			rod(hub+v*r*.82,hub+v*r*.82+F*.021,r*.093,r*.083,LAMPS[kind-6],5)
	_part('engine','body',hub)
	var h=hub+F*.04
	loop(h,X*r,U*r,.015 if kind!=7 else .032,BRASS,32)
	for i in 24:
		var v=U*cos(TAU*i/24)+X*sin(TAU*i/24)
		var e=h+v*r
		if kind==9:
			barb(e,e+v*(.084+.13*(i%2)),v.cross(F)*.027,BONE if i%2 else BRASS)
			if i%4==0:
				oval(e,.044,.069,.033,WAX)
				oval(e+F*.028,.021,.025,.014,INK)
		elif kind==7:
			rod(e-v*.061,e+v*.046,.032,.029,GOLD if i%3 else BRASS,4)
			if i%3==0:rod(h,e,.037,.025,BRASS)
		elif i%4==0:rod(h,e,.013,.018,STEEL if kind==6 else BRASS)
	if kind==7:
		_coin(h+F*.021,.118)
	elif kind!=9:seal(h,.054)

func _visage(c,skin):
	_part('head','body',c-U*.12)
	loft(c,[[-.142,.054,.068],[-.049,.136,.121],[.048,.154,.157],[.119,.135,.14],[.176,.085,.09],[.192,0,0]],skin,18)
	var mouth=c+F*.149-U*.07
	if kind==8:
		oval(mouth-U*.026,.071,.121,.044,INK)
		oval(mouth-U*.023+F*.042,.028,.077,.014,Color('c22c0900'))
		barb(mouth+F*.059+U*.026,mouth+F*.061-U*.094,X*.014,Color('ffb94000'))
	elif kind!=9:oval(mouth,.089,.073,.037,INK)
	for s in [-1,1]:
		var side=X*s
		var eye=c+side*.064+F*.137+U*.023
		var temple=c+side*.132+F*.044
		rod(temple-side*.025,temple+side*.038,.061,.048,BRASS,12)
		rod(temple+side*.038,temple+side*.048,.027,.023,STEEL)
		_cord([temple,eye+side*.043-F*.019-U*.041,eye-U*.046+F*.019,mouth+side*.075+F*.023],[.043,.035,.021,.012],skin)
		_cord([temple-U*.024,temple+side*.071-U*.083,temple+side*.059-U*.169-F*.092,c-F*.086-U*.124],[.024,.021,.017,.016],MUSCLE)
		if kind!=9:
			oval(eye,.058,.046,.032,SOOT)
			oval(eye+F*.022,.047,.032,.02,INK)
			oval(eye+F*.041,.011,.009,.006,LAMPS[kind-6])
			rod(eye+F*.046-U*.008,eye+F*.046+U*.008,.002,.002,INK,4)
			_cord([eye-side*.056+U*.012+F*.021,eye+U*.04+F*.012,temple+U*.048],[.014,.027,.036],skin)
			if kind==7 and s==1:_coin(eye+F*.044,.056)
			for j in 4:
				var nail=eye+side*(.035-.009*j)-U*(.036+.012*j)+F*.016
				rod(nail-side*.01,nail+side*.012+U*.005,.003,.003,BRASS,4)
		if kind==8:
			_cord([temple,eye-U*.038+F*.035,mouth+side*.064+F*.038,mouth-U*.101+side*.031+F*.029,mouth-U*.134+F*.014],[.019,.023,.014,.009,0],WAX)
		elif kind==7:
			var rail=temple-U*.108+F*.114
			_cord([temple,temple+side*.033-U*.057+F*.048,rail,mouth+F*.057+U*.015],[.034,.031,.026,.026],BRASS)
			for j in 4:
				var tooth=mouth+F*(.062-.007*j)+side*(.011+j*.023)+U*.018
				rod(tooth,tooth-U*(.045+.007*j),.009,.009,GOLD,4)
		elif kind==6:
			for j in 7:
				var q=mouth+side*(.005+.012*j)+F*(.039-.0008*j*j)+U*(.028+.001*j*j)
				rod(q,q-U*(.011+.027*absf(sin(j*1.79+s)))+.004*F,.006,.002,WAX,5)
			for i in 4:
				var gill=temple+F*.064-U*(.027+.019*i)
				_cord([gill-side*.041,gill+side*.021-F*.025,gill+side*.043-F*.093-U*.014],[.009,.011,0],MUSCLE)
		if kind==6:
			for j in 6:
				var start=temple-U*.022-F*j*.023
				_cord([start,start+side*.034-U*.109,start+side*(.02+j*.014)-U*.177+F*.061,start+side*.116-U*(.26+.113*sin(j*5.+s))+F*.153],[.024,.018,.012,0],DROWNED if j%3==0 else CLOTH[6],5)
	barb(c+F*.166+U*.077,c+F*.207-U*.035,X*.026,skin)
	if kind==9:
		# Ivory death cast suspended in front of the open jaw.
		loft(c+F*.166,[[-.189,.02,.024],[-.159,.068,.054],[-.073,.126,.08],[.018,.149,.091],[.102,.139,.08],[.163,.096,.059],[.193,0,0]],BONE,24)
		oval(c+F*.239-U*.098,.028,.009,.01,INK)
		for s in [-1,1]:
			var side=X*s
			var cheek=c+F*.188+side*.061
			barb(cheek-side*.061+F*.064+U*.066,cheek-side*.059+F*.099-U*.058,X*.024,WAX)
			var socket=cheek+U*.029+F*.061
			oval(socket,.041,.018,.012,INK)
			_cord([socket-U*.013+F*.009,socket-U*.067,socket-U*.118-F*.015],[.004,.003,.001],GRACE,4)
			for j in 6:
				var pin=cheek+side*.073+U*(.099-.037*j)
				rod(pin-side*.019+F*.039,pin+side*.023-F*.021,.005,.005,BRASS,4)
		return
	if kind==8:
		loft(c,[[.076,.164,.191],[.278,.185,.148],[.474,.062,.083],[.53,0,0]],WAX,24,.076)
		for s in [-1,1]:
			_cord([c+U*.075+X*s*.152,c+U*.29+X*s*.179,c+U*.452+X*s*.086,c+U*.547],[.029,.023,.014,0],BRASS)
			for i in 5:
				var q=c+U*.078+X*s*(.044+i*.024)+F*(.191-.016*i)
				rod(q,q-U*(.023+.043*sin(i*2.)**2),.011,.004,WAX)
		rod(c+F*.193+U*.078,c+F*.083+U*.468,.024,.014,BRASS)
		seal(c+F*.177+U*.226,.069)
	else:
		loft(c,[[.072,.165,.178],[.104,.17,.188],[.152,.164,.166]],BRASS,24)
		for i in 13:
			var v=X*sin(TAU*i/13)+F*cos(TAU*i/13)
			var q=c+v*.168+U*.112
			var tip=q+v*(.117 if kind==6 else .041)+U*(.137+.127*cos(i*3.)**2)
			_cord([q-U*.021,q+v*.016+U*.049,tip,tip-v*.053+U*.037],[.043,.033,.014,0],STEEL if kind==6 else GOLD)
			rod(q,q+v*.029,.019,.014,BRASS if kind==6 else GOLD)
	_part('jaw','head',c-U*.045+F*.031)
	var chin=mouth+F*.016-U*(.119 if kind==8 else .064)
	oval(chin,.075,.039,.039,skin)
	if kind==7:
		rod(chin-X*.112+F*.043,chin+X*.112+F*.043,.029,.029,BRASS,10)
		_coin(chin+F*.061,.042)
	for s in [-1,1]:
		var side=X*s
		_cord([c-U*.027+side*.117,c-U*.119+side*.094+F*.073,chin+side*.046,chin],[.037,.032,.027,.019],skin)
		if kind==8:continue
		for i in 5:
			var q=chin+side*(.006+i*.015)+F*(.028-.001*i*i)+U*.023
			rod(q,q+U*(.012+.029*absf(sin(2.1*i+s))),.007,.002,GOLD if kind==7 else BONE,5)

func _levy():
	var cloth=CLOTH[kind]
	var w:float=[.31,0,.21,.36,0,.19,.35,.43,.27,.22][kind]
	var d=w*.62
	var hem:float=[.52,0,.49,.39,0,.035,.13,.09,.035,.04][kind]
	_part('body','',U*.93)
	loft(O,[[.8,.18,.14],[1,.18,.14],[1.2,w*.82,d],[1.44,w,d],[1.51,w*.9,d*.8],[1.58,.08,.07]],cloth,16)
	rod(U*1.49,U*1.73+F*.09,.105,.084,INK)
	var flare=w*.72+.14
	loft(O,[[hem+.145,flare*.86,flare*.61],[.86,.23,.18],[1.08,.17,.14]],INK,20,.07)
	for i in 24:
		var a=TAU*i/24
		var v=X*sin(a)+F*cos(a)*.74
		var z=X*sin(a+.265)+F*cos(a+.265)*.74
		var l=U*(maxf(.136,hem)+.038*sin(i*15.7+1.1))
		var tip=l+v*flare
		var end=l+z*(flare-.028)-U*(.034+.057*sin(i*4.2))
		var color=cloth.darkened(.12*(i%3))
		if (kind in [0,3,5,8,9]) and v.z<-.55: color=[Color('c1a080'),INK,INK,HIDE,INK,BONE,INK,INK,Color('988272'),BLOOD][kind]
		quad(U*1.04+v*.2,tip,end,U*1.04+z*.2,color)
		tri(tip,end,end.lerp(tip,.75)-U*.09,color)
		if kind>=5:rod(tip+U*.045,end+U*.045,.009,.009,GOLD)
	loft(O,[[.966,.219,.165],[1.064,.212,.16]],HIDE)
	seal(U*1.018+F*.17,.063)
	for s in [-1,1]:
		var side=X*s
		var p=U*1.51+side*w*.74+F*d*.51
		rod(p,U*1.23+F*(d+.014),.036,.024,BRASS if kind>=5 else HIDE)
		for i in 6:
			var q=p.lerp(U*1.23+F*(d+.014),i/6.)+F*.026
			oval(q,.014,.017,.013,GOLD)
		if kind in [0,3]:
			quad(p,p-side*.07+F*.05,U*1.04+F*.17,U*1.04+side*.12+F*.155,BONE if kind==0 else HIDE)
			for i in 5:
				var stain=U*(.91-.022*i)+side*(.027*i)+F*(.196+.005*i)
				barb(stain,stain-U*(.21-.018*i),X*.016,BLOOD if kind==0 else INK)
		if kind==2:
			for i in 4:
				var q=U*1.16-F*.115+side*(.07+i*.025)
				var tip=q+U*(.48+i*.035)+side*.17-F*.11
				rod(q,tip,.012,.012,HIDE)
				barb(tip-U*.115,tip+U*.04,X*.034,BONE)
	seal(U*1.305+F*(d+.057),.068)
	if kind==5:
		for i in 3:
			loft(U*(1.43+i*.05),[[0,.16,.145],[.057,.37-i*.026,.23],[.077,.17,.12]],BLOOD,32,.19)
	_head()
	for s in [-1,1]:
		_leg(s,0,U*.9+X*s*.126,.9)
		for j in (5 if kind==9 else 1):_arm(s,j,w)

func _coin(q,r):
	rod(q,q+F*.021,r,r,GOLD,12)
	rod(q+F*.021,q+F*.025,r*.76,r*.76,BRASS,12)
	barb(q+F*.029-U*r*.6,q+F*.029+U*r*.6,X*r*.31,GOLD)

func _head():
	var c=U*1.72+F*(.19 if kind in [0,3,6] else .11)
	_part('head','body',c-U*.12)
	oval(c,.144,.188,.137,INK)
	if kind in [2,5,9]:
		loft(c,[[-.204,.187,.13],[.063,.162,.155],[.178,.115,.115],[.239,0,0]],CLOTH[kind],16,.08)
		oval(c+F*.063,.14,.177,.112,INK)
	if kind in [0,3]:
		oval(c+F*.044,.124,.167,.109,SKIN if kind==0 else STEEL)
		barb(c+F*.144+U*.06,c+F*.19-U*.057,X*.025,BONE)
	for s in [-1,1]:
		var q=c+X*s*.058+F*.15+U*.019
		oval(q,.055,.036,.022,INK)
		barb(q-X*s*.029+F*.024,q+X*s*.045+F*.019+U*.021,U*.01,FIRE)
		if kind==0:
			for i in 6:
				var b=c+X*s*(.014+i*.019)-U*.061+F*(.144-.009*i)
				barb(b,b-U*(.19+.09*cos(i*2.1))+F*.045,X*.029,HIDE)
	if kind==0:
		loft(c,[[.065,.155,.156],[.153,.143,.143],[.196,0,0]],Color('c3a384'))
		for i in 7:rod(c+F*.167+X*(i-3)*.019-U*.035,c+F*.159+X*(i-3)*.019-U*.094,.007,.005,STEEL)
	elif kind==2:
		loft(c,[[.049,.235,.237],[.084,.15,.167],[.179,.09,.09],[.21,0,0]],IRON)
		seal(c+F*.188-U*.087,.048)
	elif kind==3:
		loft(c,[[.06,.16,.18],[.19,.129,.141],[.214,0,0]],IRON)
		for i in 7:
			var q=c+X*(i-3)*.029+F*.166-U*.028
			rod(q,q-U*.124,.013,.009,IRON)
			rod(q-U*.034+F*.012,q-U*.098+F*.012,.003,.003,FIRE)
	elif kind==5:
		oval(c+F*.172-U*.086,.055,.098,.029,BONE)
		oval(c+F*.18-U*.086,.048,.092,.03,INK)
		oval(c+F*.2-U*.118,.019,.049,.012,FIRE)
		for i in 13:
			var v=X*sin((i-6)*.23)+U*cos((i-6)*.23)
			rod(c+v*.12-F*.182,c+v*(.333+.084*(i%2))-F*.182,.016,.025,BRASS)

func _leg(s,j,hip,h):
	var id=str(s)+str(j)
	var knee=hip-U*h*.48+F*(.15 if j else .059)
	var foot=hip-U*h*.89+X*s*.044
	_part('leg'+id,'body',hip)
	rod(hip,knee,.104,.066,HIDE if kind!=4 else INK)
	oval(knee,.076,.089,.084,IRON)
	_part('shin'+id,'leg'+id,knee)
	rod(knee,foot,.07,.047,INK)
	for i in 3:
		var q=knee.lerp(foot,.21+i*.23)
		rod(q,q-U*.036,.073-i*.005,.07-i*.005,BRASS if kind>=5 else HIDE)
	if kind>=6:
		_part('foot'+id,'shin'+id,foot)
		oval(foot+F*.067-U*.036,.094,.069,.168,IRON)
		for i in 4:
			var toe=foot+X*(i-1.5)*.043+F*.103-U*.048
			rod(toe,toe+F*(.153-.014*i)-U*.035,.036,.014,BRASS if kind==7 else WAX)
	oval(foot+F*.045-U*.027,.083,.077,.15,INK)
	if kind in [1,4]:
		for i in 3:
			var q=foot+X*(i-1)*.043+F*.11
			rod(q,q+F*.119-U*.072,.024,0,BONE)

func _arm(s,j,w):
	var id=str(s)+str(j)
	var side=X*s
	var a=U*1.445+side*w*.89
	var elbow=a+side*.127-U*.314
	var hand=elbow+F*.185-U*.28
	if kind==2:hand=U*1.15+X*.083+F*(.31 if s==1 else .58)
	if kind in [5,8]:hand=elbow+side*.215+F*.19+U*.193
	if kind==9:
		a-=U*j*.06+F*.124
		elbow=a+side*(.18+.069*j)+U*(.335-j*.139)
		hand=elbow+side*(.12+.13*sin(j*.92))+U*(.239-.097*j)+F*.159
	_part('arm'+id,'body',a)
	var r=.069 if kind==9 else w*.365
	rod(a,elbow,r*1.23,r,CLOTH[kind])
	oval(a,r*1.46,r*1.33,r*1.55,IRON if kind in [2,3,6] else CLOTH[kind])
	if kind in [3,6,7]:
		for i in 5:
			var p=a+F*(.12-.057*i)
			barb(p,p+side*.225+U*(.233+.069*sin(i*5.)),F*.065,GOLD if kind==7 else IRON)
	_part('wrist'+id,'arm'+id,elbow)
	rod(elbow,hand,r*1.07,r*.61,SKIN if kind in [0,3] else CLOTH[kind])
	rod(elbow.lerp(hand,.65),elbow.lerp(hand,.85),r*.93,r*.88,BRASS)
	if kind>=6:
		var flesh=[DROWNED,SKIN,MUSCLE,WAX][kind-6]
		rod(elbow-side*r,elbow+side*r*1.19,r*.77,r*.77,IRON,8)
		rod(elbow+side*r,elbow+side*r*1.27,r*.46,r*.39,BRASS)
		for i in [-1,1]:
			var ridge=elbow+F*r*.82+side*i*r*.53
			_cord([ridge,elbow.lerp(hand,.37)+side*i*r*.62+F*r*.75,hand+side*.039*i],[r*.32,r*.39,.014],flesh)
		if kind!=6 or s!=1:
			_part('palm'+id,'wrist'+id,hand)
			var reach=U if kind>=8 else -U
			oval(hand,.083,.099,.061,flesh)
			for i in 4:
				var digit=side*(i-1.5)
				var knuckle=hand+digit*.035+reach*.059
				var tip=knuckle+reach*(.119-.021*absf(i-1.4))+digit*.017
				_cord([hand+digit*.022+F*.041,knuckle,tip,tip+reach*.055+F*.043,tip+reach*.038+F*.108],[.012,.023,.017,.012,0],GOLD if kind==7 else BONE,5)
				rod(tip,tip-reach*.024,.019,.019,BRASS,5)
			_cord([hand-side*.045,hand-side*.121+F*.046,hand-side*.112+F*.131],[.046,.026,0],flesh)
			return
	oval(hand,.073,.092,.072,BONE if kind>=5 else HIDE)
	if kind in [5,8,9] or (s==-1 and kind!=2) or kind==7:
		var v=U if kind in [5,8,9] else -U
		for i in 5:
			var q=hand+side*(i-2)*.027+v*.031
			var k=q+v*(.151-.019*abs(i-2))+side*(i-2)*.018
			rod(q,k,.018,.012,BONE)
			rod(k,k+F*.069+v*.031,.013,0,GOLD if kind==7 else BONE)
	elif s==1:_weapon(hand)

func _weapon(h):
	if kind==2:
		var p=h+F*.525
		rod(h-F*.41,p,.052,.043,HIDE)
		rod(h+U*.052,p+U*.052,.011,.011,STEEL)
		barb(p+U*.052,p+F*.176+U*.052,X*.036,STEEL)
		for s in [-1,1]:
			var q=p+X*s*.37-F*.095
			var end=q+X*s*.195-F*.154
			rod(p,q,.043,.027,IRON)
			rod(q,end,.027,.014,STEEL)
			rod(end,h+U*.024,.006,.006,BONE)
		return
	var axis=(F*.92+U*.39) if kind!=6 else (U+X*.26).normalized()
	var p=h+axis*(.48 if kind!=6 else .59)
	rod(h-axis*.28,p,.036,.041,HIDE)
	if kind==0:
		var a=h+axis*.126
		var z=p+axis*.326
		quad(a,z,z-U*.297,a-U*.197,IRON)
		quad(a-U*.197,z-U*.297,z-U*.326,a-U*.22,STEEL)
		for i in 8:
			var q=a.lerp(z,.29+.091*i)-U*(.22+.012*i)
			barb(q,q+U*(.06+.07*sin(i*4.)),F*.027,BLOOD)
		loop(z-F*.067-U*.064,F*.026,U*.026,.01,INK)
	elif kind==3:
		var v=(U-F*.42).normalized()
		rod(p-v*.31,p+v*.237,.151,.125,IRON,4)
		for i in [-.29,-.214,.169,.243]:rod(p+v*i,p+v*(i+.036),.157,.157,FIRE if i==-.214 else STEEL,4)
	elif kind==6:
		var v=Vector3(axis.y,-axis.x,0)
		var b=h-axis*.69
		rod(b,p,.073,.052,IRON)
		loop(p+axis*.092,axis*.108,v*.108,.028,BRASS)
		rod(p-v*.269,p+v*.269,.039,.039,STEEL)
		for s in [-1,1]:
			var q=b+v*s*.292+axis*.115
			var k=q+v*s*.141+axis*.172
			rod(b,q,.067,.051,IRON)
			rod(q,k,.051,.041,IRON)
			barb(q,k+axis*.174,v*.113,STEEL)
		var eye=p+axis*.108
		_part('chain','wrist10',eye)
		for i in 11:
			var q=eye-U*i*.076
			if i==5:_part('tail','chain',q+U*.038)
			loop(q,U*.054,(X if i%2 else F)*.036,.012,BRASS,8)

func _pyre():
	for i in 13:
		var x=(i-6)/6.
		var q=U*.48+X*x*.24-F*.176
		var tip=U*(1.87+.21*cos(i*2.7))+X*x*.62-F*.338
		rod(q,tip,.053,.045,HIDE,5)
		rod(tip-U*.179,tip,.049,.047,INK,5)
	for i in 4:rod(Vector3(-.51,.91+i*.222,.255),Vector3(.51,.91+i*.222,.255),.046,.046,INK)
	_part('flame','body',U*1.44-F*.27)
	for i in 39:
		var x=(i-19)/30.
		var q=U*(1.48+.314*sin(i*2.1))+X*x-F*(.27+.113*sin(i*4.3))
		var tip=q+U*(.519+.237*cos(i*1.7))+X*.099*sin(i*3.)
		var curl=X*.094*sin(i*5.37)+F*.042
		_cord([q,q.lerp(tip,.28)-curl*.4,q.lerp(tip,.61)+curl,q.lerp(tip,.8)+curl*.2,tip],[.023,.077,.042,.024,0],Color('a4310800'),4)
		_cord([q+F*.04,q.lerp(tip,.28)-curl*.4+F*.065,q.lerp(tip,.61)+curl+F*.052,tip-U*.08],[.012,.042,.018,0],Color('ff962000'),4)

func _beast():
	var bird=kind==4
	var c=U*(1. if bird else .76)
	_part('body','',c)
	oval(c,.263,.348,.557,INK if bird else HIDE)
	oval(c+F*.313,.314,.373,.343,CLOTH[kind])
	for i in 9:
		var q=c+U*.203+F*(.41-i*.105)
		barb(q,q+U*(.299-.019*i)-F*.195,X*.075,IRON if bird else BONE)
	if bird:
		for i in 9:barb(c-F*.23,c-F*1.16+X*(i-4)*.091-U*.21,X*.104,INK)
	else:
		rod(c-F*.44,c-F*.952+U*.264,.099,.056,HIDE)
		rod(c-F*.952+U*.264,c-F*1.259+U*.184,.063,0,INK)
	loop(c+F*.486,X*.309,U*.316,.054,BLOOD)
	seal(c+F*.55-U*.283,.103)
	for s in [-1,1]:
		var side=X*s
		for j in (1 if bird else 2):_leg(s,j,c+side*.191+F*(.32-.68*j if not bird else .017),c.y)
		if bird:
			var a=c+side*.201
			_part('wing'+str(s),'body',a)
			var b=a+side*.65+U*.519
			rod(a,b,.167,.085,INK)
			for i in 15:
				var q=a.lerp(b,i/14.)
				var tip=q+side*(.22+i*.032)-U*(.835-i*.056)-F*.574
				barb(q+U*.081,tip,U*.115+side*.058,Color('36314b') if i%2 else INK)
				barb(q+F*.081+U*.092,q.lerp(tip,.62)+F*.071,U*.086+side*.054,IRON if i%3==0 else INK)
		else:
			for i in 9:
				var q=c+F*(.443-.109*i)+side*.235+U*.14
				barb(q,q+side*.139-U*.29-F*.139,F*.103,Color('8f5441') if i%2 else HIDE)
	var h=c+F*.583+U*(.33 if bird else .058)
	_part('head','body',c+F*.384)
	oval(h,.237,.252,.266,INK if bird else SKIN)
	for s in [-1,1]:
		var q=h+X*s*.154+F*.192
		barb(q-X*s*.044,q+X*s*.075+U*.037,U*.022,FIRE)
		barb(q+U*.019,q+X*s*.184+U*.103-F*.116,U*.063,IRON)
		if not bird:barb(h+X*s*.121,h+X*s*.227+U*.39-F*.161,X*.083,HIDE)
	var snout=h+F*(.581 if bird else .436)-U*.102
	rod(h,snout,.162,.036 if bird else .108,BONE if bird else HIDE)
	if bird:rod(snout,snout-U*.113,.042,0,BONE)
	else:oval(snout,.104,.068,.051,INK)
	_part('jaw','head',h-U*.103)
	rod(h-U*.119,snout-U*.143,.127,.059,IRON if bird else SKIN)
	for s in [-1,1]:
		for i in 7:
			var q=h.lerp(snout,.317+i*.098)+X*s*(.091-i*.005)-U*.091
			rod(q,q+U*(.085+.037*(i%2)),.022,0,BONE)

# Solve in unscaled actor space: a torsion of the rib cage must not swing
# a loaded foot around the hip. Unroll the sole independently at touchdown.
func _plant(id,s,step,lift,hit,dead):
	var thigh:Node3D=rig['leg'+id]
	var calf:Node3D=rig['shin'+id]
	var sole:Node3D=rig['foot'+id]
	var hip:Vector3=rig.body.transform*thigh.position
	var ankle=X*s*.19+U*(.104+.139*lift)+F*(step*.216+s*.056+(.28*hit if s==1 else 0.))
	var delta=ankle-hip
	var l=calf.position.length()
	var m=sole.position.length()
	var reach=clampf(delta.length(),absf(l-m)+.001,l+m-.0001)
	var axis=delta.normalized()
	var bend=(F+X*s*.28).slide(axis).normalized()
	var along=(reach*reach+l*l-m*m)/(2*reach)
	var upper=axis*along+bend*sqrt(maxf(0,l*l-along*along))
	var lower=axis*reach-upper
	var a=Basis(Quaternion(calf.position.normalized(),upper.normalized()))
	var b=Basis(Quaternion(sole.position.normalized(),lower.normalized()))
	thigh.basis=rig.body.basis.inverse()*a
	calf.basis=a.inverse()*b
	sole.basis=b.inverse()*Basis(U,-s*(.15+.62*dead))*Basis(X,-.27*lift)

func _procession(pose,p,t,wind,hit,hurt,dead):
	var k=kind-6
	var alive=1.-dead
	var cycle=t*[5.47,4.71,5.93,6.35][k]
	var moving=pose=='run'
	var stride=sin(cycle) if moving else 0.
	var load=cos(cycle) if moving else 0.
	var air=sin(t*[1.82,2.13,2.43,1.37][k]) * alive
	var catch=pow(maxf(0,sin(t*2.24+k)),12)*alive
	var recoil=sin((p-.42)*PI/.58) if pose=='strike' and p>.42 else 0.
	var pitch=[-.115,-.084,-.026,.018][k]+.036*air+.17*wind-.29*hit+.32*hurt-.12*absf(stride)
	var twist=[.56,-.28,.1,.41][k]*(wind-.89*hit)+.117*stride-.15*hurt
	var sink=.054+.032*stride*stride+.092*wind+.112*hit+.045*hurt-.012*air
	rig.body.position=rest.body+X*(.047*load+.068*hurt)+U*lerpf(-sink,-.674,dead)+F*(.236*hit-.103*wind-.118*hurt)
	rig.body.rotation=Vector3(pitch+1.39*dead,twist,.048*load+.026*air+.14*hurt+.19*dead)
	rig.head.rotation=Vector3(-.74*pitch+.21*wind-.13*hit+.076*catch-.43*dead,-.81*twist+.091*air+.113*catch,.043*air-.18*hurt+(.29*catch if kind==9 else -.065))
	if kind!=9:rig.jaw.rotation.x=-.087-.074*air-.18*catch-.36*wind-.14*recoil-.28*dead
	var crank=.21*air
	if kind==7:
		# Break the ratchet on death rather than rewinding the entire fight.
		if dead==0.:
			var tick=t*2.4
			ratchet_stop=(floor(tick)+smoothstep(.67,.98,fmod(tick,1.)))*PI/12
		crank=ratchet_stop+.19*sin(dead*PI)
	rig.engine.rotation.z=crank+.91*hit-.47*wind
	if kind==8:
		rig.flame.scale.y=.04+alive*(.96+.091*sin(11*t)+.26*wind+.24*hit)
		rig.flame.rotation.z=.068*sin(7*t)*alive+.14*recoil
	for s in [-1,1]:
		var step=s*stride
		var leg_id=str(s)+'0'
		_plant(leg_id,s,step,maxf(0,load*s),hit,dead)
		rig['rag'+str(s)].rotation=Vector3(-pitch+.19*step-.12*recoil-.11*hit,-.75*twist,s*(.023+.025*air+.06*wind))
		for j in (5 if kind==9 else 1):
			var id=str(s)+str(j)
			var ripple=sin(2.47*t-j*.92+s*.48)*alive
			var arm=Vector3(-.27*step+.052*air+.31*hurt,0,s*.095)
			var wrist=Vector3(.081*ripple+.19*recoil,0,0)
			match kind:
				6:
					if s==1:
						arm+=Vector3(.22+1.95*wind+1.46*hit,-.26-.61*wind+1.17*hit,.19*wind)
						wrist.x+=.38*wind-.17*hit
					else:arm+=Vector3(.37+.89*wind-.45*hit,.28*wind,-.17-.71*hit)
				7:
					arm+=Vector3(.24+.44*wind+1.25*hit,s*(.52*hit-.39*wind),s*(.19+.72*wind-.21*hit))
					wrist.x+=.53*wind-.27*hit+.12*catch
				8:
					arm+=Vector3(.16+.63*hit,s*(1.21*hit-.42*wind),s*(.14*ripple+.83*wind-.39*hit))
					wrist.x+=.26*wind-.52*hit
				9:
					var stab=hit
					if pose=='strike':stab=smoothstep(j*.041,.29+j*.041,p)*(1.-smoothstep(.38+j*.054,1.,p))
					arm+=Vector3(-.19*ripple,s*(1.29*stab-.34*wind),s*(.21*ripple+(.43-.2*j)*wind-.27*stab))
					wrist.z=s*(.21*ripple+.48*stab)
			rig['arm'+id].rotation=arm.lerp(Vector3(.23,0,s*.27),dead)
			rig['wrist'+id].rotation=wrist
			if kind!=6 or s!=1:rig['palm'+id].rotation=Vector3((1 if kind<8 else -1)*(.16+.24*ripple+.49*hit),s*.26*wind,s*(.15*air+.24*catch))
	if kind==6:
		var grip:Basis=rig.body.basis*rig.arm10.basis*rig.wrist10.basis
		rig.chain.basis=grip.inverse()*Basis(X,.24*stride+.56*wind-.9*hit+.36*recoil)*Basis(F,.46+.12*air)
		rig.tail.rotation=Vector3(.19*air+.42*hit-.52*recoil,0,-.28+.29*stride)

func animate(pose:String,p:float,t:float) -> void:
	if not root:return
	p=clampf(p,0,1)
	var wind=smoothstep(0,1,p) if pose=='wind' else 0.
	var hit=0.
	if pose=='strike':
		wind=1.-smoothstep(0,.32,p)
		hit=smoothstep(0,.33,p)*(1.-smoothstep(.41,1,p))
	var hurt=sin(PI*pow(p,.61)) if pose=='hurt' else 0.
	var dead=smoothstep(0,1,p) if pose=='dead' else 0.
	if kind>=6:
		_procession(pose,p,t,wind,hit,hurt,dead)
		return
	var phase=t*(13. if kind==1 else (6.5 if kind>=6 else 9.8))
	var stride=sin(phase) if pose=='run' else 0.
	var breath=sin(t*2.8)*(1.-dead)
	var beast=kind in [1,4]
	var pitch=.024*breath+.21*wind-.28*hit+.39*hurt
	if kind==2:pitch*=.33
	var twist=(.44*wind-.36*hit) if kind in [0,3,6] else .08*stride
	var lift=.015*breath+.066*abs(stride)-.09*wind
	if kind==4:lift+=.22*abs(stride)+.17*hit
	rig.body.position=rest.body+U*(lift-(rest.body.y-.205)*dead)+F*(.302*hit-.139*wind-.16*hurt)
	rig.body.rotation=Vector3(pitch+dead*(0. if beast else 1.51),twist,dead*(1.46 if beast else .14)+.115*hurt)
	rig.head.rotation=Vector3(-.63*pitch+.28*wind-.15*hit,-twist*.77+.07*breath,.05*breath)
	if beast:rig.jaw.rotation.x=-.15-.12*breath-.58*wind+.13*hit
	for s in [-1,1]:
		for j in (2 if kind==1 else 1):
			var id=str(s)+str(j)
			var step=stride*s*(1-2*j)
			var bend=maxf(0,-cos(phase)*s*(1-2*j)) if pose=='run' else 0.
			rig['leg'+id].rotation=Vector3(.49*step+.28*bend-pitch+.32*wind,-twist,.08*s*dead)
			rig['shin'+id].rotation.x=-.72*bend-.69*wind
			if kind>=5:
				rig['leg'+id].rotation=Vector3(.16*step,.0,.04*s*dead)
				rig['shin'+id].rotation.x=-.24*bend
		if kind==4:rig['wing'+str(s)].rotation=Vector3(.15*breath,s*(.24*breath+.54*wind-.8*hit),s*(.52*stride+.29*wind-.42*hit-.64*dead))
		if beast:continue
		for j in (5 if kind==9 else 1):
			var id=str(s)+str(j)
			var arm=Vector3(-.38*stride*s+.04*breath+.31*hurt,0,s*.065)
			var wrist=.06*breath
			if kind==2:
				arm=Vector3(-.39+.73*(wind+hit)-.12*hit+.2*hurt,0,0)
				wrist=0.
			elif kind in [0,3,6] and s==1:
				arm.x+=1.86*wind+(.98 if kind==6 else .49)*hit
				arm.y=(-.82 if kind==0 else -.19)-.32*wind+(1.51 if kind==0 else .97)*hit
				wrist+=.34*wind-.29*hit
			elif kind>=5:
				arm.z+=s*(.117*sin(t*2.53+j)+.62*wind-.39*hit-.64*dead)
				arm.y=s*(1.19*hit-.29*wind)
				wrist+=.18*sin(t*3+j)+.52*hit
			rig['arm'+id].rotation=arm
			rig['wrist'+id].rotation.x=wrist

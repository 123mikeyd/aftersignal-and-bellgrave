extends "res://monsters.gd"

# The distraint court. Inherit kind, the levy IK and vertex-painted mesh tools;
# keep a separate pattern book so normal world spawns never wear these assets.
const UNITS = [.97,.61,.99,1.04,1.,1.09,1.43,2.,1.96,2.38]
const VELVET = Color('cc152b33')
const SKIN = Color('c28d7733')
const INK = Color('231b3233')
const TEAL = Color('24424133')
static var patterns := {}
const OXIDE = Color('873e24a8')
const STEEL = Color('575366c4')
const LACQUER = Color('54132639')
static var court_finish:ShaderMaterial

# Keep the court's engraved hatch and oxide bloom off inherited world mobs.
func _grave_joint(id:String,parent:String,at:Vector3) -> void:
	super._grave_joint(id,parent,at)
	if not court_finish:
		court_finish = ShaderMaterial.new()
		court_finish.shader = Shader.new()
		court_finish.shader.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 point;
float speck(vec3 p){
 p=fract(p*.1031); p+=dot(p,p.yzx+33.33); return fract((p.x+p.y)*p.z);
}
float bloom(vec3 p){
 vec3 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
 vec3 x=vec3(1,0,0),y=x.zxy,z=x.yzx;
 return mix(mix(mix(speck(i),speck(i+x),f.x),mix(speck(i+y),speck(i+x+y),f.x),f.y),
 mix(mix(speck(i+z),speck(i+x+z),f.x),mix(speck(i+y+z),speck(i+x+y+z),f.x),f.y),f.z);
}
void vertex(){point=VERTEX;}
void fragment(){
 vec3 n=normalize(NORMAL)*(FRONT_FACING?1.:-1.); NORMAL=n;
 float glow=step(.95,COLOR.a),metal=step(.57,COLOR.a)-glow;
 float grain=speck(floor(point*245.));
 float crust=.56*bloom(point*vec3(18.,9.,18.))+.29*bloom(point*55.)+.15*grain;
 float rust=metal*smoothstep(.53,.69,crust);
 float rim=1.-clamp(dot(n,VIEW),0.,1.);
 float ink=dot(point,vec3(152.,283.,91.));
 float hatch=smoothstep(.48,.85,sin(ink))*(1.-smoothstep(.4,1.7,fwidth(ink)));
 vec3 dye=pow(COLOR.rgb,vec3(2.03));
 dye=mix(dye,mix(vec3(.32,.088,.024),vec3(.038,.009,.008),smoothstep(.6,.74,crust)),rust);
 ALBEDO=dye*(.75+.38*grain)*(1.-.43*hatch*smoothstep(.08,.65,.2-n.y))*(1.-.8*smoothstep(.75,.97,rim));
 METALLIC=.62*metal*(1.-rust);
 ROUGHNESS=mix(.76-.39*metal,.94,rust)+.08*grain;
 EMISSION=dye*(.046+.19*rim*rim)+glow*vec3(5.,.39,.024);
}
"""
	surface.set_material(court_finish)

func _ready() -> void:
	base = Node3D.new()
	add_child(base)
	base.scale = Vector3.ONE * UNITS[kind]
	if patterns.has(kind):
		for r in patterns[kind]:
			_pivot(r[0],r[1],r[2])
			part.mesh = r[3]
	else:
		if not grave_finish: _grave_material()
		match kind:
			0,2: _levy()
			1: _hound()
			4: _heap()
			_: _court()
		_flush()
		patterns[kind] = recipe
	animate('idle',0.,0.)

func _flush() -> void:
	if surface and part.name == &'body':
		match kind:
			0:
				# Dented half-cuirass, taxman's tally and single high spaulder.
				for j in 4:
					var c := UP*(1.12+j*.087)
					var w := .185+.017*j
					_lathe(c,[[0,w,.174],[.014,w,.177],[.13,w-.019,.164]],IRON,14)
					_loop(c,X*w,F*.177,.008,EDGE)
				_oval(Vector3(-.28,1.51,0),.207,.163,.225,IRON)
				for j in 5:
					var a := Vector3(-.15+.024*j,1.42,-.155-.009*j)
					_rod(a,a+UP*.076+X*.023,.006,.002,IVORY,4)
				_line([Vector3(-.24,1.53,-.14),Vector3(.08,1.23,-.18),Vector3(.16,1.03,-.12)],.034,BRASS)
			1:
				for s:int in [-1,1]:
					for i in 5:
						var c := Vector3(.31*s,1.54-.038*i,-.67+.219*i)
						_oval(c,.105,.104,.115,IRON,7)
						_rod(c,c+Vector3(.32*s,.42,.19)*(1.-i*.11),.082,0,EDGE)
			2:
				for s:int in [-1,1]:
					_quill(Vector3(s*.15,1.52,.1),Vector3(s*.43,1.98,.29))
	super._flush()

func _quill(a:Vector3,b:Vector3) -> void:
	var d := b-a
	var span := Vector3(d.y,-d.x,0).normalized()*.047
	_rod(a,b,.011,.002,GOLD,5)
	_blade(a+d*.26,b,span,IVORY)
	for i in 8:
		var v := a+d*(.31+.069*i)
		for s:int in [-1,1]:
			_tri(v,v+d*.089,v+d*.139+span*s*(1.3-.107*i),BONE if i%3==1 else IVORY)
	_blade(a+d*.08,a-d*.12,span*.32,EDGE)

# A palm, four staggered knuckles with hooked nails, and opposing thumb.
func _hand(a:Vector3,d:Vector3,u:Vector3,col:Color) -> void:
	var n := d.cross(u).normalized()*d.length()
	_rod(a,a+d*.37,d.length()*.114,d.length()*.18,col,6)
	for i in 4:
		var f := i-1.5
		var k := a+d*.36+u*f*.112
		var b := a+d*(.766-.067*f*f)+u*f*.165+n*.036
		var tip := b+d*.157+n*.121
		_rod(a+d*.15,k,d.length()*.081,d.length()*.067,col,5)
		_rod(k,b,d.length()*.061,d.length()*.044,col,5)
		_rod(b,tip,d.length()*.047,d.length()*.029,col,5)
		_rod(tip,tip+n*.095+d*.052,d.length()*.03,0,BLACK,4)
	_line([a+d*.146,a+d*.272-u*.264,a+d*.49-u*.31+n*.09],d.length()*.08,col,true,5)

func _heap() -> void:
	_grave_joint('body','',UP*.36)
	_oval(UP*.39,.543,.34,.59,RED,13)
	for i in 13:
		var dir := F.rotated(UP,i*2.4)
		var a := UP*(.34+.022*i)+dir*.28
		_hand(a,dir*.36+UP*(.19+.02*i),dir.cross(UP)*.46,SKIN if i%2 else BONE)
	for s:int in [-1,1]:
		_chain(Vector3(s*.48,.43,.24),Vector3(-s*.4,.59,.21),-.291,15)
		_chain(Vector3(s*.45,.52,-.32),Vector3(0,.68,-.55),.14,9)
		_chain(Vector3(s*.49,.47,-.29),Vector3(0,.31,-.605),.105,9)
		for j in 3:
			var v := Vector3(s*(.1+j*.089),.58,-.417+.044*j)
			_hand(v,Vector3(s*.093,.263,-.257),X*.33,SKIN)
		_oval(Vector3(s*.105,.427,-.569),.048,.016,.034,EYE)
	for i in 8:
		var d := F.rotated(UP,(i+.5)*PI/4)
		var a := d*.348+UP*.362
		var b := d*.64+UP*.14
		_grave_joint('claw'+str(i),'body',a)
		_rod(a,b,.113,.076,SKIN)
		_rod(b,b-d*.093+UP*.069,.098,.106,BRASS)
		_hand(b,d*.422-UP*.115,d.cross(UP)*.46,IVORY)

# Riveted faulds overlap from the sternum outwards, exposing a black seam.
func _harness(w:float) -> void:
	var trim := GOLD if kind==9 else EDGE
	for i in 3:
		var c := UP*(1.52+.039*i)
		_lathe(c,[[0,.254-.022*i,.224],[.063,.167,.176]],STEEL,18)
		_loop(c,X*(.254-.022*i),F*.224,.009,trim)
	for s:int in [-1,1]:
		var side := X*s
		for j in 5:
			var a := UP*(1.015+.098*j)+F*(.238+.022*sin(.72*j))
			var b := a+side*(.144+.013*j)-F*.041+UP*.067
			var c := b+side*(w-.135)-F*.176+UP*.039
			var lift := UP*.115-F*.032
			if kind==8:
				_line([a,b,c],.033,BONE,true)
				_line([a+UP*.009,b+UP*.009,c],.017,IVORY,true)
			else:
				_quad(a,b,b+lift,a+lift,STEEL if j%2 else IRON)
				_quad(b,c,c+lift,b+lift,IRON)
				_line([a,b,c],.011,trim)
				_oval(b,.018,.018,.017,GOLD,6)
				_rod(b-side*.026,b-side*.067-UP*.012,.009,0,OXIDE,4)
		for j in 3:
			var a := UP*(1.125+j*.13)-F*.215
			_line([a,a+UP*.079+side*w*.78+F*.038,a+side*w+F*.176],.024,BRASS,true)
		if kind==7:
			for j in 4:
				var a := side*(w+.046*j)+UP*(1.56-.037*j)
				_line([a,a+UP*.13+side*.079,a+UP*(.368-.061*j)+side*(.088+.05*j)-F*.112],.081,STEEL,true)
				_loop(a,side*.087,F*.086,.013,OXIDE,9)
		if kind==9:
			for j in 6:
				var a := side*.165+UP*1.473-F*.075
				var tip := a+side*(.19+j*.087)+UP*(.722-j*.119)-F*.17
				_blade(a,tip,Vector3(-.09*s,.1,0),LACQUER)
				_rod(a,tip,.014,.004,GOLD)
	if kind==8:
		_oval(UP*1.273+F*.247,.083,.137,.065,GORE)
		_loop(UP*1.273+F*.273,X*.092,UP*.156,.012,BRASS)
		_blade(UP*1.409+F*.321,UP*1.139+F*.321,X*.024,EYE)

# Pleated split stole with contrasting selvedge. The chain has its own pivot
# so its weighted seal can hang vertically as the silk lifts behind it.
func _regalia(s:int,w:float) -> void:
	var side := X*s
	var a := side*w+UP*1.514-F*.089
	var dye:Color = [LACQUER,INK,TEAL,VELVET][kind-6]
	_grave_joint('silk'+str(s),'body',a)
	var prev := PackedVector3Array()
	for j in 15:
		var t := j/14.
		var row := PackedVector3Array()
		for i in 11:
			var u := i/10.
			var hem := t*t*t*t*(.16*sin(u*5.+s)+.057*(i%3))
			var fold := .042*cos(17.*u+3.*t)+.027*sin(t*8.+s)
			var v := a+side*((u-.5)*(.19+.19*t)+.32*sin(t*1.96))-UP*(t*1.197+hem)-F*(.36*t+fold)
			row.append(v)
			if j and i:
				_quad(prev[i-1],prev[i],v,row[i-1],dye.lightened(.092) if i%3==1 else dye)
				if i==1 or i==9: _rod(prev[i],v,.006,.005,GOLD,4)
				if j==13: _tri(v,row[i-1],prev[i],BRASS)
		prev=row
	a=side*.182+UP*.956+F*.168
	_grave_joint('pendant'+str(s),'body',a)
	var b := a-UP*(.399+.049*s)+side*.162+F*.146
	_chain(a,b,0.,9)
	_loop(b,X*.057,UP*.066,.012,GOLD,12)
	_oval(b,.047,.055,.021,LACQUER)
	_blade(b+UP*.035+F*.026,b-UP*.151+F*.026,X*.019,IVORY)

func _court() -> void:
	var bulk := kind in [3,6,7]
	var w := .337 if bulk else .227
	var cloth := VELVET if kind==9 else (TEAL if kind==5 else INK)
	_grave_joint('body','',UP*.89)
	_lathe(ZERO,[[.72,.187,.159],[1.03,.177,.154],[1.35,w,.217],[1.51,w,.192],[1.61,.102,.112]],IRON if bulk else cloth,18,.09)
	_shroud(UP*1.04,.232,.204,.436 if bulk else .745,RED if kind==6 else cloth)
	_harness(w)
	_lathe(ZERO,[[.91,.245,.219],[1.015,.237,.218]],BLACK)
	_loop(UP*.99,X*.249,F*.222,.012,GOLD)
	_oval(UP*.959+F*.224,.065,.064,.023,BRASS)
	if kind in [5,6,9]: _shroud(UP*1.56,w+.13,.216,1.18,cloth,true)
	for s:int in [-1,1]:
		var side := X*s
		var shoulder := side*w+UP*1.46
		if bulk:
			for i in 3:
				var c := shoulder+side*.029*i+UP*(.087-.07*i)
				_oval(c,.182,.119,.214,IRON)
				_loop(c,side*.185,F*.212,.012,GOLD if kind==6 else EDGE)
		if kind in [3,7]:
			for i in 2: _chain(shoulder+F*.152-UP*i*.21,UP*(1.052-i*.12)-side*.145+F*.249,.118,11)
			_rod(UP*1.218+F*.251,UP*1.084+F*.251,.07,.071,GOLD,6)
			_oval(UP*1.16+F*.32,.017,.034,.009,BLACK)
		if kind==8:
			for i in 6:
				var a := UP*(.91+i*.112)+side*.07+F*.108
				_hand(a,side*(.39+.027*i)+UP*(.11*i-.27)+F*.132,UP*.48,SKIN if i%2 else IVORY)
		if kind==9:
			for i in 9:
				var a := shoulder+side*i*.02+F*.135
				_blade(a-UP*.184,a+UP*(.18+.028*i)+side*.21,X*.062,GOLD if i%3==0 else RED)
			for i in 4:
				_line([shoulder+F*.13,side*.15+UP*(1.46-.07*i)+F*.193,UP*(1.37-.084*i)+F*.237],.012,GOLD)
		if kind==5:
			for i in 4: _quill(shoulder+F*.09,shoulder+side*(.18+i*.072)+UP*(.51-i*.107))
	_rod(UP*1.47,UP*1.76+F*.126,.115,.093,BONE)
	_face()
	for s:int in [-1,1]:
		var a := UP*.864+X*s*.136
		var b := UP*.464+X*s*.178+F*.085
		var c := UP*.117+X*s*.201
		_grave_joint('hip'+str(s),'body',a)
		_rod(a,b,.135,.089,BLACK)
		_oval(a.lerp(b,.46)+X*s*.035,.121,.191,.141,STEEL)
		for i in 3:
			var ridge := a.lerp(b,.113+.201*i)+F*.107
			_blade(ridge+UP*.079,ridge-UP*.141+F*.041,X*.119,IRON)
			_rod(ridge-X*.095,ridge+X*.095,.009,.009,BRASS)
		_grave_joint('knee'+str(s),'hip'+str(s),b)
		_rod(b,c,.111,.068,IRON)
		_oval(b+F*.062,.106,.117,.071,BRASS)
		_blade(b+UP*.097+F*.134,c+F*.086,X*.103,STEEL)
		_rod(b+F*.168,c+F*.092,.014,.004,EDGE)
		for j in 3: _loop(b.lerp(c,.32+j*.259),X*(.106-.011*j),F*(.111-.011*j),.013,BRASS,10)
		_grave_joint('boot'+str(s),'knee'+str(s),c)
		_lathe(c,[[-.117,.109,.215,.084],[-.084,.117,.222,.084],[-.026,.107,.187,.068],[.074,.083,.097]],BLACK)
		for i in 4:
			var toe := c+F*(.084+i*.048)-UP*(.012+i*.013)
			_oval(toe,.115-.006*i,.068-.01*i,.077,IRON)
			_loop(toe,X*(.117-.006*i),UP*(.068-.01*i),.006,EDGE,10)
		_armament(s,w,cloth)
		if kind>=6: _regalia(s,w)
	if kind==9: _balance()

func _face() -> void:
	var c := UP*1.734+F*.135
	_grave_joint('head','body',c-UP*.13)
	if kind==8:
		_loop(c-F*.122,X*.341,UP*.344,.019,BRASS,32)
		for i in 21:
			var ray := UP.rotated(F,(i-10)*.202)
			var root := c-F*.122+ray*.314
			_blade(root,root+ray*(.12+.079*(i%2)),ray.cross(F)*.032,GOLD)
		_loop(c+F*.197,X*.103,UP*.081,.013,BONE)
		for i in 9:
			var d := F.rotated(UP,i*TAU/9.)
			_hand(c-UP*.189+d*.077,UP*(.43+.086*sin(i*2.))+d*.139,d.cross(UP)*.39,BONE if i%2 else IVORY)
		_oval(c+F*.162,.093,.076,.044,RED)
		_oval(c+F*.205,.052,.045,.018,EYE)
		_oval(c+F*.222,.013,.042,.011,BLACK)
		return
	if kind in [5,9]:
		_lathe(c,[[-.217,.224,.2],[-.034,.17,.17],[.14,.139,.134],[.284,0,0,-.114]],TEAL if kind==5 else BLACK,14,.097)
		c+=F*.093
	_oval(c,.129,.17,.135,SKIN if kind==6 else BLACK)
	for s:int in [-1,1]:
		var a := c+X*s*.058+F*.115
		if kind>=6:
			var cheek := a+X*s*.048-UP*.044
			_blade(cheek+X*s*.039+UP*.055,cheek-X*s*.077-UP*.134+F*.023,X*.043,STEEL if kind!=9 else IVORY)
			_line([cheek,cheek-X*s*.048-UP*.023+F*.017,c-UP*.163+F*.128],.012,BRASS,true)
			for j in 4:
				var tooth := c+X*s*(.008+j*.014)+F*.126-UP*.081
				_rod(tooth,tooth-UP*(.024+.016*(j%2)),.009,.003,BONE,4)
		if kind==6:
			for j in 6:
				var ear := c+X*s*.138+UP*.037
				var tip := ear+X*s*(.126+.039*j)+UP*(.312-.05*j)-F*.09
				_blade(ear-UP*.117,tip,X*.053,EDGE if j%2 else STEEL)
				_rod(ear,tip,.011,.002,GOLD)
		if kind==9:
			for j in 4:
				var lock := c+X*s*.131+UP*.093-F*j*.051
				_blade(lock,lock+X*s*.086-UP*(.36+.061*j),X*.059,IVORY if j%2 else BONE)
		_oval(a,.054,.034,.024,BLACK)
		_oval(a+F*.022,.031,.011,.011,EYE)
		_rod(a+UP*.018-X*s*.044,a+UP*.055+X*s*.053-F*.029,.012,.029,BONE if kind==6 else GOLD)
		if kind==5: _loop(a+F*.036,X*.054,UP*.049,.008,GOLD)
		if kind==6:
			for j in 3:
				var p := c+F*.135+X*(.024*j-.055)
				_line([p+UP*.114-F*.037,p,p-UP*.085+X*.064-F*.011],.008,GORE,true)
		else: _blade(a-UP*.037,a-UP*.21+F*.058,X*.052,BRASS)
	if kind==5: _rod(c+F*.123,c+F*.331-UP*.164,.054,0,IVORY)
	if kind in [3,6,7]:
		_lathe(c,[[.04,.17,.176],[.067,.183,.183],[.16,.13,.139],[.208,0,0]],IRON,16)
		_loop(c+UP*.054,X*.181,F*.181,.013,EDGE)
	if kind==6:
		for i in range(-10,11):
			var d := UP.rotated(X,i*.135)
			_rod(c+d*.168,c+d*(.39+.024*cos(i*3.)),.041,.032,VELVET if i%3 else RED)
	if kind==7:
		for j in 8:
			var rib := F.rotated(UP,j*PI*.25)
			_line([c+rib*.181+UP*.053,c+rib*.14+UP*.16,c+UP*.235],.009,BRASS)
		_rod(c+UP*.183,c+UP*.295,.048,.023,BRASS)
		_loop(c+UP*.336,X*.074,UP*.067,.016,EDGE)
		for i in range(-3,4):
			var a := c+F*.163+X*i*.043
			_rod(a+UP*.048,a-UP*.205-F*.027,.014,.011,EDGE)
		_loop(c-UP*.184,X*.183,F*.174,.024,BRASS)
	if kind==9:
		for i in 12:
			var d := F.rotated(UP,i*PI/6.)
			_rod(c+UP*.063+d*.154,c+UP*(.31+.069*cos(i*PI))+d*.236,.044,0,GOLD)
		_loop(c+UP*.103,X*.18,F*.18,.022,GOLD)

func _armament(s:int,w:float,cloth:Color) -> void:
	var side := X*s
	var a := UP*1.46+side*w
	var b := a-UP*.324+side*.116
	var c := b+F*.318-UP*.095
	if kind==7 and s==1: c+=UP*.242+side*.162
	if kind==9: c=UP*1.344+side*.59+F*.13
	_grave_joint('upper'+str(s),'body',a)
	_rod(a,b,.134,.087,cloth)
	_oval(a.lerp(b,.5)+F*.038,.113,.151,.107,SKIN if kind==8 else STEEL)
	_rod(a+side*.093,b+side*.06,.054,.033,BRASS)
	_oval(b,.101,.095,.109,IRON)
	_grave_joint('lower'+str(s),'upper'+str(s),b)
	_rod(b,c,.114,.066,IRON if kind!=8 else SKIN)
	var axis := (c-b).normalized()
	var u := axis.cross(UP).normalized()
	var normal := axis.cross(u)
	for j in 4:
		var start := b.lerp(c,.065+j*.171)
		var r := .134-.013*j
		_rod(start,start+(c-b)*.222,r,r-.025,STEEL if kind!=8 else BONE,10)
		_loop(start,u*r,normal*r,.008,BRASS,10)
		var knuckle := c+F*.063+UP*(j-1.5)*.034
		_rod(knuckle-side*.043,knuckle+side*.055,.021,.025,IRON if kind!=8 else BONE)
	_rod(c,c.lerp(b,.19),.089,.096,GOLD if kind>=6 else BRASS)
	_oval(c,.083,.087,.083,BONE)
	match kind:
		3:
			_chain(c,c-UP*.612,.0,10)
			_oval(c-UP*.654,.118,.124,.116,IRON)
			for i in 6: _rod(c-UP*.654,c-UP*.654+F.rotated(UP,i*PI/3.)*.209,.056,0,EDGE)
		5:
			if s>0:
				_grave_joint('pens','lower1',c)
				for i in range(-1,2): _quill(c-UP*.139+F*.126,c+UP*.421+X*i*.18-F*.086)
			else:
				for i in 9:
					var v := c+UP*i*.012
					for q:int in [-1,1]:
						var e := v+X*q*.212+UP*(.06+.008*i)
						_quad(v-F*.139,e-F*.139,e+F*.166,v+F*.166,IVORY if i else RED)
		6: _shield(c+F*.126,s)
		7:
			if s<0:
				_loop(c-UP*.13,X*.152,UP*.157,.022,GOLD)
				for j in range(-1,2):
					var v := c-UP*.281+X*j*.077
					_rod(v,v-UP*.265,.016,.019,GOLD)
					_rod(v-UP*.241,v-UP*.241+X*.063,.023,.022,GOLD)
			else:
				_grave_joint('weight','lower1',c)
				var v := c-UP*.867
				_chain(c,v,0.,12)
				_lathe(v,[[-.223,0,0],[-.088,.239,.24],[.046,.214,.218],[.184,.077,.077],[.21,0,0]],IRON,12)
				_loop(v-UP*.078,X*.237,F*.237,.024,EDGE)
				for i in 8: _rod(v,v+F.rotated(UP,i*PI/4.)*.339-UP*.132,.086,0,BRASS)
		8: _hand(c,F*.38+side*.224-UP*.21,side*.59,IVORY)
		9: _hand(c,side*.236+UP*.17,F*.268,BONE)

func _shield(c:Vector3,s:int) -> void:
	var outline := [Vector2(0,-.711),Vector2(.33,-.39),Vector2(.361,.409),Vector2(.22,.555),Vector2(0,.488),Vector2(-.22,.555),Vector2(-.361,.409),Vector2(-.33,-.39)]
	var last := c-UP*.711
	for i in range(1,9):
		var pt:Vector2=outline[i%8]
		var v := c+X*pt.x+UP*pt.y-F*absf(pt.x)*.35
		_tri(c+F*.094,last,v,RED if i%2 else IRON)
		var hub := c+F*.099
		var inner := v.lerp(hub,.108)+F*.004
		var other := last.lerp(hub,.108)+F*.004
		_quad(last+F*.004,v+F*.004,inner,other,STEEL)
		_rod(inner,other,.009,.009,BRASS)
		for j in range(1,5):
			var stud := last.lerp(v,j*.2).lerp(hub,.054)+F*.008
			_oval(stud,.014,.014,.013,GOLD,6)
		_blade(hub,inner,(inner-hub).cross(F).normalized()*.056,BRASS)
		_rod(last,v,.026,.026,GOLD)
		_oval(v,.035,.036,.039,EDGE,6)
		last=v
	_oval(c+F*.104,.158,.143,.074,BRASS)
	_hand(c+F*.166-UP*.105,UP*.421+X*s*.074,X*.41,SKIN)
	for i in range(-2,3):
		var v := c+F*.118+X*i*.042-UP*.164
		_rod(v,v-UP*.191-X*.026,.011,0,IVORY)

func _balance() -> void:
	var c := UP*1.42+F*.287
	_grave_joint('beam','body',c)
	_oval(c,.082,.096,.069,GOLD)
	for s:int in [-1,1]:
		var tip := c+X*s*1.039
		_rod(c,tip,.036,.024,GOLD)
		_line([c,tip-X*s*.17+UP*.087,tip,tip+X*s*.08+UP*.161],.018,GOLD)
	for s:int in [-1,1]:
		var tip := c+X*s*1.039
		_grave_joint('pan'+str(s),'beam',tip)
		var a := tip-UP*.719
		for i in 3: _rod(tip,a+F.rotated(UP,i*TAU/3.)*.276,.009,.009,GOLD,5)
		_lathe(a,[[-.144,0,0],[-.076,.208,.208],[0,.283,.283]],BRASS,14)
		_loop(a,X*.277,F*.277,.017,GOLD)
		if s>0: _hand(a-UP*.067,UP*.31,X*.37,IVORY)
		else:
			for i in 9: _oval(a+X*.11*sin(i*2.)+F*.109*cos(i*2.)+UP*.009*i,.063,.022,.063,GOLD,7)

# Solve in unscaled model space. The planted ankle stays level while the
# pelvis winds against it; the entire chain releases into the death fall.
func _plant(k:String,target:Vector3,dead:float) -> void:
	var hip:Node3D = rig['hip'+k]
	var knee:Node3D = rig['knee'+k]
	var boot:Node3D = rig['boot'+k]
	var pelvis:Transform3D = rig.body.transform
	var reach := target-pelvis*hip.position
	var axis := reach.normalized()
	var pole := F.slide(axis).normalized()
	var l := knee.position.length()
	var r := boot.position.length()
	var d := clampf(reach.length(),absf(l-r)+.001,l+r-.001)
	var along := (l*l-r*r+d*d)/(2.*d)
	var thigh := axis*along+pole*sqrt(maxf(0.,l*l-along*along))
	var upper := Basis(Quaternion(knee.position.normalized(),thigh.normalized()))
	var shin := Basis(Quaternion(boot.position.normalized(),(axis*d-thigh).normalized()))
	hip.basis = (pelvis.basis.transposed()*upper).slerp(Basis.IDENTITY,dead)
	knee.basis = (upper.transposed()*shin).slerp(Basis.IDENTITY,dead)
	boot.basis = shin.transposed().slerp(Basis.IDENTITY,dead)

func animate(pose:String,p:float,t:float) -> void:
	if not base: return
	if kind<3:
		super.animate(pose,p,t)
		return
	p=clampf(p,0.,1.)
	var run := float(pose=='run')
	var phase := t*(9. if kind<6 else 5.)
	var step := sin(phase)*run
	var wind := smoothstep(0.,1.,p) if pose=='wind' else 0.
	var hit := 0.
	if pose=='strike':
		wind=1.-smoothstep(0.,.28,p)
		hit=smoothstep(0.,.28,p)*(1.-smoothstep(.4,1.,p))
	var hurt := sin(PI*sqrt(p)) if pose=='hurt' else 0.
	var dead := smoothstep(0.,1.,p) if pose=='dead' else 0.
	var breath := sin(t*2.74)*(1.-dead)
	var pitch := .019*breath-.083*run+.149*wind-.26*hit+.37*hurt
	var twist := .091*step+.33*wind-.34*hit
	var lift := .013*breath+.032*absf(step)-.052*wind
	var advance := .233*hit-.136*wind-.162*hurt
	if kind==4:
		rig.body.position=origin.body+UP*(lift-.23*dead)+F*advance
		rig.body.rotation=Vector3(pitch*.42,.11*step,.08*step+.52*dead)
		for i in 8:
			var wave := sin(phase+i*2.3)*(.057+.27*run)
			rig['claw'+str(i)].rotation=Vector3(wave+.65*wind-.16*hit,.24*wave,.27*dead)
		return
	lift=.009*breath-.034-.042*step*step-.056*wind-.087*hit-.06*hurt
	rig.body.position=origin.body+UP*(lift-.61*dead)+F*advance+X*(.037*cos(phase)*run)
	rig.body.rotation=Vector3(pitch+1.49*dead,twist,.13*hurt)
	rig.head.rotation=Vector3(-pitch*.72+.28*dead,-twist*.81,.052*breath)
	for s:int in [-1,1]:
		var k := str(s)
		var bend := maxf(0.,cos(phase)*s)*run
		var target := UP*(.117+.146*bend*bend)+X*s*.226+F*s*(.066*(1.-run)+.232*step)
		_plant(k,target,dead)
		if kind>=6:
			var gust := sin(phase*.63+s*.86)*(1.-dead)
			var trail := sin(phase*.63+s*.86-.85)*(1.-dead)
			var recoil := sin(PI*p)*hit
			rig['silk'+k].rotation=Vector3(-pitch-.36*run-.27*recoil+.071*gust,-twist*.67,s*(.092+.071*trail+.14*wind))
			rig['pendant'+k].rotation=Vector3(-pitch+.058*trail-.21*bend+.22*recoil,-twist*.37,s*(.055*gust+.12*wind))
		var swing := -.34*step*s+.052*breath+.24*hurt
		var elbow := .081*breath
		var spread := .052
		match kind:
			3: swing+=2.21*wind+1.04*hit; elbow+=.45*wind
			5: swing+=(1.03*wind+.85*hit) if s>0 else .22; elbow-=.71*hit if s>0 else 0.
			6: swing+=.61*hit-.13*wind; spread+=.34*wind-.12*hit
			7: swing+=.22*wind+.29*hit if s>0 else .67*wind
			8: swing+=1.26*wind+.93*hit; spread+=.73*wind; elbow-=.52*hit
			9: swing*=.35; spread+=.24*wind
		rig['upper'+k].rotation=Vector3(swing,-s*.23*hit,s*spread)
		rig['lower'+k].rotation.x=elbow
	if kind==5: rig.pens.visible=pose!='strike' or p<.26 or p>.89
	if kind==7:
		rig.weight.rotation=Vector3(.33*breath-1.21*wind+1.18*hit,.12,.22-.63*hit)
	if kind==9:
		var tilt := .128*breath+.45*wind-.49*hit
		rig.beam.rotation.z=tilt
		for s:int in [-1,1]: rig['pan'+str(s)].rotation=Vector3(-pitch+.26*hit,0,-tilt)

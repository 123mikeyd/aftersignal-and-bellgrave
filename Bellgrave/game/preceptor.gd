extends "res://monsters.gd"

# Order guardians. Inherit Node3D, kind, the mesh pen and pivot/recipe format,
# but keep these six recipes separate from the field bestiary.
static var orders := {}
static var enamel: ShaderMaterial
const PLATE = [Color("484550cc"),Color("522337cc"),Color("436585cc"),Color("283938bb"),Color("34416fcc"),Color("30273f88")]
const CLOTH = [Color("511f2120"),Color("96153521"),Color("20365920"),Color("28443822"),Color("39356c22"),Color("211c2a22")]
const TRIM = [Color("c98545cd"),Color("efa869cd"),Color("cce5e99a"),Color("bc9757cd"),Color("c2c7e9cd"),Color("bd9364cd")]
const SOUL = [Color("ff510aff"),Color("ff0934ff"),Color("66ebffff"),Color("9eec36ff"),Color("869affff"),Color("df74ffff")]
var steel:Color
var silk:Color
var trim:Color
var fire:Color
var breadth:float
var mass:float

func _ready() -> void:
	base=Node3D.new()
	add_child(base)
	kind=clampi(kind,0,5)
	# Calibrated to the resting crest, including horns and halo.
	base.scale=Vector3.ONE*3.1/[3.188,3.086,3.169,3.21,3.169,3.32][kind]
	steel=PLATE[kind]
	silk=CLOTH[kind]
	trim=TRIM[kind]
	fire=SOUL[kind]
	breadth=[.65,.39,.41,.44,.55,.48][kind]
	mass=[1.48,.84,.8,.94,1.14,1.05][kind]
	if orders.has(kind):
		for r in orders[kind]:
			_pivot(r[0],r[1],r[2])
			part.mesh=r[3]
	else:
		if not enamel:
			enamel=ShaderMaterial.new()
			enamel.shader=Shader.new()
			enamel.shader.code="""
shader_type spatial;
render_mode cull_disabled;
void fragment(){
 vec3 n=normalize(NORMAL)*(FRONT_FACING?1.:-1.);
 NORMAL=n;
 float rim=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
 float metal=step(.48,COLOR.a);
 vec3 dye=pow(COLOR.rgb,vec3(1.88));
 ALBEDO=dye;
 METALLIC=.6*metal;
 ROUGHNESS=.84-.51*metal;
 EMISSION=dye*(.07+rim*(.23+.21*metal)+step(.94,COLOR.a)*(2.6+.6*sin(TIME*6.)));
}"""
		_build()
		_flush()
		orders[kind]=recipe
	animate("idle",0,0)

func _joint(id:String,parent:String,pos:Vector3) -> void:
	_begin(id,parent,pos)
	surface.set_material(enamel)

func _build() -> void:
	_joint("body","",UP*1.46)
	var w:=breadth
	var d:=.27*mass
	_lathe(ZERO,[[1.23,.28*mass,d*.7],[1.58,.23*mass,d*.72],[1.88,w*.85,d],[2.17,w*1.13,d*1.19],[2.36,w,d*.89],[2.47,.17,.16],[2.72,.12,.12]],steel)
	for i in 4:
		var y:=1.52+.115*i
		var r:=mass*(.27+.027*i)
		_lathe(ZERO,[[y,r,d*.91],[y+.023,r,d*.94],[y+.12,r*.9,d*.85]],steel.lightened(.04*i))
	_lathe(ZERO,[[1.36,.325*mass,d],[1.5,.30*mass,d*.94]],BLACK)
	_oval(UP*1.43+F*d,.106,.107,.05,trim)
	_blade(UP*1.52+F*(d+.05),UP*1.33+F*(d+.05),X*.046,fire)
	var hem:float=[1.05,.79,.89,.42,.93,.31][kind]
	var flare:=.51*mass+.19*(1.-hem)
	_lathe(ZERO,[[hem,flare,.41,-.09],[hem+.07,flare*.98,.41,-.09],[1.4,.33*mass,d]],silk,24,.085)
	for i in 16:
		var u:=i*TAU/16
		var a:=Vector3(sin(u)*.32*mass,1.39,-cos(u)*d)
		var b:=Vector3(sin(u)*flare,hem,.09-cos(u)*.42)
		_blade(a+UP*.04,b+(b-a)*(.12+.13*sin(5*u)),Vector3(cos(u),0,sin(u))*.121,steel if kind in [0,4] else silk.darkened(.22))
		if i%4==1: _rod(a,b,.022,.009,trim)
	for s:int in [-1,1]:
		var side:=X*s
		for i in 3:
			var a:=UP*(1.79+i*.144)+F*(d+.019)
			var b:=side*w*(.91+.09*i)+UP*(2.03+i*.15)+F*d*.55
			_blade(a,b,UP*.12,trim if kind==2 else steel.lightened(.12))
			_rod(a,b,.021,.011,trim)
		_blade(side*.18+UP*2.27,side*w*.88+UP*(2.65 if kind!=0 else 2.49)-F*.14,F*.21,silk)
		if kind==3:
			for i in 3:
				var vial:=side*(.15+i*.078)+UP*(1.32+.04*i)+F*(.29-i*.027)
				_lathe(vial,[[-.12,0,0],[-.095,.038,.038],[.025,.039,.039],[.052,.019,.019]],fire if i==1 else silk,7)
				_rod(vial+UP*.04,vial+UP*.08,.023,.021,trim)
	if kind==5:
		for i in 19:
			var a:=PI*i/18
			_oval(Vector3(.43*cos(a),2.4-.55*sin(a),-.13-.26*sin(a)),.082,.085,.082,Color("151222de") if i%5 else trim,7)
		_cross(UP*1.8+F*.4,.27)
	if kind==4:
		for s:int in [-1,1]:
			_line([UP*2.45+X*s*.31+F*.24,UP*2.18+X*s*.14+F*.39,UP*2.14+X*s*.26+F*.36,UP*1.82+F*.34],.026,fire)
	_headpiece()
	for s:int in [-1,1]:
		_limbs(s)
		if kind==2: _pinion(s)

func _headpiece() -> void:
	var h:=Vector3(0,2.72,-.075)
	if kind==0: h+=F*.26-UP*.14
	if kind==3: h+=F*.12-UP*.055
	_joint("head","body",h-UP*.22)
	var r:=.21*(1.35 if kind==0 else 1.)
	_lathe(h,[[-.263,.083,.12,.045],[-.11,r*.9,r],[.115,r,r],[.235,r*.69,r*.72],[.3,0,0]],IVORY if kind in [1,2] else steel,12)
	if kind==5:
		_lathe(h,[[-.33,.42,.29,-.06],[.04,.31,.31],[.29,.21,.19,-.06],[.39,0,0,-.22]],silk,16,.075)
		_oval(h+F*.195,.215,.271,.155,BLACK)
		for i in 12:
			var a:=TAU*i/12
			var v:=X*cos(a)+UP*sin(a)
			_blade(h-F*.24+v*.32,h-F*.24+v*(.54 if i%2 else .66),Vector3(-sin(a),cos(a),0)*.044,trim)
		_loop(h-F*.24,X*.44,UP*.44,.021,trim,32)
	if kind==1:
		_lathe(h,[[.09,.232,.24],[.23,.23,.23],[.33,.102,.16,-.13],[.35,0,0,-.18]],BLACK)
		_lathe(h,[[-.065,.225,.23],[.056,.232,.24]],silk)
		_rose(h+X*.18+F*.161,.126)
		_rod(h+F*.21,h+F*.247-UP*.104,.027,.019,BONE)
		_rod(h+F*.191-UP*.154-X*.054,h+F*.191-UP*.154+X*.054,.009,.009,BLACK)
		for i in 5:
			var a:=h+X*(i-2)*.055-F*.14+UP*.17
			_line([a,a-F*.31+UP*.12,a-F*.53-UP*.28-X*.2,a-F*.72-UP*(.53+.1*i)-X*.74],.078,silk if i%2 else BLACK,true)
		return
	if kind==3:
		_lathe(h,[[.09,0,0],[.12,.53,.48],[.157,.52,.47],[.18,.26,.245],[.36,.226,.22],[.39,0,0]],BLACK,18)
		_rod(h+UP*.18,h+UP*.234,.265,.255,trim,16)
		for i in 6: _blade(h+X*.22+UP*.17,h+X*(.45+i*.06)+UP*(.51-.05*i)-F*.27,X*.075,steel)
	if kind in [2,3]:
		var beak:=h+F*.16-UP*.04
		var end:=beak+F*(.38 if kind==3 else .26)-UP*.13
		_rod(beak,end,.133,.051,BONE if kind==3 else IVORY)
		_rod(end,end+F*.046-UP*.155,.054,0,trim)
	if kind==0:
		_oval(h+F*.285-UP*.132,.197,.144,.175,steel)
		_loop(h+F*.445-UP*.224,X*.088,UP*.09,.021,trim)
	if kind==4:
		_blade(h+UP*.38,h+F*.25-UP*.26,X*.066,trim)
		_rod(h+F*.213+UP*.012,h+F*.184-UP*.204,.021,.008,fire)
	for s:int in [-1,1]:
		var v:=X*s
		var eye:=h+v*r*.47+F*(.285 if kind==5 else r*.88)
		_oval(eye,.107,.076,.066,BLACK)
		_rod(eye+F*.064-v*.068-UP*.018,eye+F*.056+v*.066+UP*.029,.012,.027,fire)
		if kind==3: _loop(eye+F*.052,X*.093,UP*.09,.02,trim)
		if kind==0:
			_oval(h+v*.081+F*.435-UP*.121,.041,.033,.021,BLACK)
			var prev:=h+v*.19+UP*.09
			for i in range(1,15):
				var a:=i*.353
				var next:=h+v*(.19+.56*sin(a*.58))+UP*(.09+.354*sin(a))+F*(.22-.22*cos(a)+i*.019)
				_rod(prev,next,.172-.011*(i-1),.172-.011*i,trim if i%3==1 else BONE,10)
				prev=next
		elif kind in [2,4]:
			for i in 4: _blade(h+v*.14+UP*(.04-i*.045),h+v*(.34+.046*i)+UP*(.42-i*.089)-F*.24,v*.067,trim if i%2 else steel)

func _rose(c:Vector3,r:float) -> void:
	for i in 14:
		var a:=i*2.4
		var v:=X*cos(a)+UP*sin(a)
		var bud:=c+F*r*(1.-i*.056)
		_blade(bud-v*r*.34,bud+v*r*(.31+i*.068)-F*r*.33,Vector3(-sin(a),cos(a),0)*r*.47,silk.lightened(.24-i*.016))
	_oval(c+F*r,.026,.026,.026,fire)

func _cross(c:Vector3,l:float) -> void:
	_rod(c,c-UP*l,.031,.019,trim)
	_rod(c-UP*l*.32-X*l*.32,c-UP*l*.32+X*l*.32,.025,.025,trim)
	_oval(c-UP*l*.32,.037,.037,.037,fire)

func _pinion(s:int) -> void:
	var v:=X*s
	var a:=UP*2.22+v*.29-F*.19
	_joint("wing"+str(s),"body",a)
	var b:=a+v*.66+UP*.79-F*.19
	var c:=b+v*.72-UP*.31-F*.12
	_line([a,b,c],.057,IVORY)
	_oval(b,.089,.087,.088,trim)
	for i in 10:
		var start:=b.lerp(c,i*.108)
		var end:=start+v*(.04+.033*i)-UP*(1.67-i*.122)-F*.23
		_rod(start,end,.032,0,IVORY)
		_blade(start.lerp(end,.32),end-UP*.18,v*.077,steel if i%3 else fire)

func _limbs(s:int) -> void:
	var v:=X*s
	var id:=str(s)
	var m:=mass
	var hip:=UP*1.39+v*.17*m
	var knee:=hip-UP*.625+v*.085+F*.082
	var ankle:=knee-UP*.625+v*.067-F*.082
	_joint("leg"+id,"body",hip)
	_rod(hip,knee,.169*m,.121*m,BLACK)
	_joint("shin"+id,"leg"+id,knee)
	_rod(knee,ankle,.153*m,.094*m,steel)
	_oval(knee,.16*m,.165,.172*m,steel)
	_blade(knee+UP*.21+F*.137*m,ankle+F*.13*m,v*.11*m,trim)
	_lathe(ankle,[[-.14,0,0],[-.14,.157*m,.277*m,.088],[-.06,.16*m,.265*m,.086],[.095,.117*m,.128*m]],BLACK)
	var a:=UP*2.26+v*breadth
	var elbow:=a-UP*.51+v*.121*m
	var hand:=elbow-UP*.504
	_joint("arm"+id,"body",a)
	_rod(a,elbow,.143*m,.11*m,BLACK)
	var size:=m*(1.25 if kind==0 or (kind==1 and s<0) else 1.)
	for j in 3:
		var w:=size*(.215+.018*j)
		var c:=a-UP*(.145-j*.104)+v*j*.02
		_lathe(c,[[0,w,w],[.026,w,w],[.16,w*.69,w*.71],[.23,0,0]],steel if kind!=5 else silk)
		_rod(c,c+UP*.021,w*1.01,w*1.01,trim,12)
	if kind==1 and s<0: _rose(a+F*.259,.219)
	if kind in [0,3,4]:
		for i in 6:
			var p:=a+v*.1+F*(i-2.5)*.061
			_blade(p,p+v*(.36+i*.049)+UP*(.56-i*.103),UP*.114,trim if kind==0 else steel)
	_joint("wrist"+id,"arm"+id,elbow)
	var cuff:=.158*m if kind!=5 else .259
	_rod(elbow,hand,cuff,.11*m if kind!=5 else .31,steel if kind!=5 else silk)
	_rod(elbow,elbow-UP*.049,cuff*1.06,cuff,trim)
	_oval(hand,.132*m,.159*m,.124*m,BLACK)
	for i in 4:
		var knuckle:=hand+v*.09*m+F*(i-1.5)*.051*m
		_rod(knuckle,knuckle-UP*.155*m-v*.067,.037*m,.021*m,trim)
	if kind==0:
		for j in 4:
			var p:=hand+UP*j*.128
			_rod(p,p+UP*.122,.265,.237,steel)
			for i in 8:
				var axis:=v*cos(i*PI/4)+F*sin(i*PI/4)
				_rod(p+axis*.249,p+axis*.354-UP*.076,.052,0,trim)
	elif kind==5:
		_joint("beads"+id,"wrist"+id,hand)
		for j in 28:
			var u:=TAU*j/28
			_oval(hand+v*.175*sin(u)-UP*.416*(1.-cos(u)),.055,.059,.055,Color("100d18df") if j%7 else trim,7)
		_cross(hand-UP*.845,.3)
	elif s==1:
		_joint("relic","wrist1",hand)
		_weapon(hand)

func _weapon(h:Vector3) -> void:
	if kind==2:
		for s:int in [-1,1]:
			var tip:=h+UP*s*1.14-F*.27
			_line([h,h+UP*s*.56+F*.1,h+UP*s*.98-F*.29,tip],.052,trim,true)
			_blade(h+UP*s*.46,tip+UP*s*.18+F*.14,F*.119,steel)
			_rod(tip,h-F*.27,.007,.007,fire)
		_rod(h-F*.27,h+F*1.19,.013,.013,trim)
		_blade(h+F*.97,h+F*1.38,UP*.055,fire)
		return
	_rod(h-UP*.29,h+UP*.273,.045,.046,trim)
	_oval(h-UP*.29,.07,.086,.07,trim)
	if kind==1:
		_loop(h+UP*.064,UP*.21,F*.172,.018,trim)
		_rose(h+UP*.197+F*.107,.123)
		_blade(h+UP*.176,h+UP*1.91,X*.049,IVORY)
		_rod(h+UP*.22,h+UP*1.84,.014,0,fire)
	elif kind==3:
		var a:=h+UP*.22
		var b:=h+UP*1.33
		_quad(a-X*.074,a+X*.114,b+X*.115,b-UP*.28-X*.074,EDGE)
		_tri(a-X*.074,b-UP*.28-X*.074,b-UP*.38-X*.155,IVORY)
		_tri(a-X*.074,b-UP*.38-X*.155,a-X*.155,IVORY)
		_rod(a+X*.086,b+X*.086,.016,.004,fire)
	else:
		for s:int in [-1,1]: _blade(h+UP*.13,h+UP*.43+X*s*.39,UP*.086,trim)
		var points:=[h+UP*.18,h+UP*.88+X*.138,h+UP*.77-X*.117,h+UP*1.7]
		_line(points,.084,fire,true)
		for i in 3: _blade(points[i],points[i+1],X*.167,trim)

func animate(pose:String,p:float,t:float) -> void:
	if not base: return
	p=clampf(p,0.,1.)
	var w:=smoothstep(0.,1.,p) if pose=="wind" else 0.
	var h:=0.
	if pose=="strike":
		w=1.-smoothstep(0.,.32,p)
		h=smoothstep(0.,.33,p)*(1.-smoothstep(.41,1.,p))
	var hurt:=sin(PI*pow(p,.61)) if pose=="hurt" else 0.
	var dead:=smoothstep(0.,1.,p) if pose=="dead" else 0.
	var run:=float(pose=="run")
	var breath:=sin(t*2.55)*(1.-dead)
	var gait:=t*(7.3 if kind==0 else 9.)
	var step:=sin(gait)*run
	var twist:=(.58*w-.52*h) if kind in [1,3,4] else .09*step
	var pitch:=.018*breath-.13*run+.19*w-.33*h+.4*hurt
	if kind==0: pitch-=.43*w+.22*h
	if kind==2: pitch*=.29
	rig.body.position=origin.body+UP*(.019*breath+.069*absf(step)-.086*w-.065*h-1.12*dead)+F*(.35*h-.15*w-.14*hurt)
	rig.body.rotation=Vector3(pitch+1.48*dead,twist,.14*hurt+.12*dead)
	rig.head.rotation=Vector3(-.69*pitch-.15*w,-.83*twist+.085*sin(t*1.29)*(1.-dead),.046*breath)
	for s:int in [-1,1]:
		var id:=str(s)
		var bend:=maxf(0.,-cos(gait)*s)*run
		rig["leg"+id].rotation=Vector3(.5*step*s+.27*bend-pitch+.36*w+.29*h,-twist,.13*s*dead)
		rig["shin"+id].rotation.x=-.81*bend-.72*w-.58*h
		var arm:=Vector3(-.42*step*s+.051*breath+.28*hurt,0,s*(.115+.14*hurt))
		var fore:=Vector3(.47+.058*breath,0,0)
		match kind:
			0:
				arm.x+=.26+.18*w+1.58*h
				arm.z+=s*(.18+.43*w-.18*h)
				fore.x+=.74*w-.34*h
			1,3,4:
				if s==1:
					arm.x+=.16+1.64*w+1.48*h
					arm.y=-.27-.56*w+1.08*h
					fore.x+=.22*w-.39*h
					rig.relic.rotation=Vector3(-1.47-.59*w-1.37*h,0,-.52+.51*h)
				else: arm.z-=.57*w+.22*h
			2:
				var aim:=w+h
				rig["wing"+id].rotation=Vector3(.08*breath,s*(.29+.18*breath+.46*w-.48*h),s*(.14*w-.22*h-.56*dead))
				arm.x+=.12+1.42*aim
				arm.y=s*.38*aim
				fore.x*=1.-aim
				if s==1: rig.relic.rotation=Vector3(-arm.x-fore.x,-.98*(1.-aim),-.29+.27*aim)
				else: fore.y=2.53*w
			5:
				arm.z+=s*(.33+.66*w-.37*h)
				arm.x+=.24+.41*w+1.15*h
				fore.x+=.37-.49*h
				rig["beads"+id].rotation=Vector3(-arm.x-fore.x-pitch+.13*breath+1.34*h,0,-arm.z)
		rig["arm"+id].rotation=arm
		rig["wrist"+id].rotation=fore

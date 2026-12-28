extends "monsters.gd"

# Inherit the Node3D kind field and batched surface vocabulary, not the
# reliquary assembly or its cache. Coordinates here are metres, facing -Z.
const SALT = Color("b6d9d731")
const HIDE = Color("38515a35")
const LAMP = Color("43eadfff")
const WINE = Color("56142428")
const SUN = Color("ffae39ff")
const PEARL = Color("d7d2bec5")
const SHELL = Color("352539b9")
static var casts := {}

func _ready() -> void:
	base = Node3D.new()
	add_child(base)
	if casts.has(kind):
		for r in casts[kind]:
			_pivot(r[0],r[1],r[2])
			part.mesh = r[3]
	else:
		match kind:
			0: _sounder()
			1: _cavalcade()
			2: _choir()
			3: _widow()
		_flush()
		casts[kind] = recipe
	animate("idle",0,0)

# Separate material so the first warden can spawn before a regular monster.
static var enamel: ShaderMaterial
func _begin(id:String, parent:String, at:Vector3) -> void:
	if not enamel:
		enamel=ShaderMaterial.new()
		enamel.shader=Shader.new()
		enamel.shader.code="""
shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 vec3 n=normalize(NORMAL)*(FRONT_FACING?1.0:-1.0);
 NORMAL=n;
 float iron=step(.57,COLOR.a)*(1.-step(.95,COLOR.a));
 float etch=fract(sin(dot(floor(local*vec3(104.,185.,97.)),vec3(7.13,59.78,19.43)))*4183.);
 float edge=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
 vec3 pigment=pow(COLOR.rgb,vec3(1.92));
 ALBEDO=pigment*(.74+.36*etch);
 METALLIC=.52*iron;
 ROUGHNESS=.8-.46*iron+.14*etch;
 EMISSION=pigment*(.05+edge*(.19+.28*iron)+step(.95,COLOR.a)*3.5);
}
"""
	super._begin(id,parent,at)
	surface.set_material(enamel)

func _band(a:Vector3,b:Vector3,w:float,r:float,dye:Color) -> void:
	_rod(a,b,w,r,dye,10)
	for f:float in [.05,.16,.89]:
		var d := lerpf(w,r,f)*1.08
		_rod(a.lerp(b,f),a.lerp(b,f+.056),d,d,GOLD if f==.05 else BRASS,10)

func _crown(c:Vector3,r:float,broken:=false) -> void:
	_loop(c,X*r,F*r,.067,GOLD,24)
	_loop(c+UP*.12,X*r,F*r,.036,BRASS,24)
	for i in 13:
		var v := F.rotated(UP,i*TAU/13)
		var h := .63-.26*(i%2)+.086*cos(i*7.)
		if broken and i>6 and i<12: h*=.29
		var b := c+v*r
		_blade(b-UP*.11,b+UP*h+v*h*.4,v.cross(UP)*.106,GOLD)
		_oval(b+v*.042+UP*.124,.037,.058,.037,EYE if not i%3 else BLACK,6)

func _limb(a:Vector3,b:Vector3,c:Vector3,w:float,s:int) -> void:
	_begin("hand"+str(s),"body",a)
	_rod(a,b,w,w*.68,BLACK)
	_oval(b,w*.82,w*.87,w*.82,BRASS)
	_band(b,c,w*.97,w*.58,IRON if kind!=2 else PEARL)
	for i in 3:
		var at := a+X*s*i*w*.21-UP*i*w*.41
		var r := w*(1.56-.11*i)
		_lathe(at,[[-.22*w,r,r],[.49*w,r*.91,r*.92],[w,r*.54,r*.53],[w*1.22,0,0]],IRON if kind!=2 else PEARL)
		_loop(at-UP*.22*w,X*r,F*r,.03,GOLD)
	_oval(c,w*.87,w,w*.85,BLACK)
	for i in 4:
		var v := c+UP*w*(i-1.5)*.44
		_line([v+X*s*w*.57,v+X*s*w*.58+F*w*.78,v-X*s*w*.32+F*w*.9],w*.22,EDGE)

func _sword(c:Vector3,dir:Vector3,length:float) -> void:
	var axis := dir.normalized()
	var crossbar := axis.cross(F).normalized()
	var h := c+axis*.39
	_band(c-axis*.52,h,.077,.078,BLACK)
	_oval(c-axis*.53,.134,.18,.131,GOLD)
	for s:int in [-1,1]:
		var u := crossbar*s
		_line([h,h+u*.34,h+u*.58+axis*.23],.088,GOLD,true)
		_blade(h-axis*.09,h+axis*.56+u*.17,u*.097,BRASS)
	_blade(h-axis*.49,h+axis*length,crossbar*(.28 if kind==1 else .178),PEARL)
	_rod(h,h+axis*length*.83,.071,.006,IRON,4)
	for i in 7:
		var b := h+axis*(.23+.146*i)+F*.067
		_blade(b,b+axis*.117,crossbar*.026,EYE)

# Brine bell: a whalebone throat and salt-encrusted flukes grown through a caisson.
func _sounder() -> void:
	_begin("body","",UP*2.1)
	_lathe(ZERO,[[1.36,.5,.54],[1.87,.91,.74],[2.65,1.21,.98],[3.74,1.61,1.13],[4.46,1.44,1.06],[4.92,.89,.8,-.21],[5.2,0,0,-.44]],HIDE,22)
	var skull := Vector3(0,3.59,-.95)
	_lathe(skull,[[-.69,.46,.95],[-.45,1.02,1.44],[.01,1.29,1.65],[.4,1.19,1.48],[.72,.73,.96],[.84,0,0]],HIDE,24)
	_oval(skull-UP*.52,.99,.33,1.54,BLACK,18)
	for i in 37:
		var a := (i-18)*.081
		var v := F*cos(a)+X*sin(a)
		var b := skull+X*v.x*1.061+F*(-v.z)*1.495-UP*.328
		_rod(b,b-UP*(.44+.08*cos(i*4.))-v*.12,.052,.017,SALT,5)
	var bell := Vector3(0,4.82,-.67)
	_oval(bell,.817,.831,.82,BRASS,18)
	for y:float in [-.52,.38]: _loop(bell+UP*y,X*.73,F*.73,.061,GOLD,24)
	var port := bell+F*.735
	_oval(port,.51,.51,.114,LAMP,18)
	_loop(port+F*.066,X*.524,UP*.524,.095,IRON,24)
	for j in 12:
		var b := port+F*.154+(X*.528).rotated(F,j*TAU/12)
		_oval(b,.047,.047,.044,GOLD,6)
	for i in range(-2,3):
		var b := port+X*i*.171+F*.123
		_rod(b-UP*.471,b+UP*.471,.042,.042,BLACK)
	_rod(port-X*.5+F*.128,port+X*.5+F*.128,.048,.048,IRON)
	for s:int in [-1,1]:
		var u := X*s
		var eye := skull+u*1.071+F*.804
		_oval(eye,.18,.113,.17,BLACK)
		_oval(eye+u*.106+F*.115,.089,.047,.082,LAMP)
		_line([bell+u*.66,bell+u*1.02+UP*.33,bell+u*1.4-F*.66,UP*3.7+u*1.18-F*.98],.122,IRON)
		_blade(UP*3.99+u*.78,UP*2.16+u*3.23-F*1.53,UP*.63+u*.31,HIDE)
		for i in 15:
			var b := u*(.86+.039*i)+UP*(4.34+.24*cos(i*3.21))-F*(i*.103-.69)
			_rod(b,b+UP*(.57+.4*sin(i*7.))+u*.36,.173,0,SALT,5)
		_chain(u*1.42+UP*3.46+F*.68,UP*2.06+u*.31+F*.91,.47,18)
	_begin("jaw","body",skull-UP*.54)
	_oval(skull-UP*.815+F*.067,1.04,.38,1.49,SALT,20)
	for i in range(-6,7):
		var b := skull+X*i*.13-UP*.777+F*(1.57-.016*i*i)
		_line([b,b-UP*.23-F*.19,b-UP*.36-F*.67],.032,HIDE,true)
	_begin("fluke","body",UP*3.33-F*.71)
	_line([UP*3.3,UP*4.37-F*1.54,UP*5.37-F*2.06,UP*5.83-F*1.91],.97,HIDE,true,14)
	for s:int in [-1,1]:
		var u := X*s
		var root := UP*5.42-F*2.01
		_blade(root-u*.25,root+u*2.21+UP*1.16-F*.66,UP*.543-u*.14,HIDE)
		for j in 7: _blade(root+u*j*.16,root+u*(.61+j*.247)+UP*(.12+j*.164)-F*.62,UP*.096,SALT)
		var hip := UP*1.96+u*.65
		_begin("foot"+str(s),"body",hip)
		var boot := u*.94+UP*.34+F*s*.31
		_band(hip,boot,.535,.411,IRON)
		_lathe(boot,[[-.34,0,0],[-.34,.56,.83,.21],[-.16,.57,.84,.21],[.16,.46,.66,.09],[.31,0,0]],BRASS)
		var c := u*2.06+UP*2.17+F*1.13
		_limb(u*1.49+UP*3.6,u*1.97+UP*2.69,c,.466,s)
		if s==1:
			_begin("harpoon","hand1",c)
			var axis := (UP+F*.66+u*.24).normalized()
			var h := c+axis*3.14
			_band(c-axis*2.34,h,.098,.118,BRASS)
			_blade(h-axis*.33,h+axis*1.38,X*.27,EDGE)
			for k:int in [-1,1]: _blade(h+axis*.62,h+X*k*.55-axis*.42,X*.145,PEARL)
			_chain(c-axis*1.92,c,.46,19)
		else:
			for j in 4:
				var b := c+X*(j-1.5)*.193
				_line([b,b-UP*.63+F*.21,b-UP*.91+F*.67],.14,SALT,true)

# The rider wears only the right half of his coronation harness.
func _cavalcade() -> void:
	_begin("body","",UP*2.24)
	_oval(UP*2.16,.813,.947,1.87,BLACK,16)
	_oval(UP*2.3+F*.97,.867,.98,.887,IRON,14)
	_oval(UP*2.19-F*1.11,.86,.93,.96,WOOL,14)
	for i in 12:
		var b := UP*2.54-F*1.74+X*.24*sin(i*2.)
		_line([b,b-F*.64-UP*.39,b-F*(1.13+.4*cos(i*3.))-UP*1.71,b-F*2.-UP*(1.92+.41*sin(i))],.126,BLACK,true)
	for s:int in [-1,1]:
		var u := X*s
		for i in 13:
			var b := u*.65+UP*2.76+F*(1.22-.221*i)
			var v := b+u*.38-UP*(1.39+.24*cos(i*1.7))
			_quad(b,b-F*.24,v-F*.24,v,WINE if i%3 else RED)
			_blade(v+UP*.45,v-UP*.32,F*.12,GOLD)
		var knee := u*1.06+UP*2.54+F*.56
		_band(UP*3.36+u*.33,knee,.38,.29,IRON)
		_band(knee,knee-UP*1.04-F*.31,.294,.161,IRON)
		_oval(knee-UP*1.08-F*.14,.23,.196,.43,BLACK)
		_loop(knee-UP*.92-F*.18,UP*.39,F*.294,.044,GOLD)
		for i in 9:
			var b := UP*4.56+u*i*.13-F*.32
			var v := b-F*(2.91+.53*sin(i*4.))-UP*(2.96+.62*cos(i*7.))+u*.41
			_blade(b+UP*.39,v,u*.23+F*.24,RED if i%3 else WINE)
	_lathe(UP*3.,[[0,.51,.39],[.77,.54,.46],[1.41,.893,.56],[1.69,.72,.42],[1.78,0,0]],BLACK)
	for i in 6:
		var a := UP*(3.51+i*.172)
		var w := .56+.064*i
		_lathe(a,[[0,w,.51],[.138,w+.079,.61],[.3,w,.532]],IRON)
		_line([a+X*w,a+F*.55-UP*.065,a-X*w],.045,EDGE)
		_blade(a-X*w*.76+F*.42,a-X*(w+.45*sin(i*2.))+F*.69+UP*.24,UP*.104,BLACK)
		_rod(a-X*.51+F*.48,a-X*.73+F*.39+UP*.26,.032,.008,EYE)
	var helm := UP*5.235+F*.166
	_lathe(helm,[[-.55,.19,.25,.18],[-.19,.43,.48],[.32,.405,.42],[.52,0,0]],IRON)
	_crown(helm+UP*.31,.454,true)
	_blade(helm+UP*.49+F*.38,helm-UP*.58+F*.51,X*.112,GOLD)
	for s:int in [-1,1]:
		var u := X*s
		_line([helm+F*.474,helm+F*.414+u*.27+UP*.084,helm+u*.42+UP*.076],.058,BLACK)
		_rod(helm+F*.498+u*.05,helm+F*.44+u*.266+UP*.075,.023,.013,EYE)
		for j in 5:
			var b := helm+F*(.47-.04*j)+u*(.092+j*.061)-UP*.079
			_blade(b,b-UP*(.51+.119*sin(j*4.))+F*.08,X*.04,EDGE if s==1 else BLACK)
		for j in 2:
			var a := UP*2.32+u*.531+F*(1.137-j*2.39)
			var knee := a-UP*1.19+F*(.24-.64*j+s*.14)
			var hoof := knee-UP*.914+F*(.61*j-.15)
			_begin("hoof"+str(s)+str(j),"body",a)
			_rod(a,knee,.389,.184,BLACK,10)
			_oval(knee,.239,.28,.241,IRON)
			_band(knee,hoof,.19,.125,IRON)
			_lathe(hoof,[[-.216,0,0],[-.216,.24,.31,.061],[-.12,.247,.31,.061],[.117,.137,.146]],BRASS)
	_begin("steed","body",UP*2.58+F*1.04)
	var poll := UP*3.84+F*2.013
	var nose := poll-UP*.833+F*.833
	_rod(UP*2.34+F*.91,poll,.73,.414,BLACK,14)
	_oval(poll,.479,.511,.561,IRON,14)
	_rod(poll,nose,.454,.263,IRON,12)
	_oval(nose,.326,.31,.348,BLACK)
	for j in 9:
		var a := poll-F*.16+(F+UP)*(-.134*j)
		_blade(a,a-F*.76+UP*.66,F*.16+UP*.106,WINE)
	_blade(poll+UP*.28+F*.256,nose+F*.317,X*.218,GOLD)
	for s:int in [-1,1]:
		var u := X*s
		_rod(poll+u*.264,poll+u*.448+UP*.837-F*.251,.166,0,BLACK)
		var eye := poll+u*.365+F*.339
		_oval(eye,.075,.062,.093,EYE)
		_line([eye+UP*.126-F*.38,eye+UP*.117,nose+u*.29],.049,GOLD)
		_loop(nose+u*.31,UP*.139,F*.139,.03,GOLD)
		_line([nose+u*.31,UP*2.71+u*.702+F*1.97,UP*3.89+u*.73+F*.973],.032,BRASS)
		_oval(nose+u*.159+F*.271,.062,.09,.045,IRON)
		var hand := UP*(3.62-.35*s)+u*(1.38+.49*s)+F*1.04
		_limb(UP*4.58+u*.931,UP*3.72+u*1.51,hand,.386,s)
		for i in 5:
			var a := UP*4.87+u*(.81+.14*i)
			_blade(a,a+u*.52+UP*(.82-.126*i),X*.123,GOLD if s==1 else EDGE)
		if s==1: _sword(hand,Vector3(.74,-.57,-.76),3.48)

func _mask(c:Vector3,angle:float,col:Color,light:Color) -> void:
	var v := F.rotated(UP,angle)
	var u := X.rotated(UP,angle)
	_oval(c,.321,.458,.33,col,14)
	_blade(c+UP*.14+v*.313,c-UP*.156+v*.422,u*.067,col)
	_rod(c+v*.283-UP*.201-u*.085,c+v*.283-UP*.201+u*.085,.024,.019,BLACK)
	for s:int in [-1,1]:
		var e := c+v*.297+u*s*.133
		_rod(e-u*s*.106,e+u*s*.117+UP*.061,.046,.069,BLACK)
		_oval(e+v*.056,.046,.024,.045,light)
		_blade(e-u*s*.128+UP*.05+v*.048,e+u*s*.185+UP*.179-v*.117,UP*.059,col)
		_line([e,e-UP*.194-v*.03,e-UP*.323-v*.129],.022,GOLD,true)

# Choir of one. Bellows ribs, keyboard stole, vaulted ranks and a rose window.
func _choir() -> void:
	_begin("body","",UP*2.95)
	_lathe(ZERO,[[.28,1.04,.81],[1.63,.68,.56],[2.91,.439,.368],[3.94,.738,.41],[4.45,.69,.429],[4.68,.221,.241],[5.11,.18,.181]],WINE,36,.17)
	for i in 32:
		var v := F.rotated(UP,i*TAU/32)
		var u := v.cross(UP)
		var b := v*.41+UP*3.19
		var h := v*(1.16+.16*sin(i*7.))+UP*(.69+.216*cos(i*3.))
		_quad(b-u*.057,b+u*.057,h+u*.139,h-u*.139,PEARL if i%4 else BRASS)
		_blade(h+UP*.74,h-UP*.42,u*.165,GOLD)
		_rod(h,h-UP*.36,.04,0,IVORY)
	for i in 16:
		var b := UP*(2.83-i*.146)+F*(.51+.035*i)
		_rod(b-X*.241,b+X*.241,.074,.074,IVORY,4)
		if i%7 not in [2,6]: _rod(b+F*.061-X*.24,b+F*.061+X*.061,.052,.052,BLACK,4)
	for s:int in [-1,1]:
		var u := X*s
		for i in 8:
			var b := UP*(3.12+.163*i)
			var w := .51+.04*i
			_line([b-F*.38,b+u*w,b+u*w*.63+F*.364-UP*.23,b+F*.501],.088,PEARL)
			_rod(b+u*w,b+u*(w+.216)+UP*.34,.061,0,GOLD)
	var rose := UP*5.116-F*.26
	for r:float in [.89,.981,1.31]: _loop(rose,X*r,UP*r,.036,GOLD,48)
	for i in 20:
		var v := X.rotated(F,TAU*i/20)
		_loop(rose+v*1.147,v*.171,v.cross(F)*.108,.021,GOLD,10)
		_blade(rose+v*.98,rose+v*1.31,v.cross(F)*.071,SUN if not i%2 else RED)
		_rod(rose+v*1.29,rose+v*(1.53+.19*(i%2)),.057,0,PEARL)
	_mask(UP*5.058+F*.137,0,IVORY,SUN)
	_crown(UP*5.34+F*.133,.353)
	_loop(UP*3.891+F*.568,X*.325,UP*.381,.056,GOLD)
	_blade(UP*4.29+F*.59,UP*3.51+F*.59,X*.221,SUN)
	for s:int in [-1,1]:
		var u := X*s
		var c := UP*3.323+u*1.78+F*.761
		_limb(UP*4.31+u*.813,UP*3.427+u*1.22,c,.208,s)
		for j in 5:
			var b := c+F*(j-2)*.08
			_line([b,b+u*.29+UP*(.076*j),b+u*.43+UP*(.103*j+.16)],.051,IVORY,true)
		_begin("rank"+str(s),"body",UP*4.31+u*.43-F*.39)
		var start := UP*3.66+u*.31-F*.38
		var end := UP*4.98+u*3.51-F*.99
		_band(start,end,.182,.106,GOLD)
		for i in 15:
			var f := i/14.
			var b := start.lerp(end,f)
			var h := b+UP*(.35+.44*(i%4)+.19*sin(i))
			_band(b,h,.102,.112,PEARL)
			_rod(h-UP*.023,h,.114,.118,BLACK)
			_blade(h-UP*.176+F*.109,h-UP*.441+F*.109,X*.078,BLACK)
			_rod(h-UP*.316+F*.111,h-UP*.359+F*.111,.044,.04,SUN,4)
			var tip := b+u*(.498+.86*f)-UP*(2.71-1.97*f)-F*.317
			_blade(b+UP*.18,tip,u*.264+UP*.084,IRON if i%2 else BLACK)
			_rod(b+F*.09,tip,.036,0,GOLD)
			_blade(b+F*.095,b.lerp(tip,.62)+F*.109,u*.213+UP*.115,PEARL)
			if i%4==2: _chain(b,b-UP*1.26,.093,12)

# Two sovereigns share one seam. Four pairs of independently phased stilettos.
func _widow() -> void:
	_begin("body","",UP*1.71)
	_oval(UP*2.049-F*1.21,1.392,1.44,1.88,SHELL,18)
	_oval(UP*1.641+F*.52,1.137,.866,1.224,BLACK,16)
	_lathe(F*.45,[[1.83,.88,.66],[2.711,.463,.422],[3.25,.521,.432],[3.81,.898,.524],[4.03,.669,.453],[4.32,.287,.271],[4.61,.242,.267]],WINE,24,.16)
	for i in 18:
		var u := F.rotated(UP,i*TAU/18)
		var b := UP*2.847+F*.45+u*.43
		_blade(b,b+u*.963-UP*1.39,u.cross(UP)*.24,SHELL)
		_rod(b,b+u*.71-UP*.974,.045,.009,GOLD)
	for j in 13:
		var a := UP*(2.35+j*.134)+F*(1.03+.085*cos(j*.52))
		_rod(a-X*.183,a+X*.183+UP*.092,.025,.022,IVORY)
		_rod(a+X*.183,a-X*.183+UP*.092,.021,.021,BRASS)
		for s:int in [-1,1]: _oval(a+X*s*.188,.041,.044,.04,GOLD,6)
	for s:int in [-1,1]:
		var u := X*s
		_mask(UP*4.53+F*.665+u*.248,-s*.523,IVORY if s==1 else GOLD,EYE)
		for j in 8:
			var b := UP*4.641+u*(.51-.026*j)+F*(.699-.089*j)
			_line([b,b+u*.24-UP*.351,b+u*.542-UP*1.38-F*.32,b+u*.86-UP*(1.66+.571*cos(j*7.))-F*.89],.11,BLACK,true)
		for j in 6:
			var b := UP*(2.99+.131*j)+u*(.456+.069*j)+F*.589
			_line([b-F*.526,b,b+F*.219-u*.056,UP*(2.898+.143*j)+F*.945+u*.216],.093,SHELL)
			_blade(b,b+u*.79+UP*.731,UP*.133,GOLD)
		for j in 4:
			var b := UP*(1.861-.037*j)+u*(.173+.209*j)+F*(1.677-.048*j*j)
			_oval(b,.166,.171,.159,IRON)
			_oval(b+F*.122,.098,.106,.083,EYE)
		var claw := UP*1.541+F*1.464+u*.44
		_line([claw,claw+F*.49+u*.161-UP*.174,claw+F*.859-UP*.711-u*.22],.197,IVORY,true)
		for i in 8:
			var b := UP*(2.95+.31*sin(i*.42))+u*(.57+.32*cos(i*.58))-F*(.46+.262*i)
			_blade(b-UP*.53,b+u*.681+UP*.698-F*.53,X*.204,SHELL)
			_rod(b,b+u*.676+UP*.705-F*.534,.049,0,GOLD)
	_crown(UP*4.84+F*.58,.576)
	for i in 7:
		var b := UP*(4.19+i*.097)+F*.926
		_rod(b-X*.103,b+X*.093+UP*.048,.022,.022,RED)
	for s:int in [-1,1]:
		var u := X*s
		var c := UP*3.04+u*1.776+F*1.42
		_limb(UP*3.859+u*.851+F*.451,UP*3.31+u*1.535+F*.489,c,.241,s)
		_sword(c,u*.693+F*.731-UP*.541,2.73)
		for j in 4:
			var a := UP*1.661+u*.91+F*(1.12-.73*j)
			var knee := UP*(2.51+.59*sin(j))+u*(2.12+.362*sin(j))+F*(1.979-1.297*j)
			var heel := u*(2.816+.531*sin(j))+F*(2.85-1.91*j)+UP*.64
			_begin("leg"+str(s)+str(j),"body",a)
			_band(a,knee,.203,.136,SHELL)
			_oval(knee,.226,.246,.229,BRASS)
			_rod(knee,knee+u*.367+UP*.662,.146,0,PEARL)
			_band(knee,heel,.166,.071,SHELL)
			_blade(knee+UP*.03,heel+UP*.04,u*.243,IRON)
			_rod(heel+UP*.073,heel-UP*.713-u*.13,.105,0,GOLD)
			for i in 5:
				var h := knee.lerp(heel,.132+i*.118)
				_rod(h,h+u*(.42-.055*i)+UP*.23,.086,0,IVORY)

func animate(pose:String,p:float,t:float) -> void:
	if not base: return
	p=clampf(p,0.,1.)
	var run := float(pose=="run")
	var wind := smoothstep(0,1,p) if pose=="wind" else 0.
	var hit := 0.
	if pose=="strike":
		wind=1.-smoothstep(0,.32,p)
		hit=smoothstep(0,.33,p)*(1.-smoothstep(.41,1,p))
	var hurt := sin(PI*pow(p,.61)) if pose=="hurt" else 0.
	var dead := smoothstep(0,1,p) if pose=="dead" else 0.
	var pulse := sin(t*2.21)*(1.-dead)
	var phase := t*float([5.,9.,4.,11.][kind])
	var step := run*sin(phase)
	var turn := (.31*wind-.31*hit) if kind<2 else .045*step
	var pitch := .019*pulse+.12*wind-.197*hit+.17*hurt-.06*run
	var drop := float([1.32,1.56,2.27,1.24][kind])*dead
	var lift := (.173 if kind==2 else .028)*pulse+.081*absf(step)-drop
	rig.body.position=origin.body+UP*lift+F*(.56*hit-.27*wind-.21*hurt)
	rig.body.rotation=Vector3(pitch+dead*(1.29 if kind==2 else .21),turn,.12*hurt+dead*(1.43 if kind<2 else .23))
	if kind==0:
		rig.jaw.rotation.x=-.062*pulse-.48*wind-.19*hit-.3*dead
		rig.fluke.rotation=Vector3(.086*pulse-.26*wind,.23*pulse+.39*step,.31*hurt)
	if kind==1: rig.steed.rotation.x=.061*pulse+.11*step+.23*wind-.34*hit-.53*dead
	for s:int in [-1,1]:
		var key := str(s)
		var arm := Vector3(.043*pulse-.18*step*s+.21*hurt,0,s*(.038*pulse-.18*dead))
		match kind:
			0:
				rig["foot"+key].rotation=Vector3(.36*step*s-pitch,-turn,.22*s*dead)
				if s==1:
					arm.x+=.46*wind+.41*hit
					arm.y+=-.33*wind+.19*hit
					rig.harpoon.rotation=Vector3(.34*wind-1.52*hit,.49*hit,0)
				else: arm.x+=.56*wind+.22*hit
			1:
				for j in 2:
					var gait := step*s*(1-2*j)
					rig["hoof"+key+str(j)].rotation=Vector3(.47*gait-pitch+.48*wind*(1-j),-turn,s*.19*dead)
				if s==1:
					arm.x+=1.76*wind+.51*hit
					arm.y+=-.41*wind+1.12*hit
				else: arm.x+=.16*wind-.13*hit
			2:
				rig["rank"+key].rotation=Vector3(.049*pulse,s*(.17*pulse-.48*wind+.87*hit),s*(.23*wind-.34*hit-.97*dead))
				arm.z+=s*(.86*wind+.23*hit-.63*dead)
				arm.y+=s*1.13*hit
			3:
				for j in 4:
					var leg:Node3D=rig["leg"+key+str(j)]
					var f := phase+PI*j+1.57*s
					leg.rotation=Vector3(-pitch,s*(.19*sin(f)*run+.17*wind-.15*hit),s*(.169*maxf(0,cos(f))*run+.41*dead))
				arm.x+=.94*wind+.51*hit
				arm.y+=s*(-.49*wind+.89*hit)
				arm.z+=s*(.45*wind+.38*s*hit)
		rig["hand"+key].rotation=arm

extends "res://monsters.gd"

# Reuse the Node3D rig builder and its kind field, never the reliquary cache.
const BRINE = Color("42757440")
const SALT = Color("afc6b641")
const TAR = Color("19293130")
const OIL = Color("b5773135")
const RUST = Color("a34b2aaf")
const ICE = Color("91daf2bb")
const BLUE = Color("2059ac38")
const INK = Color("271e3930")
const GLOW = Color("57eaffff")
const WINE = Color("70234034")
static var winter_cache := {}
static var patina: ShaderMaterial

func _ready() -> void:
	base = Node3D.new()
	add_child(base)
	if winter_cache.has(kind):
		for r in winter_cache[kind]:
			_pivot(r[0],r[1],r[2])
			part.mesh = r[3]
	else:
		if not patina:
			patina = ShaderMaterial.new()
			patina.shader = Shader.new()
			patina.shader.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 pos;
void vertex(){ pos=VERTEX; }
float fleck(vec3 p){
 p=fract(p*vec3(.1031,.1030,.0973));
 p+=dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}
void fragment(){
 vec3 n=normalize(NORMAL)*(FRONT_FACING?1.:-1.);
 NORMAL=n;
 float shine=step(.94,COLOR.a);
 float metal=step(.56,COLOR.a)-shine;
 float grit=fleck(floor(pos*270.));
 float chips=smoothstep(.76,.99,.38*grit+.62*fleck(floor(pos*vec3(60.,113.,47.))));
 float rim=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
 ALBEDO=mix(COLOR.rgb*(.8+.36*grit),vec3(.52,.59,.62),chips*(.16+.38*metal));
 METALLIC=.61*metal;
 ROUGHNESS=.79-.49*metal+.17*grit;
 EMISSION=COLOR.rgb*(.055+rim*(.15+.32*metal)+3.8*shine);
}
"""
		if kind in [1,4]: _beast()
		else: _walker()
		_flush()
		winter_cache[kind] = recipe
	animate("idle",0,0)

func _joint(id:String,parent:String,at:Vector3) -> void:
	_begin(id,parent,at)
	surface.set_material(patina)

func _walker() -> void:
	var coat:Color = [OIL,TAR,WINE,BLUE,TAR,INK][kind]
	var trim := RUST if kind==0 else (ICE if kind==5 else GOLD)
	var hem:float = [.66,0,.35,.8,0,.105][kind]
	var flare := .38 if kind==5 else .292
	_joint("body","",UP*.95)
	_lathe(ZERO,[[hem,flare,.24,-.05],[.96,.2,.15],[1.12,.174,.135],[1.41,.266,.18],[1.51,.25,.136],[1.58,.09,.09]],coat,20,.083)
	_lathe(ZERO,[[hem,flare+.005,.245,-.05],[hem+.028,flare-.004,.24,-.05]],trim,20,.083)
	_lathe(ZERO,[[1.01,.21,.16],[1.107,.192,.15]],TAR)
	_loop(Vector3(0,1.06,-.163),X*.061,UP*.043,.012,trim,8)
	_rod(UP*1.48,UP*1.75,.105,.074,TAR)
	for s:int in [-1,1]:
		_line([Vector3(.155*s,1.55,-.094),Vector3(.082*s,1.392,-.18),Vector3(.054*s,1.1,-.14)],.015,trim)
		for j in 5:
			_oval(Vector3(s*.09,1.36-j*.055,-.163+j*.007),.013,.014,.015,trim,5)
		for j in 4:
			var edge := Vector3(s*(.04+j*.067),hem+.06,-.18+j*j*.01)
			_blade(edge,edge-UP*(.085+.044*sin(j*5+s)),X*.042,coat)
	if kind==0:
		for j in 4:
			_loop(UP*(1.52+j*.023),X*.242,F*.195,.021,BONE,13)
		_chain(Vector3(-.16,1.1,-.09),Vector3(.19,1.04,-.09)+F*.12,.21,12)
		for j in 8:
			var knot := Vector3(-.22+.038*sin(j*5),1.54-.05*j,-.108)
			_oval(knot,.036,.053,.038,BRINE,6)
	elif kind==2:
		_lathe(ZERO,[[1.33,.371,.232],[1.51,.329,.194],[1.625,.161,.153]],INK,18,.1)
		_chain(Vector3(-.25,1.5,-.12),Vector3(.25,1.5,-.12),.21,15)
		_oval(Vector3(0,1.29,-.221),.064,.087,.025,GOLD)
		_oval(Vector3(0,1.29,-.243),.044,.054,.014,GORE)
	elif kind==3:
		_lathe(ZERO,[[1.115,.158,.162,.041],[1.36,.267,.211],[1.49,.26,.167],[1.55,.12,.124]],IRON,16,.09)
		for j in range(-3,4):
			_blade(Vector3(0,1.16,-.208),Vector3(.068*j,1.5,-.178+.007*j*j),X*.019,GOLD if j%2 else EDGE)
		_lathe(ZERO,[[1.51,.134,.149],[1.604,.241,.207],[1.627,.242,.21]],IVORY,32,.21)
	else:
		_lathe(ZERO,[[1.37,.342,.215],[1.54,.287,.185],[1.63,.12,.128]],SALT,16,.063)
		_tri(Vector3(-.17,1.5,-.178),Vector3(.17,1.5,-.178),Vector3(0,1.13,-.21),IVORY)
		for j in 17:
			var u := (j-8)*.125
			_oval(Vector3(.195*u,1.19+.31*absf(u),-.221+.062*absf(u)),.016,.022,.016,BRASS,5)
		_rod(Vector3(0,1.19,-.22),Vector3(0,1.015,-.22),.018,.012,ICE)
		_rod(Vector3(-.055,1.14,-.22),Vector3(.055,1.14,-.22),.014,.014,ICE)
	_face()
	for s:int in [-1,1]:
		var key := str(s)
		var hip := Vector3(.114*s,.95,.052*s)
		var knee := hip-UP*.45
		_joint("leg"+key,"body",hip)
		_rod(hip,knee,.115,.083,TAR,9)
		_joint("shin"+key,"leg"+key,knee)
		_lathe(knee,[[-.42,.078,.077],[-.31,.07,.071],[-.12,.097,.1],[0,.082,.085],[.034,0,0]],BLACK)
		_lathe(knee,[[-.101,.101,.104],[-.066,.108,.108]],trim)
		_lathe(knee,[[-.5,.096,.163,.058],[-.457,.1,.17,.064],[-.38,.077,.109,.029],[-.35,0,0]],TAR)
		if kind==3: _oval(knee+F*.073,.082,.126,.066,EDGE)
		var shoulder := Vector3(.26*s,1.455,0)
		var elbow := shoulder+Vector3(.068*s,-.337,0)
		var hand := elbow+Vector3(0,-.11,-.304)
		_joint("arm"+key,"body",shoulder)
		_oval(shoulder,.135,.137,.147,IRON if kind==3 else coat)
		_rod(shoulder,elbow,.122,.079,coat,10)
		if kind==3:
			for j in 3:
				_lathe(shoulder-UP*j*.054,[[0,.155,.168],[.018,.15,.166],[.07,.123,.131]],GOLD if j==1 else IRON)
		_joint("wrist"+key,"arm"+key,elbow)
		_oval(elbow,.087,.092,.09,TAR)
		_rod(elbow,hand,.086,.127 if kind==5 else .064,IRON if kind==3 else coat,10)
		_rod(hand-F*.067+UP*.024,hand-F*.041+UP*.015,.127 if kind==5 else .083,.13 if kind==5 else .084,trim)
		_oval(hand,.077,.087,.084,BRINE if kind==0 else BLACK)
		for j in 4:
			var finger := hand+UP*(.043-.029*j)+F*.057
			_rod(finger-X*.05,finger+X*.048,.016,.014,SALT if kind in [0,5] else TAR)
		_joint("grip"+key,"wrist"+key,hand)
		_oval(hand+X*.054*s,.036,.061,.042,BRASS)
		_gear(hand,s)

func _face() -> void:
	var h := Vector3(0,1.762,-.064)
	_joint("head","body",h-UP*.142)
	_oval(h,.156,.202,.157,BRINE if kind==0 else TAR,12)
	if kind==0:
		_lathe(h,[[.071,.199,.192],[.104,.203,.201],[.121,.167,.162],[.18,.161,.17],[.202,0,0]],TAR,14)
		_lathe(h,[[.108,.176,.178],[.135,.174,.174]],OIL)
		_oval(h-UP*.09+F*.123,.097,.05,.035,BLACK)
		for j in 9:
			var a := h+Vector3((j-4)*.027,-.111,-.139+.003*(j-4)*(j-4))
			_line([a,a-UP*.092+F*.031,a-UP*(.16+.086*sin(j*4))+X*.038],.022,BRINE if j%2 else TAR,true)
	elif kind==2:
		_lathe(h,[[.098,.338,.302],[.122,.34,.305],[.141,.176,.175],[.331,.145,.15],[.353,0,0]],BLACK,16)
		_lathe(h,[[.15,.179,.178],[.212,.168,.169]],WINE)
		_oval(h+UP*.18+F*.176,.052,.054,.017,GOLD)
		_lathe(h,[[-.221,0,0,.167],[-.085,.107,.049,.139],[.06,.142,.068,.115],[.119,.124,.041,.104]],IVORY,10)
		_blade(h+F*.17+UP*.05,h+F*.262-UP*.119,X*.037,GOLD)
		for j in range(-2,3):
			_rod(h+Vector3(.019*j,-.09,-.19),h+Vector3(.012*j,-.155,-.185),.006,.003,BLACK)
	elif kind==3:
		_lathe(h,[[-.206,.07,.082,.11],[-.062,.148,.193,.038],[.092,.168,.178],[.193,.104,.118],[.235,0,0]],IRON,12)
		for j in range(-4,5):
			_blade(h+Vector3(j*.019,-.137,-.192+.003*j*j),h+Vector3(j*.035,.139,-.162+.005*j*j),X*.012,GOLD if j%2==0 else EDGE)
		for j in 12:
			var root := h+UP*.19
			var crest := root+Vector3(.048*sin(j*2),.145+j*.014,.09+j*.015)
			_line([root,crest,crest+Vector3(.02,-.038,.16),crest+Vector3(.05,-.26+j*.012,.287)],.05,ICE if j%5==0 else BLUE,true)
	else:
		_lathe(h,[[-.498,.297,.157,-.216],[-.158,.236,.183,-.125],[.119,.189,.207],[.224,.14,.14],[.255,0,0]],INK,16,.09)
		_oval(h+F*.115,.144,.195,.091,SALT)
		_loop(h+F*.138,X*.152,UP*.197,.025,IVORY)
		_loop(h-F*.104+UP*.084,X*.259,UP*.285,.012,BRASS,24)
		for j in 11:
			var ray := UP.rotated(F,(j-5)*.285)
			_blade(h-F*.099+ray*.237+UP*.09,h-F*.099+ray*(.423 if j%2 else .356)+UP*.09,ray.cross(F)*.026,ICE)
		for s:int in [-1,1]:
			_line([h+Vector3(.061*s,0,-.208),h+Vector3(.079*s,-.09,-.185),h+Vector3(.063*s,-.233,-.163)],.015,BLUE,true)
	for s:int in [-1,1]:
		var eye := h+Vector3(s*.062,.013,-(.144 if kind==0 else (.213 if kind==3 else .191)))
		_oval(eye,.06,.033,.021,BLACK)
		_oval(eye+F*.019,.029,.011,.01,EYE if kind==2 else GLOW)

func _gear(h:Vector3,s:int) -> void:
	if kind==2 and s<0:
		var c := h+UP*.108
		for j in [-1,1]:
			_quad(c+Vector3(-.128,-.18,.05*j),c+Vector3(.128,-.18,.05*j),c+Vector3(.128,.18,.05*j),c+Vector3(-.128,.18,.05*j),WINE)
			_rod(c+X*.119*j-UP*.18,c+X*.119*j+UP*.18,.052,.052,BRASS if j<0 else IVORY,6)
			_rod(c+UP*.164*j-X*.12,c+UP*.164*j+X*.12,.048,.048,IVORY,6)
		_loop(c+F*.055,X*.084,UP*.106,.008,GOLD,4)
		_oval(c+F*.065,.036,.045,.018,GORE)
		return
	if kind==5:
		for j in (3 if s<0 else 1):
			var d := F.rotated(UP,.46*(j-1) if s<0 else 0.)
			_rod(h-d*.105,h+d*.093,.019,.019,BRASS)
			_loop(h-d*.11,X*.03,UP*.03,.008,GOLD,8)
			_blade(h+d*.065,h+d*.399,d.cross(UP)*.043,ICE)
		return
	if s<0: return
	if kind==0:
		_rod(h-F*.76,h+F*.908,.029,.023,BONE,9)
		for j in 6:
			_rod(h+F*(.66+.033*j),h+F*(.68+.033*j),.037,.037,RUST)
		_blade(h+F*.797,h+F*1.253,X*.084,RUST)
		for j in [-1,1]:
			_blade(h+F*1.046,h+F*.842+X*.139*j,X*.043,RUST)
		_line([h-F*.55,h-F*.36-UP*.329,h+F*.178-UP*.24,h+F*.52],.01,BONE)
	elif kind==2:
		_rod(h-F*.268,h+F*.613,.064,.041,BONE,6)
		_rod(h+UP*.065,h+UP*.065+F*.695,.014,.014,EDGE)
		_blade(h+UP*.065+F*.638,h+UP*.065+F*.788,X*.036,IRON)
		for j in [-1,1]:
			var tip:Vector3 = h+F*.302+X*.388*j
			_line([h+F*.525,h+F*.477+X*.234*j,tip],.031,BRASS)
			_rod(tip,h+UP*.059,.006,.006,SALT)
	else:
		_rod(h-F*.183,h+F*.162,.026,.023,BRASS)
		_oval(h-F*.167,.048,.048,.052,GOLD)
		_rod(h+F*.121-X*.188,h+F*.121+X*.188,.016,.016,GOLD)
		for j in 5:
			_loop(h+F*.033,UP.rotated(F,j*.628)*.113,F*.137,.009,GOLD)
		_blade(h+F*.111,h+F*1.32,X*.028,EDGE)
		_rod(h+F*.152,h+F*1.289,.012,.003,ICE)

func _beast() -> void:
	var crab := kind==4
	var skin := BRINE if crab else TAR
	var back := UP*(.81 if crab else .64)
	var h := back+F*.716+UP*(-.021 if crab else .159)
	_joint("body","",back)
	_oval(back,.349 if crab else .221,.316 if crab else .221,.695,skin,12)
	_oval(back+F*.287+UP*.082,.305,.384,.39,skin)
	_oval(back-UP*.088+F*.253,.233,.236,.418,SALT)
	_rod(back+F*.266+UP*.125,h,.276,.173,skin,10)
	if crab:
		_oval(back+UP*.299,.436,.525,.55,TAR,14)
		for j in 21:
			var axis := UP.rotated(F,sin(j*2.4)*1.08).rotated(X,.045*j)
			var a := back+UP*.273+axis*.341+F*(.23-j*.019)
			_rod(a,a+axis*(.353+.19*sin(j*1.7)),.118,0,ICE if j%3 else EDGE,5)
	else:
		for j in 7:
			var a := back+F*(.357-.081*j)+UP*(.402-.032*j)
			_blade(a-UP*.133,a+UP*.14-F*.177,X*.079,BRINE)
	for s:int in [-1,1]:
		for j in 7:
			var a := back+Vector3(.17*s,.188,.066*j-.24)
			_line([a,a+X*.092*s-UP*.133,a+X*.038*s-UP*.31+F*.067],.028,IVORY if crab else BRINE,true)
	_joint("tail","body",back-F*.444)
	var tip := back-F*1.06-UP*.188
	_rod(back-F*.429,tip,.161,.055,skin,10)
	for s:int in [-1,1]:
		_blade(tip+F*.132,tip-F*.333+X*.277*s,X*.127,ICE if crab else BRINE)
	_joint("head","body",h-F*.132)
	_oval(h,.236,.227,.283,BONE if crab else skin,12)
	_oval(h+F*.192,.18,.123,.237,SALT)
	_oval(h+F*.391+UP*.038,.09,.064,.058,BLACK)
	for s:int in [-1,1]:
		var ear := h+X*s*.151+UP*.099
		_rod(ear,ear+UP*.23-F*.094+X*s*.06,.091,0,ICE if crab else TAR,5)
		for j in (3 if crab else 1):
			var eye := h+Vector3((.141+.023*j)*s,.082+.052*j,-.191+.059*j)
			_oval(eye,.061,.061,.05,BLACK)
			_oval(eye+F*.04,.031,.026,.023,GLOW if crab else EYE)
		for j in 6:
			var a := h+Vector3(s*.116,.008-j*.009,-.328+j*.013)
			_line([a,a+X*.113*s+F*.043,a+X*.245*s-UP*.018*j+F*.109],.008,IVORY,true,4)
			var tooth := h+Vector3(s*.115,-.061,-.35+j*.043)
			_rod(tooth,tooth-UP*(.164 if j==1 else .074)+F*.021,.029,0,IVORY,5)
	_joint("jaw","head",h-UP*.103)
	_oval(h-UP*.141+F*.182,.144,.068,.223,skin)
	_oval(h-UP*.106+F*.194,.122,.039,.205,WINE)
	for s:int in [-1,1]:
		for j in 6:
			var a := h+Vector3(s*.092,-.119,-.357+.044*j)
			_rod(a,a+UP*.077,.017,0,IVORY,5)
		for j in (4 if crab else 2):
			var key := str(s)+str(j)
			var hip := back+Vector3((.26 if crab else .175)*s,0,(-.45+.3*j) if crab else (-.337+.674*j))
			var knee := hip+Vector3(.458*s,.201,.166*(j-1.5)) if crab else hip+Vector3(.035*s,-.289,.144 if j==0 else -.155)
			var paw := Vector3((.875 if crab else .232)*s,.083,knee.z+(.177*(j-1.5) if crab else (-.15 if j==0 else .125)))
			_joint("leg"+key,"body",hip)
			_rod(hip,knee,.153 if not crab else .116,.077,skin)
			_oval(hip,.144,.19,.172,skin)
			_joint("shin"+key,"leg"+key,knee)
			_oval(knee,.093,.104,.104,ICE if crab else BRINE)
			_rod(knee,paw,.091,.045,skin)
			if crab:
				_blade(knee,knee+X*s*.179+UP*.251,F*.078,ICE)
				_rod(knee.lerp(paw,.18),paw,.056,.019,SALT,5)
			_oval(paw+F*.041,.103,.083,.148,TAR)
			for k in range(-1,2):
				var claw := paw+X*.048*k+F*.121
				_rod(claw,claw+F*.119-UP*.079,.031,0,ICE if crab else BONE,5)

# Absolute pose sampling; the controller owns world motion and projectiles.
func animate(pose:String,p:float,t:float) -> void:
	if not base: return
	p=clampf(p,0.,1.)
	var run := float(pose=="run")
	var wind := smoothstep(0.,1.,p) if pose=="wind" else 0.
	var hit := 0.
	if pose=="strike":
		wind=1.-smoothstep(0.,.32,p)
		hit=smoothstep(0.,.33,p)*(1.-smoothstep(.41,1.,p))
	var hurt := sin(PI*pow(p,.61)) if pose=="hurt" else 0.
	var dead := smoothstep(0.,1.,p) if pose=="dead" else 0.
	var beast := kind in [1,4]
	var breath := sin(t*(4.6 if beast else 2.5))*(1.-dead)
	var phase := t*(14. if beast else 9.)
	var stride := run*sin(phase)
	var pitch := .018*breath-.093*run+.135*wind-.225*hit+.32*hurt
	var yaw := .09*stride
	if kind in [0,3,5]: yaw=-.48*wind+.51*hit+.08*stride
	if kind==2: pitch=.012*breath-.07*run+.21*hurt
	if kind==5: pitch*=.28
	if beast: pitch*=.56
	var lift := .047*absf(stride)-.042*wind-.032*hit
	var drive := (.375 if beast else .244)*hit-.135*wind-.14*hurt
	if kind==2: drive=-.076*hit
	rig.body.position=origin.body+UP*(lift-dead*(origin.body.y-.24))+F*drive
	rig.body.rotation=Vector3(pitch+(0. if beast else 1.47*dead),yaw,.12*hurt+dead*(1.5 if beast else .126))
	rig.head.rotation=Vector3(-pitch*.76+.156*wind-.08*hit,-yaw*.86+.074*sin(t*1.46)*(1.-dead),.058*breath+.29*dead)
	if beast:
		rig.jaw.rotation.x=-.213-.064*breath-.56*wind+.181*hit-.22*dead
		rig.tail.rotation=Vector3(.17*breath+.27*wind,.39*stride+.15*breath,0)
	for s:int in [-1,1]:
		for j in (4 if kind==4 else (2 if beast else 1)):
			var id := str(s)+str(j) if beast else str(s)
			var side := s*(1-2*(j%2))
			var bend := run*maxf(0.,-cos(phase)*side)
			var swing := stride*side
			if kind==4:
				rig["leg"+id].rotation=Vector3(-pitch,s*(.28*swing+.14*wind-.29*hit),s*(.27*bend+.38*dead-.07*wind))
				rig["shin"+id].rotation.z=s*(-.26*bend-.65*dead)
			else:
				var fold := .68*bend+.42*wind+.31*hit
				if beast and j==0: fold*=-1.
				rig["leg"+id].rotation=Vector3(.51*swing+.48*fold-pitch,-yaw,.14*s*dead)
				rig["shin"+id].rotation.x=-fold-.22*dead
		if beast: continue
		var key := str(s)
		var arm := .054*breath-.32*stride*s+.36*hurt
		var elbow := .088+.055*breath
		var spread := .104+.36*dead
		var aim := .13*s
		var tilt := .11
		if s==1:
			match kind:
				0:
					arm+=-.69*wind+1.54*hit
					elbow+=.32*wind-1.09*hit
					tilt=.55-.63*wind-.55*hit
				3:
					arm+=.26-.84*wind+1.29*hit
					elbow+=.43+.41*wind-1.61*hit
					tilt=.31+.34*wind-.31*hit
				5:
					arm+=2.17*wind+1.61*hit
					elbow+=1.14*wind-1.12*hit
					spread+=.36*wind
					tilt=.51+2.41*wind-.51*hit
				2:
					arm+=.37+.78*wind+.87*hit
					elbow+=.21-.99*wind-1.09*hit
					tilt=-.21+.21*wind+.4*hit
			if kind==5: rig["grip"+key].visible=not (pose=="strike" and p>=.31 and p<.87)
		elif kind==2:
			arm=.04+.048*breath
			elbow=.366
			tilt=-.16
		else:
			spread+=.38*wind+.51*hit
			arm-=.83*hit
			aim+=.43*wind
		rig["arm"+key].rotation=Vector3(arm,aim,s*spread)
		rig["wrist"+key].rotation=Vector3(elbow,0.,0.)
		# Resolve blade and bolt axes in actor space, independent of shoulder roll.
		var forearm:Basis = rig.body.basis*rig["arm"+key].basis*rig["wrist"+key].basis
		var target := Vector3(tilt+.07*breath,.18*s,-s*spread)
		if kind==5 and s<0: target=Vector3(1.17,-.47,.82)
		if kind==5 and s>0: target.z+=.83
		if kind==2 and s>0: target.y=.32
		rig["grip"+key].basis=forearm.transposed()*Basis.from_euler(target)


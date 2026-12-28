extends Node3D
## Six recollections of the Company. Everything is seekable on the film clock.
const LENGTH = 24.0
const STAGE = Vector3(16,0,17)
const U = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const INK = "191a24"
const IRON = "535665"
const RIM = "abaeb0"
const OAK = "573427"
const WAX = "ffad48"
const RED = "8e1b29"
const GOLD = "dcab57"
const LINEN = "ded0ac"
const SEA = "13606a"
const VOICES = [
	["Tern: There’s a hand in that pear tree.", "Istra: I see it. Keep walking.", "You: Those knives are for you, Istra.", "Tern: More of them coming up the rows.", "Istra: Two taps, Tern. Just like we practised.", "You: On the second, get behind me."],
	["Pell: That wall stood through my father’s war.", "Pell: He laid half the stone in it.", "You: How long before they close the breach?", "Istra: As long as it takes to turn those pikes.", "Istra: I said I’d be first through. I meant it.", "You: Then we go shoulder to shoulder."],
	["Linn: The ferryman tied them to the rail.", "Linn: The cable’s gone!", "You: There’s a knife in my boot. Take it.", "Tern: Bowmen coming down the bank!", "Istra: Linn, cut them loose. We’ll draw the fire.", "You: Keep counting till they’re all ashore."],
	["Pell: Six months without a penny. There’s our pay.", "Pell: And a second book under the silver.", "You: That’s Venn’s seal.", "Istra: He sold our route to the orchard.", "Istra: Steal the wages. Leave the book open.", "You: Let every soldier read his name."],
	["Linn: That’s the last blanket from the infirmary.", "Linn: We’ve still got families on the steps.", "You: Take the lining out of my cloak.", "Tern: They’re hunting them right up to the abbey.", "Istra: Open the doors. Give them my quarters.", "You: We’ll stand watch here tonight."],
	["Prince: Your captain owes me a life.", "Prince: Which of you will pay it?", "You: Why didn’t you tell me?", "Istra: I knew what you’d do.", "Istra: Once, just once, let me stand alone.", "You: You asked for a life. Face me."]
]

func subs(variant:int) -> Array:
	var out := []
	var beats := [0.45, 3.35, 6.55, 10.25, 14.85, 19.55, 23.9]
	for i in 6:
		out.append([beats[i], beats[i+1] - 0.12, VOICES[variant][i]])
	return out

var chapter := -1
var set_root: Node3D
var materials := {}
var shapes := {}
var ranks := []
var falling := []
var feature: Node3D
var blade: Node3D
var key: OmniLight3D
var home := {}
var lens: Camera3D
var old_fov: float

func _exit_tree():
	if is_instance_valid(lens): lens.fov = old_fov
	for actor in home:
		if is_instance_valid(actor): actor.transform = home[actor]

func _pivot(parent:Node3D, at:Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = at
	return n

# Unit solids share geometry. Taper is top / foot radius; -1 selects a box.
func _piece(parent:Node3D, at:Vector3, size:Vector3, dye:String, taper:float=-1.0) -> MeshInstance3D:
	if not shapes.has(taper):
		if taper < 0:
			shapes[taper] = BoxMesh.new()
		else:
			var m := CylinderMesh.new()
			m.radial_segments = 10
			m.rings = 0
			m.height = 1
			m.top_radius = taper * 0.5
			m.bottom_radius = 0.5
			shapes[taper] = m
	if not materials.has(dye):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(dye)
		if dye in [IRON,RIM,GOLD]:
			mat.metallic = 0.55
			mat.roughness = 0.32
		if dye == WAX:
			mat.emission_enabled = true
			mat.emission = Color(WAX)
			mat.emission_energy_multiplier = 3.0
		materials[dye] = mat
	var obj := MeshInstance3D.new()
	obj.mesh = shapes[taper]
	obj.material_override = materials[dye]
	parent.add_child(obj)
	obj.position = at
	obj.scale = size
	return obj

func _shaft(n:Node3D, a:Vector3, b:Vector3, d:float, dye:String, taper:=1.0):
	var obj := _piece(n,(a+b)*0.5,Vector3(d,a.distance_to(b),d),dye,taper)
	obj.quaternion = Quaternion(U,a.direction_to(b))
	return obj

func _lamp(n:Node3D, at:Vector3, reach:float) -> OmniLight3D:
	var l := OmniLight3D.new()
	n.add_child(l)
	l.position = at
	l.light_color = Color("ffb769")
	l.omni_range = reach
	l.light_energy = 2.3
	return l

func _soldier(parent:Node3D, dye:String, civilian:=false, royal:=false) -> Node3D:
	var n := _pivot(parent,Vector3.ZERO)
	for s in [-1,1]:
		var leg := _pivot(n,Vector3(s*.12,.72,0))
		_shaft(leg,-U*.7,Vector3.ZERO,.15,INK,1.22)
		_piece(leg,Vector3(0,-.64,.045),Vector3(.17,.15,.29),INK)
	var mail := dye if civilian else IRON
	_piece(n,U*.77,Vector3(.61,.54,.46),dye,.65)
	_piece(n,U*1.18,Vector3(.4,.59,.34),mail,1.43)
	_piece(n,U*.96,Vector3(.48,.1,.4),OAK,1)
	_piece(n,U*1.58,Vector3(.34,.34,.35),INK,.88)
	_piece(n,U*1.75,Vector3(.42,.24,.44),dye if civilian or chapter==0 else mail,.18)
	_piece(n,Vector3(0,1.57,.153),Vector3(.23,.105,.073),"b07b5c" if civilian else INK)
	_piece(n,Vector3(0,1.63,0),Vector3(.425,.04,.44),dye if civilian else RIM,1)
	_piece(n,Vector3(0,1,-.21),Vector3(.83,1.04,.32),dye,.6).rotation.x=.22
	for s in [-1,1]:
		_shaft(n,Vector3(.32*s,1.34,0),Vector3(.36*s,1,.22),.19,mail,.71)
		_piece(n,Vector3(.31*s,1.38,0),Vector3(.27,.18,.32),mail,.62)
	if civilian:
		_piece(n,Vector3(0,1.08,.3),Vector3(.63,.39,.35),LINEN,.85)
		_piece(n,Vector3(0,1.08,.31),Vector3(.06,.42,.37),OAK)
	elif royal:
		for i in 7:
			var a := TAU*i/7
			_shaft(n,Vector3(.19*cos(a),1.65,.19*sin(a)),Vector3(.26*cos(a),1.95,.26*sin(a)),.11,GOLD,0)
		_piece(n,U*1.7,Vector3(.46,.1,.47),GOLD,1)
		_piece(n,Vector3(0,1.27,.22),Vector3(.19,.19,.06),GOLD).rotation.z=PI/4
		blade = _pivot(n,Vector3(-.36,1,.22))
		_shaft(blade,-U*.23,U*.22,.061,OAK)
		_shaft(blade,-X*.24+U*.15,X*.24+U*.15,.05,GOLD)
		_shaft(blade,U*.19,U*1.62,.113,RIM,0)
	elif chapter == 0:
		_shaft(n,Vector3(-.35,1,.2),Vector3(-.55,.83,.91),.09,RIM,0)
	else:
		_shaft(n,Vector3(-.36,.22,.08),Vector3(-.36,2.8,.58),.047,OAK)
		_shaft(n,Vector3(-.36,2.8,.58),Vector3(-.36,3.21,.66),.135,RIM,0)
		for layer in 3:
			var d := [0.79,0.71,0.21][layer] as float
			_piece(n,Vector3(.26,1,.32+.047*layer),Vector3(d,.085,d),[RIM,dye,GOLD][layer],1).rotation.x=PI/2
	return n

func _orchard(n:Node3D):
	for i in 6:
		var trunk := _pivot(n,Vector3((i%3)*4.8,0,-floorf(i/3.0)*5))
		_shaft(trunk,Vector3.ZERO,U*2.45,.69,OAK,.54)
		for j in 6:
			var a := j*2.4+i
			var tip := Vector3(1.32*cos(a),2.8+.38*sin(3*a),1.32*sin(a))
			_shaft(trunk,U*(1.35+.1*j),tip,.26,OAK,.24)
			_piece(trunk,tip+U*.22,Vector3(2.25,1.22,2.24),["505331","787139","873f28"][j%3],.36)
			for k in 3:
				var fruit := tip+Vector3(.51*cos(k*2),-.47,.53*sin(k*2))
				_piece(trunk,fruit,Vector3(.19,.25,.19),"b99232",.41)
	for i in 2:
		var killer := _soldier(n,INK)
		killer.position=Vector3(1.2+i*3,0,-1)
		killer.rotation.y=-.4

func _breach(n:Node3D):
	for row in 10:
		for col in 10:
			var x := col*1.45-4.35+.71*(row%2)
			var p := Vector3(x,.44+.88*row,0)
			if absf(x-1.3) < 1.65+.23*row:
				var stone := _piece(n,p,Vector3(1.43,.86,1.24),IRON)
				falling.append([stone,p])
			else:
				_piece(n,p,Vector3(1.43,.86,1.24),["656067","554e50","494650"][(col+row)%3])
	for i in 9:
		_piece(n,Vector3(-4.3+i*1.46,9.3,0),Vector3(1,1,1.24),IRON).visible = i<2 or i>6
	_lamp(n,Vector3(1,2,-2),9).light_energy=12

func _ferry(n:Node3D):
	_piece(n,Vector3(4,.018,0),Vector3(17,.034,12),"254552")
	for i in 41:
		_piece(n,Vector3(4+7.7*sin(i*4.3),.04,5.8*cos(i*1.7)),Vector3(.45+.32*sin(i),.01,.035),"759699")
	feature = _pivot(n,Vector3.ZERO)
	for i in 4:
		_piece(feature,U*(.13+.18*i),Vector3(6.5+.52*i,.17,1.65+.27*i),OAK)
	for i in 7:
		_piece(feature,Vector3(i-3,.99,-.91),Vector3(.11,.84,.11),OAK)
		var survivor := _soldier(feature,[SEA,RED,"665843"][i%3],true)
		survivor.position=Vector3(i-3,.72,.15*sin(i))
		survivor.rotation.y=sin(i)*.75
	_shaft(feature,Vector3(-3.6,1.33,-.91),Vector3(3.6,1.33,-.91),.11,OAK)
	_shaft(feature,Vector3(-2.7,.66,-.9),Vector3(-1.7,4.2,-.9),.17,OAK,.66)
	_piece(feature,Vector3(-1.96,3.36,-.86),Vector3(.81,1.31,.06),LINEN).rotation.z=-.27

func _mint(n:Node3D):
	_piece(n,U*.5,Vector3(3.6,1,1.6),OAK)
	for x in [-1.65,1.65]:
		_piece(n,X*x+U*.5,Vector3(.16,1.05,1.66),IRON)
		_shaft(n,X*x+U*.99-Z*.6,X*x+U*2.9-Z*.6,.09,INK)
		_piece(n,X*x+U*2.7-Z*.6,Vector3(.24,.42,.24),WAX,.81)
		_lamp(n,X*x+U*2.6-Z*.5,4)
	for i in 34:
		var h := .042*(1+i%7)
		_piece(n,Vector3(-1.43+.19*(i%7),1+h*.5,-.48+.24*floorf(i/7.0)),Vector3(.18,h,.18),GOLD if i%3 else RIM,1)
	_piece(n,Vector3(.86,1.04,0),Vector3(1.38,.08,1.04),RED)
	for s in [-1,1]:
		var page := _pivot(n,Vector3(.86+.321*s,1.128,0))
		page.rotation.z=.096*s
		_piece(page,Vector3.ZERO,Vector3(.63,.089,.96),LINEN)
		for j in 9:
			_piece(page,Vector3(-.04,.046,-.39+j*.078),Vector3(.37+.082*sin(j),.005,.016),INK)
	_piece(n,Vector3(1.26,1.19,.31),Vector3(.24,.043,.24),RED,1)
	_piece(n,Vector3(1.26,1.214,.31),Vector3(.113,.01,.113),GOLD).rotation.y=PI/4

func _abbey(n:Node3D):
	for i in 3:
		var bay := _pivot(n,X*i*5.65)
		for s in [-1,1]:
			var foot:Vector3 = X*s*2.45
			_shaft(bay,foot,foot+U*4,.76,IRON,.87)
			_shaft(bay,foot+U*4,U*6.75,.72,IRON,.92)
			_piece(bay,foot+U*4,Vector3(.98,.32,.98),RIM)
			for k in 5:
				var c := foot+Vector3(-s*.64,0,k*.29+.4)
				_shaft(bay,c,c+U*(.52-.075*k),.114,LINEN)
				_shaft(bay,c+U*(.52-.075*k),c+U*(.68-.075*k),.092,WAX,0)
			_lamp(bay,foot-X*s+U*.85+Z,4)
		_piece(bay,U*4.22,Vector3(.17,1.83,.24),GOLD)
		_piece(bay,U*4.54,Vector3(1.21,.16,.24),GOLD)
		for j in 3:
			var guest := _soldier(bay,[SEA,"644d45",RED][j],true)
			guest.position=Vector3(j-1,0,.65*sin(j+i))
			guest.rotation.y=-.67+.35*j
			if j==1: guest.scale=Vector3.ONE*.68

func _court(n:Node3D):
	feature = _soldier(n,RED,false,true)
	feature.scale=Vector3.ONE*1.18
	_piece(n,Vector3(0,.025,-1),Vector3(3.6,.048,9),RED)
	for s in [-1,1]:
		_piece(n,Vector3(1.6*s,.053,-1),Vector3(.067,.013,9),GOLD)
		_shaft(n,X*s*2.2-Z*3,X*s*2.2-Z*3+U*6,.09,GOLD)
		_piece(n,Vector3(s*2.2,3.66,-3),Vector3(1.42,3.9,.064),RED)
		_piece(n,Vector3(s*2.2,3.8,-2.95),Vector3(.78,.78,.064),GOLD).rotation.z=PI/4
		for i in 6:
			var guard := _soldier(n,RED)
			guard.position=Vector3(s*3.3,0,i*1.41-5.4)
			guard.rotation.y=-s*1.2

func _stage():
	if set_root: set_root.free()
	ranks.clear()
	falling.clear()
	set_root = _pivot(self,Vector3.ZERO)
	var n := _pivot(set_root,STAGE)
	match chapter:
		0: _orchard(n)
		1: _breach(n)
		2: _ferry(n)
		3: _mint(n)
		4: _abbey(n)
		5: _court(n)
	for i in 30:
		var guard := _soldier(set_root,[INK,RED,"294664","69402c","482b44",RED][chapter])
		ranks.append(guard)
		if i%10==0 and chapter!=0:
			_shaft(guard,Vector3(-.36,.22,.08),Vector3(-.36,4.5,.9),.052,OAK)
			_piece(guard,Vector3(-.88,3.69,.75),Vector3(1.04,1.38,.05),RED).rotation.x=.18
			_piece(guard,Vector3(-.88,3.69,.8),Vector3(.47,.47,.053),GOLD).rotation.z=.785
	key = _lamp(set_root,Vector3(.6,2.68,28.25),6)

func _move(t:float):
	for i in ranks.size():
		var unit:Node3D = ranks[i]
		var phase := t*6.2+i*.46
		var speed := .68 if chapter==0 else .61
		unit.position=Vector3(-13.8-(i%5)*1.53+.12*sin(i),.045*absf(sin(phase)), -26.0+speed*t-floorf(i/5.0)*1.36+.2*sin(i))
		unit.rotation=Vector3(.09+.035*cos(phase*2),.14+.04*cos(phase),.025*sin(phase))
		unit.get_child(0).rotation.x=.43*sin(phase)
		unit.get_child(1).rotation.x=-.43*sin(phase)
	match chapter:
		1:
			for i in falling.size():
				var obj:Node3D=falling[i][0]
				var p:Vector3=falling[i][1]
				var u := clampf((t-1.42-.046*p.y-.13*sin(i))/1.68,0,1)
				obj.position=p+Vector3(.85*sin(i*4)*u,-(p.y-.5)*u*u,(1.1+p.y*.44+cos(i))*u)
				obj.rotation=Vector3(i*.47,1.56,i*.34)*u
		2:
			var capsize := smoothstep(3.35,5.88,t)
			feature.position=Vector3(1.85+.67*cos(t*.32),.06+.055*sin(t*2)+.69*capsize,.57*sin(t*.75))
			feature.rotation.x=PI*capsize
			feature.rotation.z=.032*sin(1.62*t)
		5:
			var salute := smoothstep(.6,2.8,t)-smoothstep(4.1,5.4,t)
			feature.position=Z*(.9*smoothstep(3.1,5.2,t))+U*.057
			feature.rotation.y=-.41
			blade.rotation=Vector3(1.95-1.84*salute,0,.47-.91*salute)

func _camera(t:float, a:Vector3, c:Vector3):
	var eye:Vector3
	var aim:Vector3
	if t<6.3:
		var u := t/6.3
		var origin := STAGE
		# Track down the gap between pear trees, below the hanging fruit.
		var start:Vector3=[Vector3(1.7,1.42,3.5),Vector3(.55,1.15,8.6),Vector3(-4,.58,7),Vector3(-.82,1.56,1.25),Vector3(-1.58,.62,3.2),Vector3(-1.7,.45,5.9)][chapter]
		var finish:Vector3=[Vector3(3,1.03,6),Vector3(3,4,14),Vector3(4,3.1,9),Vector3(1.78,2.36,.98),Vector3(3.7,2.1,8),Vector3(.57,1.97,3.4)][chapter]
		eye=origin+start.lerp(finish,u)
		aim=origin+[Vector3(2.25+.4*u,1.28-.18*u,-1),Vector3(1,4-u*2,0),Vector3(1.75,1.73,0),Vector3(-.63+1.7*u,1.17,.08),Vector3(1.43*u,1.1+.46*u,0),Vector3(0,1.48+u*.28,u*.82)][chapter]
		lens.fov=[44,52,39,41,46,37][chapter]
		if chapter==2: aim.y-=1.19*smoothstep(3.35,5.88,t)
		if chapter==1: eye.y+=.108*sin(t*42)*smoothstep(1.5,2,t)*(1-smoothstep(3,4,t))
	elif t<10.1:
		var u := (t-6.3)/3.8
		var side := 1.0 if chapter%2==0 else -1.0
		eye=(a+c)*.5+Vector3(side*(-1.25+u*1.62),1.53+.32*u-.25*(chapter%3),-3.5+.48*u)
		aim=(a+c)*.5+U*1.54
		lens.fov=41
	elif t<14.7:
		var u := (t-10.1)/4.6
		var lead:Vector3=ranks[2].position
		eye=lead+Vector3(-5+9*u,.58+u*u*4,6.1+u*1.46)
		aim=lead+Vector3(0,1.18,-2*u)
		lens.fov=44+6*u
		match chapter:
			0:
				eye=lead+Vector3(3-5*u,.39+.33*u,3.25)
				aim=lead+U*1.12
			2:
				eye=lead+Vector3(6,4.8-3.4*u,3.7)
			3:
				eye=STAGE+Vector3(1.36+u*.08,1.55+.81*u,1.23-u*.75)
				aim=STAGE+Vector3(1.26,1.19,.31)
				lens.fov=34
			4:
				eye=lead+Vector3(-4.5,8-6*u,6.9)
			5:
				eye=a+Vector3(1.39-.65*u,1.55+.27*u,-2.15)
				aim=a+U*1.69
				lens.fov=32
	elif t<19.45:
		var u := (t-14.7)/4.75
		eye=c+Vector3(-2.1+.84*u,1.49+.32*u,-1.8+.34*u)
		aim=c+Vector3(-.07,1.51,-.08)
		lens.fov=27-5*u
	else:
		var u := smoothstep(19.45,LENGTH,t)
		eye=a+Vector3(-1.06+.95*u,1.58+2.12*u,2.1+4.45*u)
		aim=a+Vector3(.89-.89*u,1.49-.45*u,-1.1-6*u)
		lens.fov=46+17*u
	lens.global_position=eye
	lens.look_at(aim,U)

func shot(g,t:float):
	if not lens:
		lens=g.camera
		old_fov=lens.fov
		for actor in [g.avatar,g.captain]: home[actor]=actor.transform
	if chapter!=g.w.march_id:
		chapter=g.w.march_id
		_stage()
	_move(t)
	var turn := smoothstep(6.65,7.55,t)-smoothstep(18.2,19.65,t)
	var approach := 1.0-smoothstep(5.85,7.22,t)
	var a:=Vector3(0,0,30)+Z*approach*3.4
	var c:=Vector3(2,0,30)+Z*approach*2.94
	g.avatar.position=a
	g.captain.position=c
	g.avatar.rotation.y=-.86*turn+.33*(smoothstep(9.8,10.3,t)-smoothstep(13.9,14.7,t))
	g.captain.rotation.y=.16+.88*turn+.24*sin(t*.91)*turn
	var pose := "run" if t>5.85 and t<7.22 else "idle"
	g.avatar.animate(pose,0.0,t)
	var flinch := clampf((t-7.66)/.82,0,1)
	g.captain.animate("hurt" if chapter==0 and flinch>0 and flinch<1 else pose,flinch,t+.24)
	key.light_energy=1.74+.11*sin(t*13)+.06*cos(t*23)
	_camera(t,a,c)

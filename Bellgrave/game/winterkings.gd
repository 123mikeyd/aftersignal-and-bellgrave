extends Node3D

# All blocking is relative to the ward paving, with the approach along -Z.
# Seekable: no timers, procedural state on the actors or effects outside the film.
const LENGTHS = [26.0, 25.0, 28.0, 29.0]
const LINES = [
	[
		[1.1,4.3,"Lark: Count the bubbles. One for each of them."],
		[5.0,7.8,"You: Thirty-eight. Thirty-nine."],
		[8.5,11.4,"Dorr: Wait for the little one."],
		[12.2,15.4,"Dorr: She takes her time. There."],
		[16.0,19.7,"You: You know them all. Let me drop the grain."],
		[20.6,24.9,"Dorr: Come to my table tonight and tell six children why."]
	],
	[
		[0.7,3.9,"Venn: Left heel, soldier. Have a look."],
		[4.3,7.7,"Venn: See the green? You still draw my pay."],
		[8.4,11.7,"You: Sign the pardon. I'll give you back every penny."],
		[12.2,15.5,"Venn: I want the mill road. Under truce."],
		[16.1,19.1,"You: Those guns are still pointed at the mill."],
		[20.0,23.9,"Venn: Then mind which way you make me turn."]
	],
	[
		[1.0,4.1,"Pell: Lark? Could I trouble you for a drink?"],
		[4.8,8.0,"Lark: I was only gone a minute."],
		[8.7,12.2,"Sera: We can go back a minute. Watch the hand."],
		[13.0,16.6,"Pell: Lark? Could I trouble you for a drink?"],
		[17.3,20.5,"Lark: There's somebody coughing behind him."],
		[21.1,24.0,"Sera: Ninety-nine somebodies, dear."],
		[24.4,27.3,"Sera: You'll learn to pick his voice out."]
	],
	[
		[0.9,4.4,"Ossia: Eight witnesses. Seven I could do in my sleep."],
		[5.1,8.8,"Ossia: Your surgeon's got her finger through the link."],
		[9.3,12.7,"Lark: If you cut here, I'll lose the finger."],
		[13.2,16.7,"Ossia: The other sword won't leave a mark."],
		[17.2,20.8,"Ossia: She'll forget you held Istra down."],
		[21.5,24.8,"You: Lark. Which hand did I use?"],
		[25.4,28.1,"Lark: Both. Now get me down."]
	]
]
const TINT = [Color("64ffed"),Color("ff6936"),Color("ffbc52"),Color("ff305e")]
const U = Vector3.UP
const F = Vector3.FORWARD
const X = Vector3.RIGHT
var key: OmniLight3D
var rim: OmniLight3D
var sparks := MultiMesh.new()
var props: Array[Node3D] = []
var waves: Array[Node3D] = []
var glow := StandardMaterial3D.new()
var brass := StandardMaterial3D.new()
var art := -1

func duration(variant:int) -> float:
	return LENGTHS[variant]

func subs(variant:int) -> Array:
	return LINES[variant]

func _piece(mesh:Mesh,mat:Material,holder:Node3D) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(n)
	return n

func _ring(width:float) -> TorusMesh:
	var r := TorusMesh.new()
	r.inner_radius = 1.0-width
	r.outer_radius = 1.0+width
	r.rings = 64
	r.ring_segments = 6
	return r

func _stage(v:int):
	key=OmniLight3D.new()
	rim=OmniLight3D.new()
	art = v
	glow.albedo_color = TINT[v]
	glow.emission_enabled = true
	glow.emission = TINT[v]
	glow.emission_energy_multiplier = 2.4
	brass.albedo_color = Color("c68644") if v != 3 else Color("c3afbe")
	brass.metallic = .76
	brass.roughness = .32
	add_child(key)
	key.light_color = Color("ffebd9")
	key.omni_range = 11
	add_child(rim)
	rim.light_color = TINT[v]
	rim.omni_range = 14
	var fleck := BoxMesh.new()
	var dust := MultiMeshInstance3D.new()
	sparks.transform_format = MultiMesh.TRANSFORM_3D
	sparks.mesh = fleck
	sparks.instance_count = 240
	dust.multimesh = sparks
	dust.material_override = glow
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)
	var hoop := _ring(.009)
	for i in 3:
		waves.append(_piece(hoop,glow,self))
	match v:
		0:
			var bubble := _ring(.085)
			for i in 40:
				props.append(_piece(bubble,glow,self))
		1:
			var coin := CylinderMesh.new()
			coin.height = .035
			coin.top_radius = .17
			coin.bottom_radius = .17
			var seal := _ring(.08)
			for i in 32:
				var n := _piece(coin,brass,self)
				var stamp := _piece(seal,glow,n)
				stamp.scale = Vector3(.124,.31,.124)
				var crest := _piece(fleck,glow,n)
				crest.scale = Vector3(.055,.042,.055)
				crest.rotation.y = PI/4
				props.append(n)
		2:
			for i in 100:
				props.append(_piece(fleck,brass if i%5 else glow,self))
			props.append(_piece(fleck,glow,self))
		3:
			var link := _ring(.21)
			link.rings = 12
			for i in 8:
				var strand := Node3D.new()
				add_child(strand)
				props.append(strand)
				for j in 27:
					var n := _piece(link,brass,strand)
					n.scale = Vector3(.11,.1,.18)
					n.position.y = j*.283
					n.rotation = Vector3(PI/2,j*PI/2+.37,0)
				var silk := _piece(fleck,glow,strand)
				silk.scale = Vector3(.014,17,.014)
				silk.position.y = 5

func shot(g,t:float):
	var v := int(g.w.city.current/8)
	if art < 0: _stage(v)
	global_position = g.w.city.points[g.w.city.current]
	var b = g.actors.back()
	b.visible = true
	b.global_position = global_position
	b.rotation = Vector3.ZERO
	var cam:Camera3D = g.camera
	match v:
		0: _diver(b,cam,t)
		1: _rider(b,cam,t)
		2: _angel(b,cam,t)
		3: _monarch(b,cam,t)
	var p:Vector3 = b.global_position-global_position
	key.position = p+Vector3(-2.7,5.9,-4.2)
	if v==1: key.position = key.position.lerp(Vector3(1,1.5,-1.5),1-smoothstep(3.5,5,t))
	key.light_energy = 5.0
	var dt := maxf(0,t-float([19.65,18.7,19.2,23.4][v]))
	var burst := sin(PI*minf(dt/2,1.0))
	rim.position = p+Vector3(1.4,3.8,1.9)
	rim.light_energy = 14+burst*42+2*sin(t*3)
	# A current of luminous salt, sparks, pollen or loose silk. Phase by index
	# rather than frame so pauses and arbitrary seeks keep the same composition.
	for i in sparks.instance_count:
		var h := fposmod(i*.618+t*(.13 if v==0 else .071),1.0)
		var a := i*2.4+t*(.29 if v!=1 else .08)
		var r := 2.9+fposmod(i*1.72,5.0)+burst*4
		var at := Vector3(cos(a)*r,h*9,sin(a)*r)
		var size := (.011+.012*sin(i*12.7+t))*sin(h*PI)
		var basis := Basis(Vector3.BACK,a).scaled(Vector3(.8,2+burst*10,.8)*size)
		sparks.set_instance_transform(i,Transform3D(basis,at))

func _lens(cam:Camera3D,eye:Vector3,aim:Vector3,fov:float,roll:=0.0):
	cam.fov = fov
	cam.global_position = global_position+eye
	cam.look_at(global_position+aim,U)
	cam.rotate_object_local(Vector3.BACK,roll)

func _swing(b,t:float,start:float,contact:float,span:float):
	if t < contact:
		b.animate("wind",clampf((t-start)/(contact-start),0,1),t)
	else:
		b.animate("strike",(t-contact)/span,t)

func _diver(b,c,t:float):
	var rise := smoothstep(3.1,8.8,t)
	b.global_position.y -= (1-rise)*6.9
	_swing(b,t,15.6,19.1,2.4)
	b.rig.jaw.rotation.x -= .17*absf(sin(t*6))*smoothstep(7,9,t)
	b.rig.fluke.rotation.z = .32*sin(t*1.6)
	var last := Vector3(-1.55,.13+smoothstep(10.5,15.9,t)*4.4,-2.42)
	for i in 40:
		var n := props[i]
		var f := clampf((t-.088*i)/6.5,0,1)
		var a := i*2.4+f*2
		n.position = Vector3(2.75*sin(a),.15+f*8,2.75*cos(a)) if i<39 else last
		n.rotation.x = PI/2
		var size := (.08+.1*absf(sin(i)))*sin(f*PI) if i<39 else .12*sin(PI*clampf((t-10.5)/5.4,0,1))
		n.visible = size>.003
		n.scale = Vector3.ONE*maxf(.003,size)
	for j in 3:
		var phase := fposmod(t*.29-j*.33,1)
		waves[j].position = U*(.13+j*.025)
		waves[j].scale = Vector3.ONE*(.3+phase*9)*Vector3(1,1-phase,1)
		waves[j].visible = phase<.94 and t<22+j
	if t<4:
		_lens(c,Vector3(1.1,.42,-6+t*.51),Vector3(0,.68,-1.1),35)
	elif t<8.3:
		_lens(c,Vector3(7-t*.44,1,-9),U*(1.1+rise*2.1),47)
	elif t<11:
		_lens(c,Vector3(-4.2+(t-8.3)*.8,3.8,-5),Vector3(-.45,3.72,-1.6),33)
	elif t<15.8:
		_lens(c,last+Vector3(-1.2,1,-2.4),last+Vector3(.45,.3,.4),31)
	elif t<19:
		_lens(c,Vector3(4,4.5,-6),Vector3(1,4,-1),42-(t-15.8)*3)
	else:
		var kick := smoothstep(19.4,20.5,t)
		_lens(c,Vector3(1.6-(t-19)*.55,1.2,-8-kick*4),U*3.1,42,.028*sin(t*25)*sin(kick*PI))

func _rider(b,c,t:float):
	var ride := smoothstep(0,9,t)
	var p := Vector3(0,0,12*(1-ride))
	b.global_position += p
	if t<8.9:
		b.animate("run",0,t)
	else:
		_swing(b,t,14.1,18.2,2.3)
	var rear := smoothstep(14,17.5,t)-smoothstep(18.1,18.85,t)
	b.rig.body.rotation.x += .43*rear
	b.rig.body.position.y += .61*rear
	for i in 32:
		var n := props[i]
		var side := 1 if i%2 else -1
		var u := clampf((t-3.5-(i/2)*.26)/1.35,0,1)
		var jump := sin(PI*u)
		n.position = Vector3(side*(.95+.88*u),.14+jump*(1.1+.4*cos(i)),9-i/2*.68)
		n.rotation = Vector3(u*PI*5,0,jump*2)
		if i==31:
			n.rotation.x -= 1.24*(1-smoothstep(2.7,3.6,t))
			n.rotation.y = t*2.3
			n.position.y += .134*(1-smoothstep(2.7,3.6,t))
	for j in 3:
		var f := clampf((t-18.78-j*.23)/1.25,0,1)
		waves[j].visible = f>0 and f<1
		waves[j].position = Vector3(0,.16,-1.4)
		waves[j].scale = Vector3.ONE*(.3+f*10)
	if t<4:
		_lens(c,Vector3(1.35,.49,-2.55+t*.24),Vector3(.83,.17,-1.07),26)
	elif t<8:
		_lens(c,p+Vector3(4.6,.58,-3.9),p+Vector3(0,1.2,-.3),40,-.06)
	elif t<12:
		_lens(c,p+Vector3(-7+(t-8)*.46,2.8,-7),p+U*3.1,48)
	elif t<16:
		_lens(c,Vector3(1.7-(t-12)*.68,5.45,-4.2),Vector3(0,5.32+rear*.52,-.28),25)
	elif t<20.8:
		_lens(c,Vector3(9,1,-5-(t-16)*.72),U*3.6,48,.06*rear)
	else:
		_lens(c,Vector3(-1.7,1.4,-11+(t-20.8)*.7),Vector3(0,3.6,-1),41)

func _angel(b,c,t:float):
	var rewind := smoothstep(8.8,12.9,t)
	var open := smoothstep(4,8.6,t)-smoothstep(16.5,19.2,t)
	_swing(b,t,15.3,18.8,3.4)
	for s in [-1,1]:
		b.rig["rank"+str(s)].rotation.y += s*.99*(1-open)*(1-smoothstep(18,20,t))
		b.rig["hand"+str(s)].rotation.z += s*(.42*open+.12*sin(t*2))
	var hub := Vector3(0,5.08,1.8)
	var angle := t*.12-rewind*(TAU+.12*12)
	var radius := 3.7+smoothstep(19,23,t)*3.5
	for i in 100:
		var a := i*TAU/100+angle*.2
		var tick := props[i]
		tick.rotation.z = a
		tick.position = hub+U.rotated(Vector3.BACK,a)*radius
		tick.scale = Vector3(.062,.34+float(i%5==0)*.6+.23*sin(i*.4+t*4),.08)
	props[100].rotation.z = angle
	props[100].position = hub+U.rotated(Vector3.BACK,angle)*radius*.5
	props[100].scale = Vector3(.04,radius,.043)
	for j in 3:
		waves[j].position = hub
		waves[j].rotation.x = PI/2+.28*j*sin(t*.68)*smoothstep(15,20,t)
		waves[j].scale = Vector3.ONE*(radius-.56+j*.37)
	if t<4.5 or (t>=12.9 and t<16.8):
		var u := t if t<4.5 else t-12.9
		_lens(c,Vector3(-1.3+.24*u,1.1+.4*u,-3),Vector3(0,1.3+.35*u,-.78),30)
	elif t<8.6:
		_lens(c,Vector3(6.6-(t-4.5)*1.2,3.4,-7.7),U*4.72,42)
	elif t<12.9:
		_lens(c,Vector3(0,5.1,-12+rewind*3),U*4.86,47,-.19*sin(PI*rewind))
	elif t<21.4:
		_lens(c,Vector3(-6+(t-16.8)*1.48,1.8,-10),U*4,49)
	elif t<24.3:
		_lens(c,Vector3(.86-(t-21.4)*.48,5,-3.45),U*5.09,31)
	else:
		_lens(c,Vector3(0,3,-7-(t-24.3)*1.77),U*4,48)

func _monarch(b,c,t:float):
	var drop := 8*(1-smoothstep(.7,6.8,t))
	var lunge := smoothstep(20.5,22.7,t)
	var p := Vector3(0,drop,2.8*(1-lunge))
	b.global_position += p
	_swing(b,t,18.2,22.8,3.1)
	for s in [-1,1]:
		var cross := smoothstep(7,10,t)-smoothstep(14,17.7,t)
		b.rig["hand"+str(s)].rotation.y += s*1.27*cross
		b.rig["hand"+str(s)].rotation.x += (.64+s*.085*sin(5*t))*cross
		for j in 4:
			b.rig["leg"+str(s)+str(j)].rotation.z += s*(drop*.047+.24*sin(lunge*TAU*2+j*PI)*sin(lunge*PI))
	for i in 8:
		var a := (i+.5)*PI/4
		var n := props[i]
		n.position = Vector3(5.7*sin(a),1.8+sin(t*2+i)*.28+drop*.52,5*cos(a)+1)
		n.rotation = Vector3(.21*cos(a),0,-.24*sin(a)+.053*sin(2*t+i))
	for j in 3:
		var f := clampf((t-23.3-j*.16)/1.65,0,1)
		waves[j].position = U*3.1+F*2.5
		waves[j].rotation = Vector3(.2,j*.26-.25,(j-1)*.65)
		waves[j].scale = Vector3(8*f,.2,.4+f)
		waves[j].visible = f>0 and f<1
	if t<4.8:
		_lens(c,Vector3(-5,11-t,-7),p+U*2.45,50,.15-.04*t)
	elif t<8.9:
		_lens(c,p+Vector3(.77-(t-4.8)*.39,.7,-7),p+Vector3(0,2,-1),40)
	elif t<13:
		var link := props[3].position
		_lens(c,link+Vector3(.26,.36,-1.22),link.lerp(p+U*3.45,.036+.084*smoothstep(9,13,t)),33)
	elif t<18:
		_lens(c,p+Vector3(-3.6+(t-13)*1.22,3.1,-7.7),p+Vector3(0,3.5,-1.4),41)
	elif t<21.4:
		_lens(c,p+Vector3(1.55-(t-18)*.73,4.6,-3.5),p+Vector3(0,4.6,-.86),28)
	elif t<25.2:
		_lens(c,Vector3(-3,1.24,-10),p+U*3,47,.08*sin((t-21.4)*1.6))
	else:
		_lens(c,Vector3(0,2,-8-(t-25.2)*1.3),U*3,43)

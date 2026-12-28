extends Node3D

const LENGTH = 28.0
const U = Vector3.UP
const F = Vector3.FORWARD
const X = Vector3.RIGHT
const COLORS = [Color('75a6a3'),Color('ca9151'),Color('cd6137'),Color('a06050')]
const Ivory = preload('res://ivory.gd')

# UVs are the carver's coordinates, not screen space: the seams travel with the cast.
const GESSO = """
shader_type spatial;
render_mode cull_disabled;
instance uniform float wear=0.;
float hash(vec2 p){return fract(52.982*fract(dot(p,vec2(.06711056,.00583715))));}
float noise(vec2 p){
 vec2 i=floor(p), f=fract(p);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
 vec2 p=UV+vec2(wear,.0);
 float grain=noise(p*92.);
 float rock=noise(p*4.)*.52+noise(p*17.)*.29+grain*.19;
 vec2 q=p+(vec2(noise(p*7.),noise(p.yx*11.))-.5)*.096;
 float fault=q.x-.55+.34*q.y+.18*abs(q.y-1.6)-.43*abs(q.y-.76)+.38*abs(q.y+.06);
 float branch=abs(q.y-1.02-.37*q.x+.3*abs(q.x-1.1))+max(0.,-fault);
 float split=abs(q.x+1.41+.46*q.y+.22*abs(q.y+.96))+max(0.,q.y+.25);
 float d=min(min(abs(fault)+max(0.,-.87-q.y),branch),split);
 float crack=1.-smoothstep(.004,.017+fwidth(d),d);
 float stain=1.-smoothstep(.0,.10,d);
 float gild=1.-smoothstep(.009,.026,abs(abs(p.x)-.16-.59*abs(p.y-2.13))+.8*max(0.,1.45-p.y));
 float ao=pow(COLOR.r,1.55);
 vec3 clay=mix(vec3(.17,.11,.065),vec3(.62,.52,.39),smoothstep(.07,.92,rock));
 clay*=mix(.68,1.,smoothstep(.02,.4,noise(p*vec2(32.,1.6))));
 ALBEDO=mix(clay,vec3(.52,.26,.058),gild)*ao*(1.-.46*stain)*(1.-.95*crack);
 ROUGHNESS=.86-.28*rock-.21*gild;
 METALLIC=.12+.68*gild;
 NORMAL=normalize(NORMAL+vec3((grain-.5)*.14+.17*(stain-crack),.09*(rock-.5),0.));
}
"""
const SCRIPT = [
	[
		[.8,4.2,"Governor: That mark there. That's where the river stopped."],
		[4.8,8.3,"You: That's the height of a kitchen table."],
		[9.1,12.9,"Governor: We told them to take the children upstairs."],
		[13.6,16.8,"You: Have you ever been inside a lockup?"],
		[17.5,21.6,"Governor: They sent a boy with a key. I saw him go."],
		[22.6,26.8,"You: I found him. Open the sluice."]
	],
	[
		[.6,4.0,"Gold Master: Hear that little skip when it turns?"],
		[4.5,8.0,"Gold Master: Your captain used to bite each one."],
		[8.6,12.1,"You: She kept one in her boot. For the ferry."],
		[12.7,16.6,"Gold Master: We took it off her at the bridge."],
		[17.3,21.4,"You: You told me she'd never made it that far."],
		[22.1,26.8,"Gold Master: I told you she never crossed."]
	],
	[
		[.9,4.3,"Ash Pope: We saved a little of the sound in each bell."],
		[5.1,8.1,"You: The sound of what?"],
		[9.0,12.5,"Istra: Loosen your grip a little, love."],
		[13.1,16.6,"You: She said that so quietly."],
		[17.2,21.6,"Ash Pope: Put your ear to the bronze. There's more."],
		[22.6,26.6,"You: I know. The next voice is mine."]
	],
	[
		[.7,4.1,"Steward: We used to leave these out for the wedding guests."],
		[4.7,8.1,"Steward: At midnight, everyone traded faces."],
		[8.8,12.5,"You: Istra found me before the first dance ended."],
		[13.1,16.5,"Steward: How?"],
		[17.3,21.6,"You: My hands. I never knew where to put them."],
		[22.3,26.9,"Steward: You found a place in the end."]
	]
]
var relics: Array[Node3D] = []
var dust := MultiMesh.new()
var metal := StandardMaterial3D.new()
var fire := StandardMaterial3D.new()
var dark := StandardMaterial3D.new()
var rim:OmniLight3D
var key:OmniLight3D
var stage := -1

func subs(variant:int) -> Array:
	return SCRIPT[variant]

func _part(n:Node3D,m:Mesh,mat:Material,p:Vector3,s:Vector3) -> MeshInstance3D:
	var a := MeshInstance3D.new()
	a.mesh=m
	a.material_override=mat
	a.position=p
	a.scale=s
	a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(a)
	return a

func _band(n:Node3D,p:Vector3,r:float,mat:Material):
	var m := TorusMesh.new()
	m.rings=56
	m.ring_segments=6
	m.inner_radius=.986
	m.outer_radius=1.014
	return _part(n,m,mat,p,Vector3.ONE*r)

# Swept square wire: raised ribs, split lance heads and paired inward volutes.
func _wire(st:SurfaceTool,a:Vector3,b:Vector3,r:float,end:float):
	var side:=(b-a).cross(F).normalized()
	var edges:=[side,-F,-side,F,side]
	for j in 4:
		var u:Vector3=edges[j]
		var w:Vector3=edges[j+1]
		for pt in [a+u*r,b+u*end,b+w*end,a+u*r,b+w*end,a+w*r]:st.add_vertex(pt)

func _nimbus() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 144:
		var angle:=TAU*i/144.
		var axis:=Vector3(sin(angle),cos(angle),0)
		var tangent:=Vector3(axis.y,-axis.x,0)
		var p:=axis*Vector3(.39,.535,1)
		var q:=Vector3(.39*sin(angle+TAU/144),.535*cos(angle+TAU/144),0)
		_wire(st,p,q,.014,.014)
		var next_axis:=axis.rotated(F,TAU/144)
		_wire(st,p+axis*(.038+.008*sin(angle*24)),q+next_axis*(.038+.008*sin((angle+TAU/144)*24)),.005,.005)
		if i%6:continue
		var h:float=(.19 if i%12==0 else .108)*(.82+.28*axis.y)
		var bud:=p+axis*h*.38
		_wire(st,p,bud,.009,.025)
		_wire(st,bud,p+axis*h,.025,.0003)
		for s in [-1,1]:
			var wing:Vector3=tangent*s
			_wire(st,bud,bud+(axis+wing)*h*.26,.012,.0003)
			var prev:=p
			for j in range(1,15):
				var t:=j/14.
				var curl:=p+wing*.055+axis*.025-(wing*.055*cos(5.7*t)-axis*.053*sin(5.7*t))*(1.-.78*t)-axis*.025*(1.-t)
				_wire(st,prev,curl,.007-.004*t,.007-.004*t)
				prev=curl
	st.generate_normals()
	return st.commit()

# Cast bronze section, including the return around the inside of the sound bow.
func _bell() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile:=[Vector2(.002,.58),Vector2(.18,.55),Vector2(.30,.46),Vector2(.32,.4),Vector2(.34,.14),Vector2(.39,-.18),Vector2(.48,-.37),Vector2(.6,-.49),Vector2(.59,-.55),Vector2(.52,-.55),Vector2(.39,-.39),Vector2(.28,.06),Vector2(.21,.37),Vector2(.002,.42)]
	for i in 49:
		var radial:=X.rotated(U,TAU*i/48.)
		for j in profile.size():
			var pt:Vector2=profile[j]
			st.add_vertex(radial*pt.x+U*pt.y)
			if i and j:
				var k:=i*profile.size()+j
				var l:=k-profile.size()
				for idx in [l-1,k,l,l-1,k-1,k]:st.add_index(idx)
	st.generate_normals()
	return st.commit()

func _prepare(v:int):
	stage=v
	metal.albedo_color=[Color('465752'),Color('c39853'),Color('906f51'),Color('bf8a44')][v]
	metal.metallic=.76
	metal.roughness=.48
	dark.albedo_color=Color('251d19')
	dark.metallic=.6
	dark.roughness=.64
	fire.albedo_color=COLORS[v]
	fire.emission_enabled=true
	fire.emission=COLORS[v]
	fire.emission_energy_multiplier=.15
	fire.metallic=.62
	add_child(key)
	add_child(rim)
	key.position=Vector3(-2.5,5,-3.4)
	key.light_color=Color('ffe1bb')
	key.light_energy=3.2
	key.omni_range=9
	rim.position=Vector3(1.5,4,1.6)
	rim.light_color=COLORS[v]
	rim.omni_range=10
	var box := BoxMesh.new()
	var orb := SphereMesh.new()
	orb.radial_segments=16
	orb.rings=8
	var disc := CylinderMesh.new()
	disc.radial_segments=24
	var die:ArrayMesh
	var bell:=_bell() if v==2 else null
	var halo:=_nimbus() if v==3 else null
	var faces:Array[ArrayMesh]=[]
	var plaster:=ShaderMaterial.new()
	if v==3:
		# Cast from the same moulds as the hall's funerary monuments.
		var carver:=Ivory.new()
		for grief in [.055,.175,.35]:faces.append(carver._carve(grief))
		carver.free()
		plaster.shader=Shader.new()
		plaster.shader.code=GESSO
		key.position=Vector3(-1.5,3.5,-5.55)
		key.light_energy=1.6
	for i in [12,36,9,15][v]:
		var a := Node3D.new()
		add_child(a)
		relics.append(a)
		match v:
			0: # Sluice teeth and successive flood fronts
				if i<8:
					_part(a,box,metal,Vector3.ZERO,Vector3(.32,7,.42))
					for side in [-1,1]:_part(a,box,dark,X*.15*side,Vector3(.06,7,.53))
					for h in [-3.2,-2.4,2.8]:
						_part(a,box,dark,U*h,Vector3(.43,.21,.58))
						_part(a,orb,metal,U*h+F*.29,Vector3(.14,.14,.08))
				else:
					_band(a,Vector3.ZERO,1,fire).scale.y=.19
					_band(a,Vector3.ZERO,.94,metal).scale.y=.24
			1: # Hammered penny with a cross potent on both faces
				if die:
					_part(a,die,null,Vector3.ZERO,Vector3.ONE)
					continue
				_part(a,disc,metal,Vector3.ZERO,Vector3(.64,.032,.64))
				for side in [-1,1]:
					var center:Vector3=U*.034*side
					_band(a,center,.286,metal)
					_band(a,center,.238,dark)
					for j in 4:
						var ray:=X.rotated(U,j*PI/2)
						_part(a,box,dark,center+ray*.095,Vector3(.19,.012,.042)).rotation.y=j*PI/2
						_part(a,box,dark,center+ray*.175,Vector3(.032,.012,.15)).rotation.y=j*PI/2
						_part(a,orb,metal,center+ray.rotated(U,PI/4)*.14,Vector3(.064,.038,.064))
				# Batch the stamp once; each tumbling coin needs just one instance.
				die=ArrayMesh.new()
				for finish in [metal,dark]:
					var stamp:=SurfaceTool.new()
					for part in a.get_children():
						if part.material_override==finish:stamp.append_from(part.mesh,0,part.transform)
					stamp.set_material(finish)
					stamp.commit(die)
				for part in a.get_children():part.free()
				_part(a,die,null,Vector3.ZERO,Vector3.ONE)
			2:
				_part(a,bell,metal,Vector3.ZERO,Vector3.ONE)
				_band(a,U*.61,.12,metal).rotation.x=PI/2
				_part(a,orb,dark,-U*.56,Vector3(.21,.28,.21))
				_part(a,disc,dark,-U*.08,Vector3(.06,.42,.06))
				for band in [[-.51,.6],[-.39,.505],[.36,.328],[.30,.333]]:_band(a,U*band[0],band[1],metal)
				for part in a.get_children():part.position-=U*.71
				_part(a,disc,dark,U*4,Vector3(.048,4,.048)).name='Chain'
			3:
				var cast:=_part(a,faces[i%3],plaster,Vector3.ZERO,Vector3(.168,.16,.17))
				cast.set_instance_shader_parameter('wear',.48*sin((i-7)*1.76))
				_part(a,halo,metal,Vector3.ZERO,Vector3.ONE)
	var veil := MultiMeshInstance3D.new()
	dust.transform_format=MultiMesh.TRANSFORM_3D
	dust.mesh=orb
	dust.instance_count=128
	veil.multimesh=dust
	veil.material_override=fire
	veil.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(veil)

func _lens(c:Camera3D,eye:Vector3,aim:Vector3,angle:float,roll:=0.0):
	c.global_position=to_global(eye)
	c.look_at(to_global(aim))
	c.rotate_object_local(Vector3.BACK,roll)
	c.fov=angle

func shot(g,t:float):
	var v:int=g.variant_id
	if stage!=v:
		if stage>=0:
			for child in get_children():child.free()
			relics.clear()
			dust=MultiMesh.new()
		key=OmniLight3D.new()
		rim=OmniLight3D.new()
		_prepare(v)
		# film_stop clears camera overrides, never grade the shared world.
		var world_env:=get_world_3d().environment
		if world_env:
			var grade:=world_env.duplicate() as Environment
			grade.adjustment_enabled=true
			grade.adjustment_saturation=.64
			grade.adjustment_contrast=1.13
			grade.tonemap_exposure*=.64 if v!=3 else .47
			g.camera.environment=grade
	global_position=g.w.exile.points[g.w.exile.current]
	var b=g.actors.back()
	var a=g.avatar
	b.visible=true
	a.visible=true
	var hit:float=[22.2,16.8,8.6,21.95][v]
	var pulse:=exp(-absf(t-hit)*3.2)
	rim.light_energy=3.5+6*pulse+.26*sin(t*2)
	b.global_position=global_position
	b.rotation.y=0
	a.global_position=to_global(Vector3(.54,0,-6.5))
	a.rotation.y=PI-.083
	a.animate('block' if t>hit and t<hit+1.4 else 'idle',0,t)
	if t<hit:b.animate('wind',smoothstep(hit-3,hit,t),t)
	else:b.animate('strike',clampf((t-hit)/2.1,0,1),t)
	b.rig.head.rotation.x-=.21
	for i in dust.instance_count:
		var phase:=i*2.39996+t*(.12+v*.08)
		var radius:=1.7+fmod(i*1.749,6.0)+pulse*1.2
		var h:=fposmod(i*1.377+t*float([-3.9,-1.2,1.6,.37][v]),8.0)
		var p:=Vector3(cos(phase)*radius,h,sin(phase)*radius)
		var size:=Vector3(.008,.12 if v==0 else .017,.008)*(.6+.48*sin(i*27.1+t*2))
		dust.set_instance_transform(i,Transform3D(Basis.from_scale(size).rotated(X,0 if v==0 else phase),p))
	match v:
		0:_sluice(b,g.camera,t)
		1:_mint(b,g.camera,t)
		2:_vespers(b,g.camera,t)
		3:_waltz(b,g.camera,t)

func _sluice(b,c,t:float):
	var rise:=smoothstep(2.8,7.5,t)
	b.global_position.y-=3.7*(1-rise)
	b.rig.head.rotation.z+=.24*(1-smoothstep(12,14,t))
	for i in 8:
		var lift:=smoothstep(19+i*.24,22+i*.24,t)
		relics[i].position=Vector3((i-3.5)*1.12,3.38+lift*6,2.35)
	for i in 4:
		var wave:=fposmod(t*.24-i*.25,1)
		var n:=relics[i+8]
		n.position=U*(.13+.05*sin(t+i))
		n.scale=Vector3.ONE*(.35+wave*7+smoothstep(22.2,23.6,t)*6)
	if t<4.5:_lens(c,Vector3(-3+t*.54,.34,-3),U*(.2+rise*2),35)
	elif t<9:_lens(c,Vector3(4.5-t*.36,1.2,-8),U*(.65+rise*2),48)
	elif t<13:_lens(c,Vector3(-2+(t-9)*.4,3.4,-4.4),U*3.89,27)
	elif t<17:_lens(c,Vector3(1.8,1.83,-4.2),Vector3(.45,1.53,-6.5),36-t*.56)
	elif t<22.2:_lens(c,Vector3(-7,2+(t-17)*.66,-7),U*3,45)
	else:_lens(c,Vector3(-1.3,1,-5-4*smoothstep(22.2,23.6,t)),U*2.63,44,.045*sin(32*t)*exp(22.2-t))

func _mint(b,c,t:float):
	var spread:=smoothstep(3.8,8,t)
	var drop:=smoothstep(16.8,18.25,t)
	b.rig.body.rotation.y+=.44*sin(t*.41)
	b.rig.head.rotation.y-=.35*sin(t*.41)
	for i in relics.size():
		var n:=relics[i]
		var angle:=i*TAU/36+t*.48
		var ring:=Vector3(3.4*cos(angle),3.8+3.4*sin(angle),1.3)
		var floor_pos:=Vector3(cos(i*3.8)*(2+i*.13),.1,-3.4+sin(i*3.8)*3)
		n.position=floor_pos.lerp(ring,spread-drop)+U*absf(sin(drop*PI*3))*(1-drop)
		n.rotation=Vector3((spread-drop)*-1.57,t*.41+i,0)
		if i==0 and t<8:
			n.position=Vector3(.54,.34,-4).lerp(ring,spread)
			n.rotation=Vector3(-1.49,.55*sin(t*4),t*5).lerp(Vector3(-1.57,t*.41,TAU*6),spread)
	if t<4:_lens(c,Vector3(.19+t*.1,.54,-5.43),relics[0].position,33)
	elif t<8.4:_lens(c,Vector3(4-(t-4)*.85,1.2,-9),U*3.3,47)
	elif t<12.4:_lens(c,Vector3(-.64,1.32,-4.71),Vector3(.56,1.61,-6.5),31)
	elif t<16.8:_lens(c,Vector3(2.9-(t-12.4)*.88,3.86,-4.3),U*3.68,29)
	elif t<22:_lens(c,Vector3(-1,12-drop*3,-3.9),F*3,56,(1-drop)*.45)
	else:_lens(c,Vector3(-3+(t-22)*.45,1.56,-6),U*3.4,36-(t-22)*1.5)

func _vespers(b,c,t:float):
	var toll:=maxf(0,t-8.6)
	var lift:=smoothstep(6,8.6,t)-smoothstep(11,14,t)
	b.global_position.y+=lift*1.23
	b.rig.head.rotation.x+=.66*lift
	for i in 9:
		var n:=relics[i]
		var beat:=maxf(0,toll-i*.14)
		n.position=Vector3((i-4)*1.38,7.21-absf(i-4)*.84+lift*.7,1.1)
		n.rotation.z=.06*sin(t+i)+.8*sin(beat*4)*exp(-beat*.32)
		var chain:=n.get_node('Chain') as Node3D
		chain.rotation.z=-n.rotation.z
		chain.position=chain.basis.y*4
	if t<4.6:_lens(c,Vector3(-6+t*1.2,5.52,-2.6),relics[2].position-U*.71,32)
	elif t<8.6:_lens(c,Vector3(1,1.9,-12+(t-4.6)*.56),U*3.5,46)
	elif t<13:_lens(c,Vector3(3.4*cos(toll*.69),4.3,-4.8),U*(3.76+lift*1.23),31,.07*sin(toll*4))
	elif t<17:_lens(c,Vector3(1.32,1.69,-4.46),Vector3(.56,1.57,-6.5),32-(t-13)*2)
	elif t<22:_lens(c,Vector3(-6+(t-17)*.44,.66,-5),U*3.51,49)
	else:_lens(c,Vector3(7,4.3-(t-22)*.4,-3),Vector3(0,1.98,-3),56)

func _waltz(b,c,t:float):
	var offer:=smoothstep(7,12,t)-smoothstep(20.7,22,t)
	var scatter:=smoothstep(22,24.5,t)
	b.rotation.y=PI*(1-smoothstep(1,6,t))
	for i in 5:
		var arc:=smoothstep(11+i*.44,14+i*.44,t)-smoothstep(22,24,t)
		for s in [-1,1]:b.rig['arm'+str(s)+str(i)].rotation.z+=s*arc*(.25+i*.28)
	for i in relics.size():
		var n:=relics[i]
		var angle:=(i-7)*.205+.13*sin(t*.66)
		n.position=Vector3(sin(angle)*4.9,2.9+cos(angle*4+t)*.7,cos(angle)*5-2)
		n.position+=Vector3(sin(i*4.9),1.6,cos(i*4.9))*scatter*6
		n.rotation=Vector3(.085*sin(i+t*.47),angle+scatter*i*.28,.085*sin(i+t*.48))
		if i==1:n.rotation.y+=1.36*(1.-smoothstep(3.4,6.5,t))
		if i==7:
			n.position=n.position.lerp(Vector3(.48,1.77,-5.3),offer)-X*3.2*sin(PI*offer)
			n.rotation.y=n.rotation.y*(1-offer)+offer*(1.1-1.65*smoothstep(11,13,t))
	if t<4.5:_lens(c,Vector3(-6+t*.47,3,-5),relics[1].position,34)
	elif t<8.5:_lens(c,Vector3(3.6-(t-4.5)*.92,1.8,-8),U*2.87,45)
	elif t<12.8:_lens(c,Vector3(-1.72,1.86,-6.8),relics[7].position,39)
	elif t<17:_lens(c,Vector3(-1+(t-13)*.4,3.8,-4),U*4.14,29)
	elif t<22:_lens(c,Vector3(2.64,1.65,-5.87),Vector3(.48,1.63,-5.9),42-(t-17)*2)
	else:_lens(c,Vector3(1.68-scatter,2.4,-9+scatter*4),U*(2.5+scatter*1.38),52-scatter*23)

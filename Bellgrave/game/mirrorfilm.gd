extends Node3D

const LENGTH = 52.0
const U = Vector3.UP
const Z = Vector3.BACK
const X = Vector3.RIGHT
const CLASH = [21.0, 24.7, 28.4, 42.0]
const CONTACT = [Vector3(0,1.48,3.15), Vector3(0,0.35,3.9), Vector3(1.05,3.3,1.3), Vector3(0,1.62,6.97)]

func subs(variant:int) -> Array:
	var offer := "I could have saved them all."
	match variant:
		1: offer = "Let me call the roll tonight."
		2: offer = "Give me the names. I'll bring them back."
		3: offer = "Want your old voice back?"
	var reply := "YOU (signing):  " if variant == 3 else "YOU:  "
	return [
		[2.3,5.4,"SHADOW:  I felt Istra's two taps, too."],
		[6.1,9.4,"SHADOW:  Seven steps from the door to the bed."],
		[10.0,13.0,reply + "Six. I fell on the last one."],
		[13.7,16.6,"SHADOW:  I never fell."],
		[17.0,19.7,"SHADOW:  " + offer],
		[30.3,33.4,"SHADOW:  Take my place. Start again."],
		[34.3,37.8,reply + "And when I get to the door?"],
		[38.1,41.1,"SHADOW:  Leave the one who fell outside."],
		[43.3,45.0,reply + "No."],
		[46.2,50.7,reply + "I came back for him."]
	]

var glass:ShaderMaterial
var eye:ShaderMaterial
var crown:Node3D
var splinters:MultiMeshInstance3D
var flare:OmniLight3D
var pool:SubViewport
var twin:Camera3D
var copies:Array = []

func _surface(shape:Mesh, at:Vector3, code:String) -> ShaderMaterial:
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position = at
	add_child(mesh)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = code
	mesh.material_override = mat
	return mat

func _light(at:Vector3, tint:Color, energy:float, reach:float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = tint
	l.light_energy = energy
	l.omni_range = reach
	add_child(l)
	return l

# Render only the moving costumes and the aperture in the silver backing.
# No scene duplication, layer changes or dependence on screen-space reflections.
func _silver(roots:Array):
	pool = SubViewport.new()
	pool.world_3d = World3D.new()
	pool.transparent_bg = true
	pool.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(pool)
	twin = Camera3D.new()
	pool.add_child(twin)
	var silver := StandardMaterial3D.new()
	silver.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	silver.cull_mode = BaseMaterial3D.CULL_DISABLED
	silver.vertex_color_use_as_albedo = true
	silver.albedo_color = Color(1.2,1.55,1.85)
	for actor in roots:
		for part in actor.find_children("*", "MeshInstance3D", true, false):
			if not part.mesh: continue
			var copy := MeshInstance3D.new()
			copy.mesh = part.mesh
			copy.material_override = eye if part.material_override == eye else silver
			pool.add_child(copy)
			copies.append([part,copy])
	var plane := PlaneMesh.new()
	plane.size = Vector2(25.8,25.8)
	glass = _surface(plane,U*.035,"""
shader_type spatial;
render_mode unshaded;
uniform sampler2D backing : filter_linear,repeat_disable;
uniform float wave;
uniform float fracture;
void fragment(){
 vec2 p=(UV-.5)*25.8;
 float r=length(p-vec2(0.,6.97));
 float a=atan(p.y-6.97,p.x+.0001);
 float crest=exp(-5.*abs(r-wave));
 float fault=abs(sin(a*8.+sin(a*11.)*.6+sin(19.*r+sin(a*6.))*.15));
 float seam=(1.-smoothstep(.0,.028,fault*r))*(1.-smoothstep(0.,fracture+.001,r));
 vec2 uv=SCREEN_UV+vec2(.001*sin(p.y*5.),crest*.009+seam*.017);
 vec4 m=texture(backing,uv);
 float circle=abs(length(p)-8.);
 vec3 base=vec3(.009,.016,.033)+vec3(.08,.057,.028)*exp(-circle*95.);
 ALBEDO=base+m.rgb*vec3(.32,.42,.52)+vec3(.22,.55,.7)*crest+vec3(1.,.55,.14)*seam;
}
""")
	glass.set_shader_parameter("backing",pool.get_texture())

func _reflect(cam:Camera3D):
	var size := cam.get_viewport().get_visible_rect().size
	var target := Vector2i(size * (768.0 / maxf(1,size.x)))
	if pool.size != target: pool.size = target
	twin.global_transform = cam.global_transform
	twin.fov = cam.fov
	twin.keep_aspect = cam.keep_aspect
	var flip := Transform3D(Basis.from_scale(Vector3(1,-1,1)),U*.07)
	flip.origin.y += global_position.y*2
	for pair in copies:
		pair[1].visible = pair[0].is_visible_in_tree()
		if pair[1].visible: pair[1].global_transform = flip * pair[0].global_transform

func _build(g):
	var disc := QuadMesh.new()
	disc.size = Vector2(13,13)
	eye = _surface(disc,Vector3(0,6.55,-7.8),"""
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float beat;
uniform float lid;
uniform float rupture;
void fragment(){
 vec2 p=2.*UV-1.;
 float r=length(p), a=atan(p.y,p.x+.00001);
 if(r>.995 || lid<.001) discard;
 float b=a+beat*.13;
 float t=a-beat*.22;
 float ticks=pow(max(0.,cos(72.*b)),16.)*smoothstep(.85,.88,r)*(1.-smoothstep(.91,.94,r));
 float filigree=exp(-240.*abs(r-.95))+exp(-180.*abs(r-.835))+.55*exp(-125.*abs(r-.76-.052*cos(12.*t)));
 float iris=length(p/vec2(1.,max(lid,.001)));
 float fiber=pow(.5+.5*sin(173.*t+3.*sin(23.*a)+r*7.),4.);
 float edge=.34+.09*sin(beat)+rupture*.32;
 float rays=smoothstep(edge-.01,edge+.01,iris)*(1.-smoothstep(.48,.68,iris));
 vec3 gold=vec3(2.1,.93,.27),ice=vec3(.35,1.46,2.1);
 vec3 glow=gold*(ticks+filigree)*lid+ice*((.22+fiber)*rays+exp(-110.*abs(iris-edge)));
 ALBEDO=vec3(.008,.006,.024)+glow*(1.+rupture*3.);
 ALPHA=lid*(1.-smoothstep(.956,.995,r));
}
""")
	_silver([g.avatar,g.actors.back(),self])
	_light(Vector3(-2,5,-3),Color("78dfff"),9,13)
	_light(Vector3(2,3,9),Color("ffd3a1"),4,8)
	flare = _light(U,Color("ffbc65"),0,7)
	# Seven points for the seven steps. The last one is already bent.
	crown = Node3D.new()
	add_child(crown)
	var fire := StandardMaterial3D.new()
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire.albedo_color = Color(3.2,1.44,.35)
	for i in 8:
		var piece := MeshInstance3D.new()
		piece.material_override = fire
		crown.add_child(piece)
		if i == 7:
			var band := TorusMesh.new()
			band.inner_radius = .32
			band.outer_radius = .36
			piece.mesh = band
		else:
			var spike := CylinderMesh.new()
			spike.radial_segments = 4
			spike.top_radius = .001
			spike.bottom_radius = .059
			spike.height = .26+.09*cos(TAU*i/7.)
			piece.position = Z.rotated(U,TAU*i/7.)*.34+U*.1
			piece.rotation.z = .96 if i==6 else 0.
			piece.mesh = spike
	var shard := SurfaceTool.new()
	shard.begin(Mesh.PRIMITIVE_TRIANGLES)
	for vertex in [Vector3(-.19,-.38,0),Vector3(.16,-.24,0),Vector3(.08,.7,0)]:
		shard.set_color(Color(.085,.24,.39) if vertex.y<0 else Color(1.7,2.2,2.6))
		shard.add_vertex(vertex)
	splinters = MultiMeshInstance3D.new()
	splinters.multimesh = MultiMesh.new()
	splinters.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	splinters.multimesh.mesh = shard.commit()
	splinters.multimesh.instance_count = 196
	var ice := StandardMaterial3D.new()
	ice.vertex_color_use_as_albedo = true
	ice.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ice.cull_mode = BaseMaterial3D.CULL_DISABLED
	splinters.material_override = ice
	splinters.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(splinters)

func _effects(t:float):
	var k := -1
	for i in CLASH.size():
		if t>=CLASH[i]: k=i
	var age:float = t-CLASH[k] if k>=0 else -1.
	var end := k==3
	var burst := exp(-age*6.) if age>=0 else 0.
	var offer := smoothstep(30.,32.,t)*(1.-smoothstep(41.94,42.,t))
	crown.visible = offer>0
	crown.scale = Vector3.ONE*maxf(.001,offer)
	crown.position = Vector3(0,1.62+.055*sin(t*3.),6.97)+Vector3(0,2,-4)*(1.-smoothstep(31.,33.4,t))
	crown.rotation = Vector3(.14,t*.78,.09*sin(t))
	flare.position = CONTACT[k] if burst>.001 else crown.position
	flare.light_energy = 5.*offer+burst*32.
	eye.set_shader_parameter("lid",smoothstep(2.,8.,t)*(1.-smoothstep(48.,51.9,t)))
	eye.set_shader_parameter("beat",t)
	eye.set_shader_parameter("rupture",burst)
	glass.set_shader_parameter("wave",age*6. if end else -5.)
	glass.set_shader_parameter("fracture",smoothstep(42.,42.7,t)*19.)
	var life := 7.8 if end else 1.65
	splinters.visible = age>=0 and age<life
	if not splinters.visible: return
	var amount := 196 if end else 58
	splinters.multimesh.visible_instance_count = amount
	for i in amount:
		var a := 2.39996*i
		var v := float(i%23)/23.
		var travel := 1.-exp(-age*(3.1 if end else 4.5))
		var vec := Vector3(cos(a),.2+v,sin(a)*.55)
		var at:Vector3 = CONTACT[k]+vec*travel*(2.+v*3.)*(1.85 if end else .66)
		at.y += sin(a+age)*travel*.48-age*age*(.21 if end else 2.4)
		at.y = maxf(.06,at.y)
		var s := (.12+.69*v)*(1.-smoothstep(life*.63,life,age))*(1. if end else .54)
		var basis3 := Basis.from_euler(Vector3(a+age,v*age*4.,a+age*(v+.4)))
		splinters.multimesh.set_instance_transform(i,Transform3D(basis3.scaled(Vector3.ONE*s),at))

# Absolute pose intervals allow skipping, slow motion and arbitrary time seeks.
const HERO = [[6.,8.,"run"],[17.,19.,"block"],[19.,20.55,"run"],[20.55,22.6,"block"],[22.6,23.85,"hurt"],[23.85,25.4,"roll"],[25.4,27.5,"run"],[27.5,29.55,"heavy"],[29.55,31.5,"hurt"],[34.,39.,"cast"],[40.68,43.68,"heavy"],[48.,49.,"block"]]
const FOE = [[12.,15.,"wind",0.,.58],[15.,18.,"wind",.58,0.],[18.,19.3,"run"],[19.3,20.5,"wind"],[20.5,22.,"strike"],[22.,23.1,"run"],[23.1,24.2,"wind"],[24.2,25.7,"strike"],[26.,27.9,"wind"],[27.9,28.4,"strike",0.,.33],[28.4,31.,"hurt"],[31.,34.,"wind",0.,.64],[34.,42.,"wind",.64,.64],[42.,45.,"hurt"],[46.,50.,"wind"],[50.,52.,"wind",1.,0.]]

# The second reply already gestures in HERO. Let the crown strike finish
# before the third gesture; the last replaces the brief guard pose.
const SIGNED_HERO = [[10.,13.,"cast"],[43.68,45.,"cast"],[46.2,50.7,"cast"]] + HERO

func _act(actor,track:Array,t:float):
	for key in track:
		if t>=key[0] and t<key[1]:
			var phase := inverse_lerp(key[0],key[1],t)
			if key.size()==5: phase=lerpf(key[3],key[4],phase)
			actor.animate(key[2],phase,t)
			return
	actor.animate("idle",0.,t)

func shot(g,t:float):
	var c:Vector3 = g.w.hollow.center
	global_position = c
	if not pool: _build(g)
	var hero = g.avatar
	var foe = g.actors.back()
	var dodge := smoothstep(23.85,25.4,t)
	var jump := smoothstep(27.15,28.4,t)-smoothstep(28.4,29.8,t)
	var recoil := smoothstep(28.4,30.,t)
	var px := 3.*dodge-1.6*smoothstep(25.4,28.4,t)-1.4*recoil
	var pz := 8.-1.1*smoothstep(6.,8.,t)-3.*smoothstep(19.,21.,t)+1.5*smoothstep(21.1,22.5,t)-3.3*smoothstep(24.,28.4,t)+5.9*recoil
	var h := Vector3(px,2.12*jump,pz)
	var b := Vector3(.35*px,1.2*smoothstep(12.,15.,t)*(1.-smoothstep(17.,19.,t)),1.38*smoothstep(18.,21.,t)+.94*smoothstep(22.,23.2,t)-2.32*smoothstep(25.,28.4,t)-2.*recoil+2.*smoothstep(43.,46.,t))
	hero.global_position = c+h
	foe.global_position = c+b
	hero.visible = true
	foe.visible = true
	var yaw := atan2(h.x-b.x,h.z-b.z)
	hero.rotation.y = yaw-1.04*sin(PI*dodge)
	foe.rotation.y = yaw+PI
	_act(hero,SIGNED_HERO if g.w.ending == 3 else HERO,t)
	_act(foe,FOE,t)
	_effects(t)
	_cut(g.camera,c,t,h,b)
	_reflect(g.camera)

# End time, eye in/out, focus in/out, vertical lens, tracking subject, bank.
const SHOTS = [
	[4.,Vector3(-3,1.28,10),Vector3(-.8,.34,9),Vector3(0,-1,2),Vector3(0,.2,2),48,0,0.],
	[8.,Vector3(1.3,.3,-2.4),Vector3(1.1,1.8,-1.6),U*.4,U*1.56,39,1,0.],
	[10.,Vector3(-2,2,10),Vector3(-.65,1.67,8.9),U*3.5,U*4.9,52,0,0.],
	[13.,Vector3(-1,1.72,-1.5),Vector3(.25,1.65,-1.24),U*1.59,U*1.61,31,1,0.],
	[16.6,Vector3(3.4,4.3,5),Vector3(-1.8,5.4,3.6),U*4.8,U*5.1,39,2,-.04],
	[19.,Vector3(-9,6,6),Vector3(-7,.7,3),Vector3(0,3,2),Vector3(0,2.7,3),54,0,0.],
	[20.75,Vector3(1.8,.5,3.4),Vector3(1.1,1,2),Vector3(0,1,-1),Vector3(0,2,-1),64,1,.08],
	[22.55,Vector3(-4,1,3.8),Vector3(-7,2,5),Vector3(0,1.6,3),Vector3(0,2.4,3),50,0,-.09],
	[23.85,Vector3(.9,1,-2),Vector3(1.5,.5,-1.5),U*1.25,U*.94,46,1,0.],
	[25.6,Vector3(-2,12,5),Vector3(3,9,6),Vector3(0,0,3),Vector3(1,0,3),52,0,.14],
	[27.45,Vector3(3,.32,1),Vector3(2,.84,2),U,U*1.4,50,1,-.12],
	[29.8,Vector3(5,2,-1),Vector3(4,5,5),Vector3(1,3,1),Vector3(.4,2,3),60,0,.09],
	[33.,Vector3(-11,7,4),Vector3(-8,2,7),Vector3(0,2,3),Vector3(0,2.3,4),53,0,0.],
	[37.9,Vector3(2.2,2,6),Vector3(1.15,1.46,5.6),Vector3(0,1.58,7.6),Vector3(0,1.57,7.55),37,0,0.],
	[40.7,Vector3(-2.3,4,4),Vector3(.35,4.6,3.8),U*4.9,U*5.13,35,2,.045],
	[42.,Vector3(-2,1.25,7.6),Vector3(-1.22,1.6,7.1),Vector3(0,1.42,7.3),Vector3(0,1.67,7),41,0,-.08],
	[45.8,Vector3(2.6,1.6,6),Vector3(-1.3,1.25,4),Vector3(0,1.6,7.2),Vector3(0,1.5,8),44,0,0.],
	[48.7,Vector3(9,10,10),Vector3(7,3,11),Vector3(0,1,4),Vector3(0,2.4,3),57,0,0.],
	[52.,Vector3(-1.2,1.18,10),Vector3(0,2.65,12.35),Vector3(0,3,0),Vector3(0,1.45,3),62,0,0.]
]

func _cut(cam:Camera3D,c:Vector3,t:float,h:Vector3,b:Vector3):
	var start := 0.
	for s in SHOTS:
		if t<s[0] or s[0]==LENGTH:
			var u := clampf(inverse_lerp(start,s[0],t),0.,1.)
			var anchor:Vector3 = [Vector3.ZERO,h,b][s[6]]
			var from:Vector3 = s[1].lerp(s[2],u)
			var aim:Vector3 = s[3].lerp(s[4],u)
			for hit in CLASH:
				if t>=hit: aim.x+=.14*sin(97.*(t-hit))*exp(-8.*(t-hit))
			cam.fov = s[5]
			cam.look_at_from_position(c+anchor+from,c+anchor+aim,U)
			cam.rotate_object_local(Z,s[7]*sin(PI*u))
			return
		start=s[0]

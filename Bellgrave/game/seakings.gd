extends Node3D

# The pearl remembers the witnesses. All motion, including spray, is seekable.
const LENGTH = 30.0
const U = Vector3.UP
const HUE = [Color('73e9d5'),Color('ff3449'),Color('ff8829'),Color('70cfff'),Color('e4adff')]
const IMPACT = [20.4,22.1,18.7,21.6,23.2]
const TESTIMONY = [
	[[0.8,4.1,"Lark: Six lamps. That's a diving cage."],
	[4.8,8.1,"Diver: Haul away, Halric. All hands aboard."],
	[9.0,12.6,"Halric: One of you took a little silver spoon."],
	[13.4,16.8,"Diver: We put it back in her hand."],
	[18.1,20.3,"Halric: She had it in her left."],
	[23.1,28.5,"Lark: He's been sending them down to find the right."]],
	[[0.6,4.3,"Lark: I used to warm the needle in my mouth."],
	[4.9,8.3,"Vaska: Nurse. I wondered where you'd got to."],
	[9.1,12.9,"Lark: I buried you with the fever cases."],
	[13.6,17.6,"Vaska: And every morning you changed the bottles."],
	[18.3,21.6,"Vaska: Where did you think the blood was going?"],
	[24.0,28.8,"Lark: He's got my pulse. Put your hand here. Feel it."]],
	[[0.7,4.0,"Gunner: Sir, the men are still below."],
	[4.6,8.3,"Ulen: I gave them leave to go ashore."],
	[9.1,12.6,"Gunner: The hatch is locked, sir."],
	[13.5,17.8,"Ulen: Then why are you up here?"],
	[20.2,23.8,"Lark: That red cloth on the gun carriage..."],
	[24.4,28.7,"You: I know. She's stitched her initials in the corner."]],
	[[0.6,4.0,"Clerk: Would the company please stand."],
	[4.7,8.4,"You: That's our roll call. I know that cough."],
	[9.1,13.0,"Singer: I can see my boots down there."],
	[13.7,17.5,"Singer: Would you tell my feet to stand?"],
	[18.3,21.2,"Leviathan: All present."],
	[23.3,28.8,"Lark: When it draws breath again, get between the pipes."]],
	[[0.7,4.2,"Neri: Three for her. Two for me."],
	[5.0,8.4,"You: Who taught you the knock?"],
	[9.0,12.7,"Salith: The girl did. I was the water in the pipe."],
	[13.4,17.2,"Salith: I was in her mouth when she tried to call."],
	[18.0,22.3,"Neri: Will you stay till my sister gets here?"],
	[24.5,28.9,"Salith: That one costs a year. Shall I play it again?"]]
]

func subs(v:int)->Array:
	return TESTIMONY[v]

var lens:Camera3D
var old_fov:float
var old_env:Environment
var mist:Environment
var cage:Node3D
var saved:Array=[]
var rain:MultiMesh
var flesh:ImmediateMesh
var sinew:StandardMaterial3D
var surf:ShaderMaterial
var spray:MultiMesh
var skins:Dictionary={}
var gaze:Node3D
var fire:MultiMesh
var key:OmniLight3D
var rim:OmniLight3D
var v:int
var shock:float
var floor_y:float

func _ready():
	visibility_changed.connect(_release)

# film_stop hides the movie before queue_free. Release borrowed bones NOW,
# never on a deferred callback after the first gameplay pose has been set.
func _release():
	if is_visible_in_tree() or saved.is_empty():return
	for part in skins:
		if is_instance_valid(part):part.material_override=skins[part]
	skins.clear()
	for pair in saved:
		if is_instance_valid(pair[0]):
			pair[0].transform=pair[1]
			pair[0].visible=pair[2]
	if is_instance_valid(lens):
		lens.fov=old_fov
		lens.environment=old_env
	saved.clear()

func _remember(n:Node3D):
	saved.append([n,n.transform,n.visible])
	for child in n.get_children():
		if child is Node3D:_remember(child)

# Keep the gameplay anatomy, including its moving eyelids and jaw. The wet
# finish is local to this performance, never written to a shared mesh.
func _dress(boss):
	if not 'rig' in boss or not boss.rig.has('eyes'):return
	gaze=boss.rig.eyes
	var skin:=ShaderMaterial.new()
	skin.shader=Shader.new()
	skin.shader.code="""shader_type spatial;
varying vec3 tissue;
void vertex(){ tissue=VERTEX; }
void fragment(){
 vec3 p=tissue*vec3(21.,31.,24.);
 float g=dot(sin(p+2.1*sin(p.yzx*.58)),cos(p.zxy*.71))*.33;
 float folds=sin(p.y*2.1+g*6.+p.x*.8);
 float salt=dot(sin(4.3*p+folds),cos(6.1*p.yzx+g))*.33;
 float metal=smoothstep(.18,.36,COLOR.r-COLOR.b)*step(.35,COLOR.g);
 vec3 dye=COLOR.rgb*COLOR.rgb;
 float luma=dot(dye,vec3(.29,.59,.12));
 dye=mix(dye,vec3(luma),.34);
 ALBEDO=dye*(.48+.21*g+.065*folds+.17*salt);
 ROUGHNESS=.49+.13*g+.06*folds+.1*salt-.09*metal;
 SPECULAR=.32;
 METALLIC=.39*metal;
 CLEARCOAT=.17;
 CLEARCOAT_ROUGHNESS=.38;
 EMISSION=dye*(.072+(1.-COLOR.a)*1.13);
}"""
	for part in boss.rig.values():
		if part is MeshInstance3D and part.mesh:
			skins[part]=part.material_override
			part.material_override=skin

# A shallow broken wash over the existing arena. Both rings and airborne
# droplets use film time so seeking or pausing never restarts the impact.
func _wash():
	var pool:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(26,26)
	pool.mesh=plane
	pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surf=ShaderMaterial.new()
	surf.shader=Shader.new()
	surf.shader.code="""shader_type spatial;
render_mode depth_draw_never,cull_disabled;
uniform vec3 origin;
uniform float clock;
uniform float age;
varying vec2 pos;
float hash(vec2 p){ vec3 a=fract(p.xyx*.1031);a+=dot(a,a.yzx+33.33);return fract((a.x+a.y)*a.z); }
float sea(vec2 p){
 vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void vertex(){pos=VERTEX.xz;}
void fragment(){
 vec2 q=pos*vec2(1.1,2.6);
 float a=sea(q+clock*vec2(.29,-.53));
 float b=sea(q*3.9+a*2.+clock*.46);
 float c=sea(q*13.+b*2.-clock*.82);
 float r=length(pos-origin.xz)+.48*a+.17*b;
 float wave=r-1.15-max(age,0.)*4.1;
 float crest=exp(-abs(wave)*2.)*smoothstep(-.1,.23,age);
 float wake=exp(-abs(r-1.38-.24*sin(clock*3.))*2.3);
 float foam=smoothstep(.54,.96,b*.57+c*.43+.22*crest)*(.13+wake+1.3*crest);
 vec2 slope=vec2(a-.5,b-.5)+normalize(pos-origin.xz+.001)*(.26*wake+.51*crest)*sin(r*11.-clock*7.);
 NORMAL_MAP=vec3(.5+.32*slope,1.);
 ALBEDO=mix(vec3(.012,.047,.06),vec3(.46,.62,.65),foam);
 ROUGHNESS=.19+.18*b;
 EMISSION=vec3(.13,.22,.25)*foam;
 ALPHA=clamp(.23+.24*a+.76*foam,0.,.92)*(1.-smoothstep(7.,12.,length(pos)));
}"""
	surf.render_priority=3
	pool.material_override=surf
	pool.position.y=.36 if floor_y>.02 else .065
	add_child(pool)
	spray=_cloud(640,Color('b4d7db'),.65)

func _breakers(t:float,dt:float,p:Vector3):
	surf.set_shader_parameter('origin',p)
	surf.set_shader_parameter('clock',t)
	surf.set_shader_parameter('age',dt)
	for i in spray.instance_count:
		var a:=i*2.39996
		var life:=fposmod(.618*i+t*.85,1.)
		var power:=.22+.12*sin(i*4.)
		if i>118:
			life=clampf((dt-.18*sin(i*6.2))/(1.15+.34*cos(i)),0.,1.)
			power=1.42+.86*sin(7.*a)+.52*cos(i)
		var radius:=1.04+.35*cos(i*1.77)+life*(1.1+1.73*power)
		var loc:=Vector3(cos(a)*radius,4.*life*(1.-life)*power+.09,sin(a)*radius)+Vector3(p.x,0,p.z)
		var size:=sin(life*PI)*(.037+.027*sin(17.*i))
		_drop(spray,i,loc,Vector3(1,1.3+absf(life-.5)*6.,1)*size,-cos(a)*(1.-life)*1.4)

func _cloud(count:int,col:Color,glow:float)->MultiMesh:
	var m=StandardMaterial3D.new()
	m.albedo_color=col
	m.roughness=.32
	m.emission_enabled=true
	m.emission=col
	m.emission_energy_multiplier=glow
	var bead=SphereMesh.new()
	bead.radial_segments=8
	bead.rings=4
	bead.material=m
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=bead
	batch.instance_count=count
	var node=MultiMeshInstance3D.new()
	node.multimesh=batch
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return batch

func _light(c:Color)->OmniLight3D:
	var lamp=OmniLight3D.new()
	lamp.light_color=c
	lamp.omni_range=13
	add_child(lamp)
	return lamp

func _setup():
	mist=Environment.new()
	mist.background_mode=Environment.BG_COLOR
	mist.background_color=Color('091323')
	mist.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	mist.ambient_light_color=Color('6380a7')
	mist.ambient_light_energy=.35
	mist.tonemap_mode=Environment.TONE_MAPPER_ACES
	mist.tonemap_exposure=.71
	mist.adjustment_enabled=true
	mist.adjustment_saturation=.8
	mist.fog_enabled=true
	mist.fog_density=.079
	mist.fog_light_color=HUE[v].lerp(Color('193446'),.76)
	mist.fog_light_energy=.59
	mist.glow_enabled=true
	mist.glow_intensity=.48
	rain=_cloud(560,Color('91aabe'),.38)
	flesh=ImmediateMesh.new()
	var ribs:=MeshInstance3D.new()
	ribs.mesh=flesh
	add_child(ribs)
	sinew=StandardMaterial3D.new()
	sinew.cull_mode=BaseMaterial3D.CULL_DISABLED
	sinew.albedo_color=[Color('776e58'),Color('451829'),Color('682a19'),Color('254457'),Color('302438')][v]
	sinew.roughness=.43
	fire=_cloud(192,HUE[v].lerp(Color('afc6ca'),.32),1.24)
	key=_light(Color('d1dee2'))
	rim=_light(HUE[v].lerp(Color('7bafb9'),.42))
	if v==0:
		cage=Node3D.new()
		add_child(cage)
		var iron=StandardMaterial3D.new()
		iron.albedo_color=Color('674937')
		iron.metallic=.57
		for i in 22:
			var bar=MeshInstance3D.new()
			var box=BoxMesh.new()
			box.material=iron
			if i<18:
				box.size=Vector3(.029,.75,.029)
				bar.position=Vector3((i%9-4)*.195,0,.19 if i<9 else -.19)
			else:
				box.size=Vector3(1.68,.06,.46)
				bar.position.y=[-.39,-.29,.29,.39][i-18]
			bar.mesh=box
			cage.add_child(bar)

func _drop(m:MultiMesh,i:int,p:Vector3,r:Vector3,angle:=0.0):
	m.set_instance_transform(i,Transform3D(Basis(Vector3.BACK,angle)*Basis.from_scale(r),p))

func _weather(t:float):
	var wind:=.26*sin(t*.83)+shock*.65
	for i in rain.instance_count:
		var a:=i*2.39996+t*(.18 if v==4 else .045)
		var r:=1.45+fmod(i*1.321,9.0)
		var h:=fposmod(i*.3857+t*(.19+.06*sin(i) if v>=3 else -.92-.22*sin(i)),1.)
		var p:=Vector3(cos(a)*r+wind*(h-.5)*3,h*9-.25,sin(a)*r+2)
		var w:=(.008+.006*sin(i*7.9))*sin(h*PI)
		_drop(rain,i,p,Vector3(1,1.6 if v>=3 else 17,1)*w,-wind)

# A ribcage shuts; leeches trace the veins; a powder train races round the
# gun deck; opposing ranks of windpipes inflate; the pearl grows an iris.
func _apparition(t:float):
	var open:=smoothstep(0,6,t)*(1.-smoothstep(24,29,t))
	flesh.clear_surfaces()
	if cage:
		cage.position=Vector3(0,1.71-2.6*smoothstep(4.2,6.,t),1.26)
		cage.rotation.z=.11*sin(t*1.9)
	for i in 16:
		var s:=1.-2.*(i%2)
		var j:=floorf(i*.5)
		var a:=i*TAU/16
		var prev:=Vector3.ZERO
		var lateral:=Vector3.UP
		var last_width:=0.
		var last_side:=Vector3.ZERO
		var last_normal:=Vector3.ZERO
		flesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,sinew)
		for k in 18:
			var u:=k/17.
			var p:Vector3
			var w:=.17
			match v:
				0:
					var arch:=u*(1.35+open*.94+.14*sin(t+j)-.94*shock)
					p=Vector3(s*(2.6+1.85*sin(arch)+1.8*cos(arch)),(4.7-.28*j)*(1.-cos(arch))*.66,-4.7+j*1.19+.47*u)
					w=.32*(1.-.93*u)
				1:
					var coil:=a+1.72*u+.32*sin(t*2+u*7+i)
					var radius:=4.6-2.75*u+shock*u*2
					p=Vector3(cos(coil)*radius,u*(2.2+1.3*sin(t*1.7+i))+sin(u*PI)*.73,sin(coil)*radius-1.5*u)
					p.y*=1.-.87*smoothstep(-.2,1.3,p.z)
					w=.135+.04*sin(17*u-t*8)+.07*cos(u*TAU)
				2:
					var arc:=a+u*TAU/16
					var fuse:=5.8+.18*sin(arc*11+t)
					p=Vector3(cos(arc)*fuse,.07+shock*pow(sin(u*PI),2)*.23,sin(arc)*fuse)
					w=.085+.08*sin(u*PI)
				3:
					var note:=sin(t*2.2-j*.91+s)
					p=Vector3(s*(1.3+j*.63+.3*sin(u*5+t)),u*(5.9-.37*j+note+shock*2),-3.6+j*.45+.7*u*u)
					w=.24+.1*cos(u*TAU)+.08*note+.12*pow(u,9)
				4:
					var arc:=a+t*.12+u*.68
					var radius:=.35+u*3.8+.2*sin(t*2+u*8+i)
					p=Vector3(cos(arc)*radius,3.1+sin(arc)*radius*(.72+.24*cos(t)),-2.3+u*u+shock*1.8)
					w=.29*(1.-u*.89)
			p.y=.03+(p.y-.03)*open
			var d:=p-prev
			w*=open*.48*(1.+.09*sin(i*11.+u*19.))
			if k>0:
				var axis:=d.normalized() if d.length_squared()>.000001 else U
				if absf(axis.dot(lateral))>.98:lateral=Vector3.RIGHT if absf(axis.x)<.9 else U
				var normal:=axis.cross(lateral).normalized()
				lateral=normal.cross(axis)
				if k==1:
					last_side=lateral
					last_normal=normal
				for h in 9:
					var c:=cos(h*PI*.25)
					var f:=sin(h*PI*.25)
					var prior:=last_side*c+last_normal*f
					var n:=lateral*c+normal*f
					flesh.surface_set_normal(prior)
					flesh.surface_add_vertex(prev+prior*last_width)
					flesh.surface_set_normal(n)
					flesh.surface_add_vertex(p+n*w)
				last_side=lateral
				last_normal=normal
			last_width=w
			prev=p
		flesh.surface_end()
	for i in fire.instance_count:
		var u:=fposmod(i*.618+t*.49,1.)
		var a:=i*2.4+t*.61
		var r:=1.3+2.*u+shock*3
		var p:=Vector3(sin(a)*r,sin(u*PI)*(.6+shock*3),cos(a)*r)
		var w:=.019*sin(u*PI)
		match v:
			0:
				if i<6:
					p=cage.transform*Vector3((i-2.5)*.195,.07*sin(t*3+i),0)
					w=.089*(1.-smoothstep(4.4,6,t))
					_drop(fire,i,p,Vector3(w,w*1.55,w))
					continue
			1:p.y+=u*1.8
			2:
				a=t*1.8-u*minf(6.28,1.+shock*6.)
				p=Vector3(cos(a)*5.8,u*(.55+shock*5)*absf(sin(i)),sin(a)*5.8)
				w*=2.2
			3:
				p.x=1.25*(i%9-4)
				p.y=u*(3.+2.*sin(i%9+t*3.)+shock*3)
			4:
				a=i*TAU/192+t*.4
				p=Vector3(cos(a)*2.45,3.1+sin(a)*2.45*(.72+.24*cos(t)),-1.5)
				p+=Vector3(sin(i*7.),cos(i*3.),sin(i))*(.15+.22*sin(t+a*4.))
				w=.017+.014*sin(5*a+t+i)
		_drop(fire,i,p,Vector3(w,w*(1.2+shock*4),w)*open)

func _frame(eye:Vector3,target:Vector3,fov:float,roll:=0.):
	lens.global_position=to_global(eye)
	lens.look_at(to_global(target),U)
	lens.rotate_object_local(Vector3.BACK,roll)
	lens.fov=fov

func shot(g,t:float):
	if g.actors.is_empty():return
	var boss=g.actors.back()
	var knight=g.avatar
	v=g.variant_id
	lens=g.camera
	if rain==null:_setup()
	if saved.is_empty():
		old_fov=lens.fov
		old_env=lens.environment
		lens.environment=mist
		_remember(lens)
		_remember(knight)
		_remember(boss)
		_dress(boss)
	var tide=g.w.tide
	floor_y=maxf(.02,float(tide.water)-.32) if 'water' in tide else .02
	global_position=tide.points[tide.current]+U*floor_y
	if not surf:_wash()
	var dt:=t-float(IMPACT[v])
	shock=smoothstep(-.14,.14,dt)*(1.-smoothstep(.14,1.68,dt))
	mist.fog_light_energy=.7+shock*.75
	var reveal:=smoothstep(3.3,9.4,t)
	var p:=Vector3.ZERO
	var turn:=0.
	match v:
		0:p.y=-3.8*(1.-reveal)+.43*sin(reveal*PI)
		1:
			p.x=2.2*(1.-reveal)
			turn=PI*(1.-reveal)+.21*sin(t*1.5)
		2:
			p.z=-4.2*(1.-reveal)
			turn=-1.3*(1.-smoothstep(7.,11.,t))
		3:
			p.z=-5.5*(1.-reveal)
			p.y=1.1*sin(reveal*PI)
			turn=.62*sin(reveal*TAU)
		4:
			p.y=4.6*(1.-reveal)+.22*sin(t*1.8)
			turn=-1.46*(1.-reveal)
	p.z+=shock*.81
	boss.visible=true
	boss.global_position=to_global(p)
	boss.rotation=Vector3(0,PI+turn,0)
	if dt>=-.45:boss.animate('strike',clampf((dt+.45)/1.5,0,1),t)
	elif v in [2,3] and t<9.4:boss.animate('run',0,t)
	else:boss.animate('wind',.36*sin(reveal*PI)+smoothstep(-5.,-.45,dt),t)
	knight.visible=true
	knight.global_position=to_global(Vector3(-.85,0,7.4+smoothstep(0,1,dt)))
	knight.rotation=Vector3(0,-.11,0)
	knight.animate('hurt' if dt>=0 and dt<1 else ('block' if dt> -2 else 'idle'),clampf(dt,0,1),t)
	key.position=p+Vector3(-2.8,4.5,2.8)
	key.light_energy=(5.4 if v in [1,2] else 3.6)+.4*sin(t*1.3)+shock*5
	rim.position=p+Vector3(2.1,4.2,-2.3)
	rim.light_energy=16.+shock*19.+11.*exp(-absf(t-8.)*9.)
	_breakers(t,dt,p)
	_weather(t)
	_apparition(t)
	var head:=p+Vector3(0,[2.84,2.55,2.74,1.61,2.86][v],[1.05,.38,.39,1.91,.4][v])
	if gaze:
		gaze.scale.y*=.69
		head=head.lerp(to_local(gaze.global_position),.8)-U*.13
	var x:=t/4.5
	if t<4.5:
		match v:
			0:_frame(Vector3(-1.65+x*1.75,1.14,4.9-x*1.2),Vector3(.12,1.7,1.26),35,-.04)
			1:_frame(Vector3(-3+x,.69,3),Vector3(1.4,.97+x,0),40,.16-x*.16)
			2:_frame(Vector3(1+x*3,13-x*4,1),Vector3(0,0,-1),57,x*.45)
			3:_frame(Vector3(5-x*3,4.8,2),Vector3(0,2.4,-3),52,-.21)
			4:_frame(Vector3(.15,1.4,4+x),p+U*2,47,.45-x*.45)
	elif t<9.:
		x-=1
		var arc:=float([-.9,1.25,-1.4,.87,-.62][v])*(1.-x)
		var focus:=p+U*1.96
		focus.y=maxf(.71,focus.y)
		_frame(p*Vector3(1,0,1)+Vector3(sin(arc)*6,.78+x*1.3,cos(arc)*6),focus,54-x*13,.08*sin(arc))
	elif t<13.4:
		x=(t-9.)/4.4
		var wide:=1.48 if v in [0,3] else 1.
		_frame(head+Vector3(2.05-1.34*x,.17-.6*x,2.62-.49*x)*wide,head+Vector3(.16,-.03,0),33.-4*x,.023)
	elif t<17.8:
		x=(t-13.4)/4.4
		match v:
			0:_frame(Vector3(-3.7+x,1.04,4.6),Vector3(-1.28,1.32,7.4),39.-5*x,-.04*x)
			1:_frame(Vector3(2.6-x,.81,3.9),Vector3(-.21,1.14,7.4),37.-6*x,.045*x)
			2:_frame(Vector3(2+x,9.-4*x,4),Vector3(0,.5,3),62,x*.25)
			3:_frame(Vector3(-5+3*x,1.1,4),Vector3(-1,2.5,-1.6),52.-10*x,-.09)
			4:_frame(Vector3(-3.25+x,1.16,9.8),Vector3(.24,2.12,0),35.-6*x,.03)
	elif dt<1.7:
		x=(t-17.8)/(float(IMPACT[v])+1.7-17.8)
		var side:=float([-1,1,-1,1,-1][v])
		_frame(Vector3(side*(3.8-4*x),.74+shock*.11*sin(t*48),6.6-x*2+shock),p+U*(1.9+.33*x),49.+shock*13,side*.09*(1.-x)+shock*.035*sin(t*39))
	elif t<26.:
		x=(dt-1.7)/(24.3-float(IMPACT[v]))
		_frame(head+Vector3(-2.4+x*.87,-.47,2.38),head-Vector3(.14,.07,0),38.-x*6,-.043+x*.04)
	else:
		x=(t-26.)*.25
		_frame(Vector3(2.35+x*1.7,1.57+x*2.14,11.8+3.4*x),Vector3(-.38,1.61,2.2),36+15*x)

extends Node3D
## The second surety. The controller owns entry, subtitles and the return to play.
const LENGTH = 42.0
const SUBS = [
 [2.2,5.4,"HALWEN   •   You held her still. Do you remember why?"],
 [5.8,8.6,"YOU   •   I thought they were hurting her."],
 [9.1,11.7,"HALWEN   •   Listen under the hammer."],
 [12.2,15.3,"THE BELL   •   Who stands surety for this crown?"],
 [16.1,18.2,"ISTRA   •   My company."],
 [19.0,22.1,"YOU   •   She looked right at me when she said it."],
 [22.7,25.8,"HALWEN   •   I looked at mine, too."],
 [26.5,29.7,"HALWEN   •   Cut me open. Call the roll."],
 [30.2,33.7,"HALWEN   •   Miss one name and you may start again."],
 [34.0,37.3,"HALWEN   •   A god has every night there is."],
 [37.7,39.7,"YOU   •   And the men?"],
 [39.9,41.9,"HALWEN   •   They have to stay."]
]
const Y=Vector3.UP
const Z=Vector3.BACK
var saved=[]
var lens:Camera3D
var prior_environment:Environment
var focal:float
var captain
var wings=[]
var crown:Node3D
var choir=[]
var backlight:OmniLight3D
var burst:Node3D
var ink:ShaderMaterial
var gold:StandardMaterial3D
var bone:StandardMaterial3D
var blood:StandardMaterial3D
var bead=SphereMesh.new()
var thorn=CylinderMesh.new()

func _remember(n:Node3D):
 saved.append([n,n.transform,n.visible])
 for c in n.get_children():
  if c is Node3D:_remember(c)

func _restore():
 if is_instance_valid(lens):
  lens.fov=focal
  lens.environment=prior_environment
 for item in saved:
  if is_instance_valid(item[0]):
   item[0].transform=item[1]
   item[0].visible=item[2]
 saved.clear()
 lens=null

func _exit_tree():_restore()
func _on_visibility_changed():
 if not visible:_restore()

func _pivot(parent,p:Vector3)->Node3D:
 var n=Node3D.new()
 parent.add_child(n)
 n.position=p
 return n

func _pigment(hex:String,power:float):
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(hex)
 m.emission_enabled=true
 m.emission=m.albedo_color
 m.emission_energy_multiplier=power
 return m

func _mesh(parent,mesh,material,p:Vector3,size:Vector3):
 var n=MeshInstance3D.new()
 n.mesh=mesh
 n.material_override=material
 n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(n)
 n.position=p
 n.scale=size
 return n

func _spine(parent,a:Vector3,b:Vector3,w:float,m):
 var n=_mesh(parent,thorn,m,(a+b)*.5,Vector3(w,a.distance_to(b),w))
 n.quaternion=Quaternion(Y,(b-a).normalized())

func _ring(parent,p:Vector3,r:float,w:float,m):
 var tor=TorusMesh.new()
 tor.inner_radius=r-w
 tor.outer_radius=r+w
 tor.rings=80
 tor.ring_segments=8
 return _mesh(parent,tor,m,p,Vector3.ONE)

# Bent flight feathers beneath a shorter mantle. UV2 carries the individual
# wear seed and the vane's length/width ratio for undistorted corneas.
func _wing(side:int,row:int):
 var wing=_pivot(self,Vector3(side*.72,4.55-row*.58,-1.15-row*.1))
 wings.append(wing)
 var surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rng=RandomNumberGenerator.new()
 rng.seed=375+row*27+side
 for layer in 2:
  var count=15 if layer==0 else 9
  for i in count:
   var u=float(i)/(count-1)
   var seed_value=rng.randf()
   var watch=layer==1 and i in [1,4,7]
   var start=Vector3(side*(.06+3.9*u),1.95*u*u,.37*layer+i*.014)
   var reach=rng.randf_range(.74,1.12) if layer==0 else rng.randf_range(.46,.59)
   if layer==0 and i==12:reach=.52
   var shaft=Vector3(side*(1.72+2.15*u),-2.65+4.5*u+.26*sin(i*4.2),-.36)*reach
   var normal=Vector3(-shaft.y,shaft.x,0).normalized()*side
   var breadth=.46 if watch else .35+seed_value*.07
   var bend=rng.randf_range(.18,.42)*reach
   var ratio=shaft.length()/breadth if watch else 0.
   for j in 14:
    for col in 2:
     for k in [0,1,2,2,1,3]:
      var v=(j+(k>>1))/14.
      var across=float(col+k%2)-1.
      var curve=sin(v*PI)
      var width=breadth*pow(maxf(.0,sin(.65+v*(PI-.65))),.71)
      surface.set_uv(Vector2(.5+.5*across,v))
      surface.set_uv2(Vector2(seed_value,ratio))
      surface.add_vertex(start+shaft*v+normal*(across*width-bend*curve)+Z*(.18*curve+.055*(1.-absf(across))))
 _mesh(wing,surface.commit(),ink,Vector3.ZERO,Vector3.ONE)

func _light(p:Vector3,tint:String,energy:float,r:float):
 var l=OmniLight3D.new()
 add_child(l)
 l.position=p
 l.light_color=Color(tint)
 l.light_energy=energy
 l.omni_range=r
 return l

func _stage(g):
 lens=g.camera
 focal=lens.fov
 prior_environment=lens.environment
 var env=prior_environment if prior_environment else lens.get_world_3d().environment
 var grade=env.duplicate() if env else Environment.new()
 grade.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 grade.tonemap_exposure=.64
 grade.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 grade.ambient_light_color=Color('96a5bc')
 grade.ambient_light_energy=.3
 grade.glow_enabled=false
 grade.fog_enabled=false
 lens.environment=grade
 for actor in [lens,g.avatar,g.actors.back()]:_remember(actor)
 if not visibility_changed.is_connected(_on_visibility_changed):visibility_changed.connect(_on_visibility_changed)
 # A separate patch of sky keeps the vision clear of live bridge obstacles and projectiles.
 global_position=g.w.foes.back().at+Y*240.
 captain=preload("res://captain.gd").new()
 add_child(captain)
 gold=_pigment("b78a54",.47)
 bone=_pigment("ebcf98",.72)
 blood=_pigment("492328",.12)
 bead.radial_segments=14
 bead.rings=8
 thorn.top_radius=0
 thorn.bottom_radius=.5
 thorn.height=1
 thorn.radial_segments=6
 ink=ShaderMaterial.new()
 ink.shader=Shader.new()
 ink.shader.code="""
shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform float clock;
float hash(float q){return fract(sin(q*71.31)*4135.78);}
void fragment(){
 float s=UV2.x, u=UV.x*2.-1., x=abs(u), y=UV.y;
 float rake=y*34.-x*(3.3-1.8*y)+s*17.+.17*sin(16.*y+s*8.);
 float chip=hash(floor(rake)+s*37.+sign(u));
 float split=pow(chip,9.)*smoothstep(.2,.8,y);
 float edge=.99-.11*chip-.51*split*(1.-fract(rake));
 if(x>edge || y>1.-.19*step(.86,s)*hash(floor(u*12.)+s))discard;
 float furrow=rake*2.6;
 float groove=.5+.5*sin(furrow*6.283)/(1.+fwidth(furrow)*2.);
 float sheen=pow(max(0.,sin(4.*y+u*1.7+s*5.)),4.);
 vec3 pulp=mix(vec3(.005,.006,.011),vec3(.052,.076,.094),sheen*.7+.3*y);
 pulp*=(.48+.62*groove+.34*chip)*(.54+.46*smoothstep(.0,.35,y));
 pulp+=vec3(.11,.087,.066)*(1.-smoothstep(.0,.036*(1.-y),x))*(1.-y);
 pulp+=vec3(.17,.129,.082)*smoothstep(edge-.055,edge,x)*chip;
 if(UV2.y>0.){
  float h=(y-.43)*UV2.y+.063*sin(4.*u+s*8.);
  float blink=smoothstep(.015,.15,abs(sin(clock*.83+s*6.)));
  float lid=(.41-.89*u*u)*blink-abs(h)-.12*u*u;
  float wrinkle=.5+.5*sin(57.*lid+sin(u*28.+s)*.8);
  vec3 tissue=vec3(.155,.058,.036)*(.35+.38*wrinkle+.24*chip);
  pulp=mix(pulp,tissue,(1.-smoothstep(.02,.23,abs(lid)))*(1.-smoothstep(.58,.8,x)));
  if(lid>0.){
   vec2 p=vec2(u+.066*sin(clock*1.3+s),h-.022*cos(clock+s));
   float a=atan(p.y,p.x), r=length(p);
   float fibers=.5+.24*sin(47.*a+sin(12.*r))+.26*sin(a*79.-r*17.);
   float vein=pow(abs(sin(a*8.+r*4.+.42*sin(r*31.+s))),19.);
   vec3 sclera=mix(vec3(.38,.282,.206),vec3(.16,.047,.029),.62*vein+.51*x);
   vec3 iris=mix(vec3(.019,.027,.022),vec3(.205,.21,.125),fibers);
   iris+=vec3(.22,.089,.018)*exp(-abs(r-.18-.03*fibers)*32.);
   iris*=1.-.87*smoothstep(.235,.31,r);
   iris=mix(vec3(.003,.002,.004),iris,smoothstep(.116,.148,r+.01*fibers));
   vec3 eye=mix(iris,sclera,smoothstep(.31,.336,r));
   eye*=.18+.82*smoothstep(.0,.18,lid);
   eye+=vec3(.86,.84,.71)*exp(-495.*dot(p+vec2(.103,.108),p+vec2(.103,.108)));
   pulp=mix(vec3(.016,.004,.004),eye,smoothstep(.0,.043,lid));
  }
 }
 ALBEDO=pulp;
}"""
 var sky=ShaderMaterial.new()
 sky.shader=Shader.new()
 sky.shader.code="""
shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
varying vec3 ray;
void vertex(){ray=VERTEX;}
void fragment(){
 vec3 n=normalize(ray);
 float d=length(n-normalize(vec3(0.,.21,-1.)));
 float angle=atan(n.y-.21,n.x);
 float streak=fract(sin(floor(angle*345.))*618.27);
 float dust=fract(sin(dot(floor(FRAGCOORD.xy),vec2(72.3,31.8)))*1564.);
 vec3 col=mix(vec3(.023,.026,.044),vec3(.29,.113,.067),exp(-abs(n.y-.13)*3.));
 col+=vec3(.24,.12,.065)*exp(-abs(d-.39)*6.)*streak;
 if(d<.39)col=vec3(.79,.45,.21);
 if(d<.382)col=vec3(.018,.011,.019);
 ALBEDO=col*(.73+.38*dust);
}"""
 var dome=SphereMesh.new()
 _mesh(self,dome,sky,Vector3.ZERO,Vector3.ONE*90.)
 var floor_mat=_pigment("170d19",.2)
 _mesh(self,PlaneMesh.new(),floor_mat,Vector3.ZERO,Vector3(24,1,24))
 for i in 9:_ring(self,Y*.01,1.4+i*.88,.009,blood)
 for row in 3:
  for s in [-1,1]:_wing(s,row)
 crown=_pivot(self,Vector3.ZERO)
 _ring(crown,Vector3.ZERO,.285,.015,gold)
 _ring(crown,Y*.047,.29,.007,bone)
 for i in 18:
  var dir=Z.rotated(Y,i*TAU/18.)
  _spine(crown,dir*.28,dir*.37+Y*(.31 if i%3==0 else .17),.075,gold)
  _mesh(crown,bead,blood,dir*.3+Y*.034,Vector3(.042,.073,.042))
 for i in 6:
  var thread=_pivot(self,Vector3.ZERO)
  choir.append(thread)
  _spine(thread,Vector3.ZERO,Y*11,.019,gold)
  _mesh(thread,bead,blood,Vector3.ZERO,Vector3(.15,.25,.15))
  _ring(thread,Vector3.ZERO,.115,.008,gold).rotation.x=PI*.5
 burst=_pivot(self,Vector3.ZERO)
 for i in 42:
  var d=Y.rotated(Z,i*2.4).rotated(Y,i*.74)
  _spine(burst,d*.08,d*(.7+1.7*absf(sin(i*32.))),.025,bone if i%2 else gold)
 backlight=_light(Vector3(0,4,-2),"ff985d",3,12)
 _light(Vector3(3,6,3),"ffd4a4",2.2,11)
 _light(Vector3(-3,3,4),"a5c9ff",.94,10)

func _frame(eye:Vector3,aim:Vector3,fov:float,roll:=0.):
 lens.global_position=to_global(eye)
 lens.look_at(to_global(aim),Y)
 lens.rotate_object_local(Z,roll)
 lens.fov=fov

func shot(g,t:float):
 if t>=LENGTH:
  hide()
  return
 if lens==null:_stage(g)
 var k=g.avatar
 var b=g.actors.back()
 var memory=t>=10. and t<22.5
 captain.visible=memory
 b.visible=not memory
 k.visible=not memory or t>=18.6
 ink.set_shader_parameter("clock",t)
 var unfurl=smoothstep(3.2,6.2,t)-smoothstep(38.7,40.4,t)
 for i in wings.size():
  var side=1 if i%2 else -1
  var wing=wings[i]
  wing.rotation=Vector3(.15*sin(t+i),side*(1.45*(1.-unfurl)+.13*sin(t*1.45+i)),side*(.28-.52*floori(i/2.)+.065*sin(t*2.)))
  wing.scale=Vector3.ONE*(.24+.76*unfurl)
  wing.visible=unfurl>.001
 var parry=smoothstep(.24,1.27,t)-smoothstep(1.45,2.25,t)
 var rush=smoothstep(38.3,39.84,t)-smoothstep(40.05,41.77,t)
 var recoil=smoothstep(1.31,2.24,t)-smoothstep(3.,4.6,t)
 var hero=Vector3(-.74-.8*recoil+.55*rush,0,4.85-2.72*parry-2.65*rush+1.1*recoil)
 k.global_position=to_global(hero)
 k.rotation=Vector3(0,-.18+.18*rush,0)
 b.global_position=global_position
 b.rotation=Vector3(0,PI-.12,0)
 if t<1.08:b.animate("wind",t/1.08,t)
 elif t<2.8:b.animate("strike",(t-1.08)/1.72,t)
 elif t<39.87:b.animate("wind",.82*unfurl,t)
 else:b.animate("hurt",(t-39.87)/2.13,t)
 if t<.96 or (t>=38.3 and t<39.34):k.animate("run",0,t)
 elif t<1.45:k.animate("block",0,t)
 elif t<3.4:k.animate("hurt",(t-1.45)/1.95,t)
 elif t>=39.34:k.animate("heavy",minf(1.,(t-39.34)/1.21),t)
 else:
  k.animate("idle",0,t)
  k.torso.rotation.x+=.16-.35*smoothstep(30.,35.,t)+.28*smoothstep(36.,38.,t)
 var impact=t-39.87 if t>30 else t-1.34
 burst.visible=impact>=0 and impact<.43
 burst.position=Vector3(-.52,1.38,1.55) if t<30. else Vector3(0,1.5,.97)
 burst.scale=Vector3.ONE*(.5+.53*sin(PI*clampf(impact/.43,0.,1.)))
 backlight.light_energy=2.8+1.1*sin(t*1.3)+(8. if burst.visible else 0.)
 var vow=smoothstep(15.5,16.85,t)
 captain.position=Vector3(0,.14*vow,3.05)
 captain.rotation.y=PI-.55+.54*smoothstep(12.,15.,t)
 captain.animate("idle",0,t)
 captain.rig.head.rotation.x+=-.45+.64*smoothstep(11.,14.,t)-.41*vow
 captain.rig.head.rotation.y+=.49*(1.-smoothstep(13.3,15.7,t))
 captain.rig["arm-1"].rotation.x+=1.35*vow
 var face:Vector3=to_local(captain.rig.head.global_position)+Y*.075
 crown.visible=memory or (t>=29. and t<39.6)
 crown.position=face+Y*(1.02-.71*vow) if memory else Vector3(hero.x,4.55-2.56*smoothstep(29.,35.6,t),hero.z-.11)
 crown.rotation=Vector3(.12*sin(t),t*.49,.08*cos(t))
 crown.scale=Vector3.ONE*(1.-.98*smoothstep(38.,39.6,t))
 for i in choir.size():
  var cord=choir[i]
  var pull=smoothstep(16.15+.17*i,18.7+.17*i,t)
  cord.visible=t>=10. and t<38.3
  var dir=Z.rotated(Y,TAU*i/6.+.23*t)
  cord.position=crown.position+dir*(1.32-1.02*pull)-Y*(1.96*(1.-pull)) if memory else Vector3(0,2.+.36*sin(i+t),2.5)+dir*2.3
  if t>=22.5 and t<26.3:cord.position.z=-2.2
 # Cut on the block, then let Istra's silence hold before the six pledges rise.
 if t<1.34:_frame(Vector3(5.4-t,.55,4.1),Vector3(0,2.35,2.1),55.,-.09)
 elif t<3.6:_frame(hero+Vector3(2.6,.64,1.45),hero+Y*1.15-Z*.37,43.,.12*recoil)
 elif t<10.:_frame(Vector3(1.45-.31*(t-3.6),1.05,10.4-.41*(t-3.6)),Y*3.42,49.-(t-3.6)*1.5)
 elif t<14.:_frame(face+Vector3(1.84-.24*(t-10.),-.33,3.5),face+Y*.43,43.-2.*(t-10.))
 elif t<18.6:_frame(face+Vector3(-.39+.09*(t-14.),.1,2.06-.073*(t-14.)),face+Y*(.1+.065*vow),33.,-.045*vow)
 elif t<22.5:_frame(Vector3(-1.73+.11*(t-18.6),1.72,2.72),hero+Y*1.54,32.-1.5*(t-18.6))
 elif t<26.3:_frame(Vector3(-1.85+.42*(t-22.5),3.84,6.7),Y*4.51,42.-1.7*(t-22.5))
 elif t<30.:_frame(Vector3(7.6,5.3-.84*(t-26.3),6.3),Vector3(0,2.73,1.95),54.,.045)
 elif t<34.:_frame(Vector3(-2.7+.35*(t-30.),1.3,9.3),hero+Y*(2.35-.13*(t-30.)),49.)
 elif t<38.3:_frame(hero+Vector3(1.39-.16*(t-34.),1.42,-1.98),hero+Y*1.83,36.)
 else:_frame(Vector3(4.45+.7*(t-38.3),.58,3.85),Vector3(0,1.94,2.04),47.+10.*smoothstep(40.,42.,t),-.09*rush)

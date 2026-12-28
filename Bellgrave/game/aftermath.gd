extends Node3D
## Bell Bridge. All blocking is in bridge metres, south bank at +Z.
const LENGTH = 48.0
const Book = preload("res://snowbook.gd")
const Person = preload("res://pilgrim.gd")
const PASS = 1 << 17
const Y = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const SNOW = "b9d3e2"
const STONE = "394159"
const IRON = "1e2130"
const GOLD = "c78c43"
const LIGHT = "ffbc62"
const SILK = "e1faff"
var lens:Camera3D
var hero
var lark
var keeper
var saved=[]
var layers=[]
var people=[]
var bells=[]
var strands=[]
var floes=[]
var banks=[]
var lanterns=[]
var materials={}
var thread:Node3D
var card:Node3D
var handbell:Node3D
var snow:MultiMesh
var drift_mat:ShaderMaterial
var light:DirectionalLight3D
var v:int

func subs(variant:int)->Array:
 var times=[[1.,7.,16.,25.,39.],[1.,10.,18.,30.,39.],[1.,9.,18.,27.,37.]][variant]
 var lines=[]
 for i in 5:
  lines.append([times[i],minf(times[i]+8.6,times[i+1]-.45 if i<4 else 47.4),Book.WINTER_END[variant][i]])
 return lines

func _exit_tree():
 if is_instance_valid(lens) and saved:
  lens.cull_mask=saved[0]
  lens.environment=saved[1]
  lens.fov=saved[2]
  lens.near=saved[3]
  lens.global_transform=saved[4]
 if is_instance_valid(hero) and saved:
  hero.global_transform=saved[5]
  hero.visible=saved[6]
  hero.blade.visible=saved[7]
  hero.animate('idle',0,0)
 for row in layers:
  if is_instance_valid(row[0]): row[0].layers=row[1]

func _group(parent,p):
 var n=Node3D.new()
 parent.add_child(n)
 n.position=p
 return n

func _mesh(parent,p,m,c):
 var n=MeshInstance3D.new()
 parent.add_child(n)
 n.position=p
 n.mesh=m
 if not materials.has(c):
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color(c)
  if c in [LIGHT,SILK]:
   mat.emission_enabled=true
   mat.emission=Color(c)
   mat.emission_energy_multiplier=3. if c==LIGHT else .85
  if c==GOLD:
   mat.metallic=.54
   mat.roughness=.32
  materials[c]=mat
 n.material_override=materials[c]
 return n

func _box(parent,p,size,c):
 var m=BoxMesh.new()
 m.size=size
 return _mesh(parent,p,m,c)

func _lathe(parent,p,a,b,h,c,sides=24):
 var m=CylinderMesh.new()
 m.top_radius=a
 m.bottom_radius=b
 m.height=h
 m.radial_segments=sides
 return _mesh(parent,p,m,c)

func _bell(parent,p,size):
 var b=_group(parent,p)
 b.scale=Vector3.ONE*size
 for row in [[0,.1,.1,.28,IRON],[-.18,.21,.38,.12,GOLD],[-.46,.38,.46,.45,'81502f'],[-.75,.46,.62,.15,GOLD],[-.85,.62,.66,.066,GOLD],[-.891,.61,.60,.02,IRON],[-.34,.4,.41,.028,GOLD],[-.63,.45,.46,.025,GOLD],[-.92,.09,.11,.18,IRON],[-1.04,.15,.12,.14,GOLD]]:
  _lathe(b,Y*row[0],row[1],row[2],row[3],row[4])
 for j in 14:
  var d=_group(b,Vector3.ZERO)
  d.rotation.y=j*TAU/14
  _box(d,Z*.428-Y*.515,Vector3(.085,.085,.035),GOLD).rotation.z=PI/4
 return b

func _tower(p,h):
 var n=_group(self,p)
 _lathe(n,Y*(h*.5-6),2.25,3.,h+12,STONE,8)
 for i in 4:
  _lathe(n,Y*(h-.38*i),2.63-.12*i,2.51-.12*i,.22,GOLD if i==1 else IRON,8)
 for i in 8:
  var d=_group(n,Y*h)
  d.rotation.y=i*TAU/8
  _box(d,Z*2.18+Y*2.4,Vector3(.32,4.8,.45),IRON)
  _lathe(d,Z*2.18+Y*5.6,.01,.36,2.8,GOLD,6)
  for k in 3:
   _box(d,Z*2.31-Y*(2.6+k*3.4),Vector3(.24,1.7,.18),LIGHT)
  for s in [-1,1]:
   _box(d,Z*2.1+Y*3.98+X*s*.46,Vector3(.15,1.75,.18),GOLD).rotation.z=-s*.7
 _lathe(n,Y*(h+4.8),2.75,2.65,.38,IRON,8)
 _lathe(n,Y*(h+8.55),.04,2.67,7.2,'495674',8)
 _lathe(n,Y*(h+12.6),.01,.21,2.2,GOLD,8)
 bells.append(_bell(n,Y*(h+4.5),2.6))

func _bridge():
 _box(self,-Y*.77,Vector3(8.4,1.42,58),IRON)
 _box(self,-Y*6,Vector3(270,.16,270),'284961')
 var rng=RandomNumberGenerator.new()
 rng.seed=834
 for i in 58:
  for j in 7:
   _box(self,Vector3((j-3)*1.18,-.052,i-28.5),Vector3(1.17,.1,.989),['647284','566477','697889'][rng.randi_range(0,2)])
 for s in [-1,1]:
  for i in 29:
   var p=Vector3(s*3.94,0,i*2-28)
   _box(self,p+Y*.3,Vector3(.48,.68,1.99),STONE)
   _box(self,p+Y*.67,Vector3(.56,.09,1.99),SNOW)
   if i%3==2:
    _lathe(self,p+Y*.68,.23,.35,1.56,IRON,8)
    var lamp=_group(self,p+Y*1.46)
    lanterns.append(lamp)
    _lathe(lamp,Y*.21,.125,.125,.42,LIGHT,8)
    _lathe(lamp,Y*.61,0,.25,.4,GOLD,8)
   var bank=_lathe(self,Vector3(s*3.45,.015,p.z),.67,1,.28,SNOW,9)
   bank.scale=Vector3(rng.randf_range(1.6,2.35),rng.randf_range(.48,1.3),1.65)
   banks.append(bank)
  for i in 6:
   _tower(Vector3(s*(8+4*(i%3)),0,-24+i*9),[12,5,8,4,9,6][i])
  for i in 44:
   var p=Vector3(s*rng.randf_range(20,61),0,rng.randf_range(-65,65))
   var h=rng.randf_range(1,21)
   _lathe(self,p+Y*(h*.5-4),3,3,h+8,STONE,6)
   _lathe(self,p+Y*(h+5),.01,3.7,10,IRON,6)
  for i in 24:
   var ice=_lathe(self,Vector3(s*rng.randf_range(5,19),-5.85,rng.randf_range(-26,26)),1.1,1.25,.53,SNOW,5)
   ice.scale.z=rng.randf_range(.4,2.)
   floes.append([ice,ice.position])
 for i in 15:
  strands.append(_box(self,Vector3.ZERO,Vector3(.026,.026,1),SILK))
 snow=MultiMesh.new()
 snow.transform_format=MultiMesh.TRANSFORM_3D
 var flake=BoxMesh.new()
 flake.size=Vector3(.022,.028,.02)
 drift_mat=ShaderMaterial.new()
 drift_mat.shader=Shader.new()
 drift_mat.shader.code="""
shader_type spatial;
render_mode unshaded;
uniform float clock;
void vertex(){
 float i=float(INSTANCE_ID);
 VERTEX.y+=mod(i*.617-clock*(.48+.31*sin(i)),14.)-7.;
 VERTEX.x+=1.2*sin(i+.61*clock);
}
void fragment(){ ALBEDO=vec3(.76,.85,1.); }
"""
 flake.material=drift_mat
 snow.mesh=flake
 snow.instance_count=2400
 for i in snow.instance_count:
  snow.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(rng.randf_range(-16,16),rng.randf_range(-8,22),rng.randf_range(-25,25))))
 var veil=MultiMeshInstance3D.new()
 veil.multimesh=snow
 add_child(veil)

func _actor(kind):
 var a=Person.new()
 a.kind=kind
 add_child(a)
 return a

func _suture_sleeve():
 # Replace only this instance's torch sleeve; keep the shared pilgrim archive intact.
 lark.wick.visible=false
 lark.st=SurfaceTool.new()
 lark.st.begin(Mesh.PRIMITIVE_TRIANGLES)
 lark.offset=Vector3.ZERO
 var elbow=Vector3(.073,-.288,-.047)
 var palm=Vector3(.18,-.13,-.34)
 lark._rod(Vector3.ZERO,elbow,.105,.073,lark.cloth)
 lark._rod(elbow,palm,.073,.044,lark.HIDE)
 for j in 9:
  lark._rod(elbow.lerp(palm,.1*j),elbow.lerp(palm,.1*j+.095),.076-.003*j,.073-.003*j,lark.RAG)
 lark._oval(palm,.061,.055,.055,lark.flesh)
 lark.arms[1].mesh=lark.st.commit()
 lark.st=null

func _stage(g):
 global_position=g.w.city.points[31]
 lens=g.camera
 hero=g.avatar
 saved=[lens.cull_mask,lens.environment,lens.fov,lens.near,lens.global_transform,hero.global_transform,hero.visible,hero.blade.visible]
 var mercy=g.w.laws.count(0)
 v=0 if mercy<2 else (1 if mercy<3 else 2)
 var env=Environment.new()
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 var sky=ProceduralSkyMaterial.new()
 sky.sky_top_color=Color(['151628','162748','346592'][v])
 sky.sky_horizon_color=Color(['dc755c','a8c3ec','ffddab'][v])
 sky.sky_curve=.26
 sky.ground_horizon_color=sky.sky_horizon_color
 env.sky.sky_material=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color('c4d4ff')
 env.ambient_light_energy=.52
 env.fog_enabled=true
 env.fog_light_color=sky.sky_horizon_color
 env.fog_density=.014
 env.glow_enabled=true
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 lens.environment=env
 lens.cull_mask=PASS
 lens.near=.035
 light=DirectionalLight3D.new()
 light.light_color=Color(['ff8262','ffe1bd','ffcf89'][v])
 light.rotation_degrees=Vector3(-24,32,0)
 light.shadow_enabled=true
 light.directional_shadow_max_distance=48
 add_child(light)
 _bridge()
 lark=_actor(0)
 if v==1: _suture_sleeve()
 keeper=_actor(1)
 keeper.position=Vector3(.1,0,-13)
 keeper.rotation.y=PI
 handbell=_bell(keeper.arms[1],Vector3(-.16,-.18,-.27),.39)
 card=_box(lark.arms[1],Vector3(.18,-.13,-.34),Vector3(.17,.19,.043),'a76637')
 for i in 6: _box(card,Y*(.012*i-.035),Vector3(.18,.009,.053),SILK)
 card.visible=v==1
 thread=_box(self,Vector3.ZERO,Vector3(.009,.009,1),SILK)
 for i in 10:
  var a=_actor(2 if i%4!=3 else 1)
  a.scale=Vector3.ONE*(.77+.075*(i%5))
  people.append(a)
  if v==2 and a.kind==2:
   _box(a.arms[1],Vector3(.09,-1.195,-.31),Vector3(.37,.31,.044),'8c9cac')
 for n in find_children('*','VisualInstance3D',true,false):
  n.layers=PASS
  if n is Light3D: n.light_cull_mask=PASS
 for n in hero.find_children('*','GeometryInstance3D',true,false):
  layers.append([n,n.layers])
  n.layers=PASS

func _line(n,a,b):
 n.position=(a+b)*.5
 n.basis=Basis.looking_at((b-a).normalized(),Y)
 n.scale.z=maxf(.001,a.distance_to(b))

func _weather(t):
 light.light_energy=[1.1,1.6,2.6][v]*(.74+.26*smoothstep(4.,28.,t))
 drift_mat.set_shader_parameter('clock',t)
 for i in bells.size():
  bells[i].rotation.z=(.16+.14*v)*sin(2.18*t+i)*smoothstep(1.,5.,t)*(1.-smoothstep(8.,34.,t) if v==0 else 1.)
 for i in lanterns.size():
  lanterns[i].visible=v!=0 or lanterns[i].position.z<8-t*.49 or i%4==0
 for i in strands.size():
  var f=smoothstep(.12*i,5.+.16*i,t)
  var z=8-i*1.25
  var s=1 if i%2 else -1
  var a=Vector3(-3.9,1.28+.56*sin(i),z)
  var b=Vector3(3.9,1.36+.48*cos(i),z-4)
  var drift=Vector3(s*f*13,f*(1.4*sin(i+t*2)-7*f),f*3)
  _line(strands[i],a+drift,b+drift+Y*f*sin(i+t))
 for i in floes.size():
  var ice=floes[i][0]
  ice.position=floes[i][1]+Vector3(signf(floes[i][1].x)*smoothstep(.2,7.,t)*2,.13*sin(t+i),t*.19)
  ice.rotation=Vector3(.1*sin(i+t),i+t*.08,.15*cos(t+i))
 for i in banks.size():
  var b=banks[i]
  b.position.x=signf(b.position.x)*(3.45 if v!=2 else 2.1+1.56*smoothstep(2.,8.,t+b.position.z*.27))

func _crowd(t):
 for i in people.size():
  var a=people[i]
  var s=1 if i%2 else -1
  var z=4.-floori(i*.5)*2.65
  var recoil=smoothstep(6.+i*.56,7.8+i*.56,t)
  var up=smoothstep(27.+i*.4,30.+i*.4,t)
  var bow=recoil*(1.-up)
  var clear=smoothstep(2.+i*.36,8.+i*.36,t)
  if v==0:
   a.position=Vector3(s*(.94+1.52*recoil),-.19*bow,z)
   a.rotation.y=s*(2.84-1.33*recoil)
   a.animate('bow',bow,t+i)
   a.skull.rotation.y+=s*.43*up
  elif v==1:
   a.position=Vector3(s*(1.76+.16*sin(i)),0,z-2.)
   a.rotation.y=s*2.17
   a.animate('idle',0,t+i)
   a.skull.rotation.y+=s*.53*sin(t*.32+i)
  else:
   a.position=Vector3(s*(1.28+.92*clear),0,z)
   a.rotation.y=s*1.61
   var dig=(.5+.5*sin(3.24*t+i))*(1.-smoothstep(10.,16.,t))
   a.animate('bow',dig,t+i)
   a.arms[1].rotation.x+=.58*dig
   a.skull.rotation.y+=s*.65*sin(t*.17+i*.3)

func _act(t):
 var walk=0.
 var turn=0.
 var side=0.
 var join=0.
 if v==0:
  walk=clampf((t-4.)/16.,0,1)*.53+clampf((t-23.)/16.,0,1)*.47
  turn=smoothstep(17.,20.,t)*(1.-smoothstep(22.,25.,t))
  lark.position=Vector3(-.6,0,8.-10.*clampf((t-9.)/20.,0,1))
  lark.rotation.y=-2.65*smoothstep(22.,26.,t)
  lark.animate('walk' if t>9 and t<29 else 'talk',0,t*.55)
  lark.arms[1].rotation.z+=.92*smoothstep(25.,28.,t)*(1.-smoothstep(32.,36.,t))
 elif v==1:
  walk=.48
  side=.71
  turn=smoothstep(6.,10.,t)*(1.-smoothstep(36.,41.,t))
  lark.position=Vector3(-.68,0,-.68)
  lark.rotation.y=-1.32*turn
  lark.animate('talk',0,t)
  lark.arms[1].rotation.x+=.43+.26*sin(4*t)*(1.-smoothstep(6.,10.,t))+.47*smoothstep(29.,33.,t)*(1.-smoothstep(34.,37.,t))
 else:
  walk=.56*clampf((t-2.)/12.,0,1)+.44*clampf((t-39.)/9.,0,1)
  side=.51
  turn=.68*smoothstep(15.,19.,t)*(1.-smoothstep(32.,38.,t))
  join=smoothstep(34.,39.,t)
  lark.position=Vector3(-1.73+1.16*join,0,7.-9.*clampf((t-5.)/13.,0,1)-7.6*clampf((t-39.)/9.,0,1))
  lark.rotation.y=-1.38*smoothstep(14.,19.,t)*(1.-join)
  lark.animate('walk' if (t>5 and t<18) or t>34 else 'talk',0,t*.54)
 var p=Vector3(side,0,8.-18.*walk)
 hero.global_position=to_global(p)
 hero.rotation.y=turn*1.32
 hero.visible=true
 var moving=(v==0 and ((t>4 and t<20) or (t>23 and t<39))) or (v==2 and ((t>2 and t<14) or t>39))
 hero.animate('run' if moving else 'idle',fposmod(walk*10.,1.),t)
 hero.blade.visible=false
 hero.helm.rotation.x-=.24*smoothstep(38.,45.,t) if v==0 else .07
 var lift=smoothstep(39.,43.,t)
 keeper.animate('idle',0,t)
 keeper.arms[1].rotation.x+=1.35*lift
 handbell.rotation.x=-1.35*lift+.34*sin(t*6)*lift
 thread.visible=v==1 and t<43.
 if thread.visible:
  var a=to_local(card.global_position)
  var b=to_local(hero.hands_rig[0].global_position) if t>=8 else Vector3(-3.9,.79,-1.)
  var release=smoothstep(40.,43.,t)
  _line(thread,a,b.lerp(a+Vector3(.03,-1,.03),release))

func _view(eye,at,fov):
 lens.global_position=to_global(eye)
 lens.look_at(to_global(at),Y)
 lens.fov=fov

func _cut(t):
 var p=to_local(hero.global_position)
 var a=lark.position
 var q=(p+a)*.5
 if v==0:
  if t<3: _view(Vector3(1.+t,8.5,7.-t),Vector3(8,6.96,3),43)
  elif t<6: _view(Vector3(6.6, -3.+(t-3)*2.7,12.-t),Vector3(1,0,2),54)
  elif t<13: _view(p+Vector3(.47,.34,-3.75),p+Vector3(.95,1.,-.9),40)
  elif t<16: _view(Vector3(-1.02,1.21,-2.9),people[4].position+Y*1.15,33)
  elif t<24: _view(p+Vector3(-2.63,1.66,-1.46+.16*(t-16)),p+Y*1.57,26)
  elif t<32: _view(a+Vector3(-1.25+.15*(t-24),1.38,2.61),a+Y*1.43,31)
  elif t<39: _view(p+Vector3(3.,2.1,3.6),p+Y*1.18,43)
  else: _view(Vector3(.3+(t-39)*.32,2.+(t-39)*1.1,-7.+(t-39)*1.47),p+Y*.9,42)
 elif v==1:
  if t<8: _view(a+Vector3(2.7-.22*t,1.72,-1.7),a+Y*1.4,30)
  elif t<17: _view(a+Vector3(.03,.0,-1.5+.09*(t-8))+Y*1.67,p+Y*1.64,32)
  elif t<29: _view(p+Vector3(.21,1.56,-1.61+.068*(t-17)),a+Y*1.53,26)
  elif t<36: _view(q+Vector3(-.43+.11*(t-29),1.44,-1.95),q+Y*1.34,31)
  elif t<40: _view(q+Vector3(2.8,3.4,3.8),Vector3(0,1,-5),43)
  else: _view(keeper.position+Vector3(-2.6+.12*(t-40),1.22,2.25),keeper.position+Y*1.54,32)
 else:
  if t<7: _view(Vector3(2.7-t*.69,1.1+t*.68,9.-t*.7),Vector3(0,1,-4),52)
  elif t<14: _view(p+Vector3(1.44,.79,-4.6),p+Vector3(-.61,1.27,0),38)
  elif t<18: _view(Vector3(3.-(t-14)*1.2,9,1.6),q,45)
  elif t<26: _view(p+Vector3(.25,1.67,-1.91+.12*(t-18)),a+Y*1.52,25)
  elif t<34: _view(a+Vector3(0,1.69,-1.44+.1*(t-26)),p+Y*1.57,27)
  elif t<40: _view(q+Vector3(.53,1.26,-4.+.23*(t-34)),q+Y*1.31,34)
  else: _view(q+Vector3(-.54,1.36+(t-40)*.84,3.66+(t-40)*.68),q+Vector3(0,1.75,-4),48)

func shot(g,t:float):
 if not lens: _stage(g)
 _weather(t)
 _crowd(t)
 _act(t)
 _cut(t)

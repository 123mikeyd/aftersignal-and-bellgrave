extends Node3D
var g
var w
var r
var lead
var pell
var tern
var linn
var wounded
var tree
var flag
var walkers=[]
var prior
var fall=0.0
const TITLES=['Follow Istra through the village','Cover Linn and the wounded','Protect Tern','Break through the barricade','Reach the orchard']
const CALLS=['ISTRA   /   Follow my banner! Keep the road open for the wounded.','LINN   /   He’s still breathing! Keep them off me while I drag him clear.','TERN   /   Last arrow’s gone. I need you on my blind side!','PELL   /   Duck! I’ve cut the rope on that timber stack!','ISTRA   /   They’re cut off. There’s a cookfire beyond the trees.']
func actor(script,k,where):
 var a=script.new()
 a.kind=k
 a.position=where
 add_child(a)
 return a
func setup(game):
 g=game
 w=g.w
 r=w.raid
 var houses=actor(preload('res://battlefields.gd'),0,Vector3.ZERO)
 w.obstacles=houses.solids(0).duplicate()
 lead=actor(preload('res://companions.gd'),0,r.captain)
 prior=lead.position
 var crew=preload('res://brothers.gd')
 pell=actor(crew,0,Vector3(3,0,-23))
 tern=actor(crew,2,Vector3(-2.8,0,-12))
 linn=actor(crew,1,Vector3.ZERO)
 wounded=actor(preload('res://legion.gd'),5,Vector3.ZERO)
 wounded.animate('dead',1,0)
 for i in 9:
  var man=actor(preload('res://legion.gd'),5,Vector3(3.6*(-1 if i%2 else 1),0,34-i*7))
  walkers.append(man)
 tree=Node3D.new()
 tree.position=Vector3(-4,0,-22)
 add_child(tree)
 for i in 4:
  var log_mesh=MeshInstance3D.new()
  var mesh=CylinderMesh.new()
  mesh.height=5.1+i*0.3
  mesh.top_radius=0.17
  mesh.bottom_radius=0.24
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color('683823').lightened(i*0.035)
  mesh.material=mat
  log_mesh.mesh=mesh
  log_mesh.position=Vector3(-0.14*i,mesh.height/2,i*0.47)
  tree.add_child(log_mesh)
 flag=MeshInstance3D.new()
 var plane=PlaneMesh.new()
 plane.size=Vector2(1.15,1.6)
 plane.orientation=PlaneMesh.FACE_Z
 plane.subdivide_width=10
 plane.subdivide_depth=12
 var fabric=ShaderMaterial.new()
 fabric.shader=Shader.new()
 fabric.shader.code="shader_type spatial; render_mode cull_disabled; void vertex(){VERTEX.z+=UV.x*(0.23*sin(UV.x*6.0-TIME*6.0)+0.08*sin(UV.y*8.0-TIME*4.0));} void fragment(){if(UV.y>0.87+0.1*abs(UV.x-0.5)*2.0)discard;float stripe=step(abs(length(UV-vec2(0.5,0.38))-0.21),0.027);ALBEDO=mix(vec3(0.58,0.009,0.015),vec3(1.0,0.63,0.17),stripe);EMISSION=ALBEDO*0.36;}"
 plane.material=fabric
 flag.mesh=plane
 add_child(flag)
 var pole=MeshInstance3D.new()
 pole.mesh=CylinderMesh.new()
 pole.scale=Vector3(0.06,1.85,0.06)
 pole.position=Vector3(-0.58,-1.0,0)
 flag.add_child(pole)
 for z in [18,4,-12,-23,-35]:
  var fire=OmniLight3D.new()
  fire.position=Vector3(3,3,z)
  fire.light_color=Color('ff9c5a')
  fire.omni_range=10
  fire.light_energy=4
  add_child(fire)
func populate():
 while g.actors.size()<w.foes.size():
  g.actors.append(actor(preload('res://legion.gd'),0,w.foes[g.actors.size()].at))
func establish(_camera,_center):pass
func update_scene():
 populate()
 var t=r.elapsed
 var moving=prior.distance_to(r.captain)>0.001
 prior=r.captain
 lead.position=r.captain
 lead.rotation.y=0 if moving else PI
 lead.animate('run' if moving else 'idle',fmod(t*1.44,1),t)
 flag.position=r.captain+Vector3(0.69,2.95,0.28)
 for i in walkers.size():
  var man=walkers[i]
  man.position.z=maxf(-41,34-i*7-t*(3.8+i*0.09))
  man.visible=man.position.z> -40
  man.animate('run',fmod(t*1.23+i*0.31,1),t)
 linn.position=Vector3(-2.4,0,5-r.carried*10)
 linn.rotation.y=PI
 linn.animate('run' if r.carried>0 and r.carried<1 else 'idle',fmod(t,1),t)
 wounded.position=linn.position+Vector3(0,0,1.1)
 tern.rotation.y=PI
 tern.animate('hurt' if r.stage==10 else 'idle',0.4,t)
 pell.rotation.y=PI/2
 pell.animate('strike' if r.stage==11 and r.age<2 else 'idle',clampf((r.age-1.5)*1.7,0,1),t)
 tree.rotation.z=-1.49*(1.0 if r.stage==12 else smoothstep(1.42,1.94,r.age) if r.stage==11 else 0.)
func panel(c,full):
 var i=r.stage-8
 var mid=c.size.x*0.5
 var enemy=w.closest(100)
 var aim=enemy.at if enemy!=null else r.goal
 if full:
  c.rect(0,0,c.size.x,c.size.y,Color(0.02,0.014,0.02,0.94))
  c.txt('The retreat',mid,210,60,c.GOLD,true)
  for j in 5:c.txt(TITLES[j],mid,345+j*83,34,c.GOLD if i==j else c.DIM)
  c.txt('Tab   Return',mid,868,26)
  return
 c.rect(mid-332,48,664,68,Color(0.04,0.02,0.02,0.91))
 c.txt(TITLES[i],mid,93,32,c.GOLD,true)
 preload('res://bearing.gd').mark(c,g,aim,enemy!=null)
 c.rect(mid-655,c.size.y-153,1310,107,Color(0.03,0.018,0.018,0.9))
 c.txt(CALLS[i],mid,c.size.y-108,30,c.BONE)
 c.txt('Q   Lock on     /     T   Switch     /     L   Guard' if enemy!=null else 'Follow the gold marker     /     Shift   Sprint',mid,c.size.y-68,24,c.GOLD)

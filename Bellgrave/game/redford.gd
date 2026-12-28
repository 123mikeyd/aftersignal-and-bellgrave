extends Node3D
var g
var w
var r
var pell
var tern
var linn
var lark
var captain
var cart
var volley
var crowd=[]
var stones=[]
var shot_clock=0
var old_stage=-1
var lift=0.0
const TITLES=['Defeat the swordsman','Free Pell','Break through','Reach Tern','Hold the line','Find the wounded','Fight beside Istra','Follow Istra']
func place(script,k,p):
 var actor=script.new()
 actor.kind=k
 actor.position=p
 add_child(actor)
 return actor
func setup(game):
 g=game
 w=g.w
 r=w.raid
 var field=place(preload('res://battlefields.gd'),2,Vector3.ZERO)
 var rain=GPUParticles3D.new()
 rain.amount=5200
 rain.lifetime=1.5
 rain.preprocess=1.5
 rain.position=Vector3(0,17,0)
 rain.visibility_aabb=AABB(Vector3(-40,-33,-55),Vector3(80,40,110))
 var mist=ParticleProcessMaterial.new()
 mist.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
 mist.emission_box_extents=Vector3(26,3,48)
 mist.direction=Vector3(0.25,-1,0)
 mist.spread=2.0
 mist.initial_velocity_min=15
 mist.initial_velocity_max=18
 mist.gravity=Vector3(1,-6,0)
 rain.process_material=mist
 var streak=BoxMesh.new()
 streak.size=Vector3(0.012,0.44,0.012)
 var film=StandardMaterial3D.new()
 film.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 film.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 film.albedo_color=Color(0.73,0.81,0.91,0.29)
 streak.material=film
 rain.draw_pass_1=streak
 rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(rain)
 for z in [21,-10,-25,-35]:
  var rim=OmniLight3D.new()
  rim.position=Vector3(1,3,z+2)
  rim.light_color=Color('ffc591') if z!=-10 else Color('abcfff')
  rim.omni_range=9
  rim.light_energy=3
  add_child(rim)
 w.obstacles=field.solids(2).duplicate()
 cart=place(preload('res://standard.gd'),0,r.PELL+Vector3(1.6,0,-0.8))
 cart.activate()
 cart.rotation.z=0.32
 pell=place(preload('res://brothers.gd'),0,r.PELL)
 tern=place(preload('res://brothers.gd'),2,Vector3(-4,0,-9))
 linn=place(preload('res://brothers.gd'),1,r.AID+Vector3(-2,0,0))
 lark=place(preload('res://pilgrim.gd'),0,r.AID)
 captain=place(preload('res://companions.gd'),0,r.CAP)
 place(preload('res://siege.gd'),1,r.AID+Vector3(-9,0,2))
 for i in 4:
  var casualty=place(preload('res://legion.gd'),5,r.AID+Vector3(-2.5-i*0.5,0,1.4-i*1.3))
  casualty.rotation.y=0.8
  casualty.animate('dead',1,0)
 for i in 24:
  var flank=1 if i%2==0 else -1
  var z=-34+int(i/2)*6.1
  var base=Vector3(flank*lerpf(15,28,1.0-absf(z)/35),0,z)
  for j in 2:
   var man=place(preload('res://legion.gd'),3 if j else 0,base+Vector3(0,0,1.35 if j else -1.35))
   man.rotation.y=PI if not j else 0
   crowd.append(man)
 for i in 8:
  var ember=MeshInstance3D.new()
  ember.mesh=SphereMesh.new()
  var mat=StandardMaterial3D.new()
  mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  mat.albedo_color=Color(5,1.3,0.2)
  ember.material_override=mat
  ember.scale=Vector3(0.44,0.44,1.6)
  add_child(ember)
  stones.append(ember)
 volley=MeshInstance3D.new()
 volley.mesh=BoxMesh.new()
 volley.material_override=stones[0].material_override
 volley.scale=Vector3(0.044,0.044,2.1)
 add_child(volley)
 lift=1.0 if r.stage>=2 else 0.0
func populate():
 while g.actors.size()<w.foes.size():
  var e=w.foes[g.actors.size()]
  g.actors.append(place(preload('res://legion.gd'),0,e.at))
func establish(cam,center):
 if r.elapsed>=3.4 or r.moved:return
 var k=1-smoothstep(0.,3.4,r.elapsed)
 cam.position=cam.position.lerp(Vector3(-6,14,39),k)
 cam.look_at(center.lerp(Vector3(0,1,3),k))
func update_scene():
 populate()
 var t=r.elapsed
 if old_stage!=r.stage:
  old_stage=r.stage
  if old_stage in [4,6]:g.music.play('roar')
 if r.stage>=2:lift=clampf(lift+0.04,0,1)
 cart.rotation.z=0.32+lift*0.69
 cart.position.x=r.PELL.x+1.6+lift*0.9
 pell.rotation.y=PI
 pell.rotation.z=-1.12*(1-lift)
 pell.position.y=0.51*(1-lift)
 pell.animate('hurt' if lift<1 else 'idle',0.5,t)
 tern.animate('strike' if r.arrow>0 else 'idle',1-r.arrow/0.36,t)
 volley.visible=r.arrow>0
 if volley.visible:
  var dest=r.target.at+Vector3.UP
  volley.position=(tern.position+Vector3.UP*1.5).lerp(dest,1-r.arrow/0.36)
  volley.look_at(dest)
 for ally in [linn,lark]:
  ally.rotation.y=PI
  ally.animate('idle',fmod(t,1.),t)
 captain.rotation.y=PI
 if r.target!=null and r.stage==6:captain.look_at(r.target.at+Vector3.RIGHT*0.01)
 captain.animate('strike' if r.swing>0 else 'idle',1-r.swing/0.62,t)
 for i in crowd.size():
  var p=fmod(t*0.57+floori(i/2)*0.27+i%2*0.5,1.)
  crowd[i].animate('wind' if p<0.45 else ('strike' if p<0.8 else 'hurt'),p/0.45 if p<0.45 else (p-0.45)/0.55,t)
 for i in stones.size():
  var p=fmod(t*0.23+i*0.133,1.)
  var dir=1 if i%2 else -1
  stones[i].position=Vector3(dir*(45-90*p),2+49*p*(1-p),31-i*9)
  stones[i].look_at(stones[i].position+Vector3(-90*dir,49-98*p,0))
 if t>shot_clock:
  shot_clock=t+3.9
  g.music.play('slam')
  g.shake=0.12
func panel(c,full):
 var s=r.stage
 var mid=c.size.x/2
 var h=c.size.y
 var e=w.closest(100)
 var goal=e.at if e!=null else r.goal
 var d=goal-w.at
 var side=g.camera.global_basis.x.dot(d)
 var ahead=-g.camera.global_basis.z.dot(d)
 var bearing='Ahead' if ahead>absf(side) else ('Behind' if -ahead>absf(side) else ('Left' if side<0 else 'Right'))
 var words=['PELL   /   I’m under the wagon! Watch out for that swordsman!', 'PELL   /   Here! Lift the axle. I can pull my leg free.', 'PELL   /   Take my lucky nail. When he swings, roll past his sword!', 'TERN   /   Up the road! I’ve got you covered.', 'TERN   /   Three coming! Pick one, switch if they flank you. Guard up!', 'LINN   /   Lark’s tending the wounded. Come here, quick!', 'ISTRA   /   Took you long enough! Take the other one!', 'ISTRA   /   That’s the last of them. Come on. Linn saved us some stew.'][s]
 var hint=['W A S D   Move      •      J / Left click   Light attack      •      K / Right click   Heavy attack','E   Lift the wagon and free Pell','SPACE   Roll while moving      •      Hold SHIFT   Sprint      •      Lucky nail   +3 max HP','Hold SHIFT + W to sprint toward Tern','Q   Lock on / release      •      T   Switch target      •      Hold L   Block','E   Let Lark dress your wounds','J   Light     /     K   Heavy     /     R   Drink a healing flask','E   Walk back to camp with Istra'][s]
 if s==2 and r.age>3:words='PELL   /   Run for the gap! Hold Shift. Roll when you see him swing.'
 if s==2 and r.age>7:words='PELL   /   Tap L just before his blade lands to parry it.'
 if s==4 and r.age<3:words='TERN   /   Three on the road! Lock on with Q. T to switch. Hold L to block!'
 if s==6 and r.age<2:words='LARK   /   I’ve got the wounded. Captain Istra’s surrounded. Go!'
 if s==4 and r.age>5:words='TERN   /   Hold L to block. Tap it just before impact to parry!'
 if s==4 and r.parried:words='TERN   /   Good parry! Now hit him while he’s open!'
 if s==6 and r.age>3:words='YOU   /   You said you had it under control.          ISTRA   /   I lied.'
 if s==7:
  words='ISTRA   /   The village is burning. Get our people out!'
  hint='Move to Istra to begin the retreat.'
 if full:
  c.rect(0,0,c.size.x,h,Color(0.02,0.01,0.01,0.95))
  c.txt('RED FORD     /     Field orders',mid,142,48,c.GOLD,true)
  for i in TITLES.size():c.txt(('◆   ' if s==i else '')+TITLES[i],mid,240+67*i,32,c.GOLD if s==i else c.DIM)
  c.txt('Tab   /   Return',mid,860,28,c.GOLD)
  return
 c.rect(mid-310,42,620,93,Color(0.03,0.02,0.018,0.9))
 c.txt('Defeat the swordsman' if s==0 else TITLES[s],mid,84,35,c.GOLD,true)
 c.txt('%s   ·   %d m   /   Tab   Orders'%[bearing,ceili(d.length())],mid,119,24,c.BONE)
 if s==0 and r.elapsed<3.2 and not r.moved:
  c.rect(mid-465,224,930,165,Color(0.04,0.02,0.01,0.66))
  c.txt('RED FORD',mid,310,72,c.BONE,true)
  c.txt('Third winter without pay   /   The king’s army is retreating',mid,362,29,c.GOLD)
 if r.elapsed>3.2 or r.moved:preload('res://bearing.gd').mark(c,g,goal,e!=null)
 c.rect(mid-705,h-185,1410,138,Color(0.024,0.016,0.019,0.93))
 c.rule(mid-680,h-182,1360)
 c.txt(words,mid,h-132,31,c.BONE)
 c.txt(hint,mid,h-78,31,c.GOLD)
 if r.can_use(w):c.txt('E    /    '+TITLES[s],mid,h-223,36,c.GOLD,true)

extends Node3D

const SHORES = [preload("res://delta.gd"), preload("res://lazaret.gd"),
 preload("res://tidemint.gd"), preload("res://basilicas.gd"), preload("res://trench.gd")]
const Sea = preload("res://swell.gd")
const Foe = preload("res://thalass.gd")
const WARDS = ["DELTA", "LAZARET", "TIDE MINT", "BASILICAS", "TRENCH"]
const KEY = ["Fire", "Air bell", "Diver", "Flood wheel", "Locked", "Portal", "Relic", "You", "Lost ash", "Cleared"]
const INK = [Color("ff8c43"), Color("62faff"), Color("a1f59a"), Color("ffbf50"),
 Color("ff7161"), Color("bca3ff"), Color("fff3a7"), Color.WHITE,Color("ff729a"),Color("8be6b3")]
const DARK = Color("081720")
var g
var w
var tide
var sea
var enemies = []
var props = {}
var models = {}

func setup(game):
 g = game
 w = g.w
 tide = w.tide
 sea = Sea.new()
 sea.water = tide.water
 add_child(sea)
 sea.make(tide.points,tide.links)
 for i in SHORES.size():
  var shore = SHORES[i].new()
  add_child(shore)
  shore.make(tide.points.slice(i*6,i*6+6))
 update_scene()

func update_scene():
 sea.water = tide.water
 _sync_actors()
 var live = {}
 for mark in tide.markers():
  var id = mark[0]
  var kind = mark[1]
  var prop = props.get(id)
  if prop != null and prop.kind != kind:
   prop.queue_free()
   prop = null
  if prop == null:
   prop = Fixture.new()
   prop.kind = kind
   if not models.has(kind):models[kind] = _model(kind)
   prop.install(models[kind])
   add_child(prop)
  if kind == 4 and (prop.position != mark[2] or not props.has(id)):
   prop.rotation.y = _crossing(mark[2])
  prop.position = mark[2]
  prop.animate(Time.get_ticks_msec()*0.001,tide.water)
  live[id] = prop
 for id in props:
  if not live.has(id):props[id].queue_free()
 props = live

# The gate spans local X. Use the nearest passage, not a marker ID encoding.
func _crossing(p:Vector3):
 var best = INF
 var angle = 0.0
 for link in tide.links:
  var a:Vector3 = tide.points[link.x]
  var b:Vector3 = tide.points[link.y]
  var d = p.distance_squared_to(Geometry3D.get_closest_point_to_segment(p,a,b))
  if d < best:
   best = d
   angle = atan2(b.x-a.x,b.z-a.z)
 return angle

func _sync_actors():
 var changed = enemies.size()!=w.foes.size() or g.actors.size()!=enemies.size()
 if not changed:
  for i in enemies.size():
   if not is_same(enemies[i],w.foes[i]) or not is_instance_valid(g.actors[i]) or g.actors[i].kind!=w.foes[i].tide_kind:
    changed = true
    break
 if not changed:return
 var next = []
 for e in w.foes:
  var actor = null
  for j in mini(enemies.size(),g.actors.size()):
   if is_same(e,enemies[j]) and is_instance_valid(g.actors[j]) and g.actors[j].kind==e.tide_kind:
    actor = g.actors[j]
    g.actors[j] = null
    break
  if actor == null:
   actor = Foe.new()
   actor.kind = e.tide_kind
   add_child(actor)
  next.append(actor)
 for old in g.actors:
  if is_instance_valid(old):old.queue_free()
 g.actors.assign(next)
 enemies = w.foes.duplicate()

class Fixture extends Node3D:
 var kind:int
 var pivot:Node3D
 func install(parts):
  pivot = Node3D.new()
  add_child(pivot)
  for group in parts:
   var batch = MultiMeshInstance3D.new()
   batch.multimesh = parts[group]
   batch.visibility_range_end = 150 if kind==4 else 95
   if group & 8:pivot.add_child(batch)
   else:add_child(batch)
 func animate(t,level):
  t += position.x*0.47+position.z
  match kind:
   0:
    pivot.position.y = 1.02
    pivot.scale.y = 1.0+0.13*sin(t*13)+0.09*sin(t*21)
    pivot.rotation.y = t*1.4
   1:pivot.position.y = 2.72+0.08*sin(t*3)
   2:pivot.rotation.x = 0.025*sin(t*2)
   3:
    pivot.position = Vector3(0,1.52,0.38)
    pivot.rotation.z = level*1.75
   5:
    pivot.position.y = 2.12
    pivot.rotation.z = t*0.34
   6:
    pivot.position.y = 1.54+0.12*sin(t*2)
    pivot.rotation.y = t

# Each design is batched once; repeated fixtures share the geometry and instance data.
const BOX = 0
const BALL = 1
const DRUM = 2
const SPIKE = 3
const HOOP = 4
const FLARE = 5
const MOVING = 8
const LIT = 16
const BRASS = Color("dc9b55")
const EDGE = Color("ffe0a4")
const IRON = Color("373640")
const PATINA = Color("377772")
const LEATHER = Color("934638")
const FACE = Vector3(PI/2,0,0)
var pieces = {}
var finish:ShaderMaterial
var flame:ShaderMaterial

# One seamless corrosion field for the entire shore. Sample at physical scale so
# small rivets and long bars have the same grain, even on nonuniform instances.
func _finish():
 if finish:return finish
 var noise = FastNoiseLite.new()
 noise.frequency=0.055
 noise.fractal_octaves=5
 var img=noise.get_seamless_image(256,256)
 img.generate_mipmaps()
 finish=ShaderMaterial.new()
 finish.shader=Shader.new()
 finish.shader.code="""
shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 site;
varying vec3 tint;
void vertex(){
 site=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 tint=pow(COLOR.rgb,vec3(2.2));
}
void fragment(){
 vec2 q=site.xy+site.z*vec2(0.71,-0.48);
 float stain=texture(grain,q*vec2(0.76,0.34)).r;
 float pits=texture(grain,q*4.6).r;
 float flake=texture(grain,q*11.0).r;
 float age=smoothstep(0.48,0.70,stain*0.65+pits*0.35);
 vec3 oxide=mix(vec3(0.15,0.044,0.012),vec3(0.026,0.17,0.14),smoothstep(0.4,0.62,pits));
 ALBEDO=mix(tint,oxide,0.86*age)*(0.34+0.68*pits+0.57*flake);
 ROUGHNESS=clamp(0.12+0.39*age+0.24*flake,0.12,0.8);
 METALLIC=0.59-0.39*age;
 // Cool reflected water fills the unlit side against the trench's backlight.
 float bounce=0.32+0.68*max(0.0,dot(NORMAL,normalize(vec3(-0.6,0.7,0.45))));
 EMISSION=ALBEDO*vec3(0.12,0.14,0.19)*bounce+vec3(0.005,0.014,0.017)*pits;
 CLEARCOAT=0.57;
 CLEARCOAT_ROUGHNESS=0.19;
 NORMAL=normalize(NORMAL+vec3(pits-0.5,flake-0.5,0.0)*0.4);
}
"""
 finish.set_shader_parameter("grain",ImageTexture.create_from_image(img))
 return finish

func _firelight():
 if flame:return flame
 flame=ShaderMaterial.new()
 flame.shader=Shader.new()
 flame.shader.code="""
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying float phase;
void vertex(){
 phase=MODEL_MATRIX[3].x*3.7+MODEL_MATRIX[3].z*7.0;
 float h=VERTEX.y+0.5;
 VERTEX.xz+=h*vec2(sin(TIME*6.0+phase+h*6.0),cos(TIME*8.0+h*7.0))*0.32;
}
void fragment(){
 float heat=texture(grain,vec2(UV.x*0.35+phase,UV.y*0.32+TIME*0.34)).r;
 float core=UV.y+heat*0.76;
 if(core<0.49)discard;
 ALBEDO=mix(vec3(1.55,0.095,0.006),vec3(2.1,1.17,0.28),smoothstep(0.52,1.23,core));
}
"""
 flame.set_shader_parameter("grain",_finish().get_shader_parameter("grain"))
 return flame

func _part(group,p,size,col,rot=Vector3.ZERO):
 if not pieces.has(group):pieces[group]=[]
 pieces[group].append([Transform3D(Basis.from_euler(rot).scaled_local(size),p),col])

func _rod(a:Vector3,b:Vector3,r,col,flags=0):
 var v = b-a
 _part(DRUM|flags,(a+b)/2,Vector3(r*2,v.length(),r*2),col,Quaternion(Vector3.UP,v.normalized()).get_euler())

func _mesh(shape):
 match shape:
  BOX:return BoxMesh.new()
  BALL:
   var s = SphereMesh.new()
   s.radial_segments=14
   s.rings=8
   return s
  HOOP:
   var h = TorusMesh.new()
   h.inner_radius=0.41
   h.outer_radius=0.5
   h.rings=32
   h.ring_segments=8
   return h
 var d = CylinderMesh.new()
 d.height=1
 d.radial_segments=24 if shape==FLARE else 14
 if shape==FLARE:d.top_radius=0.355
 if shape==SPIKE:
  d.top_radius=0
  d.rings=8
 return d

func _model(kind):
 pieces.clear()
 match kind:
  0:_brazier()
  1:_bell()
  2:_diver()
  3:_wheel()
  4:_gate()
  5:_portal()
  6:_relic()
 var result = {}
 for group in pieces:
  var mesh = _mesh(group & 7)
  if (group & LIT)==0:mesh.material=_finish()
  elif kind==0:mesh.material=_firelight()
  else:
   var mat = StandardMaterial3D.new()
   mat.vertex_color_use_as_albedo=true
   mat.vertex_color_is_srgb=true
   mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   mesh.material=mat
  var mm = MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true
  mm.mesh=mesh
  mm.instance_count=pieces[group].size()
  for j in mm.instance_count:
   mm.set_instance_transform(j,pieces[group][j][0])
   mm.set_instance_color(j,pieces[group][j][1])
  result[group]=mm
 return result

func _brazier():
 _part(DRUM,Vector3.UP*0.1,Vector3(1.5,0.2,1.5),IRON)
 _part(FLARE,Vector3.UP*0.63,Vector3(1.34,0.88,1.34),PATINA,Vector3(PI,0,0))
 for y in [0.29,0.74,0.92]:_part(HOOP,Vector3.UP*y,Vector3(1.06+y*0.39,0.66,1.06+y*0.39),BRASS)
 _part(HOOP,Vector3.UP*1.06,Vector3.ONE*1.46,BRASS)
 for i in 9:
  var d = Vector3.RIGHT.rotated(Vector3.UP,i*TAU/9)
  _rod(d*0.48+Vector3.UP*0.18,d*0.65+Vector3.UP*1.22,0.05,BRASS)
  _part(SPIKE,d*0.65+Vector3.UP*1.34,Vector3(0.15,0.35,0.15),EDGE)
  _part(BALL,d*0.65+Vector3.UP*0.87,Vector3.ONE*0.12,BRASS)
  var h = 0.55+0.35*cos(i*4.2)
  _part(SPIKE|MOVING|LIT,d*0.31+Vector3.UP*h/2,Vector3(0.42,h,0.42),INK[0],d.cross(Vector3.UP)*0.23)
 _part(SPIKE|MOVING|LIT,Vector3.UP*0.64,Vector3(0.63,1.4,0.63),Color("ffde78"))

func _bell():
 _part(BALL,Vector3.UP*1.78,Vector3(1.52,1.45,1.52),PATINA)
 _part(FLARE,Vector3.UP*1.18,Vector3(2.1,1.27,2.1),BRASS)
 _part(FLARE,Vector3.UP*0.4,Vector3(2.55,0.45,2.55),PATINA)
 for band in [[0.18,2.68],[0.31,2.51],[0.62,2.22],[0.79,2.11],[1.78,1.69],[1.91,1.61],[2.43,0.86]]:
  _part(HOOP,Vector3.UP*band[0],Vector3(band[1],1.03,band[1]),BRASS if band[0]>0.2 else IRON)
 for j in 32:
  var dir=Vector3.BACK.rotated(Vector3.UP,j*TAU/32)
  _part(BALL,dir*1.038+Vector3.UP*0.7,Vector3.ONE*0.082,EDGE)
  if j%4==0:_part(BOX,dir*1.12+Vector3.UP*0.1,Vector3(0.32,0.2,0.45),IRON,Vector3(0,j*TAU/32,0))
 for i in 8:
  var a = i*TAU/8
  var d = Vector3.BACK.rotated(Vector3.UP,a)
  _rod(d*1.05+Vector3.UP*0.59,d*0.76+Vector3.UP*1.8,0.046,IRON)
  for j in 4:
   var u=j*0.31
   _rod(d*0.76*cos(u)+Vector3.UP*(1.8+0.72*sin(u)),d*0.76*cos(u+0.31)+Vector3.UP*(1.8+0.72*sin(u+0.31)),0.032,BRASS)
  var n=d.rotated(Vector3.UP,PI/8)
  var r=Vector3(PI/2-0.22,a+PI/8,0)
  var p=Vector3.UP*1.29+n*0.9
  _part(DRUM,p,Vector3(0.55,0.13,0.55),IRON,r)
  _part(HOOP,p+n*0.074,Vector3.ONE*0.46,EDGE,r)
  _part(BALL|LIT,p+n*0.075,Vector3(0.34,0.06,0.34),Color("49bfce"),r)
  for j in 6:
   var rim=Vector3.RIGHT.rotated(Vector3.UP,a+PI/8)*cos(j*PI/3)+(Vector3.UP-n*0.22)*sin(j*PI/3)
   _part(BALL,p+n*0.078+rim*0.242,Vector3.ONE*0.045,BRASS)
  for j in [-1,0,1]:
   var off=p+n*0.111+Vector3.RIGHT.rotated(Vector3.UP,a+PI/8)*j*0.087
   _rod(off-(Vector3.UP-n*0.22)*0.174,off+(Vector3.UP-n*0.22)*0.174,0.013,IRON)
 # Forged anchor stock and crown, with a lifting eye above the dome.
 _part(HOOP,Vector3.UP*2.79,Vector3.ONE*0.46,BRASS,FACE)
 _rod(Vector3.UP*2.39,Vector3.UP*2.67,0.09,IRON)
 _rod(Vector3(-0.48,2.56,0),Vector3(0.48,2.56,0),0.064,BRASS)
 for s in [-1,1]:
  _rod(Vector3(0,1.91,0.8),Vector3(0.36*s,2.11,0.8),0.036,EDGE)
  _part(SPIKE,Vector3(0.36*s,2.13,0.8),Vector3(0.14,0.21,0.14),BRASS)
 _rod(Vector3(0,1.91,0.8),Vector3(0,2.56,0.8),0.034,EDGE)
 _rod(Vector3(-0.2,2.34,0.8),Vector3(0.2,2.34,0.8),0.029,BRASS)
 _part(HOOP,Vector3(0,2.6,0.8),Vector3.ONE*0.18,EDGE,FACE)
 _rod(Vector3(0,2.56,0),Vector3(0,2.56,0.8),0.038,IRON)
 for i in 5:_part(HOOP|MOVING|LIT,Vector3(sin(i*4)*0.21,i*0.19,cos(i)*0.17),Vector3.ONE*(0.11-i*0.017),INK[1],FACE)

func _diver():
 # Kneeling salvage suit with a caged visor, paired flasks and signal lamp.
 _part(BALL|MOVING,Vector3(0,0.85,0),Vector3(0.76,0.89,0.57),LEATHER)
 _part(DRUM|MOVING,Vector3.UP*1.19,Vector3(0.76,0.15,0.66),BRASS)
 _part(BALL|MOVING,Vector3.UP*1.48,Vector3.ONE*0.67,BRASS)
 _part(HOOP|MOVING,Vector3(0,1.48,0.26),Vector3.ONE*0.48,IRON,FACE)
 _part(BALL|MOVING|LIT,Vector3(0,1.48,0.3),Vector3(0.39,0.39,0.06),Color("508478"))
 _part(HOOP|MOVING,Vector3(0,1.48,0.31),Vector3.ONE*0.45,BRASS,FACE)
 for j in 12:
  var off=Vector3.UP.rotated(Vector3.BACK,j*PI/6)*0.207
  _part(BALL|MOVING,Vector3(0,1.48,0.33)+off,Vector3.ONE*0.032,EDGE)
 for y in [0.62,0.72,1.14]:_part(DRUM|MOVING,Vector3.UP*y,Vector3(0.76,0.053,0.6),IRON)
 _part(BOX|MOVING,Vector3(0,0.72,0.305),Vector3(0.16,0.104,0.055),BRASS)
 _part(HOOP|MOVING,Vector3.UP*1.77,Vector3(0.53,0.53,0.53),IRON,FACE)
 for i in range(-1,2):_part(BOX|MOVING,Vector3(i*0.09,1.48,0.33),Vector3(0.025,0.38,0.025),IRON)
 for s in [-1,1]:
  var knee = Vector3(0.22*s,0.18 if s<0 else 0.47,0.41)
  _rod(Vector3(s*0.23,1.14,0.19),Vector3(s*0.16,0.68,0.27),0.047,IRON,MOVING)
  _part(DRUM|MOVING,Vector3(s*0.33,1.5,0),Vector3(0.21,0.11,0.21),PATINA,Vector3(0,0,PI/2))
  var hose=Vector3(s*0.38,1.5,0)
  for j in 12:
   var t=(j+1)/12.0
   var next=Vector3(s*(0.38+0.15*sin(t*PI)),1.5-0.24*sin(t*PI),-0.33*t)
   _rod(hose,next,0.042,IRON if j%3 else BRASS,MOVING)
   hose=next
  for y in [0.63,1.25,1.44]:_part(HOOP|MOVING,Vector3(s*0.15,y,-0.31),Vector3.ONE*0.29,BRASS)
  var boot = Vector3(s*0.21,0.13,-0.2 if s<0 else 0.47)
  _rod(Vector3(0,0.57,0),knee,0.16,PATINA)
  _rod(knee,boot,0.13,IRON)
  _part(BALL,knee,Vector3.ONE*0.34,BRASS)
  _part(BOX,boot,Vector3(0.29,0.24,0.45),IRON)
  _part(DRUM|MOVING,Vector3(s*0.15,1,-0.31),Vector3(0.24,0.94,0.24),PATINA)
  var shoulder = Vector3(s*0.34,1.06,0)
  var elbow = Vector3(s*0.48,0.79,0.19)
  var hand = Vector3(s*0.34,0.68,0.52)
  _rod(shoulder,elbow,0.13,LEATHER,MOVING)
  _rod(elbow,hand,0.11,PATINA,MOVING)
  _part(BALL|MOVING,shoulder,Vector3.ONE*0.35,BRASS)
  _part(BALL|MOVING,hand,Vector3.ONE*0.24,IRON)
  for j in 4:_part(BALL|MOVING,hand+Vector3((j-1.5)*0.045,-0.026,0.084),Vector3(0.049,0.128,0.066),LEATHER)
  for j in 3:_rod(elbow.lerp(hand,0.54+j*0.09),elbow.lerp(hand,0.61+j*0.09),0.119,BRASS if j==1 else IRON,MOVING)
 _rod(Vector3(0.35,0.64,0.52),Vector3(0.75,0.04,0.82),0.024,LEATHER)
 _part(HOOP,Vector3(0.78,0.04,0.84),Vector3.ONE*0.28,IRON)
 for y in [0.08,0.4]:_part(DRUM,Vector3(-0.34,y,0.52),Vector3(0.32,0.07,0.32),BRASS)
 for i in 6:
  var pin=Vector3(-0.34,0.25,0.52)+Vector3.RIGHT.rotated(Vector3.UP,i*PI/3)*0.13
  _part(DRUM,pin,Vector3(0.021,0.32,0.021),IRON)
 _part(HOOP,Vector3(-0.34,0.53,0.52),Vector3.ONE*0.32,BRASS,FACE)
 _part(DRUM|LIT,Vector3(-0.34,0.24,0.52),Vector3(0.24,0.33,0.24),INK[2])

func _wheel():
 _part(DRUM,Vector3.UP*0.13,Vector3(1.6,0.26,1.6),IRON)
 _part(DRUM,Vector3.UP*0.86,Vector3(0.59,1.4,0.59),PATINA)
 for y in [0.33,0.51,1.21]:_part(HOOP,Vector3.UP*y,Vector3.ONE*0.77,BRASS)
 _part(DRUM,Vector3.UP*1.52,Vector3(0.58,1,0.58),IRON,FACE)
 _part(HOOP|MOVING,Vector3.ZERO,Vector3.ONE*1.81,LEATHER,FACE)
 _part(HOOP|MOVING|LIT,Vector3.BACK*0.07,Vector3(1.7,0.42,1.7),INK[3],FACE)
 for i in 8:
  var d = Vector3.UP.rotated(Vector3.BACK,i*PI/4)
  _rod(Vector3.ZERO,d*1.05,0.056,BRASS,MOVING)
  _part(BALL|MOVING,d*1.05,Vector3.ONE*0.16,EDGE)
 _part(DRUM|MOVING,Vector3.BACK*0.11,Vector3(0.43,0.2,0.43),BRASS,FACE)
 _part(SPIKE|MOVING|LIT,Vector3(0,0.26,0.21),Vector3(0.18,0.47,0.17),INK[3])

func _gate():
 for s in [-1,1]:
  _part(BOX,Vector3(s*6,2.8,0),Vector3(1,5.8,1.2),PATINA)
  for y in [0.4,4.9,5.63]:_part(BOX,Vector3(s*6,y,0),Vector3(1.35,0.31,1.52),BRASS)
  _part(SPIKE,Vector3(s*6,6.38,0),Vector3(0.98,1.35,0.98),IRON)
  for side in [-1,1]:_rod(Vector3(s*5.6,4.95,side*0.21),Vector3(0,1.85,side*0.21),0.13,BRASS)
 for i in range(-10,11):
  var x = i*0.54
  _part(BOX,Vector3(x,2.98,0),Vector3(0.18,4.94,0.19),IRON)
  _part(SPIKE,Vector3(x,0.39,0),Vector3(0.39,0.86,0.39),BRASS,Vector3(PI,0,0))
  for y in [0.91,4.42]:_part(BALL,Vector3(x,y,0),Vector3(0.21,0.21,0.52),EDGE)
 for y in [0.91,4.42,5.26]:_part(BOX,Vector3.UP*y,Vector3(12,0.26,0.37),PATINA)
 _part(DRUM,Vector3.UP*1.9,Vector3(1.96,0.8,1.96),IRON,FACE)
 for s in [-1,1]:
  _part(HOOP|LIT,Vector3(0,1.9,s*0.41),Vector3.ONE*1.79,INK[4],FACE)
  _part(BOX|LIT,Vector3(0,1.9,s*0.42),Vector3(0.18,1.25,0.12),INK[4],Vector3(0,0,s*PI/4))

func _portal():
 _part(DRUM,Vector3.UP*0.15,Vector3(4.45,0.3,4.45),PATINA)
 _part(HOOP,Vector3.UP*2.12,Vector3.ONE*4.51,BRASS,FACE)
 _part(HOOP|LIT,Vector3.UP*2.12,Vector3.ONE*3.75,INK[5],FACE)
 for i in 24:
  var a = i*TAU/24
  var d = Vector3.UP.rotated(Vector3.BACK,a)
  _part(BOX,Vector3.UP*2.12+d*2.13,Vector3(0.36,0.56 if i%3 else 0.95,0.58),IRON,Vector3(0,0,a))
  _part(BALL|MOVING|LIT,d*1.54,Vector3.ONE*(0.15 if i%3 else 0.25),INK[5])
  _part(SPIKE|MOVING|LIT,d*1.33,Vector3(0.09,0.41,0.09),INK[5],Vector3(0,0,a+1.95))

func _relic():
 _part(DRUM,Vector3.UP*0.13,Vector3(1.36,0.26,1.36),IRON)
 _part(SPIKE,Vector3.UP*0.66,Vector3(1.02,1.12,1.02),PATINA)
 _part(HOOP,Vector3.UP*0.96,Vector3.ONE*0.93,BRASS)
 for i in 6:
  var d = Vector3.RIGHT.rotated(Vector3.UP,i*TAU/6)
  _rod(d*0.44+Vector3.UP*0.18,d*0.26+Vector3.UP*0.91,0.045,EDGE)
  _rod(d*0.26+Vector3.UP*0.91,d*0.52+Vector3.UP*1.19,0.043,BRASS)
 for a in [0,PI/2]:_part(HOOP|MOVING,Vector3.ZERO,Vector3.ONE*0.98,EDGE,Vector3(PI/2,a,0))
 for s in [-1,1]:_part(SPIKE|MOVING|LIT,Vector3.UP*s*0.21,Vector3(0.47,0.42,0.47),INK[6],Vector3(0 if s>0 else PI,0,0))

func _fit(font,text,fs,width):
 return mini(fs,floori(fs*width/maxf(1,font.get_string_size(text,0,-1,fs).x)))

func _ash():
 return w.lost>0 and w.lost_zone==-700

func panel(c,full):
 var mid = c.size.x/2
 var title = "%02d   /   %s" % [tide.current+1,g.TideBook.NAMES[tide.current]]
 var objective = tide.objective(w)
 var hint = tide.hint(w)
 if _ash() and w.grave.distance_to(w.at)<3:hint="Recover %d ash" % w.lost
 var air = clampf(tide.breath,0,100)
 var tint = c.RED if air<25 else INK[1]
 if full:
  c.rect(0,0,c.size.x,c.size.y,DARK)
  c.txt("UNDERTOW   /   SOUNDINGS",50,65,25,c.GOLD,true,-1)
  c.txt("%02d / 30    CLEARED" % tide.tides.clear.size(),c.size.x-55,65,22,INK[9],true,1)
  if _ash():c.txt("%d ash   /   %s" % [w.lost,tide.NAMES[tide._cell(w.grave)]],c.size.x-55,106,22,INK[8],false,1)
  _chart(c)
 else:
  var depth = smoothstep(1.2,2.0,tide.water)
  if depth>0:c.rect(0,0,c.size.x,c.size.y,Color(0.02,0.26,0.36,0.15*depth))
  c.rect(mid-413,12,826,142,Color(DARK,0.88))
  c.rule(mid-413,154,826)
  for side in [-1,1]:
   var op = Vector2(mid+side*361,52)
   c.draw_arc(op,31,0,TAU,48,Color(c.GOLD,0.56),1,true)
   if side<0:_etch(c,op,tide.current,0.73)
   else:
    var waterline=op.y+14-28*clampf((tide.water+0.4)/2.4,0,1)
    for j in 3:
     var line=PackedVector2Array()
     for x in range(-20,21,2):line.append(Vector2(op.x+x,waterline+j*5-5+2*sin(x*0.35)))
     c.draw_polyline(line,INK[1],1.7,true)
 c.txt(title,mid,52,_fit(c.roman,title,32,640),c.BONE,true)
 c.txt(objective,mid,91,_fit(c.body,objective,26,650),c.GOLD)
 c.txt("BREATH   %d" % ceili(air),mid-184,132,21,tint,true,1)
 c.rect(mid-166,117,332,12,Color("324453"))
 c.rect(mid-166,117,3.32*air,12,tint)
 for i in range(1,10):c.rect(mid-166+33.2*i,117,2,12,DARK)
 c.txt("SEA   %+.1f m" % tide.water,mid+184,132,21,c.BONE,false,-1)
 if not hint.is_empty():
  var prompt = "E    /    "+hint
  var y = c.size.y-(47 if full else 183)
  var fs = _fit(c.body,prompt,29,900)
  var half = c.body.get_string_size(prompt,0,-1,fs).x/2+26
  c.rect(mid-half,y-41,2*half,60,Color(DARK,0.92))
  c.rule(mid-half,y-41,half*2)
  c.txt(prompt,mid,y,fs,c.GOLD)
 c.txt("Tab    Close chart" if full else "Tab    Tide chart",52 if full else mid,c.size.y-40,24,c.BONE,false,-1 if full else 0)

func _project(p:Vector3,origin:Vector2,step:Vector2):
 return origin+Vector2(p.x,p.z)*step/110.0

# Cut silhouettes, hatch marks and gilt outlines in a 70-unit compass rose.
func _cut(c,xy,col,fill=true):
 var path = PackedVector2Array()
 for j in range(0,xy.size(),2):path.append(Vector2(xy[j],xy[j+1]))
 if fill:
  c.draw_colored_polygon(path,col.darkened(0.45))
  path.append(path[0])
 c.draw_polyline(path,col,1.8,true)

func _etch(c,p,i,s):
 c.draw_set_transform(p,0,Vector2.ONE*s)
 var gold = Color("ffdaa0")
 var sea_ink = [Color("94cdaa"),Color("a6cad4"),Color("87cbbc"),Color("ffa692"),Color("b4a6e5")][int(i/6)]
 c.draw_circle(Vector2(8,-8),16,Color(sea_ink,0.18))
 for j in 4:c.rect(-27+j*4,18+j*3,54-j*8,1.3,sea_ink)
 match i:
  0:
   for j in 9:
    var x=j*6-24
    var tip=Vector2(x-4,-10+10*sin(j*4))
    c.draw_line(Vector2(x,17),tip,sea_ink,2,true)
    c.draw_line(tip,tip+Vector2(-2,-7),gold,4,true)
  1,9,10,14,22:
   _cut(c,[-23,16,-23,-3,0,-18,23,-3,23,16],sea_ink)
   for x in [-16,-8,0,8,16]:c.rect(x-2,2,4,9,gold)
   match i:
    1:
     c.rect(-15,-20,6,14,gold)
     _cut(c,[-12,-20,-8,-24,1,-23,8,-28],sea_ink,false)
    9:
     for x in [-17,10]:c.rect(x,-24,7,22,sea_ink)
     _cut(c,[-8,14,-5,-2,0,4,4,-12,9,14],INK[0])
    10:
     c.rect(-3,-25,6,19,gold)
     c.rect(-10,-19,20,6,gold)
    14:
     for x in [-14,0,14]:c.draw_circle(Vector2(x,11),7,DARK);c.draw_arc(Vector2(x,11),7,0,TAU,16,gold,2,true)
    22:
     for x in [-20,20]:_cut(c,[x-5,14,x-5,-8,x,-24,x+5,-8,x+5,14],gold)
     c.draw_arc(Vector2(0,-5),6,0,TAU,12,gold,2,true)
  2:
   for x in [-20,0,20]:c.rect(x-2,3,4,15,sea_ink)
   _cut(c,[-26,4,24,4,24,8,-26,8],gold)
   _cut(c,[-17,4,-17,-21,16,-14,-13,-12,-13,4],sea_ink)
   _cut(c,[13,-14,13,-4,17,-2,19,-6],gold,false)
  3,4,15:
   _cut(c,[-14,16,-8,-16,0,-24,8,-16,14,16],sea_ink)
   c.rect(-3,6,6,10,DARK)
   if i==3:
    for j in 4:
     c.draw_set_transform(p+Vector2.UP*6*s,j*PI/2+0.5,Vector2.ONE*s)
     _cut(c,[0,0,0,-24,7,-24,4,-5],gold)
   elif i==4:
    c.rect(-15,-17,30,7,gold)
    for x in [-22,18]:c.rect(x,1,4,16,gold)
   else:
    _cut(c,[-6,-15,-28,-18,-29,-7],gold)
    c.rect(-5,-18,10,8,gold)
  5:
   _cut(c,[-27,1,-19,-9,0,-11,19,0,26,-9,27,4,17,9,-12,14,-25,9],sea_ink)
   c.draw_circle(Vector2(-17,1),3,gold)
   for j in 5:c.draw_arc(Vector2(-7+j*5,9),6,PI,TAU,10,gold,2,true)
  6,18:
   for x in [-24,-8,8,24]:c.rect(x-2,-8,4,24,sea_ink)
   for x in [-16,0,16]:c.draw_arc(Vector2(x,-7),8,PI,TAU,16,gold,3,true)
   if i==6:
    for x in [-15,0,15]:_cut(c,[x,10,x-3,5,x+2,1],gold,false)
   else:_cut(c,[0,16,0,-22,-6,-28,0,-22,6,-26],INK[4],false)
  7:_cut(c,[-10,-16,0,-23,10,-16,15,-7,9,17,-9,17,-15,-7],sea_ink);c.rect(-1,-14,2,24,gold);c.rect(-7,-7,14,3,gold)
  8:
   _cut(c,[-28,4,26,4,16,16,-18,16],sea_ink)
   for x in [-15,1,16]:_cut(c,[x,1,x,-24+abs(x)*0.6,x+11,1],gold)
  11,27:
   c.draw_arc(Vector2.ZERO,22,PI,TAU,24,sea_ink,5,true)
   for x in range(-20,21,8):
    var h=9+abs(x)*0.6
    if i==11:_cut(c,[x-2,15,x-2,-h,x+2,-h,x+2,15],gold)
    else:_cut(c,[x-4,-15+abs(x)*0.5,x,7,x+4,-15+abs(x)*0.5],gold)
   c.rect(-23,13,46,4,sea_ink)
  12:
   for x in [-14,4]:
    _cut(c,[x-8,7,x+13,-18,x+19,-13,x,11],sea_ink)
    c.draw_arc(Vector2(x,9),8,0,TAU,16,gold,4,true)
  13:
   c.draw_arc(Vector2(0,-4),21,0,TAU,32,gold,4,true)
   for j in 12:c.draw_line(Vector2(0,-4),Vector2(0,-4)+Vector2.UP.rotated(j*PI/6)*26,sea_ink,3,true)
  16,21:
   c.draw_arc(Vector2(0,-21),6,0,TAU,16,gold,3,true)
   c.rect(-2,-16,4,31,gold)
   c.rect(-14,-10,28,4,gold)
   c.draw_arc(Vector2(0,-6),21,0.18,PI-0.18,24,sea_ink,4,true)
   if i==21:c.draw_arc(Vector2(0,-7),11,0,TAU,24,gold,2,true)
  17,23,28:
   for j in 7:
    var h = [23+12*int(j%3==0),39-abs(3-j)*6,30+abs(3-j)*4][[17,23,28].find(i)]
    c.rect(j*7-23,16-h,5,h,sea_ink)
    c.rect(j*7-23,16-h,5,4,gold)
   if i==28:c.rect(-13,0,26,12,DARK);c.rect(-15,9,30,4,gold)
  19,24,29:
   for j in range(-4,5):
    var x=j*6
    var y=-15+abs(j)*3
    c.draw_line(Vector2(0,15),Vector2(x,y),sea_ink,3,true)
    if i==24 and j%2==0:c.draw_circle(Vector2(x,y),5,gold);c.draw_circle(Vector2(x,y),3,DARK)
   if i==19:c.rect(-14,12,28,5,gold)
   if i==29:c.draw_circle(Vector2(0,-8),16,gold);c.draw_circle(Vector2(0,-8),14,sea_ink);c.draw_circle(Vector2(-5,-14),5,Color.WHITE)
  20:
   for j in 7:c.draw_arc(Vector2.UP.rotated(j*TAU/7)*12,10,0,TAU,16,sea_ink,3,true)
   c.draw_circle(Vector2.ZERO,7,gold)
  25:
   for x in [-16,0,16]:
    var y=-6 if x else -18
    _cut(c,[x-6,15,x-6,y,x,y-4,x+6,y,x+6,y+6],sea_ink,false)
    c.draw_circle(Vector2(x+6,y+8),5,gold)
  26:
   _cut(c,[-28,0,-15,-10,-5,-15,0,-10,7,-15,28,0,11,12,-10,12],sea_ink)
   _cut(c,[-22,0,-7,-4,14,-3,21,0,4,5,-13,3],gold)
 c.draw_set_transform(Vector2.ZERO)

func _chart(c):
 var step = Vector2((c.size.x-440)/5,(c.size.y-480)/4)
 var origin = Vector2(270,c.size.y-255)
 var centers = []
 for p in tide.points:centers.append(_project(p,origin,step))
 for row in 5:
  var y = origin.y-row*step.y
  c.rect(40,y-step.y/2,c.size.x-80,step.y,Color("11313b") if row%2 else Color("0e2835"))
  for n in 8:
   var wave = PackedVector2Array()
   for j in 97:
    wave.append(Vector2(44+j*(c.size.x-88)/96,y+(n-3.5)*step.y/9+4*sin(j*0.7+n)+2*sin(j*1.7)))
   c.draw_polyline(wave,Color("639aa624"),1,true)
  c.txt(WARDS[row],100,y+6,16,c.GOLD,true)
 for link in tide.links:
  var a = centers[link.x]
  var b = centers[link.y]
  c.draw_line(a,b,DARK,12,true)
  var locked = tide.blocked.has(link.x*100+link.y)
  c.draw_line(a,b,Color("6d3c36") if locked else Color("498188"),7,true)
  c.draw_dashed_line(a,b,INK[4] if locked else Color("bdebd9"),2,8)
 var occupied = []
 for i in centers.size():
  var p = centers[i]
  var here = i==tide.current
  var label = g.TideBook.NAMES[i]
  var fs = _fit(c.body,label,22,step.x-48)
  var width = c.body.get_string_size(label,0,-1,fs).x+20
  var tag = Rect2(p.x-width/2,p.y+28,width,33)
  occupied.append(tag)
  occupied.append(Rect2(p-Vector2(43,47),Vector2(86,73)))
  c.draw_circle(p+Vector2.UP*10,37,DARK)
  c.draw_arc(p+Vector2.UP*10,37,0,TAU,48,c.GOLD if here else Color("467687"),2,true)
  _etch(c,p+Vector2.UP*9,i,1.0)
  c.draw_rect(tag,DARK)
  if here:c.draw_rect(tag,c.GOLD,false,2)
  c.txt(label,p.x,p.y+52,fs,c.GOLD if here else c.BONE)
  if i in tide.tides.clear:_stamp(c,p+Vector2(-101,-25),9,occupied)
 # Put permanent services in side margins; reserve the bridge for its own lock.
 for prop in props.values():
  var pos = _project(prop.position,origin,step)
  var home = centers[tide._cell(prop.position)]
  match prop.kind:
   0,1:pos=home+Vector2(-64,-23)
   4:
    if is_equal_approx(pos.x,home.x):pos.y+=8
   _:pos=home+Vector2(64 if pos.x>=home.x else -64,9 if pos.y>home.y else -26)
  _stamp(c,pos,prop.kind,occupied)
 _stamp(c,_project(w.at,origin,step),7,occupied)
 if _ash():_stamp(c,_project(w.grave,origin,step),8,occupied)
 for i in KEY.size():
  var pos = Vector2(64+i*(c.size.x-80)/KEY.size(),c.size.y-130)
  _symbol(c,pos,i)
  c.txt(KEY[i],pos.x+24,pos.y+8,23,c.BONE,false,-1)

func _stamp(c,pos,k,occupied):
 var p = pos
 if k in [7,8]:
  for box in occupied:
   if box.grow(16).has_point(pos) and box.size.y==73:
    p=box.get_center()+Vector2(64 if pos.x>=box.get_center().x else -64,18 if pos.y>=box.get_center().y else -16)
    break
 for i in 161:
  var clear = true
  for box in occupied:
   if box.grow(16).has_point(p):
    clear = false
    break
  if clear and Rect2(155,169,c.size.x-210,c.size.y-351).has_point(p):break
  p = pos+Vector2.RIGHT.rotated(i*PI/8)*(34+int(i/16)*16)
 if p!=pos and k in [7,8]:
  c.draw_line(p,p+p.direction_to(pos)*minf(25,pos.distance_to(p)),Color(INK[k],0.74),1.5,true)
 occupied.append(Rect2(p-Vector2(15,15),Vector2(30,30)))
 _symbol(c,p,k)

func _symbol(c,p,k):
 var col = INK[k]
 c.draw_circle(p,15,DARK)
 c.draw_arc(p,14,0,TAU,24,col,1.6,true)
 c.draw_set_transform(p,-g.yaw if k==7 else 0.0)
 match k:
  0:c.draw_colored_polygon(PackedVector2Array([Vector2(-7,4),Vector2(-5,-6),Vector2(-2,-1),Vector2(2,-10),Vector2(7,4),Vector2(0,9)]),col)
  1:
   c.draw_arc(Vector2.ZERO,6,PI,TAU,12,col,3,true)
   c.rect(-7,0,14,5,col)
   c.draw_circle(Vector2(0,7),2,col)
  2:
   c.draw_circle(Vector2(0,-4),4,col)
   c.draw_arc(Vector2(0,8),6,PI,TAU,12,col,4,true)
  3:
   c.draw_arc(Vector2.ZERO,6,0,TAU,16,col,2,true)
   for j in 4:c.draw_line(Vector2.UP.rotated(j*PI/4)*10,Vector2.DOWN.rotated(j*PI/4)*10,col,2,true)
  4:
   c.draw_arc(Vector2(0,-3),5,PI,TAU,12,col,2,true)
   c.rect(-7,-3,14,11,col)
   c.rect(-1,0,2,5,DARK)
  5:
   for r in [4,8]:c.draw_arc(Vector2.ZERO,r,0,TAU,20,col,2,true)
  6:c.draw_colored_polygon(PackedVector2Array([Vector2(0,-10),Vector2(6,0),Vector2(0,10),Vector2(-6,0)]),col)
  7:c.draw_colored_polygon(PackedVector2Array([Vector2(0,-11),Vector2(8,8),Vector2(0,4),Vector2(-8,8)]),col)
  8:
   c.draw_circle(Vector2(0,-3),7,col)
   c.rect(-4,1,8,7,col)
   for x in [-3,3]:c.draw_circle(Vector2(x,-3),2,DARK)
  9:c.draw_polyline(PackedVector2Array([Vector2(-8,0),Vector2(-2,6),Vector2(8,-7)]),col,3,true)
 c.draw_set_transform(Vector2.ZERO)

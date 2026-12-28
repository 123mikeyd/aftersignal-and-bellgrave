extends Node3D

# All marks are measured from the boss along the line to the player (+Z).
# The caller owns the clock; no tweens or timers outlive a skipped cut.
const D = preload("res://drama.gd")
const U = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const GOLD = Color("bc8748")
const ASH = Color("84736b")
const ICE = Color("91b6c1")
const LENGTH = [16.0,17.5,19.0,38.0,16.5]

func duration(zone:int)->float:
 return LENGTH[zone]

func subs(zone:int)->Array:
 match zone:
  0:return [[1.1,3.4,"One."],[4.1,6.4,"Two."],[7.4,10.1,"Down pikes!"],[11.1,15.6,D.TAUNTS[0]]]
  1:return [[1.5,5.2,"Mind the hem. The ink is still wet."],[6.1,10.9,"See this little constellation? His wife knew it at once."],[11.8,17.0,D.TAUNTS[1]]]
  2:return [[1.1,4.3,"Company, answer to your names."],[5.3,8.7,"Hear how well they mind me?"],[9.6,13.2,"Your captain had questions, too."],[13.8,18.6,D.TAUNTS[2]]]
  3:return [[1.0,4.1,"Istra.  You kept the tooth."],[5.0,8.5,"I had it set in gold. See?"],[9.0,12.5,"I thought you'd laugh. Like the night with the hare."],[13.3,18.9,D.CHALLENGE[0]],[19.5,22.9,D.CHALLENGE[1]],[23.7,30.7,D.CHALLENGE[2]],[31.3,34.4,"You said, ‘Hold me still.’"],[35.0,37.8,"And you did."]]
  _:return [[1.4,4.4,"A penny a day."],[5.3,8.3,"Three winters owing."],[9.1,12.2,"Open your hand, soldier."],[13.0,16.1,"Here is your pay."]]

var boss
var hero
var lens:Camera3D
var saved:Array
var joints:Array
var wound:Array
var frame:Transform3D
var ink:=ImmediateMesh.new()
var lamp:=OmniLight3D.new()
var glass:=CameraAttributesPractical.new()
var pigment:=StandardMaterial3D.new()
var b:Vector3
var h:Vector3
var clock:float

func _ready():
 visible=false
 # film_stop hides us before restoring the cast. Waiting for queue_free
 # would overwrite the first gameplay pose and the controller's visibility.
 visibility_changed.connect(_on_visibility)
 var strokes=MeshInstance3D.new()
 strokes.mesh=ink
 strokes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 pigment.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 pigment.vertex_color_use_as_albedo=true
 pigment.cull_mode=BaseMaterial3D.CULL_DISABLED
 add_child(strokes)
 add_child(lamp)
 lamp.omni_range=4.5
 glass.dof_blur_far_enabled=true
 glass.dof_blur_amount=.085

func _on_visibility():
 if not visible:finish()

func finish():
 if saved.is_empty():return
 for row in joints:
  if is_instance_valid(row[0]):
   row[0].transform=row[1]
   row[0].visible=row[2]
 joints.clear()
 if not wound.is_empty():
  wound[0].set_shader_parameter("motion",wound[1])
  wound[0].set_shader_parameter("wound",wound[2])
  wound.clear()
 if is_instance_valid(lens):
  lens.transform=saved[0]
  lens.fov=saved[1]
  lens.attributes=saved[2]
 saved.clear()
 ink.clear_surfaces()
 visible=false

func _exit_tree():finish()

func shot(g,t:float):
 var zone:int=g.w.zone
 if t>=duration(zone):
  finish()
  return
 if saved.is_empty():
  boss=g.actors.back()
  hero=g.avatar
  lens=g.camera
  saved=[lens.transform,lens.fov,lens.attributes]
  for actor in [boss,hero]:
   for n in [actor]+actor.find_children("*","Node3D",true,false):
    joints.append([n,n.transform,n.visible])
  # The Choir's jaws are shader driven rather than joint driven.
  if zone==4:
   var mat:ShaderMaterial=boss.mat
   wound=[mat,mat.get_shader_parameter("motion"),mat.get_shader_parameter("wound")]
  var axis:Vector3=hero.global_position-boss.global_position
  frame=Transform3D(Basis(U,atan2(axis.x,axis.z)),boss.global_position)
  global_transform=frame
  lens.attributes=glass
  glass.exposure_multiplier=[.76,.72,.53,.74,.65][zone]
 clock=maxf(0,t)
 visible=true
 hero.visible=true
 boss.visible=true
 b=Vector3.ZERO
 h=Z*6.7
 lamp.light_energy=1.15
 lamp.light_color=Color("f2c29a")
 ink.clear_surfaces()
 ink.surface_begin(Mesh.PRIMITIVE_TRIANGLES,pigment)
 match zone:
  0:_pikes()
  1:_garden()
  2:_vespers()
  3:_tooth()
  4:_tithe()
 ink.surface_end()

func _place(pose:String,p:float,yaw:=0.0,guard:="idle",effort:=0.0):
 boss.global_position=frame*b
 hero.global_position=frame*h
 boss.global_rotation=Vector3(0,frame.basis.get_euler().y+PI+yaw,0)
 hero.global_rotation=Vector3(0,frame.basis.get_euler().y,0)
 boss.animate(pose,p,clock)
 hero.animate(guard,effort,clock)

func _eye(at:Vector3,target:Vector3,fov:float):
 lens.global_position=frame*at
 lens.look_at(frame*target)
 lens.fov=fov
 var distance:=at.distance_to(target)
 glass.dof_blur_far_distance=distance*1.13+.18
 glass.dof_blur_far_transition=maxf(.48,distance*.5)

func _s(a:float,c:float)->float:return smoothstep(a,c,clock)

func _face(head:Node3D,y:float,depth:float)->Vector3:
 return to_local(head.to_global(Vector3(0,y,-depth)))

# Fine flecks of ash; keep the near plane clear even on the reverses.
func _ash(col:Color,fall:float):
 for i in 48:
  var a=Vector3(sin(i*9+clock*.21)*3.8,fposmod(7.3*i-clock*fall,6.),cos(i*3.8)*2.8-.7)
  var r=.004+.002*(i%4)
  ink.surface_set_color(col)
  for v in [a-X*r,a+U*r*2,a+Z*r+X*r]:ink.surface_add_vertex(v)

func _pikes():
 var t:=clock
 var rush=_s(5.8,8.0)
 b=Z*(-3.7+3.7*rush)
 var pose="run" if t>=5.8 and t<8.0 else ("strike" if t>=8.8 else "wind")
 var guard="block" if t>=8.9 and t<11 else "idle"
 _place(pose,_s(8.8,10.3) if t>=8.8 else _s(8,8.8),-.48*(1-_s(3.6,5.8)),guard)
 var face=_face(boss.rig.head,.085,.24)
 # Two ranks lower in succession. The central lane stays open for the charge.
 for side in [-1,1]:
  for i in 8:
   var a=Vector3(side*(3.15+.12*sin(i*17)),0,-5+i*1.15)
   var beat=i*.066+.13*side
   var angle=.1+1.19*_s(7.74+beat,8.84+beat)
   var dir=U*cos(angle)+Vector3(-side*.45,0,.893)*sin(angle)
   var tip=a+dir*4.65
   var across=X*.028
   ink.surface_set_color(Color("30232a"))
   for v in [a-across,a+across,tip-across,tip-across,a+across,tip+across]:ink.surface_add_vertex(v)
   ink.surface_set_color(Color("928579"))
   for v in [tip-across*2.5,tip+across*2.5,tip+dir*.49]:ink.surface_add_vertex(v)
 _ash(ASH,-.28)
 lamp.position=b+Vector3(-1.6,3.6,1.65)
 lamp.light_energy=1.3+2.1*exp(-absf(t-9.32)*6)
 if t<3.6:_eye(b+Vector3(-2.4+.19*t,1.15,5.6),b+U*(2.17+.36*_s(0,3.6)),42)
 elif t<5.8:_eye(face+Vector3(-1.4+.16*(t-3.6),-.21,2.42),face+X*.18,33)
 elif t<8.8:_eye(Vector3(-.75,1.23,4.75+rush),b+U*2.23,43+6*rush)
 elif t<11:_eye(Vector3(-1.85,1.65,7.95),U*1.93+X*.85,41)
 elif t<14:_eye(face+Vector3(-1.33+.16*(t-11),-.38,3.09),face+X*.18,34-1.2*(t-11))
 else:_reverse(-1.)

func _reverse(side:float):
 var eye=_face(hero.helm,.08,.08)
 lamp.position=eye+Vector3(-side*.96,.43,-1.16)
 lamp.light_energy=1.85
 _eye(eye+Vector3(side*.92,.01,-1.92),eye+X*side*.14,31)

func _garden():
 var t:=clock
 var rise=_s(4,9)-_s(12,16)
 b=U*(rise*.78)
 _place("wind",_s(3,10)-.6*_s(13,17),.87*(1-_s(2,7)))
 var face=_face(boss.rig.head,.16,.13)
 _ash(ICE,-.34)
 lamp.light_color=ICE
 lamp.position=b+Vector3(1.5,3.6,1.65)
 if t<3.5:_eye(Vector3(4.1-.23*t,1.17,6.45),b+U*(1.98+.18*_s(0,3.5)),44)
 elif t<7:_eye(b+Vector3(2.6-.19*(t-3.5),2.42,3.65),face-U*.49-X*.48,38)
 elif t<11:_eye(b+Vector3(1.2-.23*(t-7),1.6,6.2),b+U*2.78,43)
 elif t<14:_reverse(1.)
 else:_eye(face+Vector3(.99-.16*(t-14),-.22,2.72),face-X*.21,33-1.2*(t-14))

func _vespers():
 var t:=clock
 var toll=_s(8.2,10.2)
 _place("wind" if t<8.2 else "strike",_s(3.4,8.2) if t<8.2 else toll,-.24*(1-_s(2,6)),"hurt" if t>8.8 and t<11 else "idle",_s(8.8,10.6))
 # The witness stays sealed. Track the outer veil, not the prisoner or
 # the old five-metre monster's head. The live crucible supplies the halo.
 var veil=_face(boss.mask,.39,.86)
 _ash(GOLD,-.41)
 lamp.position=veil+Vector3(-1.65,.7,1.3)
 lamp.light_energy=1.2+2.7*exp(-absf(t-8.94)*5)
 if t<3.4:_eye(h+Vector3(-1.24,1.22,1.62),U*(3.01+.36*_s(0,3.4))+X*.79,54)
 elif t<7.9:_eye(Vector3(-3.1+.36*(t-3.4),2.71,7.5),U*3.51,46-1.7*(t-3.4))
 elif t<11:_eye(Vector3(-5.85,1.4,5.92),U*2.89+Z*2.4,58)
 elif t<13.7:_reverse(-1.)
 elif t<17:_eye(veil+Vector3(-1.04+.18*(t-13.7),-.22,3.64),veil+X*.22,35-1.3*(t-13.7))
 else:_eye(h+Vector3(-1.65,1.54,2.6),U*3.06+X*.94,50)

func _tooth():
 var t:=clock
 var turn=_s(3,6.8)
 var pain=_s(21,25)-_s(28,32)
 var draw=_s(34.6,37.7)
 h=Z*2.76
 _place("wind",.88*draw,-.98*(1-turn),"heavy" if t>34.6 else "idle",.19*draw)
 boss.rig.head.rotation.x-=.23*pain+.11*(1-turn)
 boss.rig.head.rotation.y+=.36*(1-turn)+.23*pain
 boss.rig["arm-1"].rotation.x+=.32*(_s(10,13)-_s(29,32))
 hero.helm.rotation.x-=.17*(_s(19.5,22)-_s(30.7,32.9))
 var face=_face(boss.rig.head,.135,.1)
 var helm=_face(hero.helm,.08,.08)
 var glint=to_local(boss.rig.head.to_global(Vector3(.02,.059,-.155)))
 var flash=exp(-pow((t-7.9)*5,2))
 var winter=_s(12,20)
 _ash(GOLD.lerp(ICE,winter),.22)
 ink.surface_set_color(Color(1,.75,.29))
 for v in [glint-X*.011*flash,glint+U*.005*flash,glint+X*.011*flash]:ink.surface_add_vertex(v)
 lamp.position=Vector3(-.93,2.23,1.38)
 lamp.light_color=Color("ffbf8f").lerp(Color("a7c9fc"),winter)
 lamp.light_energy=1.1+.32*flash
 if t<4.4:_eye(Vector3(-2.27+.11*t,1.61,2.41),face-U*.21+X*.21,32)
 elif t<7:_eye(face+Vector3(-.84+.14*(t-4.4),.04,1.65),face+X*.09,31)
 elif t<8.9:_eye(glint+Vector3(-.18,.04,.94),glint+U*.052,23)
 elif t<13:_eye(Vector3(-3.55+.11*(t-8.9),1.77,1.39),h*.5+U*1.65,43)
 elif t<19.2:_eye(Vector3(-.97+.045*(t-13),1.84,2.47),face+X*.21-U*.09,27)
 elif t<23.5:_eye(helm+Vector3(-.89,.03,-1.57),helm-X*.1,28)
 elif t<30.9:_eye(face+Vector3(-.67+.054*(t-23.5),-.015,1.48-.04*(t-23.5)),face+X*.065,26)
 elif t<34.8:_eye(helm+Vector3(-.44,.01,-1.27),helm-X*.064,27)
 else:_eye(Vector3(-3.9-1.45*draw,1.64-.62*draw,1.52),h*.5+U*1.37,37)

func _tithe():
 var t:=clock
 var breach=_s(3.1,5.1)
 var snap=_s(10.6,12.7)
 b=U*(-2.46*(1-breach))+Z*(.46*sin(PI*snap))
 _place("wind" if t<10.6 else "strike",_s(6,10) if t<10.6 else snap,.2*(1-_s(4,8)),"block" if t>11 else "idle")
 _ash(ASH,-.31)
 lamp.light_color=Color("ff915e")
 lamp.position=Vector3(-1.45,1.82+1.55*breach,2.36)
 lamp.light_energy=1.1+.44*breach
 if t<3.2:_eye(Vector3(-2.64+.25*t,.69,3.7),U*.96+Z*.43,33)
 elif t<6:_eye(Vector3(-1.9,1.14,5.52),U*(1.05+1.46*breach),42+6*breach)
 elif t<9:_eye(Vector3(-3.3+.39*(t-6),2.91,3.72),U*3.29+X*.26,36)
 elif t<10.6:_reverse(-1.)
 elif t<12.6:_eye(Vector3(-5.4,1.69,4.39),U*2.29+Z*2.84,52)
 else:_eye(h+Vector3(-1.46,1.39,2.14),U*2.48+X*.93,41-1.2*(t-12.6))

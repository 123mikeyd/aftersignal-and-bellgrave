extends Node3D
## Trial prologues. All motion is sampled from film time, including debris.
const LENGTH = 24.0
const U = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const TINT = [Color("ff7529"), Color("ff214b"), Color("73dcff"), Color("b6f751"), Color("919bff"), Color("e5bc83")]
const WORDS = [
 ["They chained me to the west gate.","Three winters I held it shut.","Then I heard my boy outside.","There is no west gate now."],
 ["My sister tied this cloth herself.","She said I watched the blade too closely.","There. Your heart skipped a beat.","That's where I put the point."],
 ["I buried her beneath the lake.","Come spring, the lake gave back her bones.","She still brings me what I shoot.","Fly home, little hunter."],
 ["The first sign is a sweet taste.","The second is a bird at the window.","By the third, you beg me to cut.","Open your mouth. Taste anything?"],
 ["A bolt struck the watchtower at noon.","We dug out nine suits of armour.","Eight were empty.","The ninth still thinks it's a man."],
 ["One black bead for every grave I dug.","At dusk I count them back to sleep.","Tonight I came up one short.","Hold still. Let me count again."]
]

func subs(variant:int) -> Array:
 var lines:Array = WORDS[variant]
 return [[.7,4.6,lines[0]],[5.4,9.8,lines[1]],[11.2,15.5,lines[2]],[18.1,22.8,lines[3]]]

var pools:Array[MultiMesh] = []
var used := [0,0,0]
var lamp := OmniLight3D.new()
var rim := OmniLight3D.new()
var focus := CameraAttributesPractical.new()
var lens:Camera3D
var t := 0.0
var dye:Color
var foe:Vector3
var hero:Vector3
var impact := 0.0

func _build():
 add_child(lamp)
 add_child(rim)
 rim.omni_range = 5.6
 focus.dof_blur_far_enabled = true
 focus.dof_blur_far_transition = 9.
 focus.dof_blur_amount = .105
 lens.attributes = focus
 # Grade only this camera; film_stop releases both overrides on skip.
 var world := get_world_3d().environment
 if world:
  var grade := world.duplicate() as Environment
  grade.tonemap_mode = Environment.TONE_MAPPER_ACES
  grade.tonemap_exposure = .78
  grade.adjustment_enabled = true
  grade.adjustment_saturation = .88
  grade.fog_enabled = true
  grade.fog_light_color = Color("51465c").lerp(dye,.13)
  grade.fog_density = .027
  grade.fog_sky_affect = .32
  lens.environment = grade
 lamp.omni_range = 7.0
 for i in 3:
  var batch := MultiMeshInstance3D.new()
  var mm := MultiMesh.new()
  var mat := StandardMaterial3D.new()
  mat.vertex_color_use_as_albedo = true
  mat.roughness = .32
  if i != 2:
   var ball := SphereMesh.new()
   ball.radial_segments = 24
   ball.rings = 12
   mm.mesh = ball
  else:
   var thread := CylinderMesh.new()
   thread.height = 1.0
   thread.radial_segments = 16
   mm.mesh = thread
   mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
  mm.transform_format = MultiMesh.TRANSFORM_3D
  mm.use_colors = true
  mm.instance_count = 320
  mm.custom_aabb = AABB(Vector3(-16,-3,-16),Vector3(32,21,32))
  batch.multimesh = mm
  batch.material_override = mat
  batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(batch)
  pools.append(mm)

func _piece(k:int,p:Vector3,b:Basis,c:Color):
 var n:int = used[k]
 pools[k].set_instance_transform(n,Transform3D(b,p))
 pools[k].set_instance_color(n,c)
 used[k] += 1

func _orb(p:Vector3,size:Vector3,c:Color,roll:=0.0):
 _piece(0,p,Basis(Z,roll)*Basis.from_scale(size),c)

func _tip(a:Vector3,b:Vector3,width:float,c:Color,light:=true):
 var d := b-a
 if d.length_squared()<.000001 or width<.0001: return
 _piece(2 if light else 1,(a+b)*.5,Basis(Quaternion(U,d.normalized()))*Basis.from_scale(Vector3(width,d.length(),width)),c)

func _s(a:float,b:float)->float: return smoothstep(a,b,t)
func _rad(a:float)->Vector3: return X*cos(a)+Z*sin(a)
func _view(eye:Vector3,aim:Vector3,f:float,roll:=0.):
 lens.global_position = eye + impact*Vector3(sin(73*t),cos(52*t),0)*.045
 focus.dof_blur_far_distance = eye.distance_to(aim)+2.8
 lens.look_at(aim)
 lens.rotate_object_local(Z,roll)
 lens.fov = f

func _act(body,pose:String,p:float):
 if body.has_method("animate"): body.animate(pose,clampf(p,0.,1.),t)

func shot(g,t:float):
 self.t = t
 lens = g.camera
 var id:int = g.w.trial
 dye = TINT[id]
 if pools.is_empty(): _build()
 used.fill(0)
 var enemy = g.actors.back()
 foe = Vector3.ZERO
 hero = Z*10
 impact = 0.
 lamp.light_color = dye.lerp(Color("fff0da"),.51)
 lamp.light_energy = 2.1+.22*sin(t*4.)
 lamp.position = Vector3(-1.45,2.85,1.8)
 var pose := "wind"
 var phase := _s(1.,10.)
 var guard := "idle"
 var reaction := 0.
 match id:
  0:
   var charge := _s(9.,14.3)
   foe.z = -6.*(1.-charge)+6.9*(charge-_s(16.,20.))
   foe.y = absf(sin(8*t))*.19*(_s(8.,10.)-_s(14.,14.3))
   if t>=9. and t<13.6: pose="run"
   elif t>=13.6 and t<16.: pose="heavy"; phase=(t-13.6)/1.6
   elif t>=16. and t<20.: pose="run"
   hero.z += 1.8*(_s(14.3,15.)-_s(17.,21.))
   if t>12. and t<17.: guard="block"
   _iron()
  1:
   foe.x = -2.*sin(PI*_s(4.,9.))+2.4*sin(PI*_s(11.,15.))
   foe.z = 7.8*(_s(12.,13.6)-_s(15.4,17.))
   if t>12.8 and t<16.: pose="light"; phase=fmod(t-12.8,1.05)/1.05
   hero.x = -2.2*(_s(13.,14.2)-_s(16.,19.))
   if t>=13. and t<14.2: guard="roll"; reaction=(t-13.)/1.2
   _blood()
  2:
   pose="cast"; phase=_s(6.,17.)
   if t>14. and t<18.: guard="block"
   _frost()
  3:
   foe.z = 3.6*(_s(5.,10.)-_s(16.,20.))
   if t>11. and t<16.: pose="light"; phase=_s(11.,15.)
   if t>15. and t<17.: guard="hurt"; reaction=(t-15.)*.5
   _plague()
  4:
   foe.y = 3.4*(_s(4.,11.)-_s(13.8,14.4))
   pose="cast"; phase=_s(0.,19.)
   if t>13.6 and t<15.6: pose="heavy"; phase=(t-13.6)*.5
   if t>13. and t<18.: guard="block"
   _storm()
  5:
   pose="cast"; phase=_s(4.,18.)
   foe.y = (.6+.08*sin(2.*t))*(_s(5.,9.)-_s(15.,18.))
   if t>14. and t<19.: guard="cast"; reaction=_s(14.,19.)
   _grave()
 if t>=18.:
  var pull := _s(18.,21.)
  _view(foe+Vector3(2.9-1.5*pull,1.55+.6*pull,6.6-.8*pull),foe+U*1.94,43.)
 if t>=21.:
  var back := _s(21.,24.)
  _view(hero+Vector3(4.2-2.5*back,2.7+.68*back,4.5+.55*back),Vector3(0,1.4,4.),45.+18.*back)
 rim.position = foe+Vector3(1.55,3.6,-1.75)
 rim.light_color = dye.lerp(Color("ffedd4"),.24)
 rim.light_energy = (5.4+impact*1.8)*(1.-_s(21.,23.9))
 lamp.light_energy *= 1.-_s(21.,23.9)
 for i in 3: pools[i].visible_instance_count = used[i] if t<23.9 else 0
 enemy.global_position = foe
 g.avatar.global_position = hero
 var facing := atan2(hero.x-foe.x,hero.z-foe.z)
 enemy.rotation.y = PI+facing
 g.avatar.rotation.y = facing
 if pose in ["light","heavy"]: pose="strike"
 if pose=="cast":
  pose="wind" if phase<.65 else "strike"
  phase=phase/.65 if phase<.65 else (phase-.65)/.35
 if t>=18. and id!=0: pose="wind"; phase=_s(18.,21.)*(1.-_s(21.,24.))
 if id==0 and t>=20.: phase=1.-_s(21.,24.)
 _act(enemy,pose,phase)
 _act(g.avatar,guard,reaction)

# The gate's bars buckle and become a pair of incandescent horns.
func _iron():
 var bend := _s(4.,8.)
 var hit := _s(14.3,16.6)
 impact = 1.-hit if t>=14.3 else 0.
 var brow := foe+U*(2.65-.78*(_s(7.,10.)-_s(14.3,16.)))+Z*.55
 lamp.position = brow+Z
 for side:float in [-1.,1.]:
  for j in 5:
   var foot := Vector3(side*(1.65+j*.77+4.*bend),-.08,-3.7)
   var top := foot+U*6.+X*side*bend*(2.+j)+Z*bend*2.
   _tip(foot,top,.21,Color("332c29"),false)
   _tip(foot+Z*.11,top+Z*.05,.022,dye)
  var a := brow+X*side*.35
  for i in 13:
   var u := (i+1)/13.
   var b := brow+X*side*(.35+1.95*sin(u*1.83))+U*(1.6*u*u-.36*sin(u*PI))+Z*u*.86
   _tip(a,b+(b-a)*.16,(.26-.24*u)*bend*(1.-_s(15.,18.)),dye.lightened(u*.65))
   a=b
 for j in 62:
  var age := fposmod(t*1.5+j*.618,1.)
  var p := foe+_rad(j*2.4)*(.75+age*2.)+U*(.15+age*1.6)-Z*age*3.
  _tip(p,p+U*.19-Z*.25,.04*(1.-age),dye)
 if t>=14.3 and hit<1.:
  for i in 54:
   var p := Z*7.7+_rad(i*2.4)*hit*(3.+i%5)+U*sin(hit*PI)*(1.+i%4)
   _tip(p,p+_rad(i)*.55+U*.25,.23*(1.-hit),dye,i%3==0)
 if t<5.: _view(foe+Vector3(-1.5+.3*t,1.25,9.-.26*t),foe+U*1.72,43.)
 elif t<10.: _view(foe+Vector3(2.-bend*2.,1.,8.4),foe+U*2.12,46.)
 elif t<14.3: _view(foe+Vector3(-6.,1.5,5.),foe+U*1.82,48.,-.035)
 else: _view(Vector3(10,2.,10.),foe.lerp(hero,.46)+U*1.48,46.)

# A single rose unthreads into the blindfold, then three cuts.
func _blood():
 var open := _s(1.,4.5)
 var scatter := _s(4.5,9.)
 var bud := Vector3(-1.15,1.95,1.45)
 for i in 68:
  var a := i*2.4+t*.45+scatter*3.
  var r := .035+sqrt(i/68.)*(.11+.27*open)
  var p := bud+Vector3(cos(a)*r,sin(a)*r,.3-r)
  var drift := foe+_rad(a+t*.65)*(1.3+i%6*.49)+U*(1.9+1.75*sin(a*3.+t))
  _orb(p.lerp(drift,scatter),Vector3(.12,.215,.07),dye.darkened(.12+.16*(i%5)),a+.93+t*scatter)
 var eye := foe+U*2.78+Z*.43
 lamp.position = eye+Vector3(-1,.4,1.3)
 for side:float in [-1.,1.]:
  var a := eye
  for i in 29:
   var u := (i+1)/29.
   var b := eye+Vector3(side*u*3.6,u*.58*sin(u*8.-t*3.),-u*2.)
   _tip(a,b+(b-a)*.1,(.075-.066*u)*scatter,dye)
   a=b
 for i in 3:
  var stroke := clampf((t-13.22-i*1.05)*1.6,0.,1.)
  if stroke<=0. or stroke>=1.: continue
  for j in 22:
   var a := (j/22.-.65+stroke)*2.7
   var p := foe+Vector3(sin(a)*2.,1.4+sin(a+i)*.8,cos(a)*2.)
   _tip(p,p+Vector3(cos(a),.4*cos(a+i),-sin(a))*.47,.12*sin(PI*stroke),Color("ffb5af"))
 if t<4.5: _view(foe+Vector3(.55-.25*t,2.18,5.65),bud.lerp(foe+U*2.1,.5),41.)
 elif t<11.: _view(foe+Vector3(-2.+.6*(t-5.),2.35,7.5),foe+U*1.85,43.)
 else: _view(foe+Vector3(8.,2.3,3.8),foe+U*1.48+Z*1.6,44.,.035)

# Both familiars share articulated shoulders; only the winter bird has bare ribs.
func _bird(p:Vector3,a:float,bone:bool):
 var ink := Color("e7f8ff") if bone else Color("110f20")
 var f := _rad(a)
 var x := _rad(a+PI*.5)
 var skull := p+f*.47+U*.19
 _orb(skull,Vector3(.37,.36,.38),ink)
 _tip(skull,skull+f*.52-U*.12,.24,ink,false)
 _tip(p+f*.52,p-f*.97,.16 if bone else .61,ink,false)
 for side:float in [-1.,1.]:
  _orb(skull+x*.166*side+f*.06,Vector3.ONE*.073,dye)
  var flap := sin(t*4.5)*.65
  var shoulder := p+x*side*.94+U*(.48+flap)
  var end := shoulder+x*side*1.1-U*(.35-flap*.44)-f*.35
  _tip(p,shoulder,.14,ink,false)
  _tip(shoulder,end,.12,ink,false)
  for i in 13:
   var u := i/12.
   var anchor := p.lerp(shoulder,u*2.) if u<.5 else shoulder.lerp(end,2.*u-1.)
   var tip := anchor-f*(.58+.65*sin(PI*u))+x*side*u*.46-U*.25
   _tip(anchor,tip,.064 if bone else .38,ink,false)
   _tip(tip,tip+f*.44,.025,dye)
   if bone and i<6:
    var rib := p-f*i*.115
    _tip(rib,rib+x*side*.17-U*.23,.057,ink,false)

func _frost():
 var swoop := _s(5.,10.)
 var dive := _s(10.,14.)
 var p := Vector3(4.*sin(swoop*TAU),4.3+sin(t*1.5)*.34-3.6*dive,4.*cos(swoop*TAU)+4.6*dive)
 p+=Vector3(-9.,7.,3.)*_s(14.,17.)
 _bird(p,PI*.5-TAU*swoop,true)
 lamp.position = p+U+Z
 for i in 54:
  var z := i*.18
  var grow := _s(12.5+z*.19,13.7+z*.19)-_s(16.,18.)
  var a := Vector3((-1. if i%2 else 1.)*(.8+.6*sin(i*4.)),.02,z)
  _tip(a,a+Vector3(a.x*.48,.28+(i%7)*.2,.7)*grow,.13*grow,dye,i%4==0)
 for i in 105:
  var a := Vector3(sin(i*45.)*6.+sin(t+i),fposmod(i*.68-t*.7,7.),cos(i*14.)*7.+4.)
  _tip(a,a+U*.084,.047,Color.ALICE_BLUE)
 if t<5.: _view(p+Vector3(-4.+t*.49,.5,5.),p,44.)
 elif t<10.: _view(Vector3(-7.+swoop*3.,3.,11.),p*.44+U*1.12,52.)
 elif t<14.: _view(p+Vector3(-6.,1.3,2.6),p,45.)
 else: _view(Vector3(10.,3.2,8.),Vector3(0,1.45,5.),45.)

func _plague():
 var fly := _s(2.5,8.)
 var p := Vector3(3.65+sin(fly*PI)*1.3,3.1+sin(fly*PI)*1.85,6.-6.8*fly)+foe
 p+=Vector3(6.,4.,-4.)*_s(12.,16.)
 _bird(p,PI*.5+PI*sin(fly*PI),false)
 var cut := _s(12.5,13.5)
 var grip := foe+Vector3(-1.15+cut*2.3,1.55+.82*_s(7.,11.)-cut,1.4)
 # The preceptor carries the real blade. Trace its sweep with spores only.
 lamp.position = grip+Z+U*.65
 for i in 70:
  var u := fposmod(i*.618+t*.35,1.)
  var a := grip+_rad(i*4.7+t)*u*1.8+U*(u*1.7-1.)+Z*cut*u*5.
  _orb(a,Vector3.ONE*(.012+.031*sin(PI*u)),dye.darkened(.14*(i%5)))
 if t<5.: _view(p+Vector3(3.6,.85,5.),p,44.)
 elif t<9.: _view(foe+Vector3(-2.,1.8,8.),foe+U*2.1+X*1.6,49.)
 elif t<13.: _view(foe+Vector3(-3.6+.45*(t-9.),2.15,6.9),foe+U*1.83+X*.48,43.)
 else: _view(Vector3(-9.,2.55,9.7),foe.lerp(hero,.46)+U*1.5,44.)

func _arc(a:Vector3,b:Vector3,k:int,w:float):
 var prev := a
 for i in 16:
  var u := (i+1)/16.
  var pt := a.lerp(b,u)+_rad(i*17.+floor(t*12.)+k)*sin(PI*u)*.39
  _tip(prev,pt+(pt-prev)*.28,w,dye.lightened(.55))
  if i%4==2: _tip(pt,pt+_rad(i+k)*.87-U*.68,w*.52,dye)
  prev=pt

func _storm():
 var core := foe+U*2.18
 var pulse := pow(maxf(0.,cos(t*4.)),6.)
 impact = 1.-_s(14.4,15.4) if t>=14.4 else 0.
 lamp.position = core+Z*1.3
 lamp.light_energy = 1.8+pulse*2.6+impact*4.
 for i in 5:
  var end := _rad(i*TAU/5.+t*.75)*3.6+U*.08
  if t<14.4: end+=U*(9.+i)
  else: end*=1.+2.*_s(14.4,16.)
  _arc(core+_rad(i)*.95-Z*.55,end,i,(.032+.034*pulse)*(1.-_s(16.,18.)))
 for i in 42:
  var r := _rad(i*2.4+t)
  var p := r*(1.7+i%5*.31)+U*(.18+foe.y*(.7+sin(i+t)*.45))
  _tip(p,p+U*.18+r*.15,.12,Color("423f56"),false)
 if t<5.: _view(Vector3(3.,1.+t*.25,7.),core-U*.45,45.)
 elif t<11.: _view(_rad(t*.25-.4)*10.+U*(1.6+.48*foe.y),core-U*1.2,52.)
 elif t<14.4: _view(foe+Vector3(-4.,4.,5.8),core-U*.41,46.,.045)
 else: _view(Vector3(7.,2.65,12.),U*1.55+Z*4.6,48.)

func _grave():
 var ascend := _s(3.,9.)
 var split := _s(12.,16.)
 var fade := 1.-_s(16.,19.)
 var first := Vector3.ZERO
 var prev := Vector3.ZERO
 for i in 73:
  var a := (i%72)*TAU/72.+t*.23
  var r := 3.6-ascend*1.5
  var p := Vector3(r*cos(a),.14+ascend*(2.3+r*sin(a)),r*sin(a)*(1.-ascend)-ascend*.78)
  p += Vector3(cos(a)*1.4,sin(a)*1.5,9.*(1.+cos(3.*a))*.5)*split
  if i==0: first=p
  else: _tip(prev,p,.029*fade,dye)
  if i<72:
   var size := (.33 if i%6==0 else .225)*fade
   if size>.001:
    _orb(p,Vector3.ONE*size,Color("100d1a"))
    _orb(p+Z*size*.45,Vector3.ONE*size*.16,dye)
  prev=p
 lamp.position = first+Z*.9+U*.5
 for i in 42:
  var a := i*2.4
  var base := _rad(a)*(4.+i%6)+Z*4.
  var height := fposmod(i*.719+t*.32,1.)
  var ember := base+U*height*2.7+X*sin(t+i)*.3
  _tip(ember,ember+U*.14,.026*sin(PI*height),dye)
 if t<4.: _view(first+Vector3(3.,2.25,4.),first*.6+U*.98,45.)
 elif t<9.: _view(Vector3(2.,9.-ascend*7.,8.8),U*(.5+ascend*1.7),52.)
 elif t<13.: _view(Vector3(0,1.48,9.-.23*(t-9.)),U*2.28,47.)
 else: _view(Vector3(11.,3.,8.),Vector3(0,2.,4.),47.)

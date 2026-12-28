extends Node3D
## Set before entering the tree. All reliefs face inward, beyond the camera stops.
var zone = 0
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const VOID = Color("090615")
const GOLD = Color("bf8241")
const BONE = Color("dec198")
var frame := Transform3D.IDENTITY
var surface := SurfaceTool.new()
var count := 0
var motion := Vector2.ZERO
var paint := ShaderMaterial.new()

func _ready() -> void:
 var shader := Shader.new()
 shader.code = INK
 paint.shader = shader
 for side: int in [-1,1]:
  for bay in 3:
   surface.begin(Mesh.PRIMITIVE_TRIANGLES)
   count = 0
   for j in 2:
    var i := 3*bay+2*j+(1 if side<0 else 0)
    if i>10: continue
    if i==0 and zone!=0: continue
    var z := 5.5-11*i
    var scale_factor := .9+.1*sin(i*8.2)
    var depth := 17.82
    if zone==0:
     if j==1: continue
     scale_factor = .9+.13*cos(i*3.)
     depth = 20.98
     z -= 21
    elif zone==2:
     z -= 1
     depth = 18.82
    # Mirror across the nave; cant faces slightly toward arriving players.
    var axes := Basis(Z, Y, -side*X).rotated(Y,side*.23)
    frame = Transform3D(axes.scaled(Vector3.ONE*scale_factor),Vector3(side*depth,0,z))
    motion = Vector2(0,i)
    match zone:
     0: _wake(i)
     1: _drowned(i)
     2: _gaoler(i)
   if count:
    var relief := MeshInstance3D.new()
    relief.name = "Litany_%d_%d" % [side,bay]
    relief.mesh = surface.commit()
    relief.material_override = paint
    relief.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    relief.extra_cull_margin = 1.2
    add_child(relief)
   surface.clear()

# Connect successive elliptical sections with shared vertices.
func _ring(p:Vector3,a:Vector3,b:Vector3,c:Color,n:int,join:bool,pleat:=0.) -> void:
 for k in n:
  var t := TAU*k/n
  var offset := a*cos(t)+b*sin(t)
  var normal := a.normalized()*b.length()*cos(t)+b.normalized()*a.length()*sin(t)
  var fold := sin(9*t+p.y*.31)+.4*sin(13*t-p.y*.37)
  surface.set_color(c*(1.+pleat*fold*2.))
  surface.set_normal((frame.basis*normal).normalized())
  surface.set_uv(motion)
  surface.add_vertex(frame*(p+offset*(1.+pleat*fold)))
  if join:
   var u := count+k
   var v := count+(k+1)%n
   surface.add_index(u-n)
   surface.add_index(u)
   surface.add_index(v)
   surface.add_index(v)
   surface.add_index(v-n)
   surface.add_index(u-n)
 count += n

func _flesh(p:Vector3,r:Vector3,c:Color,n:=10) -> void:
 var rows := maxi(3,n>>1)
 for k in rows+1:
  var t := PI*k/rows
  var w := maxf(.001,sin(t))
  _ring(p-Y*r.y*cos(t),X*r.x*w,Z*r.z*w,c.darkened(.31*(1.+cos(t))),n,k>0)

func _strand(points:Array,r:Array,c:Color,n:=6) -> void:
 var axis := Z
 for k in points.size():
  var tangent:Vector3 = (points[mini(k+1,points.size()-1)]-points[maxi(k-1,0)]).normalized()
  if absf(axis.dot(tangent))>.98: axis = X if absf(tangent.x)<.8 else Y
  var across := tangent.cross(axis).normalized()
  axis = across.cross(tangent)
  _ring(points[k],axis*r[k],across*r[k],c,n,k>0)

func _loop(p:Vector3,a:Vector3,b:Vector3,r:float,c:Color,n:=16) -> void:
 var path := []
 var widths := []
 for k in n+1:
  var t := TAU*k/n
  path.append(p+a*cos(t)+b*sin(t))
  widths.append(r)
 _strand(path,widths,c,5)

func _wake(i:int) -> void:
 var veil := Color("417078")
 var rim := Color("a6e1ce")
 motion.x = -1
 var h := 11.+sin(i)*1.4
 var head := Y*h+Z*.6
 for k in 19:
  var t := k/18.
  var w := 2.65+.78*cos(6*t)+.65*sin(10*t)-2.9*pow(t,12)
  _ring(Y*(h-1.)*t+X*sin(5*t)*.48,X*w,Z*w*.61,veil.darkened(.65*(1.-t)),54,k>0,.095)
 _flesh(head,Vector3(1.61,2.22,1.58),veil,24)
 _flesh(head+Z*1.13-Y*.21,Vector3(1.21,1.66,.84),VOID,20)
 _loop(head+Z*1.55-Y*.2,X*1.14,Y*1.55+Z*.26,.085,rim,36)
 _loop(head-Z*.94,X*2.5,Y*2.85,.049,GOLD,48)
 for s: int in [-1,1]:
  var wrist := head+X*s*.39-Y*2.9+Z*2.24
  _strand([head+X*s*1.3-Y*2,head+X*s*2.85-Y*3,head+X*s*2.76-Y*5.3+Z, wrist-Y*.53,wrist],[1.,1.29,1.11,.86,.48],veil,14)
  for f in 4:
   var a := wrist+Z*(f-.6)*.18
   _strand([a,a+Y*.69-X*s*.18,a+Y*(1.42-f*.15)-X*s*.29-Z*.26],[.165,.126,.04],rim)
  for k in 8:
   var a := head-Y*4+X*s*(1.2+k*.31)+Z*.6
   _strand([a,a-Y*1.9+Z,a-Y*(4.+sin(k*5.))+X*s*.62,a-Y*(6.+sin(k*5.))+X*s*1.84],[.3,.21,.12,.005],veil)
 motion.x = 0
 for k in 10:
  var p := Vector3(6*sin(4.3*k+i),6.8+fmod(k*2.71,7.),1.48)
  motion = Vector2(0,k+i)
  _flesh(p,Vector3(.42,.18,.22),VOID,8)
  _strand([p-X*.28,p-X*.68-Y*.12],[.14,.025],VOID)
  _strand([p+X*.25,p+X*.43+Y*.09,p+X*.69],[.18,.15,.01],VOID)
  for s: int in [-1,1]:
   for f in 5:
    motion.x = .01
    _ring(p,X*.24,Y*.07,VOID,5,false)
    motion.x = .54
    _ring(p+Z*s*.64+X*(.23-f*.09),X*.124,Y*.055,VOID,5,true)
    motion.x = 1.
    _ring(p+Z*s*(1.42-f*.09)-X*(.02+f*.21),X*.01,Y*.01,VOID,5,true)

func _drowned(i:int) -> void:
 var skin := Color("91babb")
 var nail := Color("3b515d")
 var p := Y*(2.66+.57*sin(i*3.7))+X*.3
 _strand([-Y-X*.76,p-Y*1.5-X*.47,p-Y*.72,p,p+Y*.63,p+Y*.81],[.86,.61,.5,.74,.88,.02],skin,14)
 _flesh(p+Y*.29,Vector3(1.06,1.02,.54),skin,14)
 for k in 4:
  var a := p+X*(k-1.5)*.47+Y*.83
  var rise := Y*(1.96-absf(k-1.2)*.42)+X*(k-1.3)*.38
  var b := a+rise*.64+Z*.1
  var curl := .5+.43*sin(k*2.+i)
  var tip := b+rise*(.42-curl*.3)+Z*(.38+curl*.39)
  _strand([a,b,b+rise*.21+Z*.24,tip,tip+Z*.09],[.25,.192,.162,.127,.02],skin,9)
  _flesh(tip+Y*.077,Vector3(.108,.076,.14),nail,8)
  _strand([a,p+X*(k-1.5)*.27+Z*.66,p-Y*.77+Z*.51],[.08,.064,.02],skin.lightened(.15))
 _strand([p-X*.55,p-X*1.31+Z*.46,p-X*1.65+Y*.58+Z*.62,p-X*1.53+Y*.87+Z*.84],[.43,.32,.215,.06],skin,10)
 # Two turns of the same rosary; the lower one slips past the wrist.
 for turn in 2:
  var path := []
  var radii := []
  for k in 35:
   var t := TAU*k/34
   var q := p+X*1.24*cos(t)+Z*1.05*sin(t)+Y*(1.05-turn*.98+.72*cos(t)-.65*sin(t))
   path.append(q)
   radii.append(.036)
   if k<34: _flesh(q,Vector3.ONE*(.154 if k%5==0 else .105),GOLD if k%5==0 else Color("522139"),6)
  _strand(path,radii,GOLD,4)
 var pendant := p+Z*1.05-Y*1.57
 _strand([pendant+Y,pendant-Y*.49],[.06,.085],GOLD)
 _strand([pendant-X*.31,pendant+X*.31],[.083,.083],GOLD)
 for k in 3: _flesh(pendant+Y*(.4+k*.19),Vector3.ONE*.105,BONE,6)

func _gaoler(i:int) -> void:
 var hide := Color("733042")
 var p := Y*(4.85+.63*cos(i*4.))
 _flesh(p,Vector3(2.15,2.44,1.62),hide,24)
 _flesh(p-Y*1.36+Z*1.26,Vector3(1.19,1.36,.7),VOID,16)
 for s: int in [-1,1]:
  var horn := p+X*s*1.31+Y*1.38
  _strand([horn,horn+X*s*1.24+Y*.67,horn+X*s*1.82+Y*2,horn+X*s*1.62+Y*3.25,horn+X*s*.87+Y*4.12],[.89,.68,.41,.21,.01],BONE,12)
  for k in 6:
   var a := p+X*s*(.11+.172*k)+Z*(1.93-.016*k*k)-Y*(.51+.019*k*k)
   _strand([a,a-Y*.26+Z*.16,a-Y*(.54+.39*sin(k*1.62))+X*s*.065],[.144,.093,.008],BONE)
   var b := a-Y*(1.86-.04*k*k)
   _strand([b,b+Y*.27+Z*.18,b+Y*(.58+.23*cos(k*2.))],[.13,.088,.008],GOLD)
   var q := p+X*s*(.5+k*.22)-Y*1.41
   _strand([q,q+Y*-1.47+Z*.62,q-Y*2.6+X*s*.62,q-Y*(3.8+cos(i+k))+X*s*.19+Z],[.39,.23,.137,.012],hide)
  for row: int in [-1,1]:
   var from := p+X*s*1.58+Y*row*.48+Z*.68
   var to := X*s*5.5+Y*(4.6+row*3.45)
   var dir := (to-from).normalized()
   var crossbar := dir.cross(Z).normalized()
   for k in 11:
    _loop(from.lerp(to,k*.1),dir*.35,(crossbar if k%2==0 else Z)*.208,.073,GOLD,10)
 for k in 7:
  var t := TAU*k/6.
  var a := p+Y*.49+Z*1.61 if k==6 else p+X*cos(t)*1.39+Y*(.53+sin(t)*1.13)+Z*1.09
  var r := .76 if k==6 else .41+.068*sin(i+k*3.)
  _loop(a,X*r*1.12,Y*r*.85,.17,hide.darkened(.46))
  motion.x = -2
  _flesh(a,Vector3(1.1,.83,.89)*r,Color("ffac44"),14)
  motion.x = 0
  _flesh(a+Z*r*.83,Vector3(.21,.69,.14)*r,VOID,10)
  _flesh(a+Z*r*.87+Y*r*.23-X*r*.19,Vector3.ONE*r*.117,Color.WHITE,6)

const INK = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 pos;
void vertex(){
 pos = VERTEX;
 if(UV.x<-.5 && UV.x> -1.5){
  VERTEX.y += .18*sin(TIME*.71+UV.y);
  VERTEX.z += .24*sin(TIME+pos.y*.64+UV.y);
 }else if(UV.x>0.){
  VERTEX.y += UV.x*sin(TIME*5.2+UV.y*3.4)*.92;
 }
}
void fragment(){
 float rim=pow(1.-abs(dot(NORMAL,VIEW)),2.);
 float grain=sin(18.*pos.y+sin(10.*pos.x+6.*pos.z))*sin(12.*pos.z+pos.x*18.);
 vec3 dye=pow(COLOR.rgb,vec3(1.65));
 ALBEDO=dye*(.66+.14*grain);
 ROUGHNESS=.62;
 EMISSION=dye*.17;
 if(UV.x< -1.5){
  EMISSION=dye*vec3(3.4,1.6,.35)*(.95+.2*sin(UV.y+TIME*1.3));
 }else if(UV.x<0.){
  float glow=smoothstep(.035,.2,dye.g);
  EMISSION+=glow*vec3(.18,.49,.52)*(.28+rim+.045*grain)*smoothstep(1.,10.,pos.y);

 }else{
  EMISSION+=dye*rim*.47;
 }
}
"""

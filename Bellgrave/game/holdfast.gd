extends Node3D
## Assign before adding to the world. Local origin is the ground plane.
var kind := 0

const PALETTES := [
 ["183350","39769a","98def0","dbffff","46dfff"],
 ["211824","49313d","b58b64","ffe3af","ff5726"],
 ["22252b","565449","923d52","cfbd89","b8fb38"],
 ["191422","453144","a14928","ffba55","ff4209"]]
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
var _rng := RandomNumberGenerator.new()
var _st := SurfaceTool.new()
var _colors: Array[Color] = []

# Coordinates on an unrolled 23 m radius gallery. Leave a safety margin
# at both ends for the chord between adjacent sections of the gallery.
func _point(v: Vector3) -> Vector3:
 var a := PI/4 + clampf(v.x,-13,13)/23
 return Vector3(cos(a),0,sin(a))*clampf(23+v.z,20.25,25.95)+UP*v.y

func _tri(a: Vector3,b: Vector3,c: Vector3) -> void:
 _st.add_vertex(a)
 _st.add_vertex(b)
 _st.add_vertex(c)

# Faceted lathe with a movable axis for curved ribs, spines and branches.
func _shaft(a: Vector3,b: Vector3,r: float,t: float,col: int,n := 6,depth := 1.0,caps := true) -> void:
 var axis := (b-a).normalized()
 var u := axis.cross(Z if absf(axis.z)<.95 else X).normalized()
 var v := axis.cross(u)*depth
 var base := _point(a)
 var tip := _point(b)
 var prev := base
 var end := tip
 for j in n+1:
  var f := (j+.5)*TAU/n
  var d := u*cos(f)+v*sin(f)
  var bottom := _point(a+d*r)
  var top := _point(b+d*t)
  if j:
   var shade := _rng.randf_range(.78,1.0)
   var color := _colors[col]*shade
   color.a = 1.0 if col==4 else 0.0
   _st.set_color(color)
   if r>0:
    _tri(prev,end,bottom)
    if caps: _tri(base,prev,bottom)
   if t>0:
    _tri(bottom,end,top)
    if caps: _tri(tip,top,end)
  prev=bottom
  end=top

func _bulb(p: Vector3,r: float,h: float,col: int,egg := false) -> void:
 var last := p-UP*h
 var w := 0.0
 var count := 10 if egg else 5
 for j in range(1,count+1):
  var a := PI*j/count
  var q := p-UP*h*cos(a)
  var radius := r*sin(a)*(1+.19*cos(a) if egg else 1.0)
  _shaft(last,q,w,radius,col,14 if egg else 7,1.0,false)
  last=q
  w=radius

func _crystal(p: Vector3,dir: Vector3,r: float,col: int) -> void:
 var q := p+dir*.72
 _shaft(p,q,r,r*.68,col)
 _shaft(q,p+dir,r*.68,0,mini(3,col+1))

func _sanctuary() -> void:
 for i in range(-2,3):
  var p := X*i*4.9+Z*.5
  var h := 12.0-absf(i)*3
  _crystal(p,UP*h,1.12,1)
  _crystal(p-Z*.9,UP*h*.85,.48,2)
  for y in [.5,2.0,h*.6]:
   _shaft(p+UP*y,p+UP*(y+.22),1.18,1.04,3,8)
  for side: float in [-1.,1.]:
   var a := p+UP*2-Z*1.1
   for j in 5:
    var b := a+X*side*(1.35-.21*j)+UP*(1.05+.21*j)
    _shaft(a,b,.4-j*.06,.34-j*.06,0)
    _shaft(a-UP*.1,b-UP*.1,.12,.06,4)
    _crystal(a,a.direction_to(b)*1.2+UP*(1.5+.25*j)-X*side*1.1,.27,2)
    _shaft(b,b+X*side*.36-UP*(.7+j*.18),.16,0,3)
    a=b
   _crystal(a,UP*2.4-X*side*.6,.22,2)
 for i in 46:
  var p := Vector3(_rng.randf_range(-12,12),0,_rng.randf_range(-2,2))
  _crystal(p,Vector3(_rng.randf_range(-1,1),_rng.randf_range(.6,4),-.6),_rng.randf_range(.2,.75),_rng.randi_range(1,2))

func _nest() -> void:
 for i in 90:
  var p := Vector3(_rng.randf_range(-12,10),_rng.randf_range(.1,1.3),_rng.randf_range(-2,2))
  _shaft(p,p+Vector3(_rng.randf_range(2,5),_rng.randf_range(-.8,1.2),_rng.randf_range(-1,1)),.29,.04,i%2,5)
 for i in range(-2,3):
  var h := [3.8,2.45,1.88][absi(i)] as float
  var p := X*i*4.55+UP*(h+.46)+Z*(.5 if i%2 else -.2)
  _bulb(p,h*.59,h,1,true)
  for j in 6:
   var a := j*TAU/6
   var last := p+UP*h
   for k in range(1,9):
    a+=_rng.randf_range(-.22,.22)
    var f := k*PI/10
    var q := p+UP*h*cos(f)+(X*cos(a)+Z*sin(a))*h*.59*sin(f)*(1-.19*cos(f))
    _shaft(last,q,.055,.035,4 if j%2 else 2,4)
    last=q
  for j in 8:
   var d := X*cos(j*PI/4)+Z*sin(j*PI/4)
   _crystal(p-UP*h+d*h*.57,UP*h*.72+d*.5,.46,0)
 # A fossil rib cage arches up behind the clutch.
 for i in range(-6,7):
  var p := X*i*1.9+Z*2.32
  var h := 10-absf(i)*.87
  var a := p
  for j in 6:
   var f := (j+1)*PI/12
   var b := p+UP*h*sin(f)-Z*3.5*(1-cos(f))+X*signf(i)*f*.9
   _shaft(a,b,.54-j*.09,.45-j*.09,2 if j<3 else 3,8)
   if j==2: _shaft(a,a+X*signf(i+.1)*.9+UP*1.8,.26,0,2)
   a=b

func _graveyard() -> void:
 for i in range(-5,6):
  var p := X*i*2.28+Z*_rng.randf_range(.3,2)
  var h := _rng.randf_range(2,4.8) if i%3 else (11. if i==0 else 7.)
  var up := (UP+X*_rng.randf_range(-.17,.17)).normalized() if i%3 else UP
  _shaft(p,p+UP*.68,1.42,1.1,0,4)
  _shaft(p,p+up*h,.98,.77,1,4,.61)
  _shaft(p+up*h,p+up*(h+1.2),1.08,0,0,4)
  for f in [.18,.94]:
   _shaft(p+up*h*f,p+up*(h*f+.23),1.07,1.12,3,4,.67)
  var q := p+up*h*.7-Z*.53
  _shaft(q-up*h*.32,q+up*h*.14,.112,.112,4,4)
  _shaft(q-X*.42,q+X*.42,.105,.105,4,4)
  if not i%3:
   var crown := p+UP*(h+1.6)
   _shaft(crown-UP*1.1,crown+UP*1.5,.3,.2,3,4)
   _shaft(crown-X,crown+X,.24,.24,3,4)
   for side: float in [-1.,1.]:
    _shaft(p+X*side*1.3,p+up*h*.76,.52,.28,0)
    _crystal(p+up*h*.74+X*side*.82,UP*3,.37,1)
 for i in 20:
  var p := Vector3(_rng.randf_range(-12,12),.32,_rng.randf_range(-1.85,.3))
  var r := _rng.randf_range(.46,1.42)
  _bulb(p,r,r*1.36,2)
  for j in 8:
   var d := Vector3(_rng.randf_range(-1,1),_rng.randf_range(0,1.2),_rng.randf_range(-1,0)).normalized()
   var q := p+d*Vector3(1,1.36,1)*r
   var w := _rng.randf_range(.12,.38)
   _bulb(q,w,w,3 if j%3 else 4)
   _shaft(q,q+d*w*1.32,w*.63,0,2)

func _furnace() -> void:
 for i in 33:
  var p := X*_rng.randf_range(-12,12)+Z*_rng.randf_range(-.4,2)
  var h := _rng.randf_range(2,10)*(1-absf(p.x)*.04)
  var v := UP*h+X*p.x*.18
  _crystal(p,v,_rng.randf_range(.68,1.54),0)
  _shaft(p-Z*.77,p+v*.72-Z*.48,.22,.015,4,4)
 # The coiled, plated spine of a fallen idol.
 var joint := Vector3.ZERO
 for i in range(-10,11):
  var p := X*i*1.16-Z*1.36+UP*(3.8+2.3*cos(i*.61))
  if i>-10: _shaft(joint,p,.77,.77,2,8)
  joint=p
  _bulb(p,.91,1.1,0)
  _shaft(p-X*.39,p+X*.39,1.13,1.0,1,8)
  _shaft(p-X*.54,p-X*.4,1.04,1.14,4,8)
  _crystal(p,UP*(2.6+cos(i*.61))+X*.6,.55,0)
  var q := p-Z*.98
  _shaft(q,q+UP*.95,.25,0,3,4)
  _shaft(q,q-UP*.58,.25,0,4,4)
  for side: float in [-1.,1.]:
   var knee := q+X*.53*side-UP*.84-Z*.22
   _shaft(q,knee,.22,.16,2)
   _shaft(knee,knee+X*.32*side-UP*1.4,.18,0,3)
 for i in 32:
  var p := X*_rng.randf_range(-12,12)-Z*1.84
  _crystal(p,UP*_rng.randf_range(.5,2.3)+X*.36,.58,0)
  _shaft(p,p+UP*_rng.randf_range(.35,1.55)-Z*.28,.23,0,4,5)

const STONE := """
shader_type spatial;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 vec3 tint=pow(COLOR.rgb,vec3(2.2));
 float band=sin(local.y*13.+sin(local.x*11.+local.z*17.)*1.8);
 ALBEDO=tint*(.89+.11*band);
 ROUGHNESS=.48+.18*band;
 EMISSION=tint*COLOR.a*(1.65+.35*sin(TIME*1.8+local.y));
}
"""
const SEAL := """
shader_type spatial;
uniform vec3 ash : source_color;
uniform vec3 enamel : source_color;
uniform vec3 fire : source_color;
uniform int realm;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
float hash(vec2 i){vec3 q=fract(i.xyx*vec3(.1031,.103,.0973));q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float grit(vec2 i){vec2 f=fract(i);i=floor(i);f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);}
float stroke(float d,float w,float aa){return 1.-smoothstep(w,w+aa,abs(d));}
void fragment(){
 float r=length(p), a=atan(p.y,p.x+.00001), aa=max(.008,fwidth(r));
 float n=.54*grit(p*.6)+.28*grit(p*2.)+.13*grit(p*7.)+.05*grit(p*31.);
 float vein=1.-smoothstep(.006,.034,abs(n-.51));
 float petals=realm==0?6.:(realm==1?3.:(realm==2?4.:10.));
 float arch=abs(cos(a*petals*.5));
 float rose=stroke(r-2.-arch*5.,.045,aa)+stroke(r-2.4-arch*5.,.026,aa);
 float ring=stroke(r-7.8,.09,aa)+stroke(r-8.1,.025,aa)+stroke(r-18.,.07,aa)+stroke(r-19.55,.1,aa);
 float tooth=abs(fract(a*40./6.283185+.5)-.5);
 float braid=stroke(abs(r-18.8)+tooth*1.22-.62,.04,aa);
 float joints=stroke(mod(r+.2,2.)-1.,.014,aa)+stroke((fract(a*32./6.283185+floor((r+.2)*.5)*.5)-.5)*r,.024,aa);
 float magma=realm==3?smoothstep(13.,22.,r):.0;
 float heat=vein*(.055+.14*smoothstep(12.,20.,r)+magma*1.5);
 heat+=magma*smoothstep(20.,23.,r)*smoothstep(.39,.64,n+.055*sin(TIME*1.4+r*3.))*1.7;
 float inlay=min(1.,rose+ring+braid);
 ALBEDO=mix(ash,enamel,n*n*.67)*(1.-min(1.,joints)*.5)+enamel*inlay*.52;
 ROUGHNESS=.42+.46*n;
 EMISSION=fire*(inlay*(.14+.16*n)+heat*(.86+.14*sin(TIME*2.+r)));
}
"""

func _material(code: String) -> ShaderMaterial:
 var mat := ShaderMaterial.new()
 mat.shader=Shader.new()
 mat.shader.code=code
 return mat

func _ready() -> void:
 kind=clampi(kind,0,3)
 _rng.seed=719+kind
 for html in PALETTES[kind]: _colors.append(Color(html))
 var seal := _material(SEAL)
 seal.set_shader_parameter("ash",_colors[0])
 seal.set_shader_parameter("enamel",_colors[2])
 seal.set_shader_parameter("fire",_colors[4])
 seal.set_shader_parameter("realm",kind)
 var disc := MeshInstance3D.new()
 _st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 128:
  _tri(Vector3.ZERO,X.rotated(UP,-TAU*i/128)*26,X.rotated(UP,-TAU*(i+1)/128)*26)
 _st.generate_normals()
 disc.mesh=_st.commit()
 disc.material_override=seal
 disc.position.y=.05
 disc.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(disc)
 _st.begin(Mesh.PRIMITIVE_TRIANGLES)
 _st.set_smooth_group(-1)
 match kind:
  0: _sanctuary()
  1: _nest()
  2: _graveyard()
  3: _furnace()
 _st.generate_normals()
 var gallery := _st.commit()
 _st.clear()
 gallery.surface_set_material(0,_material(STONE))
 for i in 4:
  var wing := MeshInstance3D.new()
  wing.mesh=gallery
  wing.rotation.y=i*PI/2
  add_child(wing)

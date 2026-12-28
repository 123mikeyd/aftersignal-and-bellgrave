extends Node3D
## The width of a window. Everything, including airborne ash, follows the film clock.
const LENGTH=62.0
const SUBS=[
 [13.4,16.6,"PELL   •   [in memory]   Run."],
 [20.1,23.1,"TERN   •   [in memory]   Captain? The watch isn't over."],
 [36.8,40.0,"WOUNDED WOMAN   •   Wait. I can walk."],
 [42.0,45.7,"WOUNDED WOMAN   •   My brother's still down there."],
 [49.4,52.8,"WOUNDED WOMAN   •   Under the capital. They took him alive."]
]
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const COAL=Color('120f19')
const HEAT=Color('ff5117')
const HOT=Color('ffd380')
const BONE=Color('d0bca5')
const IRON=Color('455064')
const GOLD=Color('ce8840')
const WINE=Color('861627')
const PICK=Vector3(.632,.086,-.49)
const GRAVES=[Vector3(.85,0,-.72),Vector3(-1.32,0,.39),Vector3(.72,0,1.73)]
var knight
var lens:Camera3D
var saved=[]
var optics=[]
var brand:Node3D
var clasp:Node3D
var fire:OmniLight3D
var sparks=[]
var walkers=[]
var staves=[]
var grade:Environment
var mats={}
var cube=BoxMesh.new()
var oval=SphereMesh.new()
var thorn=CylinderMesh.new()
var rng=RandomNumberGenerator.new()
var enamel=ShaderMaterial.new()

func _node(p,at:Vector3)->Node3D:
 var n=Node3D.new()
 p.add_child(n)
 n.position=at
 return n

func _part(p,m,at:Vector3,size:Vector3,c:Color)->MeshInstance3D:
 var n=MeshInstance3D.new()
 p.add_child(n)
 n.mesh=m
 n.position=at
 n.scale=size
 if not mats.has(c):
  var a=StandardMaterial3D.new()
  a.albedo_color=c
  a.roughness=.79
  if c in [HOT,HEAT]:
   a.emission_enabled=true
   a.emission=c
   a.emission_energy_multiplier=2.6
  mats[c]=a
 n.material_override=mats[c]
 return n

func _stroke(p,a:Vector3,b:Vector3,w:float,c:Color):
 var n=_part(p,cube,(a+b)*.5,Vector3(w,a.distance_to(b)+w*.36,w),c)
 n.quaternion=Quaternion(Y,a.direction_to(b))
 return n

func _light(at,c,power,radius):
 var n=OmniLight3D.new()
 add_child(n)
 n.position=at
 n.light_color=c
 n.light_energy=power
 n.omni_range=radius
 return n

# Record the live rig, including fitted gear, instead of substituting a stand-in.
func _keep(n):
 if n is Node3D:
  saved.append([n,n.transform,n.visible,n.material_override if n is MeshInstance3D else null])
 for child in n.get_children():_keep(child)

func _exit_tree():
 for rec in saved:
  if is_instance_valid(rec[0]):
   rec[0].transform=rec[1]
   rec[0].visible=rec[2]
   if rec[0] is MeshInstance3D:rec[0].material_override=rec[3]
 if is_instance_valid(lens) and lens.environment==grade and not optics.is_empty():
  lens.environment=optics[3]
  lens.transform=optics[0]
  lens.fov=optics[1]
  lens.near=optics[2]

func _armor():
 enamel.shader=Shader.new()
 enamel.shader.code="""
shader_type spatial;
render_mode cull_disabled;
uniform float eye;
uniform float pulse;
uniform int part;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
 vec3 c=COLOR.rgb;
 float grit=fract(sin(dot(floor(p*490.),vec3(17.3,5.9,27.1)))*4831.);
 float edge=abs(dot(NORMAL,VIEW));
 float hatch=step(.70,fract((p.y+p.x*.52)*233.));
 float seam=p.x+.48*p.y+.018*abs(sin(p.y*81.))+.006*sin(p.y*207.);
 if(part==1 && p.x>.15 && p.y>.246+.022*sin(p.x*90.))discard;
 if(part==2 && seam<.055 && p.y>.19 && p.z<-.061)discard;
 if(part==3 && p.x<-.033 && p.y>.017+sin(p.z*65.)*.019)discard;
 if(!OUTPUT_IS_SRGB)c=pow(c,vec3(2.2));
 ALBEDO=c*(.68+.35*grit)*mix(.045,1.,step(.22,edge))*(1.-hatch*.58*step(edge,.73));
 ROUGHNESS=.56;
 METALLIC=.23;
 if(part==1 && COLOR.r>.96 && COLOR.b<.12){ALBEDO*=eye;EMISSION=vec3(4.,.53,.036)*eye;}
 if(part>1 && p.z<-.07 && abs(seam-(part==2?.071:.0))<.006)EMISSION=vec3(3.,.22,.012)*pulse;
}
"""
 var i=0
 for pivot in [knight.helm,knight.torso,knight.arms[1]]:
  i+=1
  var mat=enamel if i==1 else enamel.duplicate()
  mat.set_shader_parameter('part',i)
  mat.set_shader_parameter('pulse',.82)
  for n in pivot.get_children():
   if n is MeshInstance3D:n.material_override=mat
 brand=_node(self,O)
 # The stamp is a barred window, split diagonally through the sill.
 for s in [-1,1]:
  var a=X*.063*s
  _stroke(brand,a-Y*.071,a+Y*.043,.012,HEAT)
  _stroke(brand,a+Y*.043,Y*.089,.012,HOT)
  _stroke(brand,a-Y*.071,X*.012*s-Y*(.055+.015*s),.009,HEAT)
  _stroke(brand,a*.33-Y*.05,a*.33+Y*.052,.006,HOT)
  for j in 5:
   var q=a+Y*(.016*j-.06)
   _stroke(brand,q,q+X*s*(.029+j*.008)-Y*.025,.003,COAL)
 for j in 7:
  var q=Vector3(-.072-j*.012,.032-j*.024,.03+j*.008)
  _part(brand,thorn,q,Vector3(.047,.052+(j%3)*.027,.016),IRON).rotation.z=.42+j*.12
 fire=_light(O,Color('ff4313'),.6,.85)

func _grave(i):
 var g=_node(self,GRAVES[i])
 g.rotation.y=[-.84,.58,-1.72][i]
 for j in 13:
  var patch_y=.01+.004*sin(j)
  _part(g,oval,Vector3(.09*sin(j*27),patch_y,-.84+j*.14),Vector3(.67+.43*cos(j*.63-3),.026,.63),COAL).rotation.y=j*.57
 # A wind-scoured human outline under the three pieces of kit.
 for j in 92:
  var z=rng.randf_range(-.93,.91)
  var width=.36 if z>-.48 and z<.25 else .17
  var x=rng.randfn(0,width*.51)
  if z>.23:x+=signf(x)*.09
  var h=maxf(.01,.047-.068*absf(x)+.017*cos(z*7))
  _part(g,oval,Vector3(x,h*.38,z),Vector3(.116+rng.randf()*.17,h*1.6,.24),[COAL,Color('4f4647'),Color('918381'),Color('675d60')][j%4]).rotation.y=j
  if j%4==0:_stroke(g,Vector3(x,h,z),Vector3(x+.047,h+.011,z+.034),.007,HEAT)
 var dust=MultiMesh.new()
 dust.transform_format=MultiMesh.TRANSFORM_3D
 dust.use_colors=true
 dust.mesh=cube
 dust.instance_count=850
 for j in dust.instance_count:
  var z=rng.randf_range(-1.,1.)
  var x=rng.randfn(0,.31)
  var size=rng.randf_range(.003,.029)
  var at=Vector3(x,maxf(.008,.058-.095*absf(x)+.019*cos(z*7)),z)
  dust.set_instance_transform(j,Transform3D(Basis(Y,j*.87).scaled(Vector3(size,.006,size*.47)),at))
  dust.set_instance_color(j,BONE.darkened(rng.randf()*.91))
 var grains=MultiMeshInstance3D.new()
 grains.multimesh=dust
 var ash_mat=StandardMaterial3D.new()
 ash_mat.vertex_color_use_as_albedo=true
 grains.material_override=ash_mat
 g.add_child(grains)
 var relic=preload('res://companions.gd').new()
 relic.kind=[1,2,0][i]
 add_child(relic)
 var blade=_part(g,relic.rig.blade.mesh,Vector3(.12,.127,.37),Vector3.ONE,IRON)
 blade.material_override=null
 blade.rotation=Vector3(.014,.28,1.48)
 var glove=_part(g,relic.rig.fore1.mesh,Vector3(.27,.086,.05),Vector3.ONE,IRON)
 glove.material_override=null
 glove.rotation=Vector3(1.53,.16,.4)
 relic.free()
 for j in 5:
  var a=Vector3(-.31+j*.04,.07,-.19)
  _stroke(g,a,a+Vector3(-.16,.008,.46+.09*sin(j*7)),.052,[WINE,Color('283768'),Color('126067')][i])
 _light(g.position+Y*.36,Color('ff692a'),.57,1.6)

func _wounded(i):
 var n=preload('res://companions.gd').new()
 n.kind=2 if i%2==0 else 1
 add_child(n)
 walkers.append(n)
 n.rig.blade.hide()
 n.rig.cape.hide()
 # Change the company livery and hair so the injured strangers read separately.
 var dye=ShaderMaterial.new()
 dye.shader=Shader.new()
 dye.shader.code="""
shader_type spatial;
render_mode cull_disabled;
uniform vec3 cloth;
void fragment(){
 vec3 c=COLOR.rgb;
 if(c.b>c.r*1.15 || c.r>c.g*1.9)c=cloth*(.45+c.b);
 if(c.r>.74 && c.b<.54 && c.g>.59)c*=vec3(.32,.27,.24);
 if(!OUTPUT_IS_SRGB)c=pow(c,vec3(2.2));
 ALBEDO=c*mix(.16,.9,step(.26,abs(dot(NORMAL,VIEW))));
}
"""
 dye.set_shader_parameter('cloth',[Vector3(.19,.39,.34),Vector3(.39,.25,.18),Vector3(.24,.21,.32)][i%3])
 for limb in n.rig.values():limb.material_override=dye
 n.scale=Vector3.ONE*[.94,1.,.87,.82,.95,.89][i]
 var head=n.rig.head
 for j in 4:
  var band=_part(head,oval,Y*(.045+j*.026),Vector3(.26,.095,.286),BONE if j!=1 else Color('a58b74'))
  band.rotation.z=.26-.11*j
 _part(head,oval,Vector3(.06,.037,-.122),Vector3(.062,.076,.019),WINE).rotation.y=-.48
 for j in 4:
  _part(n.rig.fore1,oval,-Y*(.065+.042*j),Vector3(.174,.099,.17),BONE if j!=2 else WINE).rotation.z=.15*sin(j)
 var wrap=_part(n.rig.chest,oval,Vector3(0,.247,-.163),Vector3(.48,.183,.176),Color('aa9279'))
 wrap.rotation.z=.29
 _part(wrap,oval,Vector3(.125,.01,-.45),Vector3(.38,.48,.13),WINE)
 var staff=_node(self,O)
 staves.append(staff)
 _stroke(staff,O,Y*1.27,.039,Color('553325'))
 _stroke(staff,Y*1.15,Y*1.33+X*.08,.031,Color('553325'))
 for j in 5:_stroke(staff,Y*(.85+j*.025),Y*(.87+j*.025),.055,BONE)

func _setup(g):
 knight=g.avatar
 lens=g.camera
 optics=[lens.transform,lens.fov,lens.near,lens.environment]
 var base=lens.environment if lens.environment else get_world_3d().environment
 if base:
  grade=base.duplicate()
  grade.tonemap_exposure=.58
  grade.adjustment_enabled=true
  grade.adjustment_saturation=.59
  grade.adjustment_contrast=1.13
  grade.fog_enabled=true
  grade.fog_light_color=Color('514450')
  grade.fog_density=.026
  lens.environment=grade
 _keep(knight)
 knight.show()
 rng.seed=816
 oval.rings=5
 oval.radial_segments=9
 thorn.top_radius=0
 thorn.height=1
 thorn.radial_segments=5
 _armor()
 for i in 3:_grave(i)
 for i in 6:_wounded(i)
 clasp=_node(self,PICK)
 var ring=TorusMesh.new()
 ring.inner_radius=.052
 ring.outer_radius=.066
 _part(clasp,ring,O,Vector3.ONE,GOLD)
 _stroke(clasp,-X*.06,X*.06,.011,HOT)
 for j in 3:_stroke(clasp,X*(j-1)*.017,X*(j-1)*.017+Z*(.117+j*.021),.022,WINE)
 _light(Vector3(-1,2.7,1.5),Color('92caff'),4.5,6)
 _light(Vector3(1.6,2,-2.2),Color('ffd6ac'),2.2,5)
 for i in 202:
  var n=_part(self,thorn,O,Vector3.ONE,[HEAT,HOT,COAL,BONE,COAL][i%5])
  n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  sparks.append(n)

func _walk(t):
 for i in walkers.size():
  var n=walkers[i]
  var u=t*(.79+i*.035)+2*i
  var phase=u*3.65+.31*sin(u*3.65)
  var stop=smoothstep(38.,40.,t) if i==0 else 0.
  var step=sin(phase)*(1.-stop)
  n.position=Vector3(-6.+2.55*i+.5*sin(u*.35),0,5.-fmod(u*.39,11.))
  n.rotation.y=.19*cos(u*.35)
  if i==0:
   n.position=Vector3(-1.23-.16*sin(minf(t,39.)*.39)-1.42*(1.-smoothstep(29.,37.,t)),0,-2.04+.29*maxf(0,39.-t))
   n.rotation.y=PI+.56*smoothstep(35,41,t)-.98*smoothstep(42,45,t)+.97*smoothstep(46,48,t)
  elif i==2:n.position.x-=2.6
  elif i==3:n.position.x+=2.3
  n.animate('idle',0,u)
  var r=n.rig
  var buckle=(1.-smoothstep(37.1,39.5,t))*smoothstep(36.3,37.1,t) if i==0 else 0.
  r.hips.position=Vector3(.05*step,.879-.045*absf(step)-.17*buckle,0)
  r.chest.rotation=Vector3(-.39+.06*sin(phase)-.42*buckle+.19*stop,.07*step,-.15+.08*step)
  r.head.rotation=Vector3(-.19+.12*cos(phase)+.55*stop,.22*sin(u),.16)
  for s in [-1,1]:
   var lift=maxf(0,cos(phase)*s)*(1.-stop)
   var z=-.145*step*s+.06*s
   var h=r.hips.position.y-.085-.082*lift
   var k=acos(clampf(Vector2(h,z).length()/.836,0,1))
   var a=atan2(-z,h)+k
   r['leg'+str(s)].rotation.x=a
   r['shin'+str(s)].rotation.x=-2*k
   r['boot'+str(s)].rotation.x=2*k-a
  r.arm1.rotation=Vector3(-.17,.62,.09)
  r.fore1.rotation.x=1.74
  r['arm-1'].rotation=Vector3(-.22+.22*step,0,-.33)
  r['fore-1'].rotation.x=1.35+.14*step
  var grip=r['fore-1'].to_global(-Y*.3)
  staves[i].position=Vector3(grip.x,0,grip.z)
  staves[i].rotation.y=n.rotation.y

func _perform(t:float):
 var a=knight
 var wake=smoothstep(4.4,10.5,t)
 var gasp=smoothstep(4.3,4.86,t)-smoothstep(4.86,6.3,t)
 var reach=smoothstep(14.6,17.6,t)
 var take=smoothstep(18.4,21.7,t)
 var fold=smoothstep(23.4,27.2,t)-smoothstep(36.5,40.,t)
 var listen=smoothstep(37.,40.,t)
 var stand=smoothstep(47.5,52.5,t)
 var vow=smoothstep(52.3,54.4,t)-smoothstep(56.2,58.7,t)
 var sob=fold*(.027*sin(13*t)+.043*sin(5*t))*maxf(.0,sin(2.3*t))
 var breath=.017*sin(t*2.7)+sob
 a.transform=Transform3D.IDENTITY
 a.animate('idle',0,t)
 a.blade.hide()
 a.hip.position=Vector3(.095*(reach-take),.213+.087*wake+.635*stand,.06-.12*stand)
 a.hip.basis=Basis.IDENTITY
 a.torso.rotation=Vector3(1.46*(1.-wake)-.29*wake-.62*(reach-take)-.56*fold+.24*stand+breath-.23*gasp,.19*wake-.42*(reach-take)+.26*listen-.47*stand,-.13*(1.-wake)+sob-.13*(reach-take))
 a.helm.rotation=Vector3(-.17-.32*wake+.32*listen+.18*stand-.24*fold+.09*gasp+sob,.37*sin(t*1.1)*(wake-reach)+.31*listen-.34*stand,-.26*(1.-wake)+.14*fold)
 for i in 2:
  var s=1.-2.*i
  var plant=smoothstep(43.+i,48.+i,t)
  a._plant(i,Vector3(s*(.28-.08*stand),.107+.05*(1.-wake),lerpf(-.78+.09*i,-.09*s-.06,plant)),.97*(1.-plant),-.2*s,Basis.IDENTITY)
 for j in a.folds.size():
  a.folds[j].rotation.x=lerpf(-.18 if j==0 else 0.,a.folds[j].rotation.x,stand)
 var right=Vector3(.45,.08,.22).lerp(Vector3(.52,.12,-.18),wake)
 right=right.lerp(PICK,reach).lerp(a.torso.to_global(Vector3(.15,.22,-.36)),take)
 right=right.lerp(a.helm.to_global(Vector3(.076,.046,-.23)),fold)
 right=right.lerp(a.torso.to_global(Vector3(.39,-.19,-.17)),stand)
 right=right.lerp(a.torso.to_global(Vector3(.04,.29,-.31)),vow)
 var left=Vector3(-.51,.074,.27).lerp(Vector3(-.47,.077,-.09),wake)
 left=left.lerp(a.torso.to_global(Vector3(-.12,.14,-.36)),take)
 left=left.lerp(Vector3(-.56,.085,-.23),listen)
 left=left.lerp(a.torso.to_global(Vector3(-.39,-.183,-.19)),stand)
 a._grip(a.torso.to_local(right),Basis.IDENTITY,0.,a.torso.to_local(left))
 brand.global_transform=a.torso.global_transform*Transform3D(Basis.IDENTITY,Vector3(.01,.292,-.257))
 fire.position=brand.position-brand.basis.z*.175
 fire.light_energy=.33+.083*sin(17*t)+.048*sin(31*t)+.31*gasp
 var blink=smoothstep(3.4,4.7,t)-.81*(smoothstep(5.,5.21,t)-smoothstep(5.3,5.69,t))
 enamel.set_shader_parameter('eye',blink*(1.-fold*.9)+.52*vow)
 clasp.position=PICK.lerp(a.hands_rig[0].global_position-Z*.059,smoothstep(17.5,18.45,t))
 clasp.rotation=Vector3(1.34*take,.18*sin(t*5)*take,.31+sob)

func _ash(t):
 for i in sparks.size():
  var n=sparks[i]
  var f=fposmod(i*.618+t*(.23+.03*(i%9)),1.)
  var d=sin(f*PI)
  var size=.006+.003*(i%5)
  var start:Vector3=GRAVES[i%3]
  if i<30:
   start=brand.position+X*.083*sin(i*31.)
   n.position=start+Y*f*.31+X*f*.09-Z*.028
   n.scale=Vector3(.017,.113,.016)*maxf(.001,d)
  else:
   if i<58:start=clasp.position
   n.position=start+Vector3(.68*sin(i*7.)+f*f*1.47,f*(1.+i%4),.81*cos(i*6.2))
   if i<58:n.position=clasp.position+Vector3(f*f*.42,-f*.6,f*.15*sin(i))*smoothstep(18.5,20.,t)
   n.scale=Vector3(size,size*1.9,size*.55)*maxf(.001,d)
   n.visible=i>=58 or (t>18.5 and t<25.)
  n.rotation=Vector3(.19*sin(i+t),i+t*2.,-.22+.34*sin(9*t+i))

func _frame(at:Vector3,offset:Vector3,fov:float,roll:=0.):
 lens.near=.023
 lens.fov=fov
 lens.global_position=at+offset
 lens.look_at(at,Y)
 lens.rotate_object_local(Z,roll)

func shot(g,t:float):
 if not knight:_setup(g)
 _walk(t)
 _perform(t)
 _ash(t)
 var face:Vector3=knight.helm.to_global(Vector3(0,.119,-.145))
 var eye:Basis=knight.helm.global_basis
 var h:Vector3=knight.hip.global_position
 var chest:Vector3=brand.position
 var woman:Vector3=walkers[0].rig.head.global_position
 var hold:Vector3=clasp.position
 if t<2.8:_frame(O,Vector3(.16*t,5.7-.43*t,-.52),42.,-.24+t*.042)
 elif t<5.9:_frame(face,eye*Vector3(.19-.04*(t-3),.05,-.49+.027*(t-3)),27.,-.09)
 elif t<8.6:_frame(chest,brand.basis*Vector3(-.22,.112,-.58),34.-(t-6),.16)
 elif t<12.:_frame(h+Y*.36,Vector3(-1.67,.31,-1.32+.17*(t-9)),40.)
 elif t<15.3:_frame(GRAVES[0]+Y*.12,Vector3(1.12-.14*(t-12),.51,-.94),37.,-.07)
 elif t<18.7:_frame(PICK+Y*.068,Vector3(.18+.06*(t-16),.32,-.56),34.)
 elif t<21.6:_frame(GRAVES[1]+Y*.11,Vector3(-.77,.53,-1.27+.14*(t-19)),38.)
 elif t<24.5:_frame(hold,Vector3(.33,.13,-.58+.046*(t-22)),29.,.095)
 elif t<28.8:_frame(face.lerp(hold,.39),Vector3(-.86+.067*(t-25),.07,-1.12),35.,-.08)
 elif t<32.:_frame(face+Y*.1,Vector3(1.36-.12*(t-29),.44,-1.09),43.)
 elif t<35.:_frame(O,Vector3(-2.1+.3*(t-32),4.55,2.1),46.,.14)
 elif t<38.5:_frame(woman-Y*.48,Vector3(-1.36,-.22,1.75-.14*(t-35)),43.,-.12)
 elif t<41.:_frame(face,Vector3(-.51,.04,-.91+.09*(t-39)),32.)
 elif t<44.4:_frame(woman-Y*.105,Vector3(.47,-.01,1.06-.073*(t-41)),32.)
 elif t<47.3:_frame(woman.lerp(face,.47)-Y*.22,Vector3(-2.8,.39+.12*(t-45),.61),43.)
 elif t<50.5:_frame(h*.5,Vector3(.92,.19,-1.38),38.,.09)
 elif t<53.7:_frame(chest+Y*.092,Vector3(-1.18,-.36,-1.33+.14*(t-51)),39.)
 elif t<56.7:_frame(chest.lerp(hold,.41),Vector3(.45-.14*(t-54),.15,-1.04),29.)
 elif t<59.:_frame(face,Vector3(-.19+.12*(t-57),-.062,-.67),31.)
 else:_frame(h+Y*.11,Vector3(1.18+.37*(t-59),-.34+.28*(t-59),-3.8-.73*(t-59)),40.)

extends Node3D

const LENGTH = 78.0
const U = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const O = Vector3.ZERO
const GOLD = "cb9046"
const LIGHT = "fff6dc"
const KNOCKS = [5.2,5.55,5.9, 62.1,62.45,62.8,64.3,64.73]

# The pearl's hearing ends in the past. Only the soldier answers in the present.
func subs(v:int)->Array:
 var hearing = [
  [1.,4.8,"LARK   Listen. That's the back of the receipt."],
  [6.6,10.2,"ISTRA   I did knock back, Neri."],
  [10.7,14.8,"ISTRA   It took me till the water went down."],
  [15.4,19.6,"CLERK   Seventeen years. Whose name goes here?"],
  [20.,24.1,"ISTRA   Mine. For my sister, Neri."],
  [24.5,28.9,"ISTRA   Put Lark's years back where you found them."],
  [29.6,33.5,"CLERK   You'll want a witness to the mark."],
  [34.,37.8,"ISTRA   She used to hold the paper still for me."]]
 var endings = [
  [[39.,43.,"YOU   I put my thumb down where hers would go."],
   [43.5,47.,"LARK   That's the list of the missing."],
   [47.6,51.5,"YOU   I know. I was covering up a name."],
   [52.,56.,"LARK   Did you know him?"],
   [56.5,61.,"YOU   He asked me to wait. I said I would."],
   [65.4,68.7,"YOU   Do you think his people will ask?"],
   [69.,72.,"LARK   I would."],
   [72.6,76.8,"YOU   Give me the list. I'll go first."]],
  [[39.,42.6,"LARK   Hold your end. I'm going to tear it."],
   [43.,47.,"YOU   You've given me all the houses up the hill."],
   [47.5,51.2,"LARK   I did the hill last time."],
   [51.8,55.4,"YOU   How do you start? At the bad ones."],
   [56.,61.,"LARK   I ask if there's somebody they'd like me to fetch."],
   [65.4,68.6,"YOU   And if there isn't?"],
   [69.,72.2,"LARK   I take my coat off."],
   [72.8,76.9,"YOU   Wait for me at the mill. Even if it's late."]],
  [[39.,43.,"LARK   Look up. They're taking the sails down."],
   [43.5,47.,"YOU   What do they want with a windmill?"],
   [47.5,51.4,"LARK   Dry boards. Half the bridge is gone."],
   [52.,56.3,"YOU   I wish she'd heard them out there."],
   [56.8,61.,"LARK   Go on, then. Show them how she did it."],
   [65.4,68.7,"YOU   Who taught them the other two?"],
   [69.,72.2,"LARK   Half the cut worked with Neri."],
   [72.8,76.9,"LARK   You should hear them when the shift lets out."]]]
 return hearing+endings[clampi(v,0,2)]

var art = preload("res://opening.gd").new()
var lens:Camera3D
var player:Node3D
var old_pose:Transform3D
var old_fov:float
var shown:bool
var figures=[]
var years=[]
var silver=[]
var memory=[]
var paper=[]
var surf:ShaderMaterial
var halo:ShaderMaterial
var rim:OmniLight3D
var cues:Array
var route=-1

func _ready():
 if not art.get_parent(): add_child(art)
 if not visibility_changed.is_connected(_visibility): visibility_changed.connect(_visibility)

func _visibility():
 if not is_visible_in_tree(): _restore()

func _exit_tree(): _restore()

func _restore():
 if is_instance_valid(lens):
  lens.transform=old_pose
  lens.fov=old_fov
 if is_instance_valid(player): player.visible=shown
 lens=null
 player=null

func _shader(src:String)->ShaderMaterial:
 var mat=ShaderMaterial.new()
 mat.shader=Shader.new()
 mat.shader.code=src
 return mat

# Close the horizon with the standing tide. Refraction bands follow the same
# clock as the actors, including when seeking backwards in the theatre.
func _sea():
 surf=_shader("""
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float clock;
uniform vec3 dawn;
uniform float open_water;
void fragment(){
 vec2 uv=UV-vec2(.5,.61);
 float t=clock*.19;
 float h=uv.y+.014*sin(uv.x*22.+t);
 float water=sin(230.*h+4.*sin(uv.x*76.+t)+sin(uv.x*197.-t));
 float mist=.6+.23*sin(uv.x*40.+h*26.+t)+.17*cos(h*53.-uv.x*19.-t);
 float veil=exp(-abs(h)*10.)*mist;
 float ray=pow(.5+.5*sin(uv.x*47.-h*23.+.3*sin(t)),5.);
 vec3 tint=mix(vec3(.025,.16,.21),dawn,open_water);
 vec3 sky=vec3(.002,.006,.019)+tint*(veil*.74+ray*.11);
 if(abs((INV_VIEW_MATRIX*vec4(NORMAL,0.)).y)>.85) sky*=.42+.11*water;
 vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz-MODEL_MATRIX[3].xyz;
 float surface=abs((INV_VIEW_MATRIX*vec4(NORMAL,0.)).y);
 float bank=surface>.85?smoothstep(1.,9.,-world.z):1.-smoothstep(-5.44,-3.5,world.y);
 sky=mix(sky,vec3(.006,.014,.026)+tint*.23,bank);
 vec2 cell=uv*vec2(110.,68.);
 vec2 id=floor(cell);
 float seed=fract(sin(dot(id,vec2(12.9898,78.233)))*43758.5453);
 float dust=(1.-surface)*exp(-780.*pow(length(fract(cell)-.5+.23*sin(id+t)),2.))*step(.62,seed);
 ALBEDO=sky+vec3(.024,.036,.044)*veil*(1.+water*.24)+dust*vec3(.48,.66,.75)*(.52+.45*sin(seed*52.+t*4.));
}""")
 for floor_plane in [false,true]:
  var panel=MeshInstance3D.new()
  var q=QuadMesh.new();q.size=Vector2(62,36)
  panel.mesh=q;panel.material_override=surf;add_child(panel)
  panel.position=Vector3(0,.065,0) if floor_plane else Vector3(0,5.5,-10)
  if floor_plane: panel.rotation.x=-PI/2
 for j in 17:
  var stem=art._group(self,O)
  var pearl=art._oval(stem,O,Vector3.ONE*.21,LIGHT)
  art._ring(stem,O,.34,.026,GOLD).rotation.x=PI/2
  for side in [-1,1]:
   var tip=U*side*1.88
   art._rod(stem,O,tip,.052,GOLD,.008)
   for k in [-1,1]:
    var leaf=art._oval(stem,tip*.52+X*k*.19,Vector3(.125,1.26,.038),"82dbc839")
    leaf.rotation.z=k*side*.105
    art._rod(stem,tip*.14,tip*.85+X*k*.35,.011,"d4c5ad",.002)
  years.append([stem,pearl])
 for j in 3:
  var circle=art._ring(self,U*4-Z*7,3.8+.16*j,.016,"87bdb4" if j==1 else "5e5142")
  circle.rotation.x=PI/2
  years.append([circle])

# Tailor the layers over elliptical sections, not a stack of spheres.
# Each row is height, half-width, depth and bias in millimetres.
func _cloth(parent,rows,col,plaits=0.):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in rows.size():
  var row=rows[j]
  for k in 65:
   var a=TAU*k/64.
   var fold=1.+plaits*(sin(9.*a+.004*row[0])+.38*sin(17.*a))
   st.set_uv(Vector2(k/64.,row[0]*.001))
   st.add_vertex(Vector3(row[1]*sin(a)*fold,row[0]+row[3]*sin(a)-maxf(0.,cos(a))*absf(row[3]),row[2]*cos(a)*fold)*.001)
   if j and k:
    var n=j*65+k
    for idx in [n-66,n-1,n,n,n-65,n-66]: st.add_index(idx)
 st.generate_normals()
 var mesh=art._mesh(parent,st.commit(),O,col)
 art._weave(mesh)
 return mesh

# Keep the shared sculpt. Add a weighted inner brow and a tear that catches
# the light only after the lid has held it, in the skull's rest coordinates.
func _performance(mat):
 var src=mat.shader.code.replace("uniform float warmth;", "uniform float warmth; uniform vec3 hurt;")
 src=src.replace("return vec4(low,high,brow,arch);", "return vec4(low,high,brow+hurt.x*(6.-11.*u)+hurt.x*sign(x)*2.,arch);")
 src=src.replace("pose.y,y-1.","pose.y,y-1.+hurt.y").replace("pose.y+3.,y-2.","pose.y+3.,y-2.+hurt.y")
 src=src.replace("ALBEDO=c*(.95+.1*grain);", """
 if(rest.z>48. && rest.x*(2.*captain-1.)>0.){
  float end=-7.-hurt.z*79.;
  float trail=x-54.+sin(y*.109)*1.4+.085*y;
  float bead=hill(trail,y-end,2.4,3.3);
  float wet=smoothstep(0.,.09,hurt.z)*smoothstep(end-2.,end+2.,y)*(1.-smoothstep(-9.,-5.,y));
  c*=1.-.28*wet*line(trail,1.9);
  EMISSION+=vec3(.52,.76,.87)*(wet*line(trail+.8,.48)*(.22+.14*sin(y*.44))+bead*smoothstep(0.,.1,hurt.z));
 }
 ALBEDO=c*(.95+.1*grain);""")
 var sh=Shader.new()
 sh.code=src
 mat.shader=sh

func _figure(i:int):
 var actor=art._group(self,O)
 art._portrait(i==1)
 var face=art.heads[i][0]
 face.reparent(actor,false)
 var mat=art.heads[i][1]
 _performance(mat)
 mat.set_shader_parameter("captain",float(i))
 var coat="163944" if i else "352732"
 var trim="32636a" if i else "63363e"
 var wrap="112432" if i else "782936"
 _cloth(actor,[[517,279,184,23],[543,277,182,23],[839,213,154,0],[944,183,125,0],[1050,195,143,0],[1226,245,161,0],[1324,260,140,0],[1385,163,102,0],[1406,78,78,0]],coat,.032)
 _cloth(actor,[[910,198,139,0],[919,201,142,0],[974,196,139,0],[981,191,136,0]],"462822")
 art._box(actor,U*.945+Z*.144,Vector3(.094,.058,.012),GOLD)
 art._box(actor,U*.945+Z*.153,Vector3(.078,.043,.009),"331f21")
 for j in 4:
  art._oval(actor,U*(1.04+.062*j)+Z*(.147+.006*j),Vector3(.011,.011,.008),GOLD)
 for j in 3:
  var y=1311+j*36
  var r=203-j*32
  _cloth(actor,[[y,r-9,135-j*15,27],[y+21,r+7,154-j*15,27],[y+47,r,141-j*15,27],[y+58,r-32,115-j*15,27],[y+60,62,63,7]],wrap,.024)
 _cloth(actor,[[1370,120,110,0],[1434,109,109,9],[1447,99,102,9],[1449,62,63,6]],wrap,.022)
 var arms=[]
 for s in [-1,1]:
  var leg=art._group(actor,X*s*.129+Z*s*.052)
  leg.rotation.y=s*.17
  art._rod(leg,U*.32,U*.827,.075,"241d29",.104)
  _cloth(leg,[[48,68,77,0],[118,62,71,0],[303,79,87,0],[361,76,82,0],[368,86,91,0],[403,85,91,0]],"362427",.036)
  art._oval(leg,U*.063+Z*.05,Vector3(.081,.065,.148),"291d20")
  var shoulder=Vector3(.215*s,1.301,0)
  var pad=art._group(actor,shoulder)
  pad.rotation.z=-s*.32
  _cloth(pad,[[-79,100,123,0],[-53,109,132,0],[18,101,126,0],[58,81,103,0],[85,41,64,0],[91,1,1,0]],trim,.018)
  art._ring(pad,-U*.057,.108,.004,GOLD).scale.z=1.23
  var lapel=art._oval(actor,Vector3(.105*s,1.244,.132),Vector3(.042,.164,.026),trim)
  lapel.rotation.z=-s*.44
  art._rod(actor,Vector3(.026*s,1.101,.157),Vector3(.149*s,1.352,.159),.003,GOLD)
  var upper=art._rod(actor,O,U,.092,coat,.068)
  var sleeve=art._rod(actor,O,U,.076,"503332",.049)
  for h in [-.36,.29,.4]:
   var band=art._ring(sleeve,U*h,.063-.026*h,.006,GOLD if h>.36 else "271a20")
   band.scale.y=3.
  var hand=art._group(actor,O);art._glove(hand,false)
  if s<0: hand.scale.x=-1.
  var joint=art._oval(actor,O,Vector3.ONE*.073,coat)
  arms.append([shoulder,upper,sleeve,hand,joint])
 var clasp=Vector3(-.104,1.318,.167)
 art._ring(actor,clasp,.031,.005,GOLD).rotation.x=PI/2
 art._oval(actor,clasp,Vector3(.023,.023,.012),"a6ddd1" if i else "a24733")
 if i:
  for j in 7:
   var strand=art._rod(face,Vector3(.078+j*.005,.097,.135-j*.006),Vector3(.091+j*.004+.006*sin(j),-.032+j*.006+.017*cos(4*j),.109-j*.006),.0016,"ebe2c8",.0004)
   silver.append(strand)
  memory=actor.find_children("*","MeshInstance3D",true,false)
  for mesh in memory: mesh.material_overlay=halo
 figures.append([actor,face,art.heads[i][1],arms])

func _build():
 _sea()
 halo=_shader("""
shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never;
uniform float clock;
void fragment(){
 float edge=pow(1.-max(0.,dot(NORMAL,VIEW)),2.);
 ALBEDO=vec3(.12,.86,1.)*(.012+.36*edge+.008*sin(VERTEX.y*92.+clock*2.));
 ALPHA=.5;
}""")
 _figure(0);_figure(1)
 # Brass speaking pipe, with the clerk's receipt folded over the near lip.
 art._rod(self,O,U*1.126,.108,"644429")
 for h in [.14,.21,.86,1.08,1.13]: art._ring(self,U*h,.115,.014,GOLD)
 art._oval(self,U*1.13,Vector3(.1,.008,.1),"170f15")
 art._box(self,Vector3(0,1.125,.14),Vector3(.78,.034,.36),"462825")
 art._box(self,Vector3(0,1.126,.32),Vector3(.79,.012,.009),GOLD)
 for s in [-1,1]:
  var sheet=art._group(self,O)
  art._box(sheet,O,Vector3(.122,.004,.23),"ccae87")
  for j in 9:
   art._box(sheet,Vector3(-.011,.003,j*.02-.085),Vector3(.047+.033*abs(sin(j*31+s)),.001,.003),"5a3030")
   art._box(sheet,Vector3(.043,.003,j*.02-.085),Vector3(.007,.001,.006),"803935")
  paper.append(sheet)
 for i in 2:
  var l=OmniLight3D.new();add_child(l)
  l.position=Vector3(.25,2.3,-1.3) if i else Vector3(-.96,2.38,1.29)
  l.light_color=Color("66e6ff") if i else Color("ffddbe")
  l.omni_range=5.;l.light_energy=3.4 if i else 2.65
  if i: rim=l

func _span(n,a,b):
 n.position=(a+b)*.5
 n.quaternion=Quaternion(U,(b-a).normalized())
 n.scale.y=a.distance_to(b)

func _act(i:int,t:float):
 var side=1-2*i
 var actor=figures[i][0]
 var face=figures[i][1]
 var mat=figures[i][2]
 var listen=art._beat(t,2.,4.,7.,9.)
 var sign_page=art._beat(t,28.9,31.7,40.2,43.)
 var answer=art._beat(t,59.7,61.4,64.93,67.)
 var bend=(.68*listen+sign_page+.68*answer)
 var grief:float
 var lift=0.
 var look=0.
 var tear=0.
 var blink=0.
 if i:
  grief=.58*art._beat(t,9.4,10.7,13.4,14.9)+.34*art._beat(t,19.,20.3,21.5,23.)+art._beat(t,33.4,35.,38.,42.)
  lift=.39*art._beat(t,19.2,19.95,23.8,25.)
  look=-3.*art._beat(t,6.45,6.72,9.9,10.3)+4.*art._beat(t,10.3,10.65,13.6,14.1)
  tear=smoothstep(34.1,37.85,t)
  blink=art._beat(t,10.17,10.28,10.45,10.72)+art._beat(t,22.1,22.17,22.22,22.42)+art._beat(t,36.2,36.43,36.8,37.34)
 else:
  grief=.66*art._beat(t,32.8,36.,41.,44.)+art._beat(t,52.8,55.5,59.8,62.)+.45*art._beat(t,65.2,66.,68.2,70.)
  lift=(.86 if route==2 else .38)*art._beat(t,42.,45.,49.,52.)+(.49+.21*route)*smoothstep(67.8,72.4,t)
  look=-5.*art._beat(t,55.3,55.6,59.,60.)-6.*art._beat(t,65.,65.22,68.9,69.3)
  tear=smoothstep(55.2,59.6,t)*(1.-smoothstep(61.,65.,t))
  blink=art._beat(t,54.3,54.47,54.8,55.22)+art._beat(t,58.95,59.06,59.15,59.36)+art._beat(t,67.2,67.29,67.45,67.74)+art._beat(t,73.1,73.25,73.46,73.72)
 var vanish=smoothstep(37.9,42.,t)
 actor.visible=not i or vanish<1.
 var breath=.004*sin(1.93*t+i)*(.9-.7*grief)
 actor.position=Vector3(-side*.535,.07,0)
 actor.rotation.y=side*(.68+.16*bend-.45*lift)
 if i:
  actor.position+=vanish*(U*.15-Z*.36)
  if actor.visible:
   for mesh in memory: mesh.transparency=vanish
 var speak=0.
 var accent=0.
 for line in cues:
  if t>=line[0] and t<line[1] and line[2].begins_with("ISTRA" if i else "YOU"):
   var dt=t-line[0]
   var env=smoothstep(.04,.27,dt)*smoothstep(.12,.48,line[1]-t)
   var pause=art._beat(dt,1.04,1.17,1.38,1.55)
   speak=env*(1.-pause)*pow(absf(sin(dt*10.3+.72*sin(dt*5.2))),1.4)*(.59+.36*cos(dt*4.35))
   accent=art._beat(dt,.18,.48,.54,1.09)+.5*art._beat(dt,1.52,1.72,1.81,2.37)
 face.position=Vector3(side*.022*bend,1.608+breath-.034*bend-.012*grief,.036+.083*bend+.019*grief)
 var down=.042+.27*bend+.134*grief-.24*lift+.038*accent
 face.rotation=Vector3(down,side*(.157-.18*lift-.125*grief+.014*sin(t*1.37)),side*(.041+.093*grief-.035*accent))
 mat.set_shader_parameter("pose",Vector4((1.-blink)*(.97-.34*grief-.15*bend),side*(3.-3.*bend)+look,1.8*accent+1.1*lift,16.*speak))
 mat.set_shader_parameter("hurt",Vector3(.21+.73*grief+.09*accent,2.6*bend+1.4*grief-1.6*lift,tear))
 mat.set_shader_parameter("warmth",(.36 if route==2 else .12)*lift+.22*art._beat(t,33.,34.,35.,36.))
 var tap=0.
 for k in KNOCKS:
  if (k<10.)==bool(i) and (k<64. or route==0): tap+=art._beat(t,k-.24,k-.115,k-.085,k)
 var reach=listen if i else answer
 var hold=art._beat(t,29.+i,32.+i,37.+(1-i)*5.,40.+(1-i)*5.)
 if not i and route==1: hold+=art._beat(t,45.,46.,50.,51.)
 for arm in figures[i][3]:
  var a=arm[0]
  var w=Vector3(a.x*1.28,.778,.095)
  var turn=signf(a.x)
  var hand_pose=Vector3(1.38,.16*turn,.1*turn)
  if a.x*side>0:
   var local=actor.transform.affine_inverse()
   w=w.lerp(local*Vector3(-side*(.174+tap*.094),1.007+tap*.048,.031),reach)
   w=w.lerp(local*Vector3(-side*(.095+(.24*smoothstep(40.,51.,t) if route==1 else 0.)),1.191,.14),hold)
   w.y+=.243*sin(PI*hold)
   hand_pose=hand_pose.lerp(Vector3(.09,side*1.46-actor.rotation.y,0),maxf(hold,reach))
  else:
   w=w.lerp(Vector3(-side*.099,1.22,.205),grief)
   hand_pose=hand_pose.lerp(Vector3(-.54,side*1.23,-.36*side),grief)
  # Solve a downward, slightly outward elbow pole without stretching at rest.
  var axis=(w-a).normalized()
  var pole=Vector3(turn*.43,-1.,-.48).slide(axis).normalized()
  var elbow=a.lerp(w,.51)+pole*sqrt(maxf(.0001,.285*.285-a.distance_squared_to(w)*.25))
  _span(arm[1],a,elbow);_span(arm[2],elbow,w)
  arm[4].position=elbow
  arm[3].position=w;arm[3].rotation=hand_pose

func _tide(t:float):
 var split=smoothstep(40.,51.,t)
 var surge=smoothstep(19.,31.,t)
 surf.set_shader_parameter("clock",t)
 surf.set_shader_parameter("dawn",[Color("933636"),Color("e59256"),Color("ffdb88")][route])
 surf.set_shader_parameter("open_water",split*(.17+.34*route))
 halo.set_shader_parameter("clock",t)
 rim.light_energy=1.8+1.2*surge+4.*art._beat(t,37.,39.,40.,43.)
 for n in silver: n.scale=Vector3(.001+surge,1.,.001+surge)
 for j in 2:
  var s=j*2-1
  paper[j].position=Vector3(s*(.061+(.24 if route==1 else .0)*split),1.152,.148+.05*split)
  paper[j].rotation=Vector3(.025,split*s*.23 if route==1 else 0.,0.)
 for j in years.size():
  var stem=years[j][0]
  if j>=17:
   stem.scale=Vector3.ONE*(1.+split*(j-16)*1.9)
   continue
  var angle=TAU*j/17.+.056*t
  var ignite=smoothstep(19.+j*.67,20.+j*.67,t)
  var d=float(j-8)
  var from=Vector3(3.84*sin(angle),4.+3.84*cos(angle),-7.)
  var dest:Vector3
  var roll:float
  match route:
   0: # Grate; the light drains from the count one at a time.
    dest=Vector3(d*.72,3.9-3.65*smoothstep(50.+j,56.+j,t),-4.)
    roll=0.
   1: # Two rows of lit thresholds along the banks.
    dest=Vector3(signf(d)*(2.4+.46*abs(d)),2.+.22*abs(d),2.-abs(d)*1.25)
    if j==8: dest=Vector3(0,6,-7)
    roll=signf(d)*.21
   _: # The vanes break free on a rising thermal.
    dest=Vector3(d*1.06+sin(.7*t+j),4.6+sin(j*.51+t*.43)*1.65+.044*(t-51.),-4.-2.*cos(j))
    roll=1.5+.56*sin(t*1.7+j)
  stem.position=from.lerp(dest,split)
  stem.rotation=Vector3(.19*sin(t+j),.22*sin(t*2+j),lerpf(-angle,roll,split))
  stem.scale=Vector3.ONE*(.24+.76*ignite)
  var reply=0.
  for beat in [64.3,64.73]:
   var delay=absf(d)*.046 if route==2 else j*.014
   reply+=art._beat(t-delay,beat-.07,beat,beat+.04,beat+.31)
  years[j][1].scale=Vector3.ONE*(.032+.291*ignite+.07*sin(j+t)*ignite+.43*reply)

func shot(g,t:float):
 if not is_instance_valid(lens):
  lens=g.camera;player=g.avatar
  old_pose=lens.transform;old_fov=lens.fov;shown=player.visible
 if figures.is_empty(): _build()
 if route!=g.variant_id:
  route=clampi(g.variant_id,0,2);cues=subs(route)
 global_position=g.w.tide.points[29]
 player.hide()
 _tide(t);_act(0,t);_act(1,t)
 var eye:Vector3
 var aim:Vector3
 var fov=35.
 var hero=to_local(figures[0][1].global_position)
 var cap=to_local(figures[1][1].global_position)
 if t<4.:
  eye=Vector3(1.-.22*t,2.11,3.94-.34*t);aim=U*1.39
 elif t>=64. and t<65.5 and route>0:
  eye=Vector3(0,1.12,6.3);aim=Vector3(0,3.2,-3.);fov=56.
 elif t<6.5 or (t>=61. and t<65.):
  eye=Vector3(.23 if t<10. else -.23,.953,.87);aim=Vector3(.088 if t<10. else -.088,1.005,.0);fov=25.
 elif t<15. or (t>=19.6 and t<25.) or (t>=33.8 and t<38.):
  var close=art._beat(t,7.,14.,15.,16.)+smoothstep(33.8,37.9,t)
  eye=cap+Vector3(-.43-.085*close,.045+.07*close,.99-.18*close);aim=cap-X*.085-U*.009;fov=31.
 elif t<19.6 or (t>=25. and t<30.) or (t>=42. and t<52.) or (t>=69. and t<72.6):
  var u=smoothstep(42.,52.,t) if t<69. else smoothstep(69.,78.,t)
  eye=Vector3(.85*sin(t*.32),.68+u*.95,4.3+3.*u);aim=Vector3(0,2.45+u*.5,-3.);fov=54.
 elif t<33.8:
  eye=Vector3(.035,1.79,.635);aim=Vector3(0,1.17,.14);fov=36.
 elif t<42.:
  eye=Vector3(.08,1.71,2.02+.25*(t-38.));aim=U*1.465
 else:
  var rise=smoothstep(65.,69.,t)
  eye=hero+Vector3(.41-.25*rise,.077-.073*rise,.93+.075*rise-.095*smoothstep(52.,60.,t));aim=hero+X*.089-U*.042*rise;fov=31.
 lens.global_position=to_global(eye)
 lens.look_at(to_global(aim),U)
 lens.fov=fov

extends "res://monsters.gd"
# Inherits Node3D, kind = 0 and the keep's vertex-painted mesh tools.
# Metres, -Z forward. Separate caches so the field bestiary never shares a recipe.
const MAIL = Color("23212c98")
const STEEL = Color("b1c6dbdc")
const ONYX = Color("282536cf")
const PEARL = Color("ebdcc3a5")
const WINE = Color("55142527")
const TEAR = Color("62ffeaff")
const GLASS = Color("58badced")
const COAL = Color("b91a04f4")
const FLAME = Color("ff9318fa")
const SIDES = [-1,1]
static var cast := {}
static var enamel:ShaderMaterial
var threads:Array = []

func _ready() -> void:
	base=Node3D.new()
	add_child(base)
	if not enamel:
		enamel=ShaderMaterial.new()
		enamel.shader=Shader.new()
		enamel.shader.code="""
shader_type spatial;
render_mode cull_disabled;
varying vec3 q;
float hash(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
float noise3(vec3 p){
 vec3 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
 vec3 x=vec3(1,0,0),y=x.yxz,z=x.yzx;
 return mix(mix(mix(hash(i),hash(i+x),f.x),mix(hash(i+y),hash(i+x+y),f.x),f.y),mix(mix(hash(i+z),hash(i+x+z),f.x),mix(hash(i+y+z),hash(i+x+y+z),f.x),f.y),f.z);
}
void vertex(){q=VERTEX;}
void fragment(){
 vec3 n=normalize(NORMAL)*(FRONT_FACING?1.:-1.);
 float a=COLOR.a, metal=step(.53,a), rim=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
 float patina=noise3(q*9.)*.6+noise3(q*39.)*.4;
 float pits=noise3(q*185.);
 float score=smoothstep(.72,.95,noise3(q*vec3(26,460,75)));
 vec3 pigment=COLOR.rgb*(.43+.68*patina+.32*pits)+score*metal*.13;
 NORMAL=normalize(n+vec3(pits-.5,score,patina-.5)*.085);
 ALBEDO=pigment; ROUGHNESS=clamp(.91-metal*.67+.3*(1.-patina)-score*.21,.12,1.); METALLIC=metal*.72;
 EMISSION=pigment*(.08+.38*rim);
 if(a>.84 && a<.946){
  vec3 r=reflect(-VIEW,n); float sky=smoothstep(-.15,.45,r.y);
  ROUGHNESS=.11+.11*pits; METALLIC=.87;
  EMISSION+=pigment*(.14+sky*.45+rim*.85+1.2*pow(abs(r.x),18.));
  if(a>.9){
   vec3 p=q*6.; vec3 i=floor(p);float d=9.,e=9.,id=0.;
   for(int j=-1;j<=1;j++)for(int k=-1;k<=1;k++){
    vec3 b=vec3(float(j),float(k),0.);float u=hash(i+b);
    vec2 v=b.xy+.15+.7*vec2(u,hash(i+b+8.))-fract(p.xy);float h=dot(v,v);
    if(h<d){e=d;d=h;id=u;}else{e=min(h,e);}
   }
   vec3 pane=id<.21?vec3(.94,.09,.19):(id<.5?vec3(.07,.23,.99):(id<.8?vec3(.03,.86,.78):vec3(1.,.59,.15)));
   ALBEDO=pow(pane,vec3(1.65))*.74*smoothstep(.047,.102,e-d); EMISSION=ALBEDO*(.16+patina*.4+sky*.3+rim); METALLIC=.58;
  }
 }else if(a>.947){
  float f=noise3(q*vec3(9,5,12)-vec3(0,TIME*4.,0));
  EMISSION=pigment*(a>.993?4.:.45+3.1*f)+vec3(1.,.23,.013)*smoothstep(.52,.94,f)*float(a<.993);
 }
}
"""
	if cast.has(kind):
		for r in cast[kind]:
			_pivot(r[0],r[1],r[2]);part.mesh=r[3]
	else:
		match kind:
			0: _twins()
			1: _surgeon()
			2: _cavalry()
			3: _monarch()
		_flush()
		cast[kind]=recipe
	if kind==1: _rig_strings()
	animate("idle",0,0)

func _flush() -> void:
	if surface: surface.set_material(enamel)
	super._flush()

func _plate(c:Vector3,w:float,h:float,d:float,col:Color) -> void:
	_lathe(c,[[-h,0,0],[-h*.78,w*.74,d*.82],[h*.25,w,d],[h*.67,w*.9,d*.92],[h,w*.43,d*.52],[h,0,0]],col,16,.045)
	_loop(c+UP*h*.25,X*w,F*d,.014,GOLD if kind!=2 else STEEL)

func _mask(c:Vector3,w:float,col:Color,light:Color) -> void:
	_oval(c,w,1.31*w,1.1*w,MAIL,14)
	_lathe(c,[[-1.38*w,0,0,.86*w],[-.73*w,.8*w,w,.16*w],[.04*w,w,1.29*w]],col,12)
	_lathe(c,[[.27*w,1.05*w,1.27*w],[.68*w,w,1.08*w],[1.25*w,.51*w,.59*w],[1.39*w,0,0]],col,16)
	for s:int in SIDES:
		_line([c+F*w*1.31,c+Vector3(.55*s,.18,-1.09)*w,c+Vector3(s,.29,-.36)*w],w*.07,light,true)
		for j in 4:
			var v:=c+Vector3(s*(.16+.15*j),-.13,-1.26+.1*j)*w
			_rod(v,v+Vector3(-s*.1,-.63+.09*j,.12)*w,.046*w,.019*w,BLACK,4)
	_rod(c+F*1.33*w,c+UP*1.43*w,.095*w,.022*w,GOLD,4)

func _greave(s:int,x:float,y:float,r:float,col:Color) -> void:
	var id:=str(s)
	var a:=Vector3(s*x,y,0)
	var b:=Vector3(s*(x+.08),y*.52,-.13)
	var c:=Vector3(s*(x+.15),r*.64,0)
	_begin('leg'+id,'body',a)
	_rod(a,b,r*1.16,r*.72,MAIL,12)
	for j in 3: _plate(a.lerp(b,.18+j*.22),r*1.12,r*.8,r,col)
	_begin('shin'+id,'leg'+id,b)
	_rod(b,c,r*.86,r*.59,col,12)
	_plate(b+F*.08,r,r*1.18,r,col)
	_rod(b+F*r*1.29,c+F*r*.64,.067,.018,GOLD,4)
	_lathe(c,[[-c.y,0,0],[-c.y,r*.83,r*1.51,r*.56],[-c.y*.5,r*.86,r*1.57,r*.57],[.07,r*.64,r*.75],[.12,0,0]],MAIL)
	for j in 3: _oval(c+F*r*(.55+.39*j)-UP*r*(.06+.1*j),r*.83,r*.39,r*.69,col)

func _twins() -> void:
	_begin('body','',UP*1.72)
	_lathe(ZERO,[[.77,.85,.49],[1.65,.68,.44],[2.55,.54,.39],[2.99,.28,.3]],WINE,32,.17)
	for j in 5: _plate(UP*(1.58+.14*j),.83-.035*j,.26,.51,IRON)
	for s:int in SIDES:
		_greave(s,.48,1.74,.285,IRON)
		var id:=str(s)
		var a:=Vector3(.475*s,2.61,0)
		_begin('twin'+id,'body',a-UP*.62)
		_plate(a,.593,.75,.49,IRON)
		for i in 5: _line([a+Vector3(-s*.44,-.17+i*.09,-.33),a+F*.51+UP*(-.39+i*.1),a+Vector3(.53*s,.06+i*.09,-.23)],.026,GOLD,true)
		_plate(a+X*.57*s+UP*.19,.47,.48,.46,MAIL)
		for i in 3: _plate(a+X*s*(.57+.056*i)+UP*(.36-.13*i),.44,.24,.48,IRON)
		var b:=a+Vector3(.79*s,-.38,-.19)
		_rod(a+X*s*.62+UP*.21,b,.29,.19,IRON)
		_rod(b,a+Vector3(.48*s,-.66,-.87),.23,.19,MAIL)
		_begin('face'+id,'twin'+id,a+UP*.49)
		var c:=a+UP*.71+F*.09
		_mask(c,.255,IRON if s<0 else BRASS,EYE)
		for i in 7:
			var v:=X*cos(PI*i/6.)+UP*sin(PI*i/6.)
			_rod(c+v*.28,c+v*(.58 if i%2 else .46),.062,.001,GOLD,6)
		_loop(c,X*.39,UP*.39,.023,BRASS,28)
		_begin('shield'+id,'twin'+id,Vector3(.79*s,1.94,-.9))
		var hub:=Vector3(.73*s,1.93,-1.22)
		var border:=[Vector3(.035*s,2.95,-1.16),Vector3(.72*s,2.74,-1.02),Vector3(1.61*s,2.89,-.72),Vector3(1.49*s,1.91,-.81),Vector3(.96*s,1.07,-.94),Vector3(.055*s,.25,-1.14)]
		for j in border.size():
			var u:Vector3=border[j-1];var v:Vector3=border[j]
			_tri(hub,u,v,MAIL if j%2 else IRON)
			_rod(u,v,.038,.038,GOLD);_rod(hub,u,.025,.01,BRASS)
			for i in 6: _oval(u.lerp(v,i/6.),.05,.05,.05,BRASS,6)
		for i in 8:
			var v:=X*cos(TAU*i/8.)+UP*sin(TAU*i/8.)
			_loop(hub+v*.265,v*.23,v.cross(F)*.082,.017,GOLD,12)
		_oval(hub,.215,.24,.13,GOLD)
		_oval(hub+F*.1,.109,.16,.06,WINE)
		_rod(hub+F*.16+UP*.1,hub+F*.16-UP*.1,.022,.003,EYE)

func _surgeon() -> void:
	_begin('body','',UP*2.13)
	_lathe(ZERO,[[.025,.95,.64,-.22],[.65,.72,.55],[1.91,.38,.31],[2.42,.29,.23],[3.37,.58,.4],[3.57,.28,.21]],WINE,40,.135)
	for i in 17:
		var u:=TAU*i/17.;var v:=X*sin(u)+F*cos(u)
		var a:=v*.32+UP*2.49;var b:=v*.52+UP*1.2;var c:=v*.87+UP*(.09+.19*sin(i*2.)+.19)-F*.15
		var d:=v.cross(UP)*.18
		_quad(a-d*.41,a+d*.41,b+d*.72,b-d*.72,BONE if absf(sin(u))<.43 else BLACK)
		_tri(b-d*.72,b+d*.72,c,IVORY if i%2 else MAIL)
		_rod(a,b,.019,.01,BRASS)
	for i in 8:
		var a:=Vector3(0,2.43+i*.118,-.27-i*.018)
		for s:int in SIDES:
			_line([a,a+Vector3(s*(.28+.029*i),.085,.09),a+Vector3(s*(.27+.033*i),.13,.37)],.036,IVORY,true)
		_oval(a,.043,.048,.043,GOLD)
	_begin('face','body',UP*3.48)
	var c:=Vector3(0,3.82,-.17)
	_oval(c,.345,.5,.37,BLACK,18)
	_loop(c-F*.25,X*.64,UP*.65,.023,GOLD,40)
	_loop(c-F*.21,X*.57,UP*.59,.011,STEEL,40)
	_rod(c+F*.26,c+F*.95-UP*.46,.213,.001,PEARL,9)
	for s:int in SIDES:
		var v:=c+Vector3(s*.155,.03,-.335)
		_oval(v,.121,.136,.091,BRASS);_oval(v+F*.032,.097,.108,.09,MAIL);_oval(v+F*.108,.049,.058,.018,TEAR)
		for j in 3: _rod(v+X*(j-1)*.043,v+X*(j-1)*.074-UP*(.43-.067*j),.016,.003,STEEL)
	for s:int in SIDES:
		var id:=str(s);var a:=Vector3(s*.45,3.31,0);var b:=Vector3(s*1.03,2.97,-.05);var d:=Vector3(s*1.52,3.59,-.48)
		_begin('arm'+id,'body',a)
		_rod(a,b,.23,.13,BLACK);_plate(a,.28,.29,.29,WINE)
		for j in 3: _rod(b+X*(j-1)*.078,d,.066,.034,IVORY)
		_plate(b,.134,.17,.15,BRASS)
		_begin('hand'+id,'arm'+id,d)
		_oval(d,.24,.085,.18,PEARL)
		_rod(d-X*.49,d+X*.49,.022,.022,GOLD)
		for j in range(-2,3):
			var u:=d+X*j*.087
			_line([u,u+X*j*.095+F*.17,u+X*j*.12+F*.24-UP*.19],.044,PEARL,true)
		_begin('corpse'+id,'',Vector3(s*1.52,.69,-.72))
		var h:Vector3=origin[part.name]
		_plate(h,.24,.35,.166,IRON);_mask(h+UP*.395+F*.1,.134,IRON,TEAR)
		for k:int in SIDES:
			var knee:=h+Vector3(k*.19,-.34,-.3)
			_rod(h-UP*.22,knee,.11,.09,WINE);_rod(knee,knee+Vector3(.09*k,-.22,.34),.093,.066,MAIL)
			_plate(knee,.088,.11,.093,IRON)
			var shoulder:=h+X*k*.213+UP*.193
			_plate(shoulder,.125,.125,.14,BRASS)
			_begin('limp'+id+str(k),'corpse'+id,shoulder)
			var wrist:=shoulder+Vector3(k*.23,-.47,-.15)
			_rod(shoulder,wrist,.082,.058,IRON);_oval(wrist,.068,.09,.063,BONE)
			if k==s: _blade(wrist,wrist+Vector3(.45*s,-.23,-.55),UP*.064,STEEL)

func _rig_strings() -> void:
	for s:int in SIDES:
		var id:=str(s)
		for k:int in [-1,0,1]:
			var wire:=MeshInstance3D.new();var tube:=CylinderMesh.new()
			tube.radial_segments=5;tube.rings=0;tube.top_radius=.009;tube.bottom_radius=.007;tube.height=1
			var mat:=StandardMaterial3D.new();mat.albedo_color=Color('acd8d6');mat.emission_enabled=true;mat.emission=Color('508888');tube.material=mat
			base.add_child(wire);wire.mesh=tube
			threads.append([wire,rig['hand'+id],Vector3(.41*k,-.18,-.24),rig['corpse'+id] if k==0 else rig['limp'+id+str(k)],Vector3(0,.49,-.1) if k==0 else Vector3(k*.23,-.47,-.15)])

func _cavalry() -> void:
	_begin('body','',UP*1.6)
	_oval(UP*1.55,.55,.533,1.23,GLASS,20)
	for j in 2:
		var v:=UP*1.59+F*(.76-j*1.59)
		_oval(v,.58,.612,.654,STEEL,16)
		for s:int in SIDES:
			_oval(v+X*s*.415,.21,.505,.5,GLASS,12)
			_loop(v+X*s*.602,F*.28,UP*.31,.026,STEEL)
	for i in 6:
		var a:=UP*1.78-F*1.23+X*.048*(i-2.5)
		_line([a,a-F*.58-UP*.13,a-F*.93-UP*.68,a-F*(1.27-.08*i)-UP*1.5],.112,STEEL if i%2 else GLASS,true)
	for j in 2:
		for s:int in SIDES:
			var id:=str(s)+str(j);var a:=Vector3(.385*s,1.59,j*1.68-.84)
			var b:=a-UP*.72+F*(.14-.38*j);var c:=a-UP*1.39-F*.04
			_begin('leg'+id,'body',a)
			_rod(a,b,.238,.114,GLASS,10);_plate(a-UP*.24,.23,.391,.269,STEEL)
			_begin('shin'+id,'leg'+id,b)
			_plate(b,.15,.177,.145,STEEL);_rod(b,c,.11,.071,GLASS,10)
			_lathe(c,[[-.2,0,0],[-.2,.154,.19,.056],[-.157,.156,.19,.055],[.038,.091,.105],[.05,0,0]],STEEL)
	var h:=Vector3(0,2.58,-.84)
	_begin('rider','body',h-UP*.69)
	_plate(h,.458,.82,.342,GLASS)
	for i in 4: _loop(h-UP*(.17+i*.114),X*(.45-i*.025),F*(.339-i*.018),.028,STEEL)
	for s:int in SIDES:
		var a:=h+Vector3(s*.478,.347,0);var b:=a+Vector3(s*.243,-.53,.04);var c:=b+Vector3(-s*.107,.02,-.53)
		_begin('arm'+str(s),'rider',a)
		_rod(a,b,.145,.108,GLASS);_rod(b,c,.137,.085,STEEL);_plate(c,.118,.154,.11,MAIL)
		for j in 3: _plate(a+X*.06*j*s-UP*.095*j,.269,.225,.265,STEEL if j!=1 else GLASS)
		if s==1:
			_begin('lance','arm1',c)
			_rod(c-F*1.52,c+F*2.14,.052,.034,STEEL)
			_rod(c+F*.19,c+F*1.92,.21,.041,GLASS,10)
			_rod(c+F*1.85,c+F*2.65,.118,0,STEEL)
		else:
			_oval(c+F*.16,.52,.525,.084,GLASS,24)
			for i in 12:
				var v:=X*cos(TAU*i/12.)+UP*sin(TAU*i/12.)
				_loop(c+F*.25+v*.26,v*.226,v.cross(F)*.069,.014,STEEL)
			_loop(c+F*.2,X*.52,UP*.525,.035,STEEL,36)
	_begin('face','rider',h+UP*.55)
	_mask(h+UP*.746,.214,STEEL,TEAR)
	for i in 9:
		var a:=h+UP*(.94-i*.029)-F*.074*i
		_blade(a,a+UP*(.48-i*.04)-F*.4,F*.125,GLASS)

func _monarch() -> void:
	_begin('body','',UP*2.45)
	_lathe(ZERO,[[.52,1.17,.83,-.5],[2.39,.66,.472],[3.48,.51,.39]],WINE,36,.19)
	for i in 6: _plate(UP*(2.34+i*.187),.77-.029*i,.36,.53,ONYX)
	_plate(UP*3.77,.903,.853,.635,ONYX)
	for i in 3: _plate(UP*(4.244+i*.085),.729-.07*i,.162,.56-.04*i,WINE)
	for s:int in SIDES:
		for i in 4:
			_line([Vector3(0,3.29+.124*i,-.608),Vector3(.39*s,3.59+.123*i,-.609),Vector3(.78*s,3.98+.077*i,-.347)],.034,PEARL if i==3 else BRASS,true)
	_oval(F*.674+UP*3.67,.155,.247,.102,GOLD);_oval(F*.75+UP*3.67,.09,.19,.069,EYE)
	_begin('face','body',UP*4.4)
	var h:=UP*4.872+F*.056
	_mask(h,.343,ONYX,EYE)
	for s:int in SIDES:
		var a:=h+Vector3(.295*s,.111,0);var b:=a+Vector3(.266*s,.181,.109);var c:=b+Vector3(.156*s,.323,.06)
		_rod(a,b,.139,.087,GOLD);_rod(b,c,.094,.069,PEARL)
		_rod(c,h+Vector3(.591*s,1.128,.01),.07,.001,PEARL)
		_rod(c,h+Vector3(1.04*s,.94,.36),.055,.001,PEARL)
		_rod(b,h+Vector3(.43*s,.824,-.103),.068,.001,PEARL)
		_rod(a.lerp(b,.7),h+Vector3(.763*s,.34,-.35),.054,.001,PEARL)
		for j in 3: _rod(h+Vector3(j*.083*s,.31,-.2),h+Vector3(j*.14*s,.916-j*.128,-.079),.057,.003,GOLD)
	for s:int in SIDES:
		_greave(s,.442,2.48,.318,ONYX)
		var id:=str(s);var a:=Vector3(s*.96,4.019,0);var b:=a+Vector3(s*.328,-.795,.031);var c:=b+Vector3(s*.091,-.518,-.599)
		_begin('arm'+id,'body',a)
		_rod(a,b,.296,.228,MAIL)
		for i in 4:
			_plate(a+X*s*.078*i-UP*.137*i,.525-.028*i,.401,.52,ONYX)
			_rod(a+X*s*.24,a+Vector3(s*(.38+.16*i),.773-.175*i,.158),.144,.001,ONYX)
		_begin('elbow'+id,'arm'+id,b)
		_plate(b,.26,.32,.258,ONYX);_rod(b,c,.267,.148,ONYX,12);_plate(c,.205,.227,.204,MAIL)
		for j in 4: _rod(c+F*.14+X*(j-1.5)*.074,c+X*(j-1.5)*.08-UP*.319,.056,.029,ONYX)
		if s==1:
			_begin('sentence','elbow1',c)
			_rod(c-UP*.71,c+UP*.51,.065,.07,MAIL);_plate(c-UP*.63,.137,.177,.129,GOLD)
			var g:=c+UP*.447
			for k:int in SIDES:
				_line([g,g+X*k*.48,g+X*k*.79-UP*.251],.132,GOLD,true)
				var u:=g+X*k*.235;var v:=g+X*k*.335+UP*3.03
				for z:int in SIDES:
					_quad(u,v,g+UP*3.03+F*z*.073,g+F*z*.092,IRON)
				_rod(u,v,.024,.037,STEEL,4)
			_rod(g+F*.096,g+UP*2.86+F*.08,.042,.007,EYE,4)
			for i in 3: _loop(g+UP*(2.42+i*.213)+F*.086,X*.064,UP*.065,.024,BLACK)
		for j in 3:
			var root:=Vector3(.46*s,3.94-.29*j,.414)
			_begin('pinion'+id+str(j),'body',root)
			var axis:=Vector3(s,0,.146);var bend:=root+axis*1.65+UP*.47
			_line([root,bend,bend+axis*1.51-UP*.1],.219,ONYX,true)
			for i in 14:
				var f:=i/13.;var u:=root.lerp(bend,f)+axis*.23
				var v:=u+axis*(.48+1.73*f)+UP*(.37*f-.966+.218*sin(i*2.)) - F*.026*i
				var mid:=u.lerp(v,.58)+UP*.16
				var w:=UP*(.145+.064*f)
				_tri(u,mid+w,v,COAL);_tri(u,v,mid-w,COAL)
				_tri(u+F*.024,mid+w*.66+F*.024,v+F*.024,FLAME)
				_line([u+F*.044,mid+F*.044,v],.068,ONYX,true)
				_blade(mid,v+UP*(.25+.12*sin(i)),UP*.063,COAL)

# Absolute pose sampling: preview, hit-stop and retries can seek in either direction.
func animate(pose:String,p:float,t:float) -> void:
	if not base: return
	p=clampf(p,0.,1.)
	var run:=float(pose=='run');var wind:=smoothstep(0.,1.,p) if pose=='wind' else 0.
	var hit:=0.
	if pose=='strike':
		wind=1.-smoothstep(0.,.32,p);hit=smoothstep(0.,.33,p)*(1.-smoothstep(.41,1.,p))
	var hurt:=sin(PI*pow(p,.61)) if pose=='hurt' else 0.
	var dead:=smoothstep(0.,1.,p) if pose=='dead' else 0.
	var breath:=sin(t*2.37)*(1.-dead);var phase:=t*(10. if kind==2 else 6.7)
	var step:=sin(phase)*run;var pitch:=.013*breath-.083*run+.117*wind-.218*hit+.26*hurt
	var twist:=.056*step+.16*hurt
	if kind==3: twist=-.61*wind+.74*hit
	if kind==2: pitch*=.36
	var body:Node3D=rig.body
	body.position=origin.body+UP*(.082*absf(step)-.053*wind-.085*hit-origin.body.y*.74*dead)+F*(.29*hit-.14*wind-.19*hurt)
	body.rotation=Vector3(pitch+1.46*dead,twist,.1*hurt+.13*dead)
	if kind!=0: rig.face.rotation=Vector3(-pitch*.79-.17*wind+.31*hurt,-twist*.83+.061*sin(t*1.52),.051*breath-.29*dead)
	for s:int in SIDES:
		var id:=str(s);var sway:=sin(t*2.82+s)*(1.-dead)
		if kind!=1:
			for j in (2 if kind==2 else 1):
				var key:=id+str(j) if kind==2 else id
				var lead:=s*(1.-2.*j);var bend:=maxf(0.,-cos(phase)*lead)*run
				rig['leg'+key].rotation=Vector3(.51*lead*step+.26*bend-pitch+.26*wind+.21*hit,-twist,s*.16*dead)
				rig['shin'+key].rotation.x=-.82*bend-.49*wind-.36*hit
		match kind:
			0:
				rig['twin'+id].rotation=Vector3(.024*sway-.11*hit,s*(-.28*wind+.11*hit),s*(-.12*wind+.04*sway))
				rig['face'+id].rotation=Vector3(-pitch,.18*sway+s*.12,.12*sway)
				var key:='shield'+id
				rig[key].position=origin[key]-origin['twin'+id]+X*s*(.068+.26*wind+.208*hit)+F*(.68*hit-.26*wind)+UP*(.065*sway+.54*hit)
				rig[key].rotation=Vector3(.04*sway+.19*wind,s*(-.29*wind+.068*hit),s*(.14*wind+.04*step))
			1:
				rig['arm'+id].rotation=Vector3(.13*sway+.32*hit,s*(.09*breath+.37*hit),s*(.09*sway+.41*wind-.37*hit-.89*dead))
				rig['hand'+id].rotation=Vector3(.24*sway+.5*wind-.61*hit,0,s*.17*breath)
				var puppet:Node3D=rig['corpse'+id]
				puppet.position=origin['corpse'+id]+UP*(.089*sway+.89*wind+.28*hit-.49*dead)+F*(1.46*hit-.23*wind+.084*step)
				puppet.rotation=Vector3(-.36+.18*breath+.41*wind-.51*hit-1.04*dead,s*.17,s*(.22+.13*sway))
				for k:int in SIDES: rig['limp'+id+str(k)].rotation=Vector3(.22*sway+.87*wind+1.42*hit,0,k*(.18+.41*wind))
			2:
				rig.rider.rotation=Vector3(.042*breath+.24*wind-.38*hit-.18*run,-.34*wind+.18*hit,.072*step)
				rig['arm'+id].rotation=Vector3(.08*sway+.11*step*s+.74*hit,.18*s*wind,.19*s*wind)
				rig.lance.rotation=Vector3(.43+.42*wind-.96*hit+.042*breath,-.98+1.1*hit,0)
			3:
				rig['arm'+id].rotation=Vector3(.053*sway-.32*s*step+(1.68*wind+.79*hit if s==1 else -.38*wind+.27*hit),.88*hit if s==1 else .29*wind,s*(.14+.23*wind))
				rig['elbow'+id].rotation.x=.07*breath+.42*wind-.18*hit
				rig.sentence.rotation=Vector3(-.44-1.14*wind-1.66*hit,0,-.73+.57*wind+.87*hit)
				for j in 3:
					var beat:=sin(t*2.17-j*.79)*(1.-dead)
					rig['pinion'+id+str(j)].scale=Vector3.ONE*(.664 if j==0 else 1.)
					rig['pinion'+id+str(j)].rotation=Vector3(.09*beat,s*(-.18+.18*beat-.58*wind+.61*hit),s*(.76-.56*j+.071*beat+.13*wind-.21*hit-.94*dead))
	for wire in threads:
		var a:=base.to_local(wire[1].to_global(wire[2]));var b:=base.to_local(wire[3].to_global(wire[4]))
		wire[0].transform=Transform3D(Basis(Quaternion(UP,(a-b).normalized())).scaled_local(Vector3(1,a.distance_to(b),1)),(a+b)*.5)

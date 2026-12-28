extends Node3D
## Bell Stag order harness. One mesh per moving joint; no second animation clock.
const PALETTES = [
	["454b54","a48258","512226","ff6222"], # kiln iron
	["522131","edb776","a30e2c","ff203c"], # carmine
	["244665","c1e6ee","18618a","67ecff"], # rime
	["253b36","be9962","416339","b2fa55"], # verdigris
	["343563","a1b2e6","493394","a384ff"], # thunderhead
	["302839","d7bd8b","4d3049","ffbd50"]  # reliquary
]
const BLACK = Color("17141f")
const BONE = Color("e6dac6")
const METAL = 0
const WOOL = 1
const LIT = 2
const BANNER = 3
const HIDE = 4
const ANTLER = 5
const ETCHED = 6
var _parts: Array[MeshInstance3D] = []
var _covered: Array[MeshInstance3D] = []
var _order: int
var _steel: Color
var _trim: Color
var _dye: Color
var _light: Color
var _st: SurfaceTool
var _mat: ShaderMaterial

const FINISH = """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 braid : source_color;
uniform int order;
varying vec3 p;
void vertex(){ p=VERTEX; }
float hash(vec3 x){
 x=fract(x*.1031); x+=dot(x,x.zyx+31.32); return fract((x.x+x.y)*x.z);
}
void fragment(){
 vec3 c=COLOR.rgb;
 if(!OUTPUT_IS_SRGB) c=pow(c,vec3(2.2));
 float grit=hash(floor(p*380.));
 vec3 grain=p*vec3(44.,77.,44.);
 float patina=.56*hash(floor(grain*.37))+.44*hash(floor(grain));
 float fine=1.-smoothstep(.002,.01,length(fwidth(p)));
 float rim=pow(1.-abs(dot(NORMAL,VIEW)),3.);
 bool cloth=abs(UV2.x-1.)<.4 || abs(UV2.x-3.)<.4;
 if(abs(UV2.x-3.)<.4){
  vec2 a=vec2(abs(UV.x-.5)*2.,UV.y);
  float edge=abs(a.x-.91);
  float hem=abs(a.y-.94);
  float motif=abs(a.x+abs(a.y-.34)*2.-.45);
  if(order==0){
   motif=min(abs(a.x-abs(a.y-.38)*1.33)+step(.17,abs(a.y-.38)),a.x+step(.63,a.y));
   motif=min(motif,min(abs(a.x-1.8*(.4-a.y)),abs(a.x-.35-.64*(.265-a.y))+step(.265,a.y))+step(.21,abs(a.y-.31)));
  }
  if(order==1) motif=abs(a.x-.53*(1.-a.y));
  if(order==2) motif=abs(a.x-abs(a.y-.29)*1.7)+step(.59,a.y);
  if(order==3) motif=abs(length(vec2(a.x*.55,a.y-.34))-.145);
  if(order==4) motif=abs(a.x-.38+.32*fract(a.y*3.));
  if(order==5) motif=min(abs(a.x-.08),abs(a.y-.27)*2.+step(.48,a.x));
  float ink=min(min(edge,hem*2.),motif);
  c=mix(c,braid,.86*(1.-smoothstep(.009,.014+fwidth(a.x),ink)));
  c*=1.-.39*a.y;
 }
 if(cloth){
  float twill=sin(870.*(p.x+p.z))*sin(1130.*p.y);
  ALBEDO=c*(.93+.13*patina+fine*(.105*twill+.16*(grit-.5)));
  ROUGHNESS=.84; METALLIC=0.;
 }else if(abs(UV2.x-4.)<.4){
  float fold=sin(210.*p.y+3.*sin(19.*p.x+18.*p.z));
  ALBEDO=c*(.73+.41*patina+.12*fold+fine*.36*(grit-.5));
  ROUGHNESS=.67+.19*patina+.08*fold; METALLIC=0.;
 }else if(abs(UV2.x-5.)<.4){
  ALBEDO=c*(.78+.32*patina+.17*fine*grit);
  ROUGHNESS=.62; METALLIC=0.;
 }else{
  if(UV2.x>5.5){
   vec2 q=vec2(abs(fract(UV.x*4.+.5)-.5)*2.,UV.y);
   float seal=min(abs(q.x+abs(q.y-.52)*1.4-.38),q.x);
   float fork=abs(q.x-(.62-q.y)*(1.1+.12*float(order)))+step(.62,q.y);
   float line=min(seal,fork);
   float aa=min(.1,fwidth(line));
   c=mix(c,c*.12,1.-smoothstep(.05,.068+aa,line));
   c=mix(c,braid,.77*(1.-smoothstep(.012,.026+aa,line)));
  }
  float scratch=step(.968,hash(floor(vec3(p.x*24.,(p.y+p.x*.41)*487.,p.z*35.))));
  float oxide=1.-smoothstep(.09,.34,patina);
  ALBEDO=mix(c,vec3(.116,.054,.027),oxide*.47)*(.74+.46*patina+fine*(.32*(grit-.5)+.8*scratch));
  ROUGHNESS=.26+.23*patina+.28*oxide-.13*fine*scratch; METALLIC=.63-.43*oxide;
 }
 EMISSION=c*(.065+.32*rim);
 if(abs(UV2.x-2.)<.4) EMISSION=c*(1.6+.18*sin(TIME*3.));
}
"""

func strip() -> void:
	for m in _parts:
		if is_instance_valid(m): m.free()
	for m in _covered:
		if is_instance_valid(m): m.show()
	_parts.clear()
	_covered.clear()

func _exit_tree() -> void:
	strip()

func dress(hero: Node3D, id: int) -> void:
	strip()
	if not is_instance_valid(hero) or id < 0 or id >= PALETTES.size(): return
	if not hero.get("torso") or hero.folds.size()!=6 or hero.arms.size()!=2: return
	_order=id
	_steel=Color(PALETTES[id][0])
	_trim=Color(PALETTES[id][1])
	_dye=Color(PALETTES[id][2])
	_light=Color(PALETTES[id][3])
	if not _mat:
		_mat=ShaderMaterial.new()
		_mat.shader=Shader.new()
		_mat.shader.code=FINISH
	_mat.set_shader_parameter("braid",_trim)
	_mat.set_shader_parameter("order",id)
	# Swap only the base finish, leaving all joints and fury overlays intact.
	for pivot in [hero.torso,hero.helm]+hero.arms+hero.folds:
		for child in pivot.get_children():
			if child is MeshInstance3D and child.material_override==hero.finish and child.visible:
				_covered.append(child)
				child.hide()
	_begin()
	_chest()
	_mount(hero.torso)
	_begin()
	_crown()
	_mount(hero.helm)
	for i in 2:
		_begin()
		_shoulder(1-2*i)
		_mount(hero.arms[i])
	for i in 6:
		_begin()
		_mantle(i)
		_mount(hero.folds[i])

func _begin() -> void:
	_st=SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)

func _mount(pivot: Node3D) -> void:
	var m:=MeshInstance3D.new()
	_st.index()
	m.mesh=_st.commit()
	_st=null
	m.material_override=_mat
	# Complete shells, not the legacy additive OrderHarness coronet.
	m.name="ForgedVestment"
	pivot.add_child(m)
	_parts.append(m)

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color,kind:int=METAL,uv:Vector2=Vector2.ZERO,du:Vector2=Vector2.ZERO,dv:Vector2=Vector2.ZERO) -> void:
	var n:=(c-a).cross(b-a).normalized()
	if n.length_squared()<.5: return
	_st.set_color(col)
	_st.set_normal(n)
	_st.set_uv2(Vector2(kind,0))
	_st.set_uv(uv)
	_st.add_vertex(a)
	_st.set_uv(uv+du)
	_st.add_vertex(b)
	_st.set_uv(uv+dv)
	_st.add_vertex(c)

func _rod(a:Vector3,b:Vector3,r:float,q:float,col:Color,kind:int=METAL,n:int=6) -> void:
	var axis:=(b-a).normalized()
	var x:=axis.cross(Vector3.UP if absf(axis.y)<.9 else Vector3.RIGHT).normalized()
	var y:=axis.cross(x)
	var u:=x
	for i in range(1,n+1):
		var v:=x*cos(TAU*i/n)+y*sin(TAU*i/n)
		_tri(a+r*u,b+q*u,b+q*v,col,kind)
		_tri(a+r*u,b+q*v,a+r*v,col,kind)
		_tri(a,a+r*u,a+r*v,col,kind)
		_tri(b,b+q*v,b+q*u,col,kind)
		u=v

# Fluted oval courses. The centre point drops independently at the sternum.
func _course(at:Vector3,w:float,d:float,h:float,taper:float,drop:float,col:Color,kind:int=METAL) -> void:
	var prev:=Vector3.ZERO
	var top:=Vector3.ZERO
	for i in 21:
		var a:=TAU*i/20.
		var ray:=Vector3(w*sin(a),0,-d*cos(a))
		var p:=at+ray-Vector3.UP*drop*pow(maxf(cos(a),0.),4)
		var q:=at+ray*taper+Vector3.UP*h
		if i:
			_tri(prev,p,q,col,kind)
			_tri(prev,q,top,col,kind)
			_tri(top,q,at+Vector3.UP*h,col,kind)
			_tri(prev,at,p,col.darkened(.32),kind)
			_rod(prev,p,.0025,.0025,_trim.darkened(.25) if kind==METAL else col.lightened(.09),kind,4)
		prev=p
		top=q

func _jewel(p:Vector3,r:float) -> void:
	_rod(p+Vector3.BACK*r*.48,p,r*.76,r,_trim,METAL,8)
	_rod(p,p+Vector3.FORWARD*r*.16,r*.83,r*.72,BLACK,METAL,8)
	_rod(p+Vector3.FORWARD*r*.16,p+Vector3.FORWARD*r*.65,r*.55,0,_light,LIT)

func _chest() -> void:
	var heavy:=_order in [0,4]
	var robe:=_order in [3,5]
	_course(Vector3(0,-.02,0),.167,.136,.45,1.23,0,BLACK,HIDE)
	for i in 4:
		_course(Vector3(0,.028+.052*i,0),.19+.013*i,.158+.011*i,.077,.94,.035,_dye if robe else _steel,WOOL if robe else METAL)
	_course(Vector3(0,.24,0),.239,.195,.124,1.19 if heavy else 1.1,.094,_dye if robe else _steel,WOOL if robe else METAL)
	_course(Vector3(0,.364,0),.286 if heavy else .266,.234 if heavy else .217,.119,.56,.006,_steel.lightened(.06))
	for i in 3:
		_course(Vector3(0,.425+.031*i,0),.206-.026*i,.17-.011*i,.052,.92,.059-.017*i,_dye.darkened(.1*i),HIDE)
	for s in [-1,1]:
		for i in 3:
			var a:=Vector3(0,.162+i*.045,-.211-i*.014)
			var b:=Vector3(.138*s,.262+i*.051,-.192)
			var c:=Vector3(.238*s,.389+i*.015,-.092)
			_rod(a,b,.012,.018,_trim if i==2 else _steel.lightened(.13),METAL,4)
			_rod(b,c,.018,.003,_trim if i==2 else _steel.lightened(.13),METAL,4)
		_jewel(Vector3(.174*s,.412,-.153),.019)
	_jewel(Vector3(0,.291,-.241),.032)
	match _order:
		0: # Furnace grate
			for i in range(-3,4):
				var a:=Vector3(.026*i,.108+.014*absi(i),-.207)
				_rod(a,a+Vector3(0,.113,-.037),.001,.007,_steel.lightened(.16) if i%2 else BLACK,METAL,4)
		1: # Cross-body baldric, gold stitches
			for i in 15:
				var a:=Vector3(-.172+.024*i,.064+.026*i,-.244+.082*pow((i-7)/7.,2))
				_rod(a,a+Vector3(.025,.027,.0033*(i-7)),.028,.028,_dye,HIDE)
				_rod(a+Vector3.FORWARD*.026,a+Vector3.FORWARD*.034,.006,.004,_trim)
		2: # Quiver and fletched bolts
			var lip:=Vector3(-.31,.56,.31)
			var base:=Vector3(.21,-.03,.28)
			_rod(base,lip,.058,.092,Color("533429"),HIDE,12)
			for t in [.26,.78]:
				var seat:=base.lerp(lip,t)
				_rod(seat,Vector3(seat.x*.7,seat.y,.09),.041,.055,_steel)
				_rod(seat,base.lerp(lip,t+.034),.081+.034*t,.081+.034*t,_trim,METAL,12)
			_rod(lip,lip+Vector3(-.022,.026,0),.112,.11,_trim,METAL,12)
			for i in 7:
				var a:=lip+Vector3(.046*cos(i*2.4),0,.067*sin(i*2.4))
				var b:=a+Vector3(-.136-.019*i,.231+.035*sin(i),.026)
				_rod(a,b,.007,.006,_trim)
				_rod(a.lerp(b,.58),b,.009,.023,_light if i%2 else BONE,WOOL,4)
		3: # Brass-caged shoulder retorts and medicine belt
			for s in [-1,1]:
				for h in [.23,.49]:
					_rod(Vector3(.12*s,h,.086),Vector3(.259*s,h,.26),.042,.037,_steel)
				_vial(Vector3(.259*s,.19,.26),.086)
			for i in range(-2,3): _vial(Vector3(i*.067,.01,-.193+.012*i*i),.026)
		5:
			for i in 19:
				var t:=(i-9)/9.
				var a:=Vector3(.215*t,.123+.316*t*t,-.238+.12*pow(t,4))
				_rod(a-Vector3.UP*.022,a,.013,.025,_trim if i%3==0 else BONE)
				_rod(a,a+Vector3.UP*.022,.025,.013,_trim if i%3==0 else BONE)
			_rod(Vector3(0,.122,-.243),Vector3(0,-.078,-.241),.017,.009,_trim)
			_rod(Vector3(-.062,.053,-.245),Vector3(.062,.053,-.245),.011,.011,_trim)

func _vial(a:Vector3,r:float) -> void:
	var up:=Vector3.UP*r
	_rod(a,a+up*4,r,r,_steel,METAL,12)
	_rod(a+up*.48,a+up*3.5,r*1.02,r*1.02,_light,LIT,12)
	for j in 6:
		var p:=a+Vector3(cos(j*PI/3),0,sin(j*PI/3))*r
		_rod(p,p+up*4,.12*r,.12*r,_trim)
	for h in [.36,3.44]: _rod(a+up*h,a+up*(h+.22),r*1.13,r*1.13,_trim)
	_rod(a+up*4,a+up*4.5,r,.43*r,_trim)
	_rod(a+up*4.5,a+up*5.2,.42*r,.43*r,BLACK)

# Forged cross sections: height, radii, front dip, lateral drift, edge colour.
func _forge(rows:Array,side:int=0) -> void:
	var last:=PackedVector3Array()
	for j in rows.size():
		var row:Array=rows[j]
		var ring:=PackedVector3Array()
		for i in 33:
			var a:=TAU*i/32.
			var f:=maxf(cos(a),0.)
			var flute:=1.+.024*cos(8.*a)
			var pt:=Vector3(sin(a)*row[1]*flute+side*row[4],row[0]-row[3]*pow(f,5),-cos(a)*row[2]*flute)
			if side:
				pt.y-=side*sin(a)*row[1]*.28
			else:
				pt.z-=.022*pow(f,14)*minf(1.,row[2]*10.)
			ring.append(pt)
			if not i or not j: continue
			var uv:=Vector2((i-1)/32.,1.)
			var dx:=Vector2(1./32.,0)
			var dy:=Vector2.UP
			var kind:=ETCHED if j==3 else METAL
			_tri(last[i-1],last[i],pt,row[5],kind,uv,dx,dx+dy)
			_tri(last[i-1],pt,ring[i-1],row[5],kind,uv,dx+dy,dy)
			if j==2 and i%4==2:
				var n:=Vector3(sin(a),0,-cos(a))
				_rod(pt-n*.002,pt+n*.005,.006,.004,_trim)
		last=ring

func _shoulder(s:int) -> void:
	_rod(Vector3(0,-.345,0),Vector3.ZERO,.073,.094,Color("402926"),HIDE,12)
	for i in 3:
		_course(Vector3(.009*s,-.254+.057*i,0),.087+.011*i,.098+.012*i,.082,.89,.029,_steel)
	var w:float=[.153,.158 if s<0 else .121,.129,.125,.152,.131][_order]
	var at:=Vector3(.018*s,-.088,0)
	_forge([[-.093,w*.9,w,.037,.015,BLACK],[-.081,w,w*1.1,.037,.018,_trim],
		[-.07,w,w*1.11,.037,.018,_steel.lightened(.12)],[.021,w*.94,w*1.01,.022,.012,_steel],
		[.032,w*.96,w*1.02,.022,.012,_steel.lightened(.18)],[.083,w*.74,w*.81,.014,0,_steel],
		[.111,w*.42,w*.51,.008,-.014,_steel.lightened(.05)],[.122,0,0,0,-.021,_steel]],s)
	match _order:
		1:
			if s<0:
				for i in 6:
					var a:=at+Vector3(-.085,.147,.05*i-.12)
					_rod(a,a+Vector3(-.095,.128-.023*i,.168),.024,0,_dye.lightened(.035*i),WOOL,4)
		2,5:
			for i in 32:
				var ray:=Vector3(s*cos(i*.18-2.8),0,sin(i*.18-2.8))
				var a:=at+ray*.112+Vector3.UP*(.156+.027*sin(i*5.))
				var b:=a+ray*(.061+.022*cos(i*3.3))-Vector3.UP*(.17+.067*sin(i*4.1))
				_rod(a,b,.031,0,(BONE if _order==2 else _dye).darkened(.09*(i%4)),WOOL,5)
		3:
			for i in 3: _vial(at+Vector3(.122*s,-.016,(i-1)*.066),.023)
		4:
			for i in 5:
				var a:=at+Vector3(.064*s,.138,.048*i-.089)
				var b:=a+Vector3((.066+.009*i)*s,.041-.017*i,.042)
				var c:=b+Vector3(.052*s,.112-.024*i,.071)
				_rod(a,b,.032,.021,_trim,METAL,4)
				_rod(b,c,.022,0,_steel.lightened(.27),METAL,4)
				_rod(b+Vector3.FORWARD*.021,c,.004,0,_light,LIT,4)

func _tine(s:int,a:Vector3,b:Vector3,c:Vector3,r:float,tip:float) -> void:
	var mirror:=Vector3(s,1,1)
	var prev:=a*mirror
	for i in range(1,10):
		var t:=i/9.
		var pt:=a.lerp(b,t).lerp(b.lerp(c,t),t)*mirror
		var radius:=lerpf(r,tip,t)
		var ivory:=Color("76533a").lerp(BONE,clampf((pt.y-.18)*4.,.14,1.))
		_rod(prev,pt,lerpf(r,tip,t-1./9.)*1.05,radius,ivory,ANTLER,9)
		prev=pt

func _stag(s:int) -> void:
	var root:=Vector3(.096,.183,.009)
	var burr:=Vector3(.159,.254,.042)
	var fork:=Vector3(.216,.383,.079)
	_tine(s,root,Vector3(.155,.208,.015),burr,.038,.024)
	_tine(s,burr,Vector3(.168,.312,.082),fork,.025,.015)
	_tine(s,fork,Vector3(.248,.451,.061),Vector3(.184,.531+.014*s,-.012),.016,0)
	_tine(s,burr,Vector3(.121,.294,-.003),Vector3(.134,.394,-.077),.015,0)
	_tine(s,fork,Vector3(.27,.407,.124),Vector3(.273,.47,.137),.011,0)
	_tine(s,Vector3(.18,.32,.068),Vector3(.158,.365,.09),Vector3(.161,.46,.12),.011,0)
	var socket:=Vector3(.141*s,.222,.025)
	_rod(root*Vector3(s,1,1),socket,.046,.039,_steel, METAL,12)
	_rod(socket,socket+Vector3(.005*s,.007,.003),.041,.038,_trim,METAL,12)

func _crown() -> void:
	var edge:=_steel.lightened(.19)
	_forge([[-.032,.073,.081,0,0,BLACK],[.031,.093,.139,.049,0,_steel.darkened(.27)],
		[.041,.099,.148,.048,0,edge],[.109,.12,.162,.023,0,_steel],
		[.114,.122,.166,.023,0,edge],[.117,.112,.154,.024,0,BLACK],
		[.15,.114,.154,.037,0,BLACK],[.151,.131,.17,.037,0,BLACK],
		[.157,.132,.17,.037,0,_trim],[.178,.126,.157,.029,0,_steel],
		[.216,.107,.132,.012,0,_steel.lightened(.05)],[.253,.061,.085,0,0,_steel],
		[.274,0,0,0,0,edge]])
	_rod(Vector3(0,-.006,-.175),Vector3(0,.137,-.201),.002,.014,edge,METAL,4)
	_rod(Vector3(0,.137,-.201),Vector3(0,.216,-.16),.014,.008,edge,METAL,4)
	for s in [-1,1]:
		_rod(Vector3(.015*s,.102,-.179),Vector3(.074*s,.126,-.118),.003,.004,_light,LIT)
		_rod(Vector3(.074*s,.126,-.118),Vector3(.104*s,.14,-.068),.004,0,_light,LIT)
		var temple:=Vector3(.126*s,.151,0)
		_rod(temple,temple+Vector3.RIGHT*.009*s,.027,.019,_trim,METAL,10)
		_rod(temple+Vector3.RIGHT*.009*s,temple+Vector3.RIGHT*.016*s,.016,.01,_steel)
		for i in 3:
			var p:=Vector3(s*(.076+.018*i),.077+.006*i,-.126+.028*i)
			_rod(p,p+Vector3(-.012*s,-.048,.012),.004,.001,BLACK)
	match _order:
		0:
			for s in [-1,1]: _stag(s)
		1: # Curved fan of long quills
			for i in 13:
				var a:=Vector3(0,.237,0)
				var b:=Vector3(.019*sin(i),.428-.012*i,.033+.022*i)
				var c:=Vector3(.046*sin(i),.437-.024*i,.245+.019*i)
				_rod(a,b,.013,.038,_dye,WOOL,5)
				_rod(b,c,.039,0,_dye.lightened(.027*(i%4)),WOOL,5)
		2:
			for s in [-1,1]:
				for i in 4:
					var a:=Vector3(s*.108,.132+.019*i,.017)
					_rod(a,a+Vector3(s*(.062+.012*i),.055+.046*i,.19),.023,0,_trim,METAL,4)
		3:
			_course(Vector3(0,.202,0),.267,.258,.014,.93,.032,Color("382925"),HIDE)
			_course(Vector3(0,.216,0),.166,.173,.134,.67,0,_steel,HIDE)
			_course(Vector3(0,.238,0),.17,.177,.031,.94,0,_trim)
			for s in [-1,1]: _jewel(Vector3(.133*s,.137,-.096),.032)
		4:
			for s in [-1,1]:
				var a:=Vector3(.114*s,.18,.066)
				var b:=Vector3(.219*s,.321,.073)
				var c:=Vector3(.171*s,.317,.083)
				_rod(a,b,.036,.014,_trim,METAL,4)
				_rod(b,c,.014,.014,_steel,METAL,4)
				_rod(c,Vector3(.244*s,.484,.135),.021,0,_trim,METAL,4)
				_rod(c+Vector3.FORWARD*.019,Vector3(.244*s,.484,.135),.005,0,_light,LIT,4)
		5: # Pierced votive sun
			var center:=Vector3(0,.163,.184)
			for i in 48:
				var ray:=Vector3.RIGHT.rotated(Vector3.BACK,TAU*i/48.)
				var next:=ray.rotated(Vector3.BACK,TAU/48.)
				_rod(center+ray*.344,center+next*.344,.011,.011,_trim)
				_rod(center+ray*.307,center+next*.307,.005,.005,_light,LIT,4)
				if i%2==0: _rod(center+ray*.305,center+ray*(.439 if i%6==0 else .385),.016,0,_trim,METAL,4)

# Keep the original six .157 m hinges. Independent cuts, godets and hem lengths.
func _pleat(i:int,j:int) -> Vector3:
	var u:=(i-24)/24.
	var t:=j/6.
	var width:float=[.386,.255,.384,.355,.423,.401][_order]
	var x:=u*lerpf(.226,width,t)+(.245*t if _order==1 else 0.)
	var y:=0.
	if j==6:
		match _order:
			0: y=.119*absf(u)-.067+.024*sin(i*1.8)+(.092 if i in [7,19,36] else 0.)
			1: y=.27*(1.-absf(u))-.12
			2: y=.137*sin(i*2.3)+.18*absf(u)
			3: y=.244*absf(u)-.064
			4: y=.185*absf(sin(u*PI*2.))-.114
			5: y=-.234+.109*absf(u)
	var pleats:=.039*sin(u*17.+t*1.7)+.022*cos(u*8.)
	var yoke:=1.-smoothstep(.0,.43,t)
	return Vector3(x,y,pleats*(1.-.73*yoke)+.066*yoke*(1.-u*u)+.084*u*u*t)

func _mantle(j:int) -> void:
	for i in 48:
		if (_order==1 and j>=2 and i in [23,24]) or (_order==4 and j>=3 and i in [12,35]): continue
		var lap:=Vector3.UP*.022 if j else Vector3.ZERO
		var a:=_pleat(i,j)+lap
		var b:=_pleat(i+1,j)+lap
		var c:=_pleat(i+1,j+1)+Vector3.DOWN*.157
		var d:=_pleat(i,j+1)+Vector3.DOWN*.157
		var tint:=_dye if i not in [0,1,46,47] else _steel
		var uv:=Vector2(i/48.,j/6.)
		var dx:=Vector2(1./48.,0)
		var dy:=Vector2(0,1./6.)
		_tri(a,b,c,tint,BANNER,uv,dx,dx+dy)
		_tri(a,c,d,tint,BANNER,uv,dx+dy,dy)

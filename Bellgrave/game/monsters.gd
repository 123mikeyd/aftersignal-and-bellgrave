extends Node3D

# The six reliquaries. Author in a common two-unit space, then scale the rig,
# never the gameplay node. Each pivot owns a single vertex-painted surface.
var kind := 0
const HEIGHT = [1.9, 1.3, 2.0, 3.8, 4.0, 5.0]
const IRON = Color("484750bc")
const EDGE = Color("999797cb")
const GOLD = Color("ba8849cf")
const BRASS = Color("795236bf")
const BLACK = Color("17131c33")
const WOOL = Color("30253222")
const RED = Color("74202a20")
const GORE = Color("ac382f30")
const IVORY = Color("dcc39a32")
const BONE = Color("a58c7032")
const EYE = Color("ff2f0cff")
const ZERO = Vector3.ZERO
const UP = Vector3.UP
const F = Vector3.FORWARD
const X = Vector3.RIGHT
static var library := {}
static var finish: ShaderMaterial
static var grave_finish: ShaderMaterial
var rig := {}
var origin := {}
var base: Node3D
var part: MeshInstance3D
var surface: SurfaceTool
var recipe: Array

func _ready() -> void:
	base = Node3D.new()
	add_child(base)
	base.scale = Vector3.ONE * HEIGHT[kind] / 2.0
	if library.has(kind):
		for r in library[kind]:
			_pivot(r[0],r[1],r[2])
			part.mesh = r[3]
	else:
		if not finish:
			finish = ShaderMaterial.new()
			finish.shader = Shader.new()
			finish.shader.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 point;
void vertex(){point=VERTEX;}
void fragment(){
 vec3 n=normalize(NORMAL);
 if(!FRONT_FACING) n=-n;
 NORMAL=n;
 float metal=step(.57,COLOR.a)*(1.-step(.95,COLOR.a));
 float grain=fract(sin(dot(floor(point*310.),vec3(13.51,57.73,41.23)))*4189.);
 float rim=pow(1.-max(0.,dot(n,VIEW)),3.);
 ALBEDO=COLOR.rgb*(.77+.34*grain);
 METALLIC=.57*metal;
 ROUGHNESS=.81-.42*metal+.14*grain;
 EMISSION=COLOR.rgb*(.05+rim*(.16+.24*metal)+step(.95,COLOR.a)*4.);
}
"""
		if kind < 3 and not grave_finish: _grave_material()
		if kind == 1: _hound()
		elif kind < 3: _levy()
		else: _upright()
		_flush()
		library[kind] = recipe
	animate("idle",0,0)

func _pivot(id:String, parent:String, at:Vector3) -> void:
	part = MeshInstance3D.new()
	part.name = id
	rig[id] = part
	origin[id] = at
	if parent.is_empty(): base.add_child(part)
	else: rig[parent].add_child(part)
	part.position = at - origin.get(parent,ZERO)

func _flush() -> void:
	if surface:
		part.mesh = surface.commit()
		recipe.back().append(part.mesh)
		surface = null

func _begin(id:String, parent:String, at:Vector3) -> void:
	_flush()
	_pivot(id,parent,at)
	recipe.append([id,parent,at])
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(finish)

# Separate patina so the inherited casts retain their own finishes.
func _grave_joint(id:String,parent:String,at:Vector3) -> void:
	_begin(id,parent,at)
	surface.set_material(grave_finish)

func _grave_material() -> void:
	grave_finish = ShaderMaterial.new()
	grave_finish.shader = Shader.new()
	grave_finish.shader.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
float hash(vec3 p){
 p=fract(p*.1031); p+=dot(p,p.yzx+33.33); return fract((p.x+p.y)*p.z);
}
float stain(vec3 p){
 vec3 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
 vec3 x=vec3(1,0,0),y=x.zxy,z=x.yzx;
 return mix(mix(mix(hash(i),hash(i+x),f.x),mix(hash(i+y),hash(i+x+y),f.x),f.y),
 mix(mix(hash(i+z),hash(i+x+z),f.x),mix(hash(i+y+z),hash(i+x+y+z),f.x),f.y),f.z);
}
void vertex(){local=VERTEX;}
void fragment(){
 vec3 n=normalize(NORMAL)*(FRONT_FACING?1.:-1.); NORMAL=n;
 float glow=step(.95,COLOR.a),iron=step(.57,COLOR.a)-glow;
 float rust=stain(local*15.)*.65+stain(local*63.)*.35;
 float grain=hash(floor(local*192.));
 vec3 dye=pow(COLOR.rgb,vec3(1.74));
 float pits=smoothstep(.52,.74,rust);
 dye=mix(dye,vec3(.115,.039,.018),iron*pits*.84);
 ALBEDO=dye*(.67+.52*rust+.27*grain)*(1.-.65*pits);
 METALLIC=.64*iron*(1.-pits);
 ROUGHNESS=.88-iron*.51+.19*pits+.1*grain;
 EMISSION=dye*(.035+.25*pow(1.-clamp(dot(n,VIEW),0.,1.),3.))+glow*vec3(5.,.39,.024);
}
"""

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color) -> void:
	var normal := (c-a).cross(b-a).normalized()
	if normal == ZERO: return
	var off:Vector3 = origin[part.name]
	var shade := .88 + .11*normal.y + .06*sin(a.x*92+a.y*34+a.z*67)
	surface.set_color(Color(col.r*shade,col.g*shade,col.b*shade,col.a))
	surface.set_normal(normal)
	surface.add_vertex(a-off)
	surface.add_vertex(b-off)
	surface.add_vertex(c-off)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color) -> void:
	_tri(a,b,c,col)
	_tri(a,c,d,col)

# Rows: height, lateral/depth radii, optional forward displacement.
func _lathe(center:Vector3,rows:Array,col:Color,n:=12,fold:=0.0) -> void:
	var last := PackedVector3Array()
	for row in rows:
		var ring := PackedVector3Array()
		for j in n:
			var u := TAU*j/n
			var r := 1.0-fold*(j%2)
			ring.append(center+Vector3(sin(u)*row[1]*r,row[0],-cos(u)*row[2]*r-(row[3] if row.size()>3 else 0.0)))
		if last.size():
			for j in n: _quad(last[j-1],last[j],ring[j],ring[j-1],col)
		last=ring

func _oval(c:Vector3,w:float,h:float,d:float,col:Color,n:=9) -> void:
	_lathe(c,[[-h,0,0],[-h*.62,w*.78,d*.78],[0,w,d],[h*.68,w*.74,d*.74],[h,0,0]],col,n)

func _rod(a:Vector3,b:Vector3,w:float,v:float,col:Color,n:=7) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(UP if absf(axis.y)<.9 else X).normalized()
	var side := axis.cross(u)
	var last := u
	for j in range(1,n+1):
		var angle := TAU*j/n
		var k := u*cos(angle)+side*sin(angle)
		_quad(a+last*w,b+last*v,b+k*v,a+k*w,col)
		last=k

func _line(points:Array,width:float,col:Color,tip:=false,n:=6) -> void:
	for j in range(1,points.size()):
		var k := float(j)/(points.size()-1)
		_rod(points[j-1],points[j],width*(1.-(k-1./(points.size()-1)) if tip else 1.),width*(1.-k if tip else 1.),col,n)

func _loop(c:Vector3,u:Vector3,v:Vector3,w:float,col:Color,n:=16) -> void:
	var a := c+u
	for j in range(1,n+1):
		var b := c+u*cos(TAU*j/n)+v*sin(TAU*j/n)
		_rod(a,b,w,w,col,5)
		a=b

func _chain(a:Vector3,b:Vector3,sag:float,count:int) -> void:
	for j in count:
		var f := (j+.5)/count
		var axis := (b-a)-UP*4*sag*(1-2*f)
		var side := axis.normalized().cross(F).rotated(axis.normalized(),1.15*(j%2))
		_loop(a.lerp(b,f)-UP*4*sag*f*(1-f),axis*.73/count,side*.026,.009,EDGE if j%3 else BRASS,8)

# Ridged, double edged planes: feathers, lances and sabre.
func _blade(a:Vector3,b:Vector3,span:Vector3,col:Color) -> void:
	var m := a.lerp(b,.32)
	var keel := span.cross(b-a).normalized()*span.length()*.33
	for side:int in [-1,1]:
		var ridge := m+keel*side
		for s:int in [-1,1]:
			var edge := m+span*s
			_tri(a,edge,ridge,col)
			_tri(ridge,edge,b,col if s==1 else col.darkened(.27))

# Tattered continuous panels: warp ridges, scalloped edges and abraded hems.
func _shroud(c:Vector3,w:float,d:float,length:float,cloth:Color,cape:=false) -> void:
	var prev := PackedVector3Array()
	for j in 41:
		var u := j/40.
		var a := (u-.5)*2.65+PI if cape else TAU*u
		var radial := Vector3(sin(a),0,-cos(a))
		var row := PackedVector3Array()
		var drop := length*(.84+.13*sin(a*5.)+.076*cos(a*17.)+.082*sin(a*29.))
		for f:float in [0.,.3,.66,.94,1.]:
			var fold := .019*sin(a*11.+f*1.6)+.009*cos(a*17.-f*3.)
			var v := radial*Vector3(w,d,d)*(1.+f*.52)+radial*fold
			if cape: v.z+=.34*f
			row.append(c+v-UP*drop*f+X*.034*sin(a*3.+f))
		if j:
			for k in 4:
				var dye := cloth.darkened(.11*(j%3)+.065*k)
				if k==3 and j%4==0: continue
				_quad(prev[k],row[k],row[k+1],prev[k+1],dye)
				if k==3 and j%3: _rod(prev[k],row[k],.003,.002,BRASS,4)
			if j%4==1: _tri(row[3],prev[4],prev[4]-UP*.095,cloth.darkened(.35))
		prev=row

func _levy() -> void:
	var archer := kind==2
	_grave_joint("body","",UP*.96)
	_lathe(ZERO,[[.83,.14,.11],[1.06,.109,.091],[1.24,.14,.095],[1.412,.201,.124],[1.51,.193,.12],[1.57,.078,.076]],BLACK)
	_rod(UP*1.49,UP*1.75+F*.084,.087,.055,BONE)
	for i in 10:
		var v := UP*(1.045+i*.053)-F*.097
		_oval(v,.048,.036,.043,BONE)
	for s:int in [-1,1]:
		var side := X*s
		_line([UP*1.455+F*.154,UP*1.504+side*.115+F*.108,UP*1.49+side*.258],.025,BONE)
		for i in 8:
			var y := 1.506-.044*i
			var w := .226-.004*(i-2)*(i-2)
			var rib := [Vector3(0,y,.113),Vector3(w*s*.78,y-.034,.101),Vector3(w*s,y-.077,0),Vector3(w*s*.72,y-.093,-.101),Vector3(w*s*.36,y-.07,-.142),Vector3(.01*s,y-.042,-.148)]
			if (s<0 and i in [4,5]) or i>5:rib.resize(4)
			_line(rib,.017,BONE if i%3 else IVORY)
		if archer:
			for i in 5:
				var v := UP*(1.146+.074*i)
				var a := v+side*.042+F*.173
				var b := v+side*.219+UP*.088
				_quad(a,b,b+UP*.11,a+UP*.089,Color('32424634'))
				_rod(a,b,.009,.007,BRASS)
				_oval(a+UP*.029,.009,.009,.009,GOLD)
	_rod(UP*1.193+F*.149,UP*1.484+F*.15,.012,.034,IVORY)
	_shroud(UP*1.011,.183,.179,.6 if archer else .398,WOOL if archer else RED)
	_lathe(ZERO,[[.934,.206,.207],[.952,.214,.216],[1.022,.192,.199],[1.043,.172,.177]],Color('54322244'))
	_loop(UP*.983+F*.218,X*.058,UP*.046,.009,BRASS)
	_chain(Vector3(.16,1.02,-.132),Vector3(-.067,.99,-.211),.113,9)
	var scarf := Color('2833382a') if archer else RED
	for j in 4:
		var p := UP*(1.49+.037*j)
		_lathe(p,[[-.034,.307-j*.038,.18],[.024,.264-j*.036,.204],[.06,.174,.122]],scarf.darkened(j*.09),27,.119)
		_line([p-X*.236,p-X*.113+F*.154-UP*.049,p+X*.046+F*.195-UP*.04,p+X*.21+F*.084],.022,scarf)
	if archer:
		var q := Vector3(-.315,1.596,.211)
		_rod(Vector3(.092,.946,.194),q,.079,.105,BRASS)
		for i in 6:
			var v := q+Vector3(.024*i-.07,.194+.064*sin(i*2.),.046*cos(i*2.))
			_rod(v,v+X*.21-UP*.36,.007,.007,BONE)
			_blade(v,v+X*.084-UP*.138,X*.026,RED)
	_grave_joint('mantle','body',UP*1.535)
	_shroud(UP*1.535,.256,.161,1.28 if archer else .91,scarf,true)
	_death_mask()
	for s:int in [-1,1]:
		_leg(s,false)
		_levy_arm(s)

func _death_mask() -> void:
	var c := Vector3(0,1.77,-.147)
	_grave_joint('head','body',c-UP*.168-F*.06)
	_lathe(c,[[-.113,.059,.05,.058],[-.052,.089,.087,.039],[.014,.114,.124],[.102,.114,.14],[.153,.071,.088],[.177,0,0]],BONE,16)
	_oval(c+F*.121-UP*.082,.069,.044,.027,BLACK)
	for s:int in [-1,1]:
		var x := X*s
		var eye := c+x*.05+F*.119
		_oval(eye,.052,.046,.028,BLACK)
		_oval(eye+F*.027-UP*.004,.012,.008,.006,EYE)
		_line([c+UP*.015+F*.15,eye+x*.023+UP*.045+F*.021,c+x*.112+UP*.021+F*.052],.018,IVORY)
		_line([eye+UP*.023+x*.049,eye-UP*.035+x*.042,eye-UP*.056-x*.016+F*.018],.016,BONE)
		_line([c+x*.092,c+x*.077-UP*.102+F*.055,c+x*.047-UP*.138+F*.136,c-UP*.139+F*.147],.016,BONE)
		for i in 5:
			var v := c+x*(.006+i*.012)+F*(.152-i*i*.0013)-UP*.061
			_rod(v,v-UP*(.024+.007*sin(i*4.+s)),.007,.005,IVORY)
			if i!=3: _rod(v-UP*.068,v-UP*.047,.006,.004,BONE)
	_tri(c+F*.153,c+F*.157-UP*.055-X*.018,c+F*.157-UP*.055+X*.018,BLACK)
	if kind==0:
		_lathe(c,[[.043,.19,.197],[.054,.19,.197],[.079,.137,.147],[.139,.117,.131],[.185,.067,.082],[.204,0,0]],IRON,24)
		_loop(c+UP*.048,X*.19,F*.197,.006,EDGE,26)
		for i in 14:
			var v := F.rotated(UP,i*TAU/14.)
			_oval(c+UP*.089+v*.14,.009,.009,.009,BRASS)
		_blade(c+UP*.126+F*.137,c-UP*.048+F*.177,X*.017,IRON)
	else:
		_lathe(c,[[-.196,.182,.152,-.084],[-.036,.147,.182,-.086],[.095,.157,.225,-.05],[.167,.122,.198,-.059],[.211,.082,.127,-.063],[.246,0,0,-.146]],WOOL,24,.053)
		for s:int in [-1,1]:
			var x := X*s
			var seam := [c+F*.222+UP*.093,c+F*.165+x*.104+UP*.072,c+F*.112+x*.133-UP*.06,c+F*.15+x*.106-UP*.211]
			var back := [c+UP*.211,c+x*.115+UP*.126,c+x*.146,c+x*.18-UP*.204]
			for j in 3:_quad(seam[j],back[j],back[j+1],seam[j+1],WOOL)
			_line(seam,.007,BRASS)

func _upright() -> void:
	var bull := kind==3
	var holy := kind>=4
	var width := .34 if bull else (.18 if kind==4 else .23)
	_begin("body","",UP*.96)
	_lathe(ZERO,[[.82,.16,.12],[1.02,.15,.115],[1.17,width*.68,.13],[1.39,width,.16],[1.52,width,.14],[1.58,.08,.085]],BLACK if kind==0 else WOOL)
	_rod(UP*1.46,UP*1.8,.1,.064,BONE if kind==0 else BLACK)
	if kind==0:
		for i in 7:
			var y := 1.49-i*.048
			var w := .218-.0027*(i-2)*(i-2)
			for s:int in [-1,1]:
				_line([Vector3(0,y,.12),Vector3(w*s,y-.04,0),Vector3(w*.72*s,y-.082,-.123),Vector3(.012*s,y-.04,-.171)],.018,BONE)
		_rod(Vector3(0,1.21,-.165),Vector3(0,1.51,-.165),.022,.038,IVORY)
	else:
		for j in 4:
			var w := width*(.78+j*.093)
			_lathe(UP*(1.09+j*.088),[[0,w*.72,.142],[.06,w,.18],[.122,w*.9,.16]],IRON if kind!=2 else RED)
			for s:int in [-1,1]:
				_line([Vector3(0,1.1+j*.088,-.15),Vector3(s*w*.56,1.15+j*.088,-.16),Vector3(s*w,1.18+j*.088,0)],.011,GOLD if holy else EDGE)
	# Pleated coat with individually torn gores.
	var hem := [.61,0,.35,.48,.028,.035][kind] as float
	var flare := .36 if holy or bull else .253
	for i in 24:
		var a := TAU*i/24
		var b := TAU*(i+1)/24
		var u := Vector3(sin(a),0,-cos(a))
		var v := Vector3(sin(b),0,-cos(b))
		var drop := hem+.115*(1+sin(i*13.77))+.18*maxf(-u.z,0) if not holy else hem+.03*(1+sin(i*2.))
		var l := u*flare+UP*drop
		var r := v*flare*.94+UP*(drop+.056)
		var dye := RED if (i<2 or i>=22 or kind==0) else (BLACK if i%2 else WOOL)
		_quad(UP*1.02+u*.184,UP*1.02+v*.184,r,l,dye)
		_tri(l,r,l.lerp(r,.4)-UP*(.04 if holy else .117),dye)
		if i%3==0: _rod(UP*1.02+u*.185,l,.008,.003,BRASS)
	_lathe(ZERO,[[.928,.204,.197],[.944,.21,.2],[1.026,.192,.185],[1.04,.18,.17]],BRASS)
	_loop(Vector3(0,.98,-.2),X*.055,UP*.058,.012,GOLD)
	_blade(Vector3(0,1.07,-.211),Vector3(0,.74,-.25),X*.024,GOLD)
	for i in 3:
		_oval(UP*(1.515+i*.039),width*1.17-i*.023,.088,.202,RED if kind<4 else BLACK)
	for s:int in [-1,1]:
		if bull: _chain(Vector3(s*.33,1.54,-.16),Vector3(-s*.15,1.01,-.196),.092,13)
		elif kind!=0: _chain(Vector3(s*width,1.53,-.125),Vector3(0,1.43,-.21),.046,7)
		if kind==2:
			for j in 3:
				var v := Vector3(.23+j*.039,1.755-j*.025,.235)
				_rod(Vector3(-.12,.97,.192),v,.008,.008,BONE)
				_blade(v-UP*.115,v+UP*.052,X*.021,RED)
		if kind==0 or kind==2:
			for i in 4:
				var a := Vector3(s*.056*i,1.54,.09)
				var b := Vector3(s*(.11+i*.071),.46+.13*sin(i*4+s),.382+.04*i)
				_quad(a,a+X*s*.085,b+X*s*.087,b,RED if kind==0 else BLACK)
				_tri(b,b+X*s*.087,b-UP*.175,RED if kind==0 else BLACK)
	if kind==5:
		# Censer pendulum and rosette suspended below the bell lip.
		_rod(Vector3(0,1.57,-.317),Vector3(0,1.302,-.287),.019,.028,GOLD)
		_oval(Vector3(0,1.275,-.279),.072,.098,.066,BRASS)
		_loop(Vector3(0,1.268,-.328),X*.047,UP*.061,.009,GOLD)
		_blade(Vector3(0,1.336,-.35),Vector3(0,1.207,-.35),X*.022,EYE)
	if holy:
		for s:int in [-1,1]:
			for i in 6:
				var y := .887-.112*i
				var a := Vector3(0,y,-.226-i*.019)
				var b := a+X*s*(.061+.009*i)+UP*.069
				_line([a-UP*.062,b,a],.005,GOLD, false,4)
				_rod(b,b+X*s*.089+UP*.019,.012,0,BRASS)
			for i in 6:
				var a := UP*1.58+X*s*(width*.75)-F*.03
				var b := a+X*s*(.089+.045*i)+UP*(.23-i*.055)-F*.121
				_blade(a-UP*.166,b,X*s*.049+UP*.044,BRASS if i%2 else GOLD)
	_head()
	for s:int in [-1,1]:
		_leg(s,bull)
		for j in (3 if kind==5 else 1): _arm(s,j,width)
		if kind==4: _wing(s)

func _leg(s:int,bull:bool) -> void:
	var w := .113 if bull else .074
	var hip := Vector3(.113*s,.93,0)
	var knee := Vector3((.238 if bull else .156)*s,.495,-.084+s*.043)
	var ankle := Vector3((.289 if bull else .186)*s,.105,s*.068)
	_begin("leg"+str(s),"body",hip)
	if kind<3:surface.set_material(grave_finish)
	_rod(hip,knee,w*(.72 if kind==0 else 1.32),w*.62,BONE if kind==0 else BLACK)
	if kind<4: _begin("shin"+str(s),"leg"+str(s),knee)
	if kind<3:surface.set_material(grave_finish)
	_rod(knee,ankle,w,w*.57,IRON)
	_oval(knee,w*1.18,w*1.34,w*1.18,IRON)
	_blade(knee+UP*.088+F*w,knee-UP*.255+F*w,X*w*.74,EDGE)
	for f in [.18,.8,.91]:
		var c := knee.lerp(ankle,f)
		_rod(c,c+UP*.027,w*(1.08-.43*f),w*(1.09-.43*f),BRASS)
	if kind<3: _grave_joint('foot'+str(s),'shin'+str(s),ankle)
	_lathe(ankle,[[-.105,0,0],[-.105,w*1.15,.15,.052],[-.058,w*1.16,.164,.06],[.033,w*.74,.092],[.048,0,0]],IRON)
	for i in 3: _oval(ankle+F*(.073+i*.041)-UP*(.018+i*.013),w*1.1,.047,.059,IRON if i!=2 else BRASS)

func _levy_arm(s:int) -> void:
	var id := str(s)
	var x := X*s
	var a := x*.242+UP*1.483
	var b := a+x*.072-UP*.35
	var c := b-UP*.328+F*.112
	_grave_joint('arm'+id,'body',a)
	_rod(a,b,.046,.028,BONE)
	_oval(b,.044,.052,.046,BONE)
	if s<0 or kind==2:
		for i in 3:
			var v := a+x*.012*i-UP*.052*i
			var r := .133-i*.014
			_lathe(v,[[-.054,r,r],[.01,r*.92,r],[.079,r*.66,r*.73],[.101,0,0]],IRON)
			_loop(v-UP*.054,X*r,F*r,.006,BRASS)
			for j in 5:_oval(v+F.rotated(UP,(j-2)*.59)*r-UP*.03,.008,.008,.008,EDGE)
	else:
		_oval(a,.077,.08,.067,BONE)
		for i in 5:_rod(a-UP*.018*i,a-UP*(.017*i+.017),.075,.074,RED.darkened(.07*i))
	_grave_joint('wrist'+id,'arm'+id,b)
	for j:int in [-1,1]:_rod(b+x*.022*j,c+x*.017*j,.021,.014,BONE)
	_rod(b.lerp(c,.26),b.lerp(c,.9),.06,.036,IRON)
	for f:float in [.26,.34,.78,.89]:
		var v := b.lerp(c,f)
		_rod(v,v+(c-b)*.046,.075-f*.037,.074-f*.037,BRASS)
	_grave_joint('hand'+id,'wrist'+id,c)
	_oval(c,.046,.063,.049,BONE)
	for i in 4:
		var v := c+UP*(i-1.5)*.024
		_line([v+x*.034,v+x*.03+F*.054,v-x*.026+F*.054,v-x*.038+F*.024],.011,IVORY)
	if s<0:return
	if kind==2:
		for q:int in [-1,1]:
			var up := UP*q
			var tip := c+up*.733-F*.161
			var last := c
			for j in range(1,17):
				var f := j/16.
				var v := c+up*.733*f-F*(.161*f-.062*sin(TAU*f))
				_rod(last,v,.027-.014*f,.026-.014*f,BRASS if j%5 else GOLD)
				_rod(last+F*.018,v+F*.018,.008,.008,BONE)
				last=v
			_blade(tip-up*.132,tip+up*.068+F*.041,F*.018,IVORY)
		for q:int in [-1,1]:
			_grave_joint('cord'+str(q),'hand1',c+UP*q*.733-F*.161)
			_rod(origin[part.name],origin[part.name]+F,.003,.003,BONE)
		_grave_joint('shaft','hand1',c)
		_rod(c,c+F*.793,.008,.006,BONE)
		_blade(c+F*.748,c+F*.869,UP*.026,EDGE)
		_blade(c,c+F*.161,UP*.025,RED)
	else:
		var h := c+UP*.145
		_rod(c-UP*.185,h,.024,.023,BLACK)
		_oval(c-UP*.19,.044,.048,.035,BRASS)
		_line([h-X*.202+UP*.036,h-X*.102,h+X*.102,h+X*.202+UP*.036],.019,BRASS)
		for q:int in [-1,1]:
			var u := X*q
			var last := h
			var edge := h+u*.055
			for j in range(1,21):
				var v := h+UP*.055*j
				var e := v+u*(.055-.0012*j-.009*int(j%7==2 and q>0))*minf(1.,(20-j)*.38)
				for z:int in [-1,1]:
					_quad(last+F*z*.012,edge,e,v+F*z*.012,IRON if q<0 else EDGE)
					_quad(edge,last.lerp(edge,.78)+F*z*.004,v.lerp(e,.78)+F*z*.004,e,IVORY)
				last=v
				edge=e

func _head() -> void:
	var c := Vector3(0,1.762,-.078)
	_begin("head","body",c-UP*.17)
	if kind==5:
		_lathe(c,[[-.232,.315,.31],[-.2,.334,.33],[-.17,.282,.28],[-.11,.221,.22],[.105,.162,.16],[.179,.095,.095],[.185,0,0]],BRASS,32)
		for row in [[-.214,.333],[-.178,.3],[-.133,.25],[.099,.168],[.13,.15]]:
			_loop(c+UP*row[0],X*row[1],F*row[1],.012,GOLD,28)
		for i in 14:
			var u := X*sin(i*TAU/14)+F*cos(i*TAU/14)
			_line([c+u*.247-UP*.137,c+u*.204,c+u*.152+UP*.124],.011,GOLD)
			var v := u.rotated(UP,.218)
			_blade(c+v*.175+UP*.105,c+v*.225-UP*.085,v.cross(UP)*.032,BLACK)
			_oval(c+v*.211,.013,.029,.013,EYE,6)
		_loop(c+UP*.172,X*.069,UP*.066,.02,GOLD)
		_loop(c-UP*.2-F*.31,X*.535,UP*.385,.019,GOLD,40)
		for i in 27:
			var u := X*cos(i*TAU/27)*.535+UP*sin(i*TAU/27)*.385
			_blade(c-UP*.2-F*.31+u*.93,c-UP*.2-F*.31+u*1.14,u.cross(F)*.037,GOLD)
		return
	if kind==3:
		c+=F*.143-UP*.09
		_oval(c,.201,.19,.203,IRON,14)
		_oval(c+F*.168-UP*.087,.133,.101,.121,BLACK)
		_loop(c+F*.286-UP*.146,X*.063,UP*.068,.014,GOLD)
		for s:int in [-1,1]:
			var x := X*s
			_line([c+x*.125,c+x*.31+UP*.052,c+x*.448+UP*.178+F*.072,c+x*.41+UP*.335+F*.195],.093,IVORY,true,10)
			_rod(c+x*.19,c+x*.246+UP*.027,.089,.082,GOLD)
			_oval(c+x*.082+F*.189,.045,.016,.017,EYE)
			_blade(c+F*.232,c+x*.226+UP*.112+F*.092,UP*.043,EDGE)
			_oval(c+x*.064+F*.268-UP*.079,.032,.02,.021,IRON)
		_blade(c+UP*.203+F*.078,c+F*.278-UP*.103,X*.065,BRASS)
		return
	if kind==0:
		_oval(c+UP*.043,.133,.154,.146,BONE,14)
		_oval(c-UP*.082+F*.068,.084,.065,.068,BONE)
		_oval(c-UP*.081+F*.127,.071,.032,.022,BLACK)
		for j in 8:
			_rod(c+Vector3((j-3.5)*.015,-.056,-.149),c+Vector3((j-3.5)*.015,-.092,-.15),.009,.005,IVORY,5)
		_lathe(c,[[.084,.168,.182],[.109,.16,.174],[.192,.106,.12],[.238,0,0]],IRON)
		_loop(c+UP*.083,X*.172,F*.186,.011,BRASS)
	else:
		_lathe(c,[[-.216,.211,.186],[-.065,.167,.184],[.112,.145,.164],[.226,.042,.075,-.047],[.24,0,0,-.063]],BLACK,20,.087)
		_lathe(c+F*.112,[[-.145,0,0,.065],[-.041,.094,.068],[.077,.115,.082],[.115,0,0]],IVORY)
		if kind==4:
			_loop(c-F*.075,X*.255,UP*.222,.012,BRASS,30)
			for i in 15:
				var u := X*sin(i*TAU/15)+UP*cos(i*TAU/15)
				_rod(c-F*.075+u*.23,c-F*.075+u*.269-UP*.04,.022,0,GOLD)
		else: _blade(c+UP*.098+F*.184,c-UP*.134+F*.267,X*.031,BRASS)
	for s:int in [-1,1]:
		var eye := c+X*s*.052+F*(.14 if kind==0 else .182)+UP*.009
		_oval(eye,.047,.04 if kind==0 else .018,.023,BLACK)
		_oval(eye+F*.023,.013,.012,.01,EYE)
		_rod(eye-X*s*.045+UP*.016+F*.017,eye+X*s*.052+UP*.055,.012,.023,IVORY)
		if kind==4:
			for j in 4:
				var v := c+X*s*(.081+j*.016)+F*.136
				_line([v,v-UP*.17+X*s*.048,v-UP*(.28+j*.068)+X*s*.14],.018,BONE,true)
	if kind==0: _blade(c+F*.172+UP*.014,c+F*.172-UP*.058,X*.022,BLACK)

func _arm(s:int,j:int,width:float) -> void:
	var side := X*s
	var a := side*(width+.026)+UP*(1.476-j*.154)
	var b := a+side*.086-UP*.323
	var c := b-UP*.29+F*.138
	var w := .111 if kind==3 else (.041 if kind==0 else .064)
	var id := str(s)+str(j)
	if kind==5:
		b=a+side*.342+UP*(.118-.17*j)
		c=b+side*(.155+j*.053)+UP*(.237-.212*j)+F*.193
	if kind==4: c+=side*.172
	if kind==2:
		b=a+side*.027+F*.278-UP*.072
		c=b-side*.098+F*.344
		if s==-1:
			b=a-side*.21-UP*.081+F*.218
			c=b+side*.349+F*.107
	_begin("arm"+id,"body",a)
	_rod(a,b,w*1.22,w*.8,BONE if kind==0 or kind==5 else WOOL)
	_oval(b,w,w,w,BRASS)
	if kind==3 or (kind==0 and s==-1) or kind==2:
		var r := w*1.54+.049
		for i in 3:
			var p := a-UP*i*.051+side*.017*i
			_lathe(p,[[-.04,r,r],[-.02,r*1.025,r*1.025],[.07,r*.83,r*.85],[r*.75,0,0]],IRON)
			_loop(p-UP*.04,X*r,F*r,.01,BRASS)
		if kind==3:
			for i in 4:
				var u := side*(.079+i*.049)+UP*(.236-i*.043)+F*.055
				_rod(a+u*.35,a+u*1.46,.059,0,EDGE)
	_begin("wrist"+id,"arm"+id,b)
	_rod(b,c,w*.91,w*.56,BONE if kind!=3 else BLACK)
	_rod(b.lerp(c,.16),b.lerp(c,.86),w*1.21,w*.8,IRON)
	for f in [.17,.24,.74,.84]:
		var p:Vector3 = b.lerp(c,f)
		_rod(p,p+(c-b)*.055,w*(1.43-.56*f),w*(1.4-.56*f),GOLD if kind>=4 else BRASS)
	_oval(c,w*1.01,w*1.21,w,IRON if kind==3 else BONE)
	var fingers := (c-b).normalized()
	for i in 4:
		var p := c+F*(i-1.5)*w*.415
		var length := .134 if kind>=4 else .069
		_line([p,p+fingers*length-side*.018,p+fingers*length*1.32-side*.058],w*.269,IVORY,true)
	if s==1 and (kind==0 or kind==3):
		var axis := (F+side*.56-UP*.42).normalized()
		var guard := axis.cross(side).normalized().rotated(axis,.72)
		var h := c+axis*.166
		_rod(c-axis*.235,h,.024,.028,BRASS)
		_oval(c-axis*.235,.039,.042,.04,GOLD)
		_line([h+guard*.18+axis*.069,h+guard*.086,h-guard*.086,h-guard*.18+axis*.069],.023,GOLD)
		if kind==0:
			_blade(h-axis*.085,h+axis*1.065,guard*.069,EDGE)
			_rod(h,h+axis*.65,.014,.005,IRON)
		else:
			_rod(h,h+axis*.894,.041,.037,IRON)
			var m := h+axis*.698
			for signum:int in [-1,1]:
				var u := guard*signum
				_blade(m-u*.07,m+u*.256,axis*.165,IRON)
				_blade(m+u*.232-axis*.327,m+u*.262+axis*.306,u*.114,EDGE)
			_rod(m,m+axis*.5,.072,0,GOLD)
			_chain(c,c+axis*.425,.22,14)
	if kind==2 and s==1:
		for q:int in [-1,1]:
			var u := UP*q
			var tip := c+u*.692-F*.187
			_line([c,c+u*.246+F*.058,c+u*.53-F*.182,tip],.027,BRASS)
			_blade(c+u*.417-F*.082,tip+u*.107,F*.047,IVORY)
			_rod(tip,c-F*.255,.004,.004,IVORY)
		_rod(c-F*.273,c+F*.67,.009,.007,BONE)
		_blade(c+F*.614,c+F*.747,UP*.023,EDGE)
	if kind==4:
		var top := c+UP*.704
		_rod(c-UP*.606,top,.016,.016,BRASS)
		_loop(top,X*.122,UP*.141,.014,GOLD)
		_blade(top-UP*.195,top+UP*.292,X*.042,IVORY)
		for i in 8:
			var v := c+UP*(.08*i)
			_rod(v,v+side*.086+UP*.079,.022,0,GOLD)

func _wing(s:int) -> void:
	var side := X*s
	var a := UP*1.44+side*.133-F*.139
	_begin("wing"+str(s),"body",a)
	var b := a+side*.49+UP*.365-F*.19
	var c := b+side*.568+UP*.083-F*.23
	_line([a,b,c],.078,BONE,true)
	for i in 13:
		var f := i/12.
		var p := a.lerp(b,minf(1,f*2)).lerp(c,maxf(0,f*2-1))
		var end := p+side*(.167+.42*f)+UP*(-1.037+.877*pow(f,2)) - F*(.186+.11*sin(i*3.))
		_blade(p,end,(side*.127+UP*.078),WOOL if i%2 else BLACK)
		_rod(p+F*.039,end,.009,0,BRASS)
		_blade(p+F*.051,p.lerp(end,.613)+F*.059,side*.101+UP*.055,IRON)
		_blade(p+F*.081,p.lerp(end,.338)+F*.092,side*.082+UP*.052,BONE)
		_rod(p,p+side*.145+UP*.115,.035,0,BRASS)

func _hound() -> void:
	_grave_joint("body","",UP*1.16)
	var meat := Color("55202530")
	_oval(Vector3(0,1.266,-.372),.384,.502,.669,meat,14)
	_oval(Vector3(0,1.249,.252),.26,.293,.604,RED)
	_oval(Vector3(0,1.239,.697),.338,.34,.411,meat)
	for i in 27:
		var v := Vector3(.157*sin(i*2.3),1.63+.11*cos(i*1.7),-.92+i*.043)
		_blade(v-UP*.169,v+UP*(.219+.113*sin(i*5.))-F*.265,X*.072,WOOL if i%3 else RED)
	_grave_joint('tail','body',Vector3(0,1.38,.863))
	_line([Vector3(0,1.38,.863),Vector3(0,1.17,1.357),Vector3(0,.647,1.735),Vector3(0,.764,2.106)],.093,RED,true)
	_grave_joint('harness','body',UP*1.16)
	for i in 15:
		var c := Vector3(0,1.726-.21*smoothstep(4,11,i),-.676+i*.111)
		_oval(c,.088,.086,.091,BONE)
		_rod(c,c+Vector3(0,.274-i*.017,.175),.071,0,IVORY)
	for s:int in [-1,1]:
		var side := X*s
		for k in 6:
			var a := Vector3(.216*s,1.46-.057*k,.72)
			_line([a,a+side*.121+F*.153-UP*.061,Vector3(.279*s,1.43-.061*k,.307),Vector3(.246*s,1.395-.051*k,.065)],.023,GORE if k%2 else BONE,true)
		for i in 8:
			var c := Vector3(0,1.67-i*.019,-.65+.104*i)
			var w := .409-.006*(i-3)*(i-3)
			_line([c,c+side*w*.73-UP*.105,c+side*w-UP*.387,c+side*w*.78-UP*.636+F*.099,c+side*.094-UP*.856+F*.14],.041,IVORY,true)
	for s:int in [-1,1]:
		var side := X*s
		for j in 2:
			var a := side*.309+UP*1.32+F*(.647-j*1.328)
			var b := a-UP*.548+F*(-.154+j*.447)
			var c := b-UP*.416+F*(.153-j*.53)
			var paw := c-UP*.247+F*(.171+s*.043)
			var id := str(s)+str(j)
			_grave_joint("leg"+id,"body",a)
			_lathe(a,[[-.43,.108,.114],[-.166,.183,.227],[.095,.175,.245],[.286,.103,.166],[.36,0,0]],meat,13,.12)
			_rod(a,b,.196,.093,RED)
			for k in 4:
				_line([a+UP*.17+side*.165+F*(k-2)*.068,a+side*.221-UP*.104+F*(k-2)*.061,b+side*.092],.028,GORE if k%2 else BONE,true)
			_grave_joint("shin"+id,"leg"+id,b)
			_oval(b,.109,.117,.118,BONE)
			_rod(b,c,.105,.058,meat)
			_rod(c,paw,.069,.104,BONE)
			_grave_joint('foot'+id,'shin'+id,paw)
			_oval(paw,.126,.105,.136,meat)
			for i in 3:
				var v := paw+X*(i-1)*.079+F*.103
				_oval(v,.052,.081,.093,WOOL)
				_line([v,v+F*.102,v+F*.16-UP*.093],.038,IVORY,true)
	var head := Vector3(0,1.343,-1.085)
	_grave_joint("head","body",head-F*.267)
	for i in 3:_loop(head-F*(.188+i*.056),X*.335,UP*.369,.042,IRON if i==1 else BRASS,22)
	_chain(head-F*.167-X*.288,head-F*.167+X*.288,.531,19)
	_oval(head-F*.173,.302,.355,.421,RED)
	_oval(head,.258,.29,.359,BONE,12)
	_rod(head,head+F*.577-UP*.153,.197,.105,BONE,12)
	_oval(head+F*.557-UP*.121,.107,.066,.064,BLACK)
	_oval(head+F*.32-UP*.203,.163,.074,.271,BLACK)
	for i in 8:
		var incisor := head+F*(.591-.003*(i-3.5)*(i-3.5))+X*(i-3.5)*.026-UP*.198
		_rod(incisor,incisor-UP*(.083+.013*cos(i*3.)),.018,0,IVORY)
		if i==0 or i==7:_line([incisor,incisor-UP*.115+F*.036,incisor-UP*.192],.036,IVORY,true)
	for s:int in [-1,1]:
		var side := X*s
		_line([head+side*.155+UP*.135,head+side*.366+UP*.29-F*.157,head+side*.432+UP*.547-F*.326,head+side*.393+UP*.619-F*.473],.112,IRON,true)
		for j in 7:
			var v := head+side*(.14+.023*j)+UP*(.21-.036*j)
			_blade(v+F*.098,v+side*.221-F*.444-UP*.124,UP*.08,BLACK if j%2 else WOOL)
		_line([head+side*.244,head+side*.247+F*.224-UP*.092,head+side*.117+F*.574-UP*.177],.047,BONE)
		var eye := head+side*.174+F*.224
		_oval(eye,.094,.102,.097,BLACK)
		_oval(eye+F*.085+side*.028,.037,.018,.024,EYE)
		_line([eye-side*.112+F*.093,eye+side*.034+UP*.084+F*.081,eye+side*.129+UP*.153-F*.092],.044,BONE)
		for i in 9:
			var tooth := head+side*(.188-i*.008)+F*(.184+i*.046)-UP*(.133+i*.012)
			_rod(tooth,tooth-UP*(.227 if i==7 else .127)+F*.031,.038,0,IVORY)
	_grave_joint("jaw","head",head-UP*.155)
	_oval(head+F*.306-UP*.305,.133,.05,.296,RED.darkened(.4))
	_oval(head+F*.544-UP*.355,.117,.052,.066,BONE)
	for s:int in [-1,1]:
		var a := head+X*s*.168-UP*.163
		var b := head+X*s*.093-UP*.359+F*.56
		_rod(a,b,.083,.042,BONE)
		for i in 8:
			var p := a.lerp(b,.33+i*.093)
			_rod(p,p+UP*.104,.026,0,IVORY)

# Solve in unscaled model space. Keep end orientations independent of the
# shoulder/pelvis so soles, grip and string don't inherit knee/elbow roll.
func _reach_limb(a:String,b:String,c:String,target:Vector3,pole:Vector3,end:Basis) -> void:
	var start:Vector3 = rig.body.transform*rig[a].position
	var first:Vector3 = rig[b].position
	var second:Vector3 = rig[c].position
	var axis := (target-start).normalized()
	var d := clampf(target.distance_to(start),absf(first.length()-second.length())+.001,first.length()+second.length()-.001)
	var along := (d*d+first.length_squared()-second.length_squared())/(2.*d)
	var joint := axis*along+pole.slide(axis).normalized()*sqrt(maxf(0.,first.length_squared()-along*along))
	var u := Basis(Quaternion(first.normalized(),joint.normalized()))
	var v := Basis(Quaternion(second.normalized(),(axis*d-joint).normalized()))
	rig[a].basis=rig.body.basis.transposed()*u
	rig[b].basis=u.transposed()*v
	rig[c].basis=v.transposed()*end

func _levy_motion(pose:String,p:float,t:float) -> void:
	var dog := kind==1
	var run := float(pose=='run')
	var dead := smoothstep(0.,1.,p) if pose=='dead' else 0.
	var hurt := sin(PI*sqrt(p)) if pose=='hurt' else 0.
	var breath := sin(t*(4.7 if dog else 2.69))*(1.-dead)
	# War resolves damage and spawns bolts on entry to strike, not mid-recovery.
	var load_up := smoothstep(0.,.79,p) if pose=='wind' else 0.
	var swing := smoothstep(.8,1.,p) if pose=='wind' else 0.
	var follow := 0.
	if pose=='strike':
		swing=1.-smoothstep(.22,1.,p)
		follow=smoothstep(0.,.28,p)*swing
	var draw := load_up*(1.-swing)
	var cycle := t*(2.44 if dog else (1.71 if kind==0 else 1.42))
	var step := run*sin(TAU*cycle)
	var lift := .01*breath-.065-.05*run-.045*run*cos(2.*TAU*cycle)-.078*draw-.074*swing-.112*hurt
	var pitch := -.105-.11*run+.085*draw-.192*swing+.32*hurt
	var twist := -.13*step-.56*draw+.43*swing+.53*follow
	var push := .142*swing-.08*draw-.073*hurt
	if dog:
		pitch=.04*breath-.17*draw+.072*swing+.11*hurt
		twist=.048*step
		lift-=.115*draw
		push=.24*swing-.166*draw
	elif kind==2:
		twist=.19+.38*(load_up+swing*(1.-load_up))-.1*step
		pitch*=.43
		push*=.23
	rig.body.position=origin.body+UP*(lift-.72*dead)+F*push+X*.034*step
	rig.body.rotation=Vector3(pitch+dead*(0. if dog else 1.5),twist,.05*step+.14*hurt+dead*(1.5 if dog else .19))
	rig.head.rotation=Vector3(-pitch*.75-.07+.04*breath+.17*hurt,-twist*.87+.062*sin(1.3*t)*(1.-dead),-.052+.043*breath)
	for s:int in [-1,1]:
		for j in (2 if dog else 1):
			var id := str(s)+str(j) if dog else str(s)
			var u := fposmod(cycle+(.5 if s<0 else 0.)+j*.58,1.)
			var stance := .31 if dog else .49
			var air := maxf(0.,(u-stance)/(1.-stance))
			var span := (.503 if dog else (.422 if kind==0 else .362))
			var travel := span*(1.-2.*u/stance if u<stance else 2.*smoothstep(0.,1.,air)-1.)
			var rise := sin(PI*air)*run
			var foot:Vector3 = origin['foot'+id]+UP*(.241 if dog else .153)*rise
			foot+=F*(run*travel+(1.-run)*s*.147*swing)+X*s*.042
			foot.y+=.004
			foot=foot.lerp(rig.body.transform*(origin['foot'+id]-origin.body),dead)
			var pole := -F if dog and j==0 else F
			_reach_limb('leg'+id,'shin'+id,'foot'+id,foot,pole+X*s*.24,Basis.from_euler(Vector3(-.32*rise,-s*.14,0.)).slerp(rig.body.basis,dead))
	if dog:
		rig.tail.rotation=Vector3(.14*breath-.32*draw,.31*step+.14*breath,0.)
		rig.jaw.rotation.x=-.17-.058*breath-.55*draw+.225*swing-.21*follow
		rig.head.rotation.x+=.12*draw+.108*swing-.24*follow
		return
	rig.mantle.rotation=Vector3(-.24*run-.17*swing-.045*breath,-.39*twist,.09*step+.06*breath)
	var grip := Vector3(.383,.982+.046*breath,-.328+.19*step)
	var other := Vector3(-.392,.962,-.253-.18*step)
	var aim := Basis.IDENTITY
	if kind==0:
		grip=grip.lerp(Vector3(.62,1.873,.042),load_up).lerp(Vector3(.085,1.331,-.876),swing).lerp(Vector3(-.289,1.011,-.465),follow)
		grip+=UP*.24*sin(PI*swing)*load_up
		other=other.lerp(Vector3(-.233,1.427,-.573),draw).lerp(Vector3(-.616,1.22,.133),swing)
		aim=Basis.from_euler(Vector3(-1.18-.97*run+1.76*draw-.39*swing-.74*follow,-.61-.32*draw+.65*swing+.87*follow,-.38+.23*swing))
	else:
		var raised := load_up if pose=='wind' else swing
		var tension := smoothstep(.19,.98,p) if pose=='wind' else 0.
		if pose=='strike': tension=1.-smoothstep(0.,.085,p)
		grip=Vector3(.311,1.129+.038*breath,-.443).lerp(Vector3(.079,1.546,-.752),raised)
		aim=Basis.from_euler(Vector3(-.19*(1.-raised),.41*(1.-raised),-.85+.67*raised))
		var nock := -F*(.248+.373*tension)
		rig.shaft.position=nock
		rig.shaft.visible=pose!='strike' or p>.88
		other=grip+aim*nock
		if pose=='strike':other=other.lerp(Vector3(-.162-.22*follow,1.55,.076*follow-.115),swing*(1.-tension))
		for q in ['cord1','cord-1']:
			var line:Vector3=nock-rig[q].position
			rig[q].basis=Basis(Quaternion(F,line.normalized()))*Basis.from_scale(Vector3(1,1,line.length()))
	var offset := UP*(lift+.07)-F*.111*hurt
	_reach_limb('arm1','wrist1','hand1',(grip+offset).lerp(rig.body.transform*(origin.hand1-origin.body),dead),X-UP*.67,aim)
	_reach_limb('arm-1','wrist-1','hand-1',(other+offset).lerp(rig.body.transform*(origin['hand-1']-origin.body),dead),-X-UP*.69,Basis.IDENTITY)

# Seekable animation: no time-integrated state or changes to the owner's transform.
func animate(pose:String,p:float,t:float) -> void:
	if not base: return
	p=clampf(p,0,1)
	if kind<3:
		_levy_motion(pose,p,t)
		return
	var run := float(pose=="run")
	var wind := smoothstep(0,1,p) if pose=="wind" else 0.
	var hit := 0.
	if pose=="strike":
		wind=1.-smoothstep(0,.32,p)
		hit=smoothstep(0,.33,p)*(1.-smoothstep(.41,1,p))
	var hurt := sin(PI*pow(p,.61)) if pose=="hurt" else 0.
	var dead := smoothstep(0,1,p) if pose=="dead" else 0.
	var breath := sin(t*(4.6 if kind==1 else 2.55))*(1.-dead)
	var phase := t*(13. if kind==1 else (7. if kind>=3 else 10.))
	var step := sin(phase)*run
	var dog := kind==1
	var lift := .011*breath+.067*absf(step)-.042*wind-.024*hit
	var twist := (.49*wind-.46*hit) if kind in [0,3] else .08*step
	var pitch := .019*breath-.099*run+.18*wind-.325*hit+.36*hurt
	if kind==2:
		pitch=.016*breath-.089*run+.05*hit+.26*hurt
		lift*=.5
	if dog: pitch*=.42
	var body:Node3D=rig.body
	body.position=origin.body+UP*(lift-dead*(.8 if dog else .746))+F*(.217*hit-.131*wind-.16*hurt)
	body.rotation=Vector3(pitch+dead*(0. if dog else 1.49),twist,.085*hurt+dead*(1.43 if dog else .14))
	rig.head.rotation=Vector3(-pitch*.73-.16*wind+.18*hurt+.25*dead,-twist*.74+.07*sin(t*1.31)*(1-dead),.064*breath)
	if dog: rig.jaw.rotation.x=-.23-.063*breath-.54*wind+.18*hit
	for s:int in [-1,1]:
		var key := str(s)
		for j in (2 if dog else 1):
			var id := key+str(j) if dog else key
			var stride := step*s*(1.-j*2.)
			var bend := maxf(0.,-cos(phase)*s*(1.-j*2.))*run
			rig["leg"+id].rotation=Vector3(.54*stride+.21*bend-pitch+.28*wind+.17*hit,-twist,.1*s*dead)
			if kind<4: rig["shin"+id].rotation.x=-.72*bend-.54*wind-.34*hit
		if dog: continue
		if kind==4: rig["wing"+key].rotation=Vector3(.12*breath,s*(.21*breath+.44*wind-.83*hit),s*(.16*wind-.19*hit-.44*dead))
		for j in (3 if kind==5 else 1):
			var id := key+str(j)
			var arm := Vector3(-.41*step*s+.045*breath+.38*hurt,0,s*(.073+.09*hurt))
			var wrist := Vector3(.054*breath,0,0)
			if kind in [0,3] and s==1:
				arm.x+=1.73*wind+.62*hit
				arm.y=-.19-.41*wind+1.21*hit
				wrist.x+=.48*wind-.16*hit
			elif kind==2:
				arm.x= -.55+.55*wind+.63*hit-.33*run
				arm.y=-.08 if s==1 else -.07
				if s==-1:
					arm.y=-.24-.84*(wind+hit)
					wrist.y=.27+.47*wind-.38*hit
			elif kind>=4:
				arm.z+=s*(.082*sin(t*2+j)+.47*wind-.29*hit-.57*dead)
				arm.y=s*(-.23*wind+1.18*hit)
				arm.x+=.35*hit
				wrist.y=s*(.14*breath+.33*hit)
			else: arm.x+=.33*wind-.35*hit
			rig["arm"+id].rotation=arm
			rig["wrist"+id].rotation=wrist

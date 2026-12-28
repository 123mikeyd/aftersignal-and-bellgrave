extends Node3D

# Meter-space geometry, shared immutable surfaces per articulated group.
var kind := 0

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
const EYE = Color("ff210bff")
const ZERO = Vector3.ZERO
const UP = Vector3.UP
const F = Vector3.FORWARD
const X = Vector3.RIGHT
static var library := {}
static var finish: ShaderMaterial
var rig := {}
var origin := {}
var base: Node3D
var part: MeshInstance3D
var surface: SurfaceTool
var recipe: Array

func _ready() -> void:
	base = Node3D.new()
	add_child(base)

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
void vertex(){point=VERTEX; if(COLOR.a>.95 && COLOR.b<.03 && COLOR.g>.145 && COLOR.r>.6){VERTEX.x+=.045*sin(TIME*6.+VERTEX.y*7.);VERTEX.y+=.087*sin(TIME*8.+VERTEX.x*4.);}}
void fragment(){
 vec3 n=normalize(NORMAL);
 if(!FRONT_FACING) n=-n;
 NORMAL=n;
 float metal=step(.57,COLOR.a)*(1.-step(.95,COLOR.a));
 float grain=fract(sin(dot(floor(point*105.),vec3(13.51,57.73,41.23)))*4189.);
 float rim=pow(1.-max(0.,dot(n,VIEW)),3.);
 vec3 ink=pow(COLOR.rgb,vec3(1.93));
 ALBEDO=ink*(.74+.33*grain);
 METALLIC=.57*metal;
 ROUGHNESS=.81-.42*metal+.14*grain;
 EMISSION=ink*(.055+rim*(.21+.29*metal)+step(.95,COLOR.a)*2.7);
}
"""
		match kind:
			0,1: _beast()
			2: _pontiff()
			3: _empress()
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
const ICE = Color("87cde1ad")
const SNOW = Color("daf7ff82")
const FROST = Color("48daffff")
const HIDE = Color("24435740")
const QUILL = Color("24233875")
const JET = Color("110e1b39")
const PLUME = Color("3a384f9a")
const PEST = Color("6bff34ff")
const FAT = Color("9b846134")
const LAVA = Color("ff4204ff")
const CORE = Color("ffaf15ff")
const ROCK = Color("321c238d")

func _beast() -> void:
	var wyrm := kind==1
	var skin := JET if wyrm else HIDE
	var coat := QUILL if wyrm else ICE
	var crest := PLUME if wyrm else SNOW
	var head := Vector3(0,3.56,-2.45) if wyrm else Vector3(0,4.42,-1.91)
	_begin("body","",UP*2.45)
	_oval(UP*2.55,.95,1.04,1.99,skin,16)
	_oval(UP*2.71+F*.89,1.04,1.17,1.18,skin,14)
	_oval(UP*2.49-F*1.23,.86,.84,1.,skin,14)
	var neck := Vector3(0,3.54,-1.44)
	_rod(UP*2.8+F*.85,neck,.97,.74,skin,14)
	_rod(neck,head,.74,.41,skin,14)
	for i in 12:
		var a := Vector3(0,3.68-.058*i,-1.12+i*.267)
		_blade(a-UP*.29,a+Vector3(0,.8-.03*i,.56),F*.31,crest if i%3==0 else coat)
	for s:int in [-1,1]:
		for i in 14:
			var u := i/13.
			var q := Vector3(s*(.72+.24*sin(PI*u)),2.78+.37*sin(PI*u),-1.46+u*3.11)
			_blade(q-X*s*.24,q+Vector3(.19*s,-.84-.35*sin(i*4.),.51),F*.31,coat if i%3 else skin)
		for i in 18:
			var u := i/17.
			var a := Vector3(.58*s,3.55-.88*u,-1.41-.41*sin(PI*u))
			_blade(a-X*.26*s,a+Vector3(s*(.35+.29*cos(i*4)),.38-u*1.47,.78*cos(i*2)),X*.17+F*.15,crest if i%4==0 else coat)
		_line([Vector3(.92*s,3.32,-1.16),Vector3(.68*s,2.81,-1.92),Vector3(0,2.39,-2.04)],.06,GOLD)
	_loop(Vector3(0,2.32,-2.07),X*.25,UP*.31,.05,GOLD)
	_blade(Vector3(0,2.57,-2.09),Vector3(0,1.78,-2.09),X*.15,EYE if wyrm else FROST)
	_begin("tail","body",Vector3(0,2.6,1.73))
	if wyrm:
		var last := Vector3(0,2.6,1.58)
		for i in 15:
			var a := Vector3(-1.75+1.75*cos(i*.21),2.53-1.96*sin(i*.173),2.+3.3*sin(i*.173))
			_rod(last,a,.51-.032*i,.478-.032*i,skin,10)
			_blade(last,a+UP*.69-X*.43,F*.22,coat)
			last=a
	else:
		for i in 9: _blade(Vector3(0,2.94,1.8),Vector3(.092*(i-4),1.98+.21*cos(i),2.72),X*.17,coat)
	for s:int in [-1,1]:
		for j in 2:
			var hip := Vector3(.69*s,2.65,1.22 if j else -1.08)
			var knee := Vector3(.96*s,1.41,1.72 if j else -.96)
			var foot := Vector3(s*(1.49 if wyrm else 1.01),0,1.31 if j else -1.46)
			_begin("leg"+str(s)+str(j),"body",hip)
			_oval(hip,.55,.93,.72,skin,11)
			_rod(hip,knee,.52,.24,skin,10)
			_oval(knee,.32,.35,.34,coat)
			_rod(knee,foot+UP*.16,.235,.15,skin,9)
			if wyrm:
				for i in 6:
					var q := knee.lerp(foot,.134*i)+F*.162
					_blade(q+UP*.24,q+F*.151-UP*.22,X*.214,PLUME if i%2 else QUILL)
			for i in 6:
				var a := hip.lerp(knee,i*.146)+X*s*(.43-i*.034)
				_blade(a+UP*.32,a+Vector3(s*.32,-.52,.5),F*.28,coat if i%2 else crest)
			for i in 2:
				var a := foot.lerp(knee,.27+i*.11)
				_rod(a,a+UP*.079,.227,.225,GOLD)
			for i in (4 if wyrm else 2):
				var a := foot+X*(i-(1.5 if wyrm else .5))*.218
				_lathe(a,[[0,0,0],[0,.144,.36,.11],[.19,.155,.32,.09],[.42,.073,.14]],BLACK if not wyrm else coat,8)
				if wyrm: _rod(a+UP*.16+F*.22,a+F*.77,.16,0,BONE)
		if wyrm: _wing(s)
	_begin("head","body",head)
	_oval(head,.59,.62,.7,skin,13)
	var nose := head+Vector3(0,-.4,-1.08)
	_rod(head,nose,.54,.268,coat,10)
	_oval(nose,.32,.23,.285,BLACK)
	for s:int in [-1,1]:
		var eye := head+Vector3(.384*s,.023,-.45)
		_oval(eye,.21,.174,.213,JET)
		_rod(eye+F*.19-X*.109*s,eye+F*.09+X*.2*s+UP*.105,.061,.025,EYE if wyrm else FROST)
		_blade(eye+F*.21+UP*.07-X*s*.21,head+Vector3(s*.94,.48,.28),UP*.138,crest)
		_blade(head+X*s*.27,head+Vector3(1.27*s,.25,.54),UP*.23,coat)
		_oval(nose+Vector3(.172*s,.082,-.198),.082,.074,.069,JET)
		for i in 6:
			var a := eye+Vector3(.041*s,-.16,.12*i)
			_blade(a,a+Vector3(s*.29,-.41-.37*sin(i*.67),.31),F*.16,crest if i%2 else coat)
		if wyrm:
			for i in 3:
				var q := head+Vector3(s*.38,.41-i*.21,.01)
				_line([q,q+Vector3(s*.51,.45,.69),q+Vector3(s*.72,1.32-i*.31,1.64)],.224,EDGE,true,8)
			for i in 9:
				var a := head+Vector3(s*(.326-.012*i),-.39-.029*i,-.33-.113*i)
				_rod(a,a-UP*(.29 if i%4==0 else .15),.068,0,IVORY)
		else: _antler(head,s)
	_blade(head+UP*.72,head+F*.99-UP*.124,X*.158,GOLD)
	_oval(head+UP*.313+F*.578,.102,.164,.084,EYE if wyrm else FROST)
	_begin("jaw","head",head-UP*.35)
	_rod(head-UP*.37,nose-UP*.36,.315,.179,skin,11)
	_oval(nose-UP*.36,.23,.17,.23,coat)
	if not wyrm: _blade(nose-UP*.39,nose-UP*1.06,X*.143,ICE)

func _antler(h:Vector3,s:int) -> void:
	var last := h+X*s*.29+UP*.28
	for i in 8:
		var a := h+Vector3(s*(.54+.32*i),.69+.108*i+.36*sin(i*.82),.05+i*.155)
		_rod(last,a,.203-.016*i,.187-.016*i,ICE)
		_oval(a,.192-.014*i,.187-.014*i,.171-.012*i,SNOW,7)
		var tip := a+Vector3(s*(.21+.31*cos(i)),.56+.49*absf(sin(i*2.)),.16-.47*sin(i*2.))
		_line([a,a.lerp(tip,.44)-X*s*.14,tip],.138,SNOW,true)
		_blade(a,tip+UP*.087,F*.074,FROST)
		if i%2:
			_line([a,a+Vector3(.44*s,.31,-.34),a+Vector3(.49*s,.84,-.55)],.095,ICE,true)
			_rod(a,a-UP*.46,.023,.023,GOLD)
			_blade(a-UP*.43,a-UP*(.81+.22*sin(i)),X*.087,FROST)
		last=a

func _wing(s:int) -> void:
	var root := Vector3(.77*s,3.01,.07)
	var elbow := Vector3(2.03*s,4.53,1.47)
	var spur := Vector3(3.64*s,5.58,.26)
	_begin("wing"+str(s),"body",root)
	_rod(root,elbow,.43,.29,QUILL,11)
	_rod(elbow,spur,.32,.177,PLUME,10)
	_line([spur,spur+Vector3(.13*s,.58,-.31),spur+Vector3(-.19*s,.74,-.65)],.19,BONE,true)
	for row in 4:
		for i in 20:
			var u := i/19.
			var a := root.lerp(elbow,u*2.) if u<.5 else elbow.lerp(spur,u*2.-1.)
			a+=F*row*.152
			var tip := a+Vector3((.3+u*2.89)*s,-2.1+2.65*pow(u,4)+.17*cos(i*3.),2.49-1.11*u)*(1.-row*.218)
			var span := Vector3(.362*s,.42-.17*u,-.098)*(1.-row*.107)
			var col:Color = [JET,QUILL,PLUME,QUILL][row]
			if i%3==0: col=col.lightened(.044)
			_blade(a-UP*.08,tip,span,col)
			_rod(a,tip,.039,0,PLUME,4)
			for k in 3:
				var q := a.lerp(tip,.26+k*.18)
				_blade(q,q+(tip-a)*.316+span*(.73-.14*k),span*.237,col)

func _pontiff() -> void:
	_begin("body","",UP*2.04)
	_lathe(ZERO,[[0,0,0],[0,2.24,1.79],[.17,2.19,1.77],[1.41,1.88,1.54],[2.43,1.69,1.29],[3.84,1.48,1.09],[4.39,.59,.53]],WOOL,56,.112)
	_lathe(ZERO,[[.13,2.22,1.8],[.21,2.21,1.79]],GOLD,56,.109)
	_oval(UP*2.57+F*.31,2.08,1.68,1.49,FAT,22)
	_oval(UP*3.52,1.84,1.14,1.37,FAT,19)
	for i in 32:
		var u := i*2.4
		var q := Vector3(2.01*sin(u),1.94+.043*i,-.31-1.46*cos(u))
		var r := .09+.085*sin(i*14.)
		_oval(q,r,r,r,BRASS if i%4 else PEST,7)
	for s:int in [-1,1]:
		for i in 3:
			var a := Vector3(s*(1.36+i*.19),3.94,-.63)
			var b := Vector3(s*(1.51+.223*i),1.88,-1.36+.17*i)
			var c := Vector3(s*(1.6+.214*i),.18+.15*i,-1.39+.18*i)
			_rod(a,b,.32,.25,RED,8)
			_rod(b,c,.25,.18,RED,8)
			_line([a+F*.31,b+F*.24,c+F*.18],.039,GOLD)
			_blade(c+UP*.54+F*.17,c+F*.19,X*.109,GOLD)
		for i in 3:
			var a := Vector3(1.22*s,2.39+.1*i,-1.38)
			var b := Vector3(0,1.13+.163*i,-1.73)
			_line([a,Vector3(.67*s,1.46+.161*i,-1.76),b],.034,GOLD)
			for j in 7:
				var q := b+Vector3(s*j*.106,j*.057,.01*sin(j))
				_oval(q,.055,.08,.05,IVORY,6)
	# Ossuary set into the abdomen, behind a separate bowed iron grille.
	var cage := Vector3(0,3.08,-1.46)
	_oval(cage,1.16,1.17,.47,JET,18)
	_loop(cage+F*.177,X*1.14,UP*1.16,.089,BRASS,28)
	_oval(cage+F*.463,.327,.63,.168,PEST,10)
	for s:int in [-1,1]:
		for i in 6:
			var y := .76-i*.275
			var r := sqrt(1.-y*y)
			var a := cage+UP*y
			_line([a+X*s*r,a+X*s*.79*r+F*.41-UP*.16,a+X*s*.41*r+F*.58-UP*.19,a+X*s*.091+F*.632-UP*.064],.065,IVORY)
		for i in 4:
			var x := s*(.153+.255*i)
			var h := sqrt(1.24-x*x)
			var q := cage+X*x
			_line([q+UP*h+F*.17,q+UP*h*.67+F*.66,q+F*(.87-.22*x*x),q-UP*h*.67+F*.66,q-UP*h+F*.17],.046,IRON)
			for j in [-1,1]: _oval(q+UP*h*j+F*.24,.082,.082,.065,GOLD,7)
	_rod(cage+UP*1.16+F*.84,cage-UP*1.28+F*.84,.064,.09,GOLD)
	_blade(cage+UP*.2+F*.91,cage-UP*.42+F*.91,X*.181,BRASS)
	_oval(cage+F*.986,.089,.132,.067,PEST)
	var h := Vector3(0,4.78,-1.34)
	_begin("head","body",h)
	for i in 3: _oval(h-UP*(.23+i*.109),.64+.1*i,.4,.575,FAT,14)
	_oval(h,.566,.675,.616,FAT,14)
	for s:int in [-1,1]:
		var q := h+X*.231*s+F*.514
		_oval(q,.206,.159,.135,BLACK)
		_rod(q+F*.13-X*s*.127,q+F*.079+X*s*.139+UP*.06,.041,.027,PEST)
		_blade(q-X*s*.18+F*.112+UP*.028,q+X*s*.431+UP*.21,UP*.092,BONE)
		_line([q+F*.09,q-UP*.29+F*.117,q-UP*.48],.048,BLACK,true)
	_blade(h+UP*.14+F*.58,h-UP*.33+F*.84,X*.131,BONE)
	_oval(h-UP*.345+F*.554,.26,.111,.11,BLACK)
	for i in 8: _rod(h+Vector3(.055*i-.2,-.286,-.646),h+Vector3(.055*i-.2,-.395,-.663),.03,.019,IVORY,5)
	_lathe(h,[[.31,.62,.64],[.66,.749,.69],[1.03,.715,.58],[1.93,0,0]],RED,12)
	for i in 12:
		var side := X*sin(TAU*i/12.)+F*cos(TAU*i/12.)
		_line([h+UP*.32+side*.63,h+UP*.98+side*.725,h+UP*1.95],.042,GOLD)
	for y in [.335,.49,.92]: _loop(h+UP*y,X*.721,F*.688,.058,GOLD)
	_blade(h+UP*1.83+F*.214,h+UP*.36+F*.856,X*.246,GOLD)
	_oval(h+UP*.872+F*.793,.137,.191,.127,PEST)
	for s:int in [-1,1]:
		var a := Vector3(1.59*s,3.91,-.19)
		var b := Vector3(2.31*s,2.69,-.75)
		var c := Vector3(2.57*s,2.77 if s==1 else 2.13,-1.83)
		_begin("arm"+str(s),"body",a)
		_rod(a,b,.745,.556,RED,14)
		_oval(a,.813,.609,.86,RED,12)
		for i in 3: _loop(a-UP*i*.147,X*.808,F*.863,.061,GOLD)
		_rod(b,c,.624,.34,FAT,11)
		_oval(b,.573,.612,.58,RED)
		_oval(c,.334,.413,.289,FAT)
		for i in 4:
			var q := c+UP*(i*.147-.22)+X*s*.194
			_line([q,q+F*.346,q+F*.43-X*s*.318,q+F*.23-X*s*.44],.105,FAT)
			_oval(q+F*.38,.117,.105,.13,GOLD if i%2 else FAT,7)
		if s==1:
			var top := c+UP*2.41+F*.179
			_rod(top,top-UP*4.93,.123,.083,BRASS,9)
			_loop(top,X*.61,UP*.707,.092,GOLD,20)
			for i in 13:
				var v := X*cos(i*TAU/13.)+UP*sin(i*TAU/13.)
				_rod(top+v*.61,top+v*(.9+.17*(i%2)),.104,0,GOLD)
			_oval(top,.28,.41,.29,PEST)
		else:
			var bell := c-UP*1.17+F*.29
			_lathe(bell,[[-.51,0,0],[-.34,.44,.44],[0,.48,.48],[.37,.292,.292],[.47,0,0]],BRASS,10)
			for i in 8:
				var v := X*cos(i*PI/4)+F*sin(i*PI/4)
				_line([c+F*.27,bell+v*.4+UP*.24,bell+v*.482,bell-UP*.52],.032,GOLD)
				_oval(bell+v*.452,.075,.123,.077,PEST,6)

func _fire(a:Vector3,size:float,i:int) -> void:
	var q := a+Vector3(.19*sin(i),.52,.13*cos(i))*size
	var tip := a+Vector3(.32*cos(i),1,.21*sin(i))*size
	_line([a,q,tip],.218*size,LAVA,true,6)
	_blade(a-UP*.12,q+F*.11+UP*.17,X*.138*size,CORE)

func _empress() -> void:
	_begin("body","",UP*2.46)
	_lathe(ZERO,[[2.12,.79,.67],[2.86,.621,.53],[3.35,.398,.42],[3.99,.762,.616],[4.21,.94,.523],[4.46,.279,.327],[4.81,.224,.27]],ROCK,14)
	for j in 7:
		var w := .48+.036*absf(j-3)
		for s:int in [-1,1]:
			var a := Vector3(w*s,3.98-.214*j,-.14)
			var b := Vector3(0,3.62-.198*j,-w-.114)
			_blade(a+X*.26*s,b,UP*.214,IRON if j%2 else ROCK)
			_line([a,a+F*.29-X*.16*s,b],.032,GOLD)
		_oval(Vector3(0,3.74-.201*j,-w-.092),.077,.143,.089,LAVA,7)
	for s:int in [-1,1]:
		for j in 5:
			var a := Vector3(.61*s,4.18,-.18+j*.126)
			_blade(a,a+Vector3(s*(.77+.112*j),.57-.16*j,.318),UP*.218,BRASS)
			_fire(a+X*.42*s,.75+.28*sin(j*3.),j)
	var h := Vector3(0,4.91,-.216)
	_begin("head","body",h)
	_oval(h,.426,.562,.414,ROCK,12)
	_lathe(h,[[-.442,.084,.098,.346],[-.112,.309,.21,.272],[.216,.347,.224,.218],[.415,.23,.107,.198]],IVORY,10)
	_loop(h-F*.451,X*.965,UP*.978,.051,GOLD,32)
	for i in 23:
		var u := i*TAU/23.
		var v := X*cos(u)+UP*sin(u)
		var a := h-F*.451+v*.965
		_blade(a-v*.11,a+v*(.35+.22*(i%2)),v.cross(F)*.106,BRASS)
		_oval(a,.07,.08,.072,LAVA,6)
	for s:int in [-1,1]:
		var eye := h+Vector3(.129*s,-.022,-.452)
		_rod(eye-X*s*.11,eye+X*s*.174+UP*.093,.076,.049,JET)
		_rod(eye-X*s*.083+F*.057,eye+X*s*.146+UP*.071+F*.049,.031,.013,LAVA)
		_line([eye+F*.032,eye+F*.016-UP*.155,h-UP*.42+F*.36],.027,BLACK,true)
		for j in 8:
			var a := h+Vector3(s*.28,.19,.078*j-.092)
			var b := h+Vector3(s*(.52+.052*j),-.652,.17*j-.21)
			_line([a,b,b+Vector3(.22*s,-1.14,.176*j)],.141,JET if j%2 else RED,true)
			_fire(a,.68+.52*sin(j*1.6),j)
		_line([h+X*s*.28,h+Vector3(.611*s,.553,-.204),h+Vector3(.38*s,1.256,-.38)],.179,GOLD,true)
	_blade(h+UP*1.391,h+F*.565,X*.204,GOLD)
	_oval(h+UP*.176+F*.501,.064,.129,.049,LAVA)
	_rod(h+Vector3(-.085,-.226,-.452),h+Vector3(.085,-.226,-.452),.025,.025,RED)
	for s:int in [-1,1]:
		for j in 3:
			var a := Vector3(.61*s,4.15-.21*j,.18-.154*j)
			var b := Vector3((1.84-.24*j)*s,4.37-.688*j,.43-.37*j)
			var c := b+Vector3(.59*s,.81-.493*j,-.98)
			_begin("hand"+str(s)+str(j),"body",a)
			_rod(a,b,.204,.125,ROCK,8)
			_oval(b,.184,.184,.184,GOLD)
			_rod(b,c,.208,.086,IRON,8)
			_rod(c.lerp(b,.23),c,.156,.115,GOLD)
			_oval(c,.154,.215,.172,ROCK)
			for k in 5:
				var q := c+X*(k-2)*.057
				_line([q,q+Vector3(.046*(k-2),.24,-.21),q+Vector3(.111*(k-2),.31,-.477)],.053,GOLD,true)
			_fire(c+F*.223,.72-.11*j,j)
	# Paired hooked legs follow the tangent of the recurved abdomen.
	for i in 17:
		var u := maxf(0,i-5)*.272
		var a := Vector3(2.17*(1.-cos(u)),.71+maxf(i-13,0)*.26+maxf(0,5-i)*.378,.17*min(i,5)+2.68*sin(u))
		var side := X*cos(u)+F*sin(u)
		var r := .789-.022*i
		_begin("shell"+str(i),"",a)
		_oval(a,r*1.16,r,r*1.07,ROCK,11)
		_oval(a+UP*.084,r*1.08,r*.91,r*1.1,LAVA,10)
		_oval(a+UP*.154,r*1.11,r*.92,r*1.058,IRON,12)
		if i>=5: _fire(a+UP*r,1.04+.38*sin(i*4.),i)
		for s:int in [-1,1]:
			var q := a+side*s*r*.65
			_blade(a+side*s*.21+UP*r*.66,q+side*s*.42+F*.658-UP*.123,UP*.237,ROCK)
			_line([q+side*s*.141+UP*.171,q+side*s*.244+F*.37,q+side*s*.332+F*.61-UP*.113],.044,LAVA,true)
			var b := a+side*s*(r*1.66+.27)+UP*.226+F*.11
			var c := a+side*s*(r*2.28+.39+.23*sin(i*1.4))+F*.39-UP*(a.y*.57)
			var tip := c+F*.36-side*s*.11
			tip.y=0. if i>=3 and i<=13 else maxf(.02,c.y-.65)
			_rod(q,b,.171,.137,ROCK)
			_rod(b,c,.161,.074,BLACK)
			_rod(c,tip,.087,0,GOLD)
			_oval(b,.161,.136,.147,BRASS,7)
			_blade(q-UP*.19,b+side*s*.218+UP*.294,F*.217,IRON)
			_line([q,b,c],.034,LAVA,true,5)

# Absolute pose sampling. Strike connects at one third, as in monsters.gd.
func animate(pose:String,p:float,t:float) -> void:
	if not base: return
	p=clampf(p,0.,1.)
	var wind := smoothstep(0.,1.,p) if pose=="wind" else 0.
	var hit := 0.
	if pose=="strike":
		wind=1.-smoothstep(0.,.32,p)
		hit=smoothstep(0.,.33,p)*(1.-smoothstep(.41,1.,p))
	var hurt := sin(PI*pow(p,.61)) if pose=="hurt" else 0.
	var dead := smoothstep(0.,1.,p) if pose=="dead" else 0.
	var breath := sin(t*2.06)*(1.-dead)
	var run := float(pose=="run")
	var step := sin(t*6.2)*run
	var body:Node3D=rig.body
	var pitch := .014*breath+.133*wind-.209*hit+.19*hurt
	var shift := .48*hit-.16*wind-.22*hurt
	body.position=origin.body+F*shift+UP*(.032*breath+.081*absf(step)-1.47*dead)
	body.rotation=Vector3(pitch-.87*dead,.054*step,.12*hurt+.48*dead)
	rig.head.rotation=Vector3(.027*breath+.21*wind-.37*hit+.15*hurt-.49*dead,.079*sin(t*1.36)*(1.-dead),.03*breath)
	if kind<2:
		rig.jaw.rotation.x=-.085-.034*breath-.49*wind-.184*hit
		rig.tail.rotation.y=.23*sin(t*2.7)*(1.-dead)+.42*hit
	for s:int in [-1,1]:
		var k := str(s)
		if kind<2:
			for j in 2:
				var leg:Node3D=rig["leg"+k+str(j)]
				var sign_step := s*(1-2*j)
				leg.rotation=Vector3(.35*step*sign_step-pitch-.12*hit+.78*dead,0,.27*s*dead)
				leg.position=origin[leg.name]-origin.body+UP*(.31*maxf(0,cos(t*6.2)*sign_step)*run+pitch*origin[leg.name].z-.032*breath)
			if kind==1: rig["wing"+k].rotation=Vector3(.074*breath,s*(.23*breath-.37*wind+.84*hit),s*(.067*breath+.27*wind-.24*hit-.67*dead))
		elif kind==2:
			rig["arm"+k].rotation=Vector3(.053*breath+.64*wind+.31*hit-.19*step*s,s*(.28*hit-.23*wind),s*(.088*breath+.29*wind))
		else:
			for j in 3:
				rig["hand"+k+str(j)].rotation=Vector3(.11*breath+.24*wind,s*(-.31*wind+hit*(.92-.18*j)),s*(.121*sin(t*2+j)+.33*wind-.32*hit-.86*dead))
	if kind==3:
		for i in 17:
			var shell:Node3D=rig["shell"+str(i)]
			var wave := sin(t*7.-i*1.21)*run
			shell.position=origin[shell.name]+F*(shift*maxf(0.,1.-i*.2)+.19*wave)+UP*(.11*absf(wave)-maxf(0,4-i)*.384*dead)
			shell.rotation.y=.12*wave+.052*sin(t*2.-i*.57)*(1.-dead)

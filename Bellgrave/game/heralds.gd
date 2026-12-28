extends Node3D
## Set kind before entering the tree. Measurements below are in centimetres.
var kind: int = 0
const U = Vector3.UP
const X = Vector3.RIGHT
const F = Vector3.FORWARD
const INK = Color("19151c22")
const BOOT = Color("39262744")
const HIDE = Color("72402e45")
const BRASS = Color("cca159ca")
const STEEL = Color("797983c0")
const SILVER = Color("d6dce6cd")
const BONE = Color("d7bf9522")
const RED = Color("992e2822")
const FIRE = Color("ffae40ff")
const STAR = Color("8cfffaff")
const WOOL = [Color("762e2721"),Color("26474521"),Color("59403421"),Color("43284121"),Color("30433921"),Color("20445721")]
const TRIM = [HIDE,Color("ae602722"),BONE,SILVER,RED,STAR]
const SKIN = [Color("b7785922"),Color("79483422"),Color("b6886622"),Color("e4bdab22"),Color("975c4222"),Color("75aaa922")]
const HAIR = [Color("88807a21"),INK,Color("c3b9a621"),Color("e2cda921"),Color("46231e21"),Color("35728521")]
const STATURE = [1.0,1.035,.957,1.015,1.06,1.07]
static var models := {}
static var patina: ShaderMaterial
var chest: MeshInstance3D
var head: MeshInstance3D
var clock: float
var cloth: Color
var trim: Color
var skin: Color
var hair: Color
var points := PackedVector3Array()
var colors := PackedColorArray()
var triangles := PackedInt32Array()
var origin := Vector3.ZERO

func _ready() -> void:
	kind = clampi(kind,0,5)
	clock = float(get_instance_id() % 997) * .031
	if not models.has(kind):
		cloth = WOOL[kind]
		trim = TRIM[kind]
		skin = SKIN[kind]
		hair = HAIR[kind]
		_build()
	var parts: Array = models[kind]
	_piece(parts[0],Vector3.ZERO)
	chest = _piece(parts[1],U*103)
	head = _piece(parts[2],U*146)

func _piece(mesh: Mesh, pivot: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	if kind==5: part.set_instance_shader_parameter("spirit",1.0)
	part.position = pivot*.01*STATURE[kind]
	add_child(part)
	return part

func _process(delta: float) -> void:
	clock += delta
	var breath := sin(clock*(1.7 + kind*.055))
	chest.rotation.x = .012*breath
	chest.rotation.y = .021*sin(clock*.84)
	chest.position.y = 1.03*STATURE[kind]+.004*breath
	head.position = chest.position + chest.basis*U*(.43*STATURE[kind])
	head.rotation = Vector3(.032*breath - (.12 if kind==2 else .025),.11*sin(clock*.63)+.035*sin(clock*1.72),.028*cos(clock*.91))

func _bake() -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_INDEX] = triangles
	var tool := SurfaceTool.new()
	tool.create_from_arrays(data,Mesh.PRIMITIVE_TRIANGLES)
	tool.generate_normals()
	tool.set_material(patina)
	points.clear()
	colors.clear()
	triangles.clear()
	return tool.commit()

func _build() -> void:
	if not patina:
		patina = ShaderMaterial.new()
		patina.shader = Shader.new()
		patina.shader.code = """shader_type spatial;
render_mode cull_disabled;
instance uniform float spirit = 0.0;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
 if (!FRONT_FACING) NORMAL=-NORMAL;
 vec3 q=fract(floor(p*430.0)*vec3(.1031,.11369,.13787));
 q+=dot(q,q.yzx+19.19);
 float grain=fract((q.x+q.y)*q.z);
 float metal=smoothstep(.38,.8,COLOR.a);
 ALBEDO=COLOR.rgb*(.82+.32*grain);
 METALLIC=metal*.74;
 ROUGHNESS=.82-.49*metal+grain*.12;
 EMISSION=COLOR.rgb*step(.94,COLOR.a)*2.8;
 EMISSION+=spirit*vec3(.06,.63,.71)*(.06+.75*pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0));
}"""
	_lower()
	var legs := _bake()
	origin = U*103
	_body()
	_tools()
	var body := _bake()
	origin = U*146
	_face()
	models[kind] = [legs,body,_bake()]

# Elliptical sections: height, half-width, depth, optional forward shift.
func _loft(at: Vector3, rows: Array, dye: Color, n:=16, folds:=0.0, frame:=Basis.IDENTITY) -> void:
	var base := points.size()
	for j in rows.size():
		var r: Array = rows[j]
		for i in n:
			var a := TAU*i/n
			var crease := sin(a*9.0+j*.18)*.7+sin(a*5.0-j*.23)*.3
			var radius := 1.0+crease*folds
			var v := Vector3(sin(a)*r[1]*radius,r[0],-cos(a)*r[2]*radius)
			if r.size()>3: v.z -= r[3]
			points.append((at+frame*v-origin)*(.01*STATURE[kind]))
			var c := dye.darkened(clampf((.8-crease)*folds*1.9,0,.46))
			colors.append(c.srgb_to_linear())
			if j>0:
				var k := base+(j-1)*n+i
				var m := base+(j-1)*n+(i+1)%n
				triangles.append_array(PackedInt32Array([k,m,k+n,m,m+n,k+n]))

func _oval(p:Vector3, size:Vector3, c:Color, n:=10, b:=Basis.IDENTITY) -> void:
	var rows := []
	for j in 7:
		var a := PI*(j/6.0-.5)
		rows.append([size.y*sin(a),size.x*cos(a),size.z*cos(a)])
	_loft(p,rows,c,n,0,b)

func _rod(a:Vector3,b:Vector3,r:float,c:Color,end:=-1.0,n:=8) -> void:
	var h := a.distance_to(b)
	if h<.001:return
	var t := r if end<0 else end
	_loft(a,[[0,0,0],[0,r,r],[h,t,t],[h,0,0]],c,n,0,Basis(Quaternion(U,(b-a)/h)))

func _line(path:Array,r:float,c:Color) -> void:
	for i in range(1,path.size()): _rod(path[i-1],path[i],r,c,r,6)

func _ring(p:Vector3,x:float,y:float,r:float,c:Color,axis:=X) -> void:
	var path := []
	for i in 25: path.append(p+axis*x*cos(i*TAU/24)+U*y*sin(i*TAU/24))
	_line(path,r,c)

func _lower() -> void:
	for s: int in [-1,1]:
		var foot := X*s*(12 if kind in [0,4] else 10)+F*s*4
		_loft(foot,[[0,0,0,5],[0,7,15,5],[3,7,15,5],[7,6.7,14,5],[11,6,9,1],[16,6,7],[24,7,8],[33,8,9],[38,8,8],[39,6,7]],BOOT)
		_loft(foot,[[1,7.2,15.2,5],[3,7.2,15.2,5]],INK)
		for h in [13,29,35]:
			var w := 7.1 if h==13 else 8.6
			_loft(foot+U*h,[[0,w,w+1],[2,w,w+1]],HIDE)
			_oval(foot+U*(h+1)+X*s*w,Vector3(.7,1.4,1.8),BRASS,6)
		_loft(foot,[[36,6,7],[40,9,9],[44,8,8],[49,9,10,2],[54,8,10,1],[69,9,10],[84,9,10],[93,6,7]],INK,24,.08)
	var hem:float = [71,48,9,2,69,14][kind]
	var w:float = [28,29,30,37,28,32][kind]
	_loft(Vector3.ZERO,[[hem,w,w*.8,-3],[hem+6,w-.5,w*.8-1,-3],[hem+15,w-2,w*.73,-2],[88,25,18],[99,17,13],[105,16,12]],cloth,48,.09)
	for h in [hem+2,hem+5]:
		_loft(U*h,[[0,w+.7,w*.8+.6,-3],[1,w+.6,w*.8+.5,-3]],trim,48,.09)
	if kind==0:
		_loft(F*16,[[46,15,3],[48,17,3],[76,20,7],[96,17,3]],HIDE,32,.045)
	if kind in [2,3,5]:
		for s: int in [-1,1]:
			_line([Vector3(s*5,97,-15),Vector3(s*7,79,-18),Vector3(s*11,hem+18,-w*.72),Vector3(s*14,hem+5,-w*.79)],.62,trim)
		for i in 7:
			var y := 83-i*9
			var p := U*y+F*lerpf(18,w*.81,i/7.0)
			_oval(p,Vector3(1.3,2.4,1),BRASS,6)

func _body() -> void:
	var w:float = [23,21,19,17,22,19][kind]
	_loft(Vector3.ZERO,[[95,17,13],[104,16,12],[111,17,13],[123,w-1,15,1],[131,w,15,1],[138,w,12],[143,12,9],[146,7,7]],cloth,40,.05)
	_rod(U*139,U*155,7,skin,6)
	if kind==0:
		_loft(F*10,[[98,16,5],[111,15,5],[126,16,9],[134,13,6]],HIDE,26,.04)
		for s: int in [-1,1]:
			_line([Vector3(s*10,130,-17),Vector3(s*12,143,-7),Vector3(s*12,144,5),Vector3(s*13,103,11)],2,BOOT)
			_oval(Vector3(s*10,131,-17),Vector3(1.2,1.2,.8),BRASS)
	else:
		_loft(F*-6,[[79,26,14],[109,23,13],[126,w+9,17],[136,w+7,17],[144,15,13],[146,8,10]],cloth.darkened(.25),48,.085)
		for j in 3:
			_loft(U*(131+j*4),[[0,w+9-j*5,18-j],[3,w+8-j*5,17-j],[8,w-2-j*5,14-j]],trim if j==0 and kind!=5 else cloth.lightened(.08),40,.063,Basis(F,.17 if kind==4 else -.09))
		for s: int in [-1,1]:
			_line([Vector3(s*14,138,-14),Vector3(s*11,127,-16),Vector3(0,116,-16)],.67,BRASS)
		_oval(U*116+F*16,Vector3(3,4,1.4),BRASS)
		_oval(U*116+F*17,Vector3(1.7,2.6,1),STAR if kind==5 else RED)
	_loft(U*98,[[0,19,16],[7,18,15]],BOOT,32)
	for h in [98,104]:_loft(U*h,[[0,19.3,16.4],[.65,19.3,16.4]],BRASS,32)
	_ring(U*101+F*16,4,3,.84,BRASS)
	for i in [-3,-2,-1,1,2,3]:_oval(Vector3(i*4,101,-16*cos(.23*i)),Vector3(.8,.8,.8),BRASS,6)
	for s: int in [-1,1]:
		var shoulder := Vector3(s*w,134,0)
		var elbow := Vector3(s*(w+7),105,-3)
		var hand := Vector3(s*23,83,-17)
		if kind==0 and s==1:hand=Vector3(30,102,-29)
		if kind==1 and s==-1:hand=Vector3(-34,114,-32)
		if kind==2:hand=Vector3(5*s,117-s*3,-25)
		if kind==3:hand=Vector3(4*s,91+s*3,-23)
		if kind==4 and s==1:hand=Vector3(31,97,-29)
		if kind==5:hand=Vector3(17*s,110,-32)
		var d := (hand-elbow).normalized()
		var b := Basis(Quaternion(U,(elbow-shoulder).normalized()))
		_loft(shoulder,[[-8,1,1],[-5,8,9],[2,10,11],[12,9,10],[19,8,9],[21,9,10],[25,7,8],[31,7,7]],cloth,24,.07,b)
		_oval(elbow,Vector3(7,7,7),skin if kind==0 else cloth)
		var cuff := hand-d*6
		_rod(elbow,cuff,8,skin if kind==0 else cloth,9 if kind in [2,3,5] else 5,14)
		if kind in [0,1,4]:
			_rod(cuff-d*13,cuff,7,BOOT,5,12)
			for i in 3:_rod(cuff-d*(i*5+1),cuff-d*i*5,5.6+i*.8,BRASS if i!=1 else HIDE)
		else:_rod(cuff-d*2,cuff,9.4,BRASS if kind==5 else trim)
		var glove := BOOT if kind in [0,4] else skin
		_oval(hand,Vector3(4.6,6,4.5),glove)
		for i in 4:_oval(hand+F*3.4+U*(i*2.1-3),Vector3(4.1,1.22,1.85),glove,8)
		_oval(hand-X*s*3.6+U*2+F*2,Vector3(2,3.5,2),glove)

func _face() -> void:
	var p := U*159+F*3
	_loft(p,[[-12,2.8,3.8,5],[-10,5,6,3],[-6,7.3,8.1,1],[-2,8.3,9.6],[1,8.4,9.2],[3,8.6,9.9],[7,8.4,9.7],[11,6.4,7],[13,2,2],[13.2,0,0]],skin,28)
	for s: int in [-1,1]:
		_oval(p+X*s*8,Vector3(1.6,3,1.9),skin)
		if kind in [0,3,4]:_ring(p+X*s*8.6-U*3,1.1,1.8,.32,BRASS)
		var eye := p+X*s*3.5+F*8.55+U*.85
		_oval(eye,Vector3(2.5,1.22,.85),skin.darkened(.46))
		_oval(eye+F*.6,Vector3(1.77,.62,.46),STAR if kind==5 else BONE)
		if kind!=5:_oval(eye+F*1.01,Vector3(.64,.63,.3),INK)
		_rod(eye-X*s*2.2+U*1.2+F*.9,eye+X*s*2.7+U*2-F*.9,.72,hair if kind==2 else INK,.35)
		_rod(eye-U*1.5+F*.55,eye+X*s*2.1-U*1.1-F*.5,.18,skin.darkened(.33),.08)
	_loft(p+F*9,[[-4,1,1,1],[-3,1.8,1.7,1.3],[-2,1.3,1.8,1.7],[2,.85,1,.3]],skin)
	_oval(p+F*9.2-U*6,Vector3(2.9,.66,.65),skin.darkened(.37))
	_oval(p+F*9.2-U*6.6,Vector3(2.2,.38,.45),skin)
	if kind!=2:
		_oval(p+U*7-F*1.2,Vector3(9.6,7.6,11),hair,18)
		for s: int in [-1,1]:
			for i in 6:
				var a := i*.43
				var rootp := p+Vector3(s*8.2*cos(a),6,8*sin(a)-2)
				_rod(rootp,rootp+Vector3(s*3,-(30 if kind==3 else 14)-i,2),2.7,hair.darkened(i*.035),1.3)
	match kind:
		0:
			_oval(p-F*6,Vector3(8.7,10,5.7),hair)
			_oval(p+U*11-F*10,Vector3(7,7,7),hair)
			for i in 7:
				_line([p+Vector3(i-6,6,-8),p+Vector3(i-3,12,-6),p+Vector3(i-3,15,2),p+Vector3(i-3,13,10)],.74,BONE if i%3==0 else hair)
			_rod(p+Vector3(6,5,-8),p+Vector3(3,-4,-9.6),.33,RED,.15)
			for i in 7:_oval(p+Vector3(-10,1-i*4,-4-i*1.9),Vector3(3.2-i*.22,3.5,3),hair if i!=5 else BRASS)
		1,4,5:
			_loft(p,[[ -16,16,13,-2],[-7,13,13,-2],[3,12,14,-1],[11,11,14],[16,8,10,-2],[19,1,2,-5]],cloth,36,.075)
			_oval(p+F*11,Vector3(10,13,4),INK,18)
			_ring(p+F*11,10,13,.95,trim if kind!=5 else BRASS)
			if kind==1:
				_loft(p+F*14,[[-11,2,1,3],[-5,7,3,1],[3,9,3],[8,6,1]],BRASS)
				_rod(p+F*17+U,p+F*24-U*8,2.5,BRASS,.35)
				for s: int in [-1,1]:_oval(p+Vector3(4*s,1,-16.9),Vector3(2.4,1.2,.5),INK)
			else:
				_oval(p+F*13,Vector3(7.8,10,4),skin,16)
				for s: int in [-1,1]:
					var eye := p+Vector3(s*3.2,1,-16.8)
					_oval(eye,Vector3(2.24,.76,.4),STAR if kind==5 else INK)
					_rod(eye+U-X*s*2,eye+U*2+X*s*2,.61,INK,.3)
				_rod(p+F*17+U*2,p+F*19-U*3,.75,skin,1.5)
				_loft(p+F*11,[[-13,10,5],[-7,10,7],[-3,9,8]],RED if kind==4 else cloth,24,.06)
		2:
			for i in range(-4,5):
				var a := p+Vector3(i*1.45,-6,-9+abs(i)*.72)
				_rod(a,a+Vector3(-i,-21+abs(i)*3,-6),2.2,hair.darkened(.05*abs(i)),.35)
			for s: int in [-1,1]:
				_rod(p+F*10-U*5,p+F*12+X*6*s-U*10,1.3,BONE,.7)
				_oval(p+X*s*8-U*.5-F*3,Vector3(2,5,5),hair)
			for h in [4,5.4]:_oval(p+F*9.55+U*h,Vector3(3,.12,.2),skin.darkened(.26))
		3:
			_loft(p,[[-1.8,9.6,10.6],[3.6,9.7,11]],INK,32,.035)
			for h in [-1.8,3.3]:_loft(p+U*h,[[0,9.9,11.2],[.45,9.9,11.2]],BRASS)
			_loft(p,[[6,10,11],[9,11,12]],SILVER,24)
			for i in 12:
				var a := TAU*i/12
				var v := X*sin(a)+F*cos(a)
				var tip := p+v*13+U*(20 if i%3==0 else 15)
				_rod(p+v*10.5+U*8,tip,2.35,SILVER,.2,5)
				_oval(p+v*11.6+U*8,Vector3(1.15,1.8,1.15),RED)
				_oval(tip,Vector3.ONE*.82,SILVER,6)

func _tools() -> void:
	if kind in [1,4,5]:
		_line([Vector3(-19,142,-12),Vector3(-12,134,-19),Vector3(3,116,-18),Vector3(16,104,-11)],2.5,BOOT)
		for i in 6:_oval(Vector3(-12+i*3,134-i*3.6,-21+i*.23),Vector3.ONE*.68,BRASS,6)
		var bag := Vector3(-18,92,-11)
		_oval(bag,Vector3(8,10,6),HIDE)
		_oval(bag+U*4+F*2,Vector3(8,5,5),BOOT)
		_oval(bag+U*2+F*7,Vector3.ONE*1.4,BRASS)
	match kind:
		0:
			var p := Vector3(30,102,-29)
			var d := (U-X*.21).normalized()
			_rod(p-d*25,p+d*33,1.75,HIDE)
			for i in 8:_rod(p-d*(9+i*2),p-d*(8+i*2),1.93,BOOT)
			_loft(p+d*29,[[-15,0,0],[-15,8,8],[-13,9,9],[-9,9,9],[-7,6,6],[5,7,7],[13,1,5],[13,0,0]],STEEL,4,0,Basis(F,PI/2-.21)*Basis(U,PI/4))
			_rod(p+d*22,p+d*25,3,BRASS)
			_oval(p+d*29+F*5.3,Vector3(2,2,.6),BRASS)
			for i in 6:_oval(Vector3(-12+4.8*i,127,-19+.07*pow(-10+i*4,2)),Vector3.ONE*.8,BRASS,6)
			for i in 3:
				var a := Vector3(-14+i*4,100,-19)
				_rod(a-U*15,a+U*(8+i*3),1.23,STEEL)
				_rod(a-U*13,a-U*3,1.8,BOOT)
		1:
			var pack := Vector3(0,126,28)
			_loft(pack,[[-33,0,0],[-32,20,11],[-25,25,16],[21,25,16],[26,21,13],[27,0,0]],HIDE,12)
			_rod(pack-X*33+U*31,pack+X*33+U*31,9,trim,9,16)
			for s: int in [-1,1]:
				_rod(pack+X*s*12+U*31,pack+X*s*16+U*31,9.4,BOOT)
				_rod(pack+X*s*14-F*16,pack+X*s*14-F*16+U*38,1.7,HIDE)
				_rod(pack+X*s*14+U*29-F*14,pack+X*s*14+U*16+F*36,2,BOOT)
				_rod(pack+X*s*14-F*14-U*29,pack+X*s*14-F*14+U*25,2.6,BOOT)
				_oval(pack+X*s*14-F*16,Vector3(3,4,1),BRASS)
			var p := Vector3(-34,91,-32)
			_ring(p+U*15,6,8,.8,BRASS)
			_rod(p-U*9,p+U*8,7,FIRE,6,6)
			_loft(p,[[-12,0,0],[-10,10,10],[-8,10,10]],BRASS,6)
			_loft(p,[[7,10,10],[9,10,10],[14,2,2]],BRASS,6)
			for j in 6:
				var v := X*cos(j*PI/3)+F*sin(j*PI/3)
				_rod(p-U*9+v*9,p+U*8+v*8,.82,BOOT)
		2:
			var p := Vector3(0,100,-31)
			_ring(p,9,18,.44,HIDE)
			for i in 32:
				var a := TAU*i/32
				_oval(p+X*9*cos(a)+U*18*sin(a),Vector3.ONE*1.65,BRASS if i%4==0 else BOOT,7)
			_rod(p-U*18,p-U*32,1.1,BRASS)
			_rod(p-U*23-X*4,p-U*23+X*4,1,BRASS)
			_ring(p-U*23,3,3,.55,BRASS)
		3:
			for s: int in [-1,1]:
				for i in 14:
					var t := i/13.0
					_oval(Vector3(s*(2+19*t),102-10*sin(PI*t)-t*4,-17+t*t*9),Vector3.ONE*.86,SILVER,7)
				for i in 4:_oval(Vector3(s*(17+2*i),141-i*2,-11),Vector3(3,6,4),BONE)
			_oval(U*130+F*19,Vector3(3,5,2),SILVER)
			_oval(U*130+F*20,Vector3(2,3,1.7),RED)
		4:
			var p := Vector3(31,97,-29)
			var axis := (F+X*1.6).normalized()
			_rod(p-U*10,p+U*10,2,BOOT)
			for s: int in [-1,1]:
				var path := [p+U*9*s,p+U*25*s+axis*4,p+U*41*s+axis*3,p+U*55*s-axis*5,p+U*66*s-axis*18,p+U*73*s-axis*17]
				_line(path,1.35,HIDE)
				_rod(path[4],path[5],1.6,BRASS,.66)
				_rod(path[0],path[0]+U*s*5,2,BRASS)
			_rod(p+U*67-axis*18,p-U*67-axis*18,.19,BONE)
			var q := Vector3(-9,100,20)
			var dir := (U-X*.33).normalized()
			_rod(q,q+dir*52,6,HIDE,9)
			_rod(q+dir*49,q+dir*53,9.4,BRASS)
			for i in 6:
				var a := q+dir*48+X*(i-3)*2
				var tip := a+dir*(24+4*sin(i*3.7))+X*(i-3)*1.6
				_rod(a,tip,.42,BONE)
				_rod(tip-dir*9,tip,1.65,RED if i%2==0 else BONE,.63)
			for i in 3:_oval(Vector3(-23,136-i*3,0),Vector3(13,6,15),STEEL if i!=1 else BRASS)
		5:
			var p := Vector3(0,110,-37)
			_ring(p,17,17,1.15,BRASS)
			_ring(p,13,13,.48,STAR)
			_ring(p,16,16,.71,BRASS,(X+F*2).normalized())
			_ring(p+U*21,4,4,.84,BRASS)
			for i in 24:
				var a := TAU*i/24
				var v := X*cos(a)+U*sin(a)
				_rod(p+v*17,p+v*(5 if i%6==0 else 14),.54,BRASS,.24)
			_rod(p-X*13-U*13+F*5,p+X*13+U*13+F*5,.94,BRASS)
			_oval(p+F*5,Vector3.ONE*3.6,STAR)
			for i in 3:
				var a := Vector3(-17+i*6,84,24)
				_rod(a,a+U*(61-i*4)+X*35,3.2,BONE)
				_rod(a,a+U*3+X*1.7,3.6,BRASS)

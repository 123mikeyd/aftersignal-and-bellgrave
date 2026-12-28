extends Node3D

# The pay train. Each hinged mesh is painted in joint-local coordinates.
var kind := 0
const HEIGHT = [1.98,1.69,1.82]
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
const OAK = Color("85513230")
const HIDE = Color("47272a23")
const MOSS = Color("33604b30")
const LINEN = Color("c1aa8430")
var skin:Color
var coat:Color
var width:float
const ZERO = Vector3.ZERO
const UP = Vector3.UP
const F = Vector3.FORWARD
const X = Vector3.RIGHT
static var library := {}
static var finish: ShaderMaterial
var rig := {}
var base: Node3D
var part: MeshInstance3D
var surface: SurfaceTool
var recipe: Array

func _ready() -> void:
	width = [.205,.316,.226][kind]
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
float hash31(vec3 p){
 p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);
}
float wear(vec3 p){
 vec3 i=floor(p), f=smoothstep(vec3(0.),vec3(1.),fract(p));
 vec3 a=vec3(1,0,0), b=a.zxy, c=a.yzx;
 return mix(mix(mix(hash31(i),hash31(i+a),f.x),mix(hash31(i+b),hash31(i+b+a),f.x),f.y),
 mix(mix(hash31(i+c),hash31(i+c+a),f.x),mix(hash31(i+c+b),hash31(i+1.),f.x),f.y),f.z);
}
void fragment(){
 vec3 n=normalize(NORMAL);
 if(!FRONT_FACING) n=-n;
 NORMAL=n;
 float metal=step(.57,COLOR.a)*(1.-step(.95,COLOR.a));
 float grain=fract(sin(dot(floor(point*310.),vec3(13.51,57.73,41.23)))*4189.);
 float rim=pow(1.-max(0.,dot(n,VIEW)),3.);
 vec3 dye=OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
 float pores=hash31(floor(point*910.))-.5;
 float stain=wear(point*13.)*.68+wear(point*47.)*.32;
 float cloth=1.-step(.2,COLOR.a);
 float flesh=step(.36,COLOR.a)*(1.-step(.46,COLOR.a));
 float thread=sin(1230.*point.y)*sin(1140.*(point.x+point.z));
 float dirt=cloth*(1.-smoothstep(.17,.49,stain));
 dye=mix(dye,dye*vec3(.54,.39,.31),dirt);
 dye*=1.+cloth*(.19*thread+.28*(grain-.5)+.31*(stain-.5));
 dye*=1.+flesh*(.105*pores+vec3(.09,.22,.25)*(stain-.5));
 ALBEDO=dye;
 METALLIC=.57*metal;
 ROUGHNESS=.81-.42*metal+.12*grain-.27*flesh;
 EMISSION=dye*(.065+rim*(.16+.24*metal+.26*cloth)+flesh*vec3(.14,.085,.066));
}
"""
		_tailor()
		_flush()
		library[kind] = recipe
	animate("idle",0,0)

func _pivot(id:String, parent:String, at:Vector3) -> void:
	part = MeshInstance3D.new()
	part.name = id
	rig[id] = part
	if parent.is_empty(): base.add_child(part)
	else: rig[parent].add_child(part)
	part.position = at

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
	var shade := .88 + .11*normal.y + .06*sin(a.x*92+a.y*34+a.z*67)
	surface.set_color(Color(col.r*shade,col.g*shade,col.b*shade,col.a))
	surface.set_normal(normal)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)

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


func _tailor() -> void:
	skin=[Color("b7816666"),Color("ae715566"),Color("cc917466")][kind]
	coat=[Color("43506126"),Color("67283526"),Color("52322b26")][kind]
	var w:=width
	var d:=w*.69
	_begin("body","",UP*1.01)
	_lathe(ZERO,[[-.185,w*1.09,d*1.12],[-.09,w,d],[.103,w*.86,d],[.24,w*.89,d],[.405,w*1.03,d*1.09,.015],[.52,w,d],[.58,w*.87,d*.78],[.63,.088,.08]],coat,18,.046)
	_rod(UP*.54,UP*.82,.091,.077,skin)
	if kind==1:
		_lathe(ZERO,[[-.57,.415,.325],[-.54,.42,.329],[-.28,.399,.314],[.014,.323,.254],[.22,.298,.237,.01],[.38,.315,.244,.019],[.5,.273,.201]],coat,32,.072)
		# Floured apron, double hem and a pocket of tasting spoons.
		for i in range(-7,7):
			var u:=i*.129
			var v:=u+.129
			var prev:=ZERO
			var last:=ZERO
			for r in [[-.49,.423,.344],[-.45,.422,.346],[-.437,.421,.346],[-.23,.399,.33],[.08,.33,.27],[.26,.305,.27],[.39,.32,.284],[.54,.247,.211]]:
				var a:=Vector3(sin(u)*r[1],r[0],-cos(u)*r[2]-.012*(i%2))
				var b:=Vector3(sin(v)*r[1],r[0],-cos(v)*r[2]-.012*((i+1)%2))
				if prev!=ZERO: _quad(prev,last,b,a,RED if r[0]==-.437 else LINEN.darkened(.08*abs(i%2)))
				prev=a
				last=b
		for i in 2:
			var tip:=Vector3(.131+.055*i,.183+i*.034,-.263)
			_rod(Vector3(.113,-.085,-.305),tip,.01,.009,OAK)
			_oval(tip,.022,.036,.013,OAK)
	elif kind==0:
		# Double-breasted counting coat and a red-bound ledger.
		for s:int in [-1,1]:
			_line([Vector3(s*.143,.556,-.098),Vector3(s*.067,.425,-.165),Vector3(s*.041,.18,-.145)],.017,BLACK)
			for j in 5: _oval(Vector3(s*.044,.19+j*.052,-.147-j*.006),.01,.01,.008,GOLD)
		_rod(Vector3(-.21,.094,-.083),Vector3(-.21,-.139,-.083),.101,.101,HIDE,6)
		for i in 2:
			var z:=-.178-i*.021
			_quad(Vector3(-.286,.04,z),Vector3(-.129,.04,z),Vector3(-.129,-.158,z),Vector3(-.286,-.158,z),IVORY if not i else RED)
		_rod(Vector3(-.271,.04,-.2),Vector3(-.271,-.158,-.2),.014,.014,HIDE)
		for i in 5: _rod(Vector3(-.25+i*.019,-.04,-.201),Vector3(-.24+i*.019,-.09,-.201),.003,.003,GOLD)
	else:
		for j in 4:
			var y:=.126+j*.064
			_lathe(ZERO,[[y,.219,.181],[y+.019,.219,.182],[y+.084,.204,.169]],HIDE.lightened(.035*j),16)
			for s:int in [-1,1]: _oval(Vector3(s*.124,y+.02,-.153),.009,.009,.009,GOLD)
		_line([Vector3(.204,.56,-.095),Vector3(.093,.432,-.188),Vector3(-.09,.249,-.176),Vector3(-.18,.11,-.125)],.032,BLACK)
		var q:=Vector3(.247,.553,.193)
		_rod(Vector3(-.1,-.06,.214),q,.068,.094,HIDE)
		_rod(q,q+Vector3(.018,.032,0),.097,.098,GOLD)
		for i in 6:
			var a:=q+Vector3(.05*cos(i*2.4),0,.058*sin(i*2.4))
			var b:=a+Vector3(.112+.015*i,.246+.033*(i%3),0)
			_rod(a,b,.006,.006,OAK)
			_blade(b.lerp(a,.38),b,X*.019,IVORY if i%2 else RED)
	var bw:=w*(1.09 if kind==1 else 1.)
	var bd:=d*(1.31 if kind==1 else 1.15)
	_lathe(ZERO,[[.033,bw,bd],[.044,bw+.008,bd+.008],[.118,bw,bd],[.125,bw-.01,bd]],BLACK,20)
	_loop(Vector3(0,.081,-bd-.011),X*.055,UP*.04,.009,GOLD,8)
	_rod(Vector3(-.05,.081,-bd-.015),Vector3(.02,.081,-bd-.015),.006,.006,GOLD)
	var scarf:Color=[RED,WOOL,MOSS][kind]
	_lathe(ZERO,[[.54,.174,.158],[.61,.168,.158],[.681,.118,.119]],scarf,24)
	for j in 3:
		var r:=.14-.013*j
		var neck:=Vector3(0,.59+.033*j,-.01)
		var drape:=Vector3(.02,.042-j*.013,r)
		_loop(neck,X*r,drape,.042,scarf.lightened(.045*j),32)
		for i in 48:
			var u:=TAU*i/48
			var a:=neck+(X*r*cos(u)+drape*sin(u))*(1.+.0415/r)-UP*.008
			var b:=neck+(X*r*cos(u+.078)+drape*sin(u+.078))*(1.+.0415/r)-UP*.006
			_rod(a,b,.0017,.0015,scarf.lerp(LINEN,.45),4)
	_oval(Vector3(-.099,.582,-.143),.038,.039,.022,GOLD)
	_oval(Vector3(-.099,.582,-.158),.025,.025,.013,RED)
	if kind==2:
		_begin("cloak","body",Vector3(0,.616,.092))
		for i in range(-8,8):
			var a:=ZERO
			var b:=ZERO
			for j in 5:
				var r:float=[.13,.302,.301,.373,.448][j]
				var y:float=[.012,-.111,-.47,-.895,-1.194][j]
				var z:float=[.018,.139,.156,.231,.32][j]
				var ends:=[]
				for k in [i,i+1]:
					ends.append(Vector3(k*r/8.,y+(.085*sin(k*3.8)+.018*abs(k) if j==4 else 0.),z-.0033*k*k+.04*(abs(k)%2)))
				if j: _quad(a,b,ends[1],ends[0],MOSS.darkened(.19*abs(i%2)))
				a=ends[0]
				b=ends[1]
	_begin("head","body",Vector3(0,.792,-.049))
	_face()
	for s:int in [-1,1]: _limbs(s)
	_tools()

# Facial landmarks in millimetres, relative to the eye line. The same
# relief function seats the lids, lips, stitching and hair on the skin.
func _bell(x:float) -> float:
	return exp(-x*x)

func _profile(y:float) -> Vector3:
	var w:float=[105.,128.,102.][kind]
	var jaw:float=[85.,103.,78.][kind]
	var rows:=[Vector4(-142,1,1,88),Vector4(-135,33,38,86),Vector4(-120,56,65,67),Vector4(-94,jaw,96,29),Vector4(-65,w*.92,116,9),Vector4(-28,w,129,0),Vector4(7,w*.98,133,-4),Vector4(42,w,139,-6),Vector4(84,w*.99,132,-9),Vector4(119,w*.85,109,-12),Vector4(150,58,72,-16),Vector4(165,1,1,-16)]
	for i in range(1,rows.size()):
		var a:Vector4=rows[i-1]
		var b:Vector4=rows[i]
		if y<=b.x:
			var r:=a.lerp(b,inverse_lerp(a.x,b.x,y))
			return Vector3(r.y,r.z,r.w)
	return Vector3(1,1,-16)

func _relief(x:float,y:float) -> float:
	var a:=absf(x)
	var eye:=_bell((a-43)/28.)
	var cheek:=_bell((a-57)/31.)
	var bridge:=_bell(a/(16. if kind==1 else 13.))
	var z:=eye*(12*_bell((y-21-.18*(a-38))/14)-11*_bell(y/13))
	z+=cheek*(11*_bell((y+25)/19)-(1 if kind==1 else 8)*_bell((y+61)/24))
	z+=bridge*((35 if kind==0 else 27)*_bell((y+23)/43)+18*_bell((y+39)/12))*smoothstep(-59.,-43.,y)
	z+=15*_bell((a-16)/9)*_bell((y+44)/8)
	z+=9*_bell(a/38)*_bell((y+76)/23)-3*_bell(a/4)*_bell((y+63)/9)
	z-=4*_bell((a-26+.48*(y+52))/4)*_bell((y+66)/19)
	z-=5*_bell(a/27)*_bell((y+97)/7)
	return z

func _land(x:float,y:float,lift:=0.) -> Vector3:
	var r:=_profile(y)
	var c:=sqrt(maxf(0.,1.-pow(x/r.x,2)))
	return Vector3(x,y,-r.z-r.y*c-_relief(x,y)*smoothstep(0.,.58,c)-lift)*.001

func _sculpt() -> void:
	var grid:=PackedVector3Array()
	var tint:=PackedColorArray()
	const N=120
	const H=102
	for i in H+1:
		var y:=lerpf(-142.,165.,float(i)/H)
		var r:=_profile(y)
		for j in N:
			var u:=TAU*j/N
			var x:=r.x*sin(u)
			var c:=cos(u)
			var a:=absf(x)
			var col:=skin
			var z:=r.z+r.y*c
			if c>0:
				z+=_relief(x,y)*smoothstep(0.,.58,c)
				var shadow:=.48*_bell((a-43)/30)*_bell((y+1)/16)+.28*_bell(a/24)*_bell((y+50)/7)
				shadow+=.17*_bell((a-28+.48*(y+55))/5)*_bell((y+66)/19)
				col=skin.lerp(Color('a3463966'),.34*_bell((y+33)/22)*_bell((a-53)/32)).darkened(shadow)
				if kind==0:
					col=col.lerp(Color('43353866'),.68*smoothstep(69.,105.,-y+.54*a)*(1.-_bell(a/35)*_bell((y+79)/14)))
					col=col.lerp(Color('87383466'),.88*_bell((x-56-.42*y)/4)*_bell((y+14)/62))
				if kind==2 and absf(y+28)<14 and a>23 and a<77:
					col=col.darkened(.108*pow(absf(sin(x*87+y*43)),18))
			grid.append(Vector3(x,y,-z)*.001)
			tint.append(col.darkened(.27*smoothstep(80.,145.,-y)))
	# Indexed smooth patch within the joint's existing surface.
	for i in H+1:
		for j in N:
			var k:=i*N+j
			var right:=i*N+(j+1)%N
			var dy:=grid[mini(H,i+1)*N+j]-grid[maxi(0,i-1)*N+j]
			var dx:=grid[right]-grid[i*N+(j+N-1)%N]
			surface.set_normal(dy.cross(dx).normalized())
			surface.set_color(tint[k])
			surface.add_vertex(grid[k])
			if i<H:
				for index:int in [k,right,right+N,k,right+N,k+N]:surface.add_index(index)

func _eye(s:int) -> void:
	var top:=ZERO
	var bottom:=ZERO
	for j in 33:
		var t:=(j-16)/16.
		var x:=s*(42+20*t)
		var f:=1.-t*t
		var center:=_land(x,t*2,2.+f*9.)
		var a:=center+UP*f*(.0055+.0008*kind)
		var b:=center-UP*f*.0048
		if j:
			var col:=Color('cdbba550').darkened(.23*t*t)
			if absf(t-.031)<.41:col=[Color('41494b50'),Color('543b2550'),Color('42635950')][kind]
			if absf(t-.031)<.19:col=BLACK
			_quad(top,bottom,b,a,col)
			_rod(top,a,.0019,.0019,BLACK,5)
			_rod(bottom,b,.0015,.0015,skin.darkened(.27),5)
			_quad(top,a,_land(x,11,-1),_land(x-s*1.25,11,-1),skin.darkened(.22+.2*t*t))
			_quad(bottom,b,_land(x,-9,-1),_land(x-s*1.25,-9,-1),skin.darkened(.35+.13*t*t))
		if j==16:_oval(center+UP*.0019+X*.002+F*.0015,.0015,.0013,.001,IVORY)
		top=a
		bottom=b

# Tapered, curved locks with a lighter edge along the comb direction.
func _lock(root:Vector3,bow:Vector3,end:Vector3,r:float,col:Color) -> void:
	var last:=PackedVector3Array()
	var tangent:=(bow-root).normalized()
	var side:=tangent.cross(X if absf(tangent.x)<.85 else UP).normalized()
	for j in 11:
		var t:=j*.1
		var b:=root.lerp(bow,t).lerp(bow.lerp(end,t),t)
		var size:=r*(1.-t)*(.62+2.45*t)
		tangent=(bow-root).lerp(end-bow,t).normalized()
		side=side.slide(tangent).normalized()
		var across:=side.cross(tangent)
		var ring:=PackedVector3Array()
		for k in 10:
			var u:=k*TAU/10.
			ring.append(b+(side*cos(u)+across*sin(u)*.8)*size)
		if j:
			for k in 10:
				_quad(last[k-1],last[k],ring[k],ring[k-1],col.lightened(.078 if k%3==0 else 0.))
		last=ring

func _face() -> void:
	var hair:Color=[Color('39282a50'),Color('261b1c50'),Color('80362450')][kind]
	var w:float=[.105,.128,.102][kind]
	_sculpt()
	_begin('features','head',ZERO)
	for s:int in [-1,1]:
		_oval(Vector3(s*w,-.023,0),.021,.041,.023,skin,14)
		_oval(Vector3(s*w,-.021,-.013),.012,.026,.011,skin.darkened(.32))
		_oval(_land(s*13,-49,1),.006,.0027,.004,HIDE)
		if kind!=2:
			for i in 3:
				for j in 6:
					var y:=(i-1)*(.9*j+1)-1
					_rod(_land(s*(62+3*j),y,.45),_land(s*(65+3*j),y+.9*(i-1),.45),.00084-.00009*j,.00076-.00009*j,skin.darkened(.31))
			for j in 9:
				var y:=21.+j*2.8
				_rod(_land(s*(6+j),y,.5),_land(s*(7+j),y+2.8,.5),.00093-.00009*j,.0009-.00009*j,skin.darkened(.26))
	if kind==1:_oval(_land(64,-65),.004,.004,.004,HIDE)
	_begin('brows','head',ZERO)
	for s:int in [-1,1]:
		for j in 22:
			var t:=j/22.
			var x:=s*(13+66*t)
			var y:=14.+11*sin(t*2.78)+s*(2.+kind)*t+kind*2.1
			_rod(_land(x,y,1),_land(x+s*8,y+3-5*t,1),.0056*(1.-t*.7),.001,hair)
			if j<18:
				var h:=-10.-5.*sin(t*PI)
				_rod(_land(x,h,.4),_land(x+s*3,h-.3,.4),.00072,.0004,skin.darkened(.26))
	_begin('mouth','head',ZERO)
	for i in range(-18,18):
		var x:=i*1.95
		var y:=-78.-(5.-kind*1.65)*pow(x/35.,2)+1.4*_bell((absf(x)-9)/5)+kind*x*.047
		var f:=1.-pow(x/36.,2)
		_rod(_land(x,y+2*f,1),_land(x+2,y+2*f,1),.0036*f,.0036*f,Color('86463e66'))
		_rod(_land(x,y-4*f,1),_land(x+2,y-4*f,1),.004*f,.004*f,Color('aa675766'))
		_rod(_land(x,y,4*f),_land(x+2,y,4*f),.0014,.0014,Color('371c2066'))
	_begin('eyes','head',ZERO)
	for s:int in [-1,1]:
		if kind==2 and s<0:continue
		_eye(s)
	_begin('hair','head',ZERO)
	_lathe(ZERO,[[.045,w,.131,-.013],[.093,w*1.05,.141,-.009],[.143,w*.83,.119,-.009],[.173,w*.53,.069],[.181,0,0]],hair,36)
	for j in 58:
		var u:=TAU*j/58
		var radial:=Vector3(sin(u)*(w+.007),0,-.147*cos(u))
		var fringe:=smoothstep(.45,.84,cos(u))
		var h:=lerpf(-.077,.071,fringe)+.022*sin(j*5.61)
		if kind==1:h=maxf(.026,h-.007)
		var sweep:=X*fringe*(.052 if kind==2 else -.029)
		var tip:=radial+UP*h+sweep+F*.008
		var bow:=radial*1.27+UP*(.128-.03*cos(u))+sweep*.42
		_lock(UP*.172+radial*.39,bow,tip,.021+.005*sin(j*2.),hair.lightened(.052*(1+sin(j*3.67))))
	if kind==1:
		# Hood opening sits forward of the cheeks, trailing over the shoulders.
		for i in 48:
			var prev:=ZERO
			var last:=ZERO
			for j in 4:
				var ends:=[]
				for k in [i,i+1]:
					var angle:float=k*TAU/48
					var r:float=[.143,.207,.202,0.][j]
					r+=sin(angle*9)*(.002 if not j else .006) if j<3 else 0.
					ends.append(Vector3(sin(angle)*r,cos(angle)*r*1.12-.013,[-.146,-.074,.136,.225][j]-(.045*cos(angle) if j<2 else 0.)))
				if j: _quad(prev,last,ends[1],ends[0],WOOL.lightened(.024*(i%3)))
				else:
					_rod(ends[0],ends[1],.012,.012,LINEN.darkened(.23))
					_rod(ends[0]+F*.012,ends[0].lerp(ends[1],.67)+F*.012,.002,.002,RED,5)
				prev=ends[0]
				last=ends[1]
		return
	if kind==0:
		for i in 4:
			var y:=-25.-i*10
			var x:=56+.42*y
			_rod(_land(x-5,y-2,1),_land(x+6,y+3,1),.001,.001,LINEN)
		for i in range(-26,27):
			var x:=i*2.8
			var a:=_land(x,-108+.45*absf(x)+4*sin(i*2.6),1)
			_lock(a,a+F*.009-UP*.019,a-X*x*.00029-UP*(.053-absf(x)*.00035+.007*sin(i)),.005,hair.lightened(.08*(1+sin(i*3.2))))
	else:
		_oval(Vector3(-.046,0,-.128),.039,.032,.014,BLACK,20)
		_loop(Vector3(-.046,0,-.133),X*.034,UP*.027,.0018,BRASS,24)
		_line([Vector3(-.106,.035,-.041),Vector3(-.078,.013,-.121),Vector3(-.029,.018,-.142),Vector3(.034,.047,-.137),Vector3(.101,.088,-.042)],.006,BLACK)
		for i in 8:
			_oval(Vector3(-.095-.017*(i%2),.064-.043*i,.125),.049-.003*i,.054,.053,hair.lightened(.05*(i%2)))
		_loop(Vector3(-.103,-.201,.127),X*.037,F*.047,.011,GOLD)

func _limbs(s:int) -> void:
	var id:=str(s)
	var w:float=[.087,.136,.106][kind]
	_begin("thigh"+id,"",ZERO)
	_lathe(ZERO,[[-.49,.069,.069],[-.414,.082,.084],[-.22,w,w*1.17],[-.064,w*1.12,w*1.14],[.04,w,w]],WOOL)
	_begin("shin"+id,"",ZERO)
	_lathe(ZERO,[[-.47,.062,.065],[-.368,.066,.065],[-.191,.089,.093],[-.092,.082,.085],[-.073,.096,.101],[-.04,.096,.099],[.02,.07,.074]],HIDE)
	_oval(F*.024,.078,.084,.073,IRON if kind==2 else WOOL)
	for j in 4:
		var a:=UP*(-.139-.062*j)
		_loop(a,X*(.087-.005*j),Vector3(0,.016,.091-.006*j),.013,LINEN if kind==0 and s==1 else BLACK)
		_oval(a+X*s*(.089-.005*j),.012,.014,.015,BRASS)
	_begin("boot"+id,"",ZERO)
	_lathe(ZERO,[[-.098,0,0,.056],[-.098,.086,.162,.056],[-.069,.088,.163,.056]],BLACK)
	_lathe(ZERO,[[-.07,.088,.163,.056],[-.027,.083,.152,.058],[.011,.072,.101,.024],[.062,.064,.07],[.063,0,0]],HIDE)
	_begin("arm"+id,"",ZERO)
	_oval(ZERO,w,w,w,coat)
	_lathe(ZERO,[[-.363,.069,.067],[-.284,w*.91,w*.92],[-.245,w*1.01,w*1.03],[-.213,w*.93,w*.92],[-.087,w*1.066,w*1.07],[0,w,w]],coat,14,.046)
	_rod(-UP*.277,-UP*.241,w*1.035,w*1.054,LINEN if kind==1 else HIDE)
	_begin("wrist"+id,"",ZERO)
	_oval(ZERO,.073,.079,.075,skin if kind==1 else coat)
	_lathe(ZERO,[[-.352,.045,.044],[-.273,.053,.052],[-.113,w*.82,w*.79],[-.049,w*.79,w*.76],[0,.062,.065]],skin if kind==1 else HIDE)
	for j in 3:
		var r:=lerpf(w*.83,.055,j*.5)
		_rod(-UP*(.113+j*.088),-UP*(.136+j*.088),r,r,BRASS if j!=1 else BLACK)
	_begin("hand"+id,"",ZERO)
	_oval(-F*.016,.042,.042,.043,skin,14)
	_begin('palm'+id,'hand'+id,ZERO)
	var radius:float=[.021,.031,.025][kind] if s<0 else .021
	_oval(Vector3(s*(radius+.009),0,.009),.026,.059,.047,skin,16)
	var thumb:=Vector3(-s*.012,.04,.028)
	_digit(thumb,Vector3(-s*.041,.032,-.002),Vector3(-s*.039,.013,-.039),Vector3(-s*.025,.002,-.047),.017)
	for i in 4:
		var y:=.036-.024*i
		var a:=Vector3(s*(radius+.014),y,-.023+.002*i)
		var b:=Vector3(s*.009,y-.003,-radius-.016)
		var c:=Vector3(-s*(radius+.008),y-.005,-.022)
		var d:=Vector3(-s*(radius+.011),y-.004,.006)
		if s==1 and kind!=0:
			_begin('finger'+str(i),'palm1',a)
			b=Vector3(-.006,-.004,-.038)
			c=b+Vector3(-.019,-.002,-.022)
			d=c+Vector3(-.023,.002,-.006)
			a=ZERO
		_digit(a,b,c,d,.013-.0008*i)

func _digit(a:Vector3,b:Vector3,c:Vector3,d:Vector3,r:float) -> void:
	var joint:=skin.lerp(Color('91493866'),.28)
	_oval(a,r*1.18,r*1.13,r*1.17,joint)
	_rod(a,b,r*1.12,r*.96,skin,10)
	_oval(b,r*1.06,r,r*1.08,joint)
	_rod(b,c,r,r*.84,skin,10)
	_oval(c,r*.94,r*.93,r*.94,joint)
	_rod(c,d,r*.89,r*.77,skin,10)
	_oval(d,r*.79,r*.77,r*.8,skin)
	var outer:=Vector3(d.x,0,d.z).normalized()
	_rod(d.lerp(c,.51)+outer*r*.76,d+outer*r*.71,r*.36,r*.31,skin.lerp(IVORY,.43))

func _tools() -> void:
	_begin("weapon","hand-1",ZERO)
	if kind==0:
		_rod(-UP*.527,UP*.843,.021,.017,OAK)
		_rod(-UP*.58,-UP*.48,.012,.026,IRON)
		_rod(UP*.745,UP*.862,.026,.033,IRON)
		_blade(UP*.818,UP*1.098,X*.057,EDGE)
		for i in 5: _rod(UP*(.641+i*.024),UP*(.659+i*.024),.021,.021,RED)
		_begin("crutch","hand1",ZERO)
		_rod(-UP*.975,-UP*.183,.027,.038,OAK)
		_rod(-UP*.9896,-UP*.919,.031,.032,IRON)
		for s:int in [-1,1]:
			_rod(-UP*.22,UP*.395+F*.097*s,.027,.019,OAK)
		_rod(-F*.129+UP*.398,F*.129+UP*.398,.042,.042,HIDE)
		_rod(-F*.071,F*.071,.021,.021,BRASS)
		for i in 4: _rod(-UP*(.181+.021*i),-UP*(.198+.021*i),.042,.042,LINEN)
	elif kind==1:
		_rod(-UP*.14,UP*.23,.032,.027,HIDE)
		_rod(-UP*.153,-UP*.109,.037,.037,GOLD)
		for s:int in [-1,1]:
			var a:=X*.016*s+UP*.174
			var b:=a+UP*.344
			var c:=b+F*.198+UP*.024
			var d:=a+F*.155-UP*.021
			_quad(a,b,c,d,IRON)
			_quad(c,d,d+F*.03-X*.016*s,c+F*.03-X*.016*s,EDGE)
			_loop(b+F*.044-UP*.044+X*s*.001,UP*.017,F*.017,.009,BLACK)
		_quad(UP*.174-X*.016,UP*.518-X*.016,UP*.518+X*.016,UP*.174+X*.016,EDGE)
		_quad(UP*.518-X*.016,UP*.542+F*.198-X*.016,UP*.542+F*.198+X*.016,UP*.518+X*.016,EDGE)
	else:
		_rod(-UP*.129,UP*.129,.025,.025,HIDE)
		for s:int in [-1,1]:
			var a:=UP*.113*s
			for b in [UP*.273*s+F*.041,UP*.457*s,UP*.613*s-F*.107,UP*.69*s-F*.148,UP*.772*s-F*.113]:
				_rod(a,b,.026-.017*absf(a.y),.026-.017*absf(b.y),OAK if absf(b.y)<.68 else IVORY)
				_oval(a,.018,.024,.019,GOLD)
				a=b
		for s:int in [-1,1]:
			_begin("string"+str(s),"weapon",UP*.772*s-F*.113)
			_rod(ZERO,-UP,.0025,.0025,IVORY,5)
		_begin("arrow","weapon",ZERO)
		_rod(ZERO,F*.851,.006,.006,LINEN)
		_blade(F*.82,F*.922,X*.029,EDGE)
		_blade(F*.015,F*.167,UP*.023,RED)

# Solve from boots and grips, so the limp doesn't drag the planted crutch.
func _aim(node:Node3D,a:Vector3,b:Vector3,length:float) -> void:
	var delta:=b-a
	node.transform=Transform3D(Basis(Quaternion(Vector3.DOWN,delta.normalized())).scaled_local(Vector3(1,delta.length()/length,1)),a)

func _bend(a:Vector3,b:Vector3,pole:Vector3,length:float) -> Vector3:
	var axis:=(b-a).normalized()
	return (a+b)*.5+pole.slide(axis).normalized()*sqrt(maxf(.0004,length*length-a.distance_squared_to(b)*.25))

# Short inhale, held effort, long release. Use the director's clock so cuts
# and paused film frames don't accumulate procedural motion.
func _beat(t:float,start:float,peak:float,hold:float,end:float) -> float:
	return smoothstep(start,peak,t)*(1.-smoothstep(hold,end,t))

var _last_time:=-1.
var _pace:=0.
var _rest:=1.

func animate(pose:String,p:float,t:float) -> void:
	if not base: return
	p=clampf(p,0,1)
	var fall:=smoothstep(0.,1.,p) if pose=="dead" else 0.
	var hurt:=sin(PI*pow(p,.57)) if pose=="hurt" else 0.
	var dt:=t-_last_time
	_last_time=t
	var moving:=1. if pose=="run" else 0.
	var resting:=1. if pose=="idle" else 0.
	if dt<0. or dt>.25:
		_pace=moving
		_rest=resting
	else:
		# Rendering can sample the same physics position twice between steps.
		_pace=move_toward(_pace,moving,dt*(12. if moving else 5.))
		_rest=move_toward(_rest,resting,dt*(1.8 if resting else 10.))
	var run:=_pace*(1.-fall)*(1.-hurt)
	var attack:=p if pose=="strike" else 0.
	var wind:=_beat(attack,0.,.24,.28,.49)
	var hit:=_beat(attack,.28,.49,.56,.98)
	var settle:=_beat(attack,.49,.66,.69,1.)
	var rest:=_rest*(1.-fall)*(1.-hurt)*(1.-run)*(1.-smoothstep(0.,.19,attack))
	var cycle:=fposmod(t+.22*sin(.73*t+kind),[9.8,8.7,7.6][kind])
	var effort:=_beat(cycle,1.1,2.04,2.91,4.27)*rest
	var glance:=_beat(cycle,.72,1.49,2.55,3.69)*rest
	var listen:=_beat(cycle,5.12,5.54,6.23,7.43)*rest
	var air:=t*float([1.67,1.94,2.13][kind])+kind+.26*sin(.82*t)
	var breath:=(.83*sin(air)+.17*sin(2.*air))*(1.-fall)
	var phase:=t*float([10.1,11.7,12.4][kind])+kind*2.2
	if kind==0: phase+=.19*sin(phase)
	var stride:=sin(phase)*run
	var lean:=.074 if kind==0 else 0.
	var shift:=.023*sin(t*.97+kind)*(1.-fall)+effort*float([.049,-.034,.036][kind])
	var sink:=.033*effort+.018*wind+.036*settle
	var hip:=Vector3(.032*cos(phase)*run+lean*.41+shift,1.002+.009*breath-.055*stride*stride-.053*hit-.059*hurt-sink,-.115*hit+.074*hurt+.047*wind)
	rig.body.position=hip
	var blink:=_beat(fposmod(t+.71*kind,4.27+.31*kind),2.06,2.12,2.16,2.29)
	blink=maxf(blink,.91*rest*_beat(cycle,2.43,2.54,2.64,2.85))
	rig.eyes.scale.y=1.-.94*maxf(maxf(blink,fall),maxf(.84*hurt,.32*hit))
	rig.brows.position=UP*(.0006*breath-.003*wind-.002*hit+.003*hurt)+F*.0015*(wind+hit+hurt)
	rig.mouth.rotation.z=.056*hurt-.032*hit
	rig.mouth.position=UP*(.001*wind-.003*hurt-.001*run)+F*.001*hurt
	var bow:=float([.103,.079,.034][kind])*effort
	var turn:=float([.27,-.23,.48][kind])*(glance-.74*listen)
	var twist:=.136*stride+.23*wind-.26*hit-.13*settle
	if kind==2: twist=.136*stride-.44*_beat(attack,0.,.37,.59,.98)
	rig.body.rotation=Vector3(-lean-.159*run+.32*hurt-.18*hit+.021*breath-bow-.074*settle,twist+.31*turn,-lean+.09*hurt-.82*shift+.044*stride)
	var nod:=-.062*rest-.19*glance+.084*listen+.019*breath
	rig.head.rotation=Vector3(lean+.11*run+.17*hurt-.25*fall+nod+.14*hit,-twist+turn+.047*sin(t*1.32+kind)*(1.-fall),.026*breath+.18*hurt+.088*listen-.064*effort)
	rig.brows.position.y+=.002*listen-.0018*effort
	rig.mouth.rotation.z+=.032*effort
	base.rotation.x=fall*PI*.5
	base.position.y=fall*HEIGHT[kind]*.109
	if kind==2: rig.cloak.rotation=Vector3(-.045*breath-run*(.56+.14*sin(phase-.68))-.18*hit+.15*fall,-.38*twist,.074*stride+.04*effort)
	var grip:=Vector3(-width-.136+shift,1.017+.025*breath-.049*settle,-.289+.17*stride)
	var free:=Vector3(width+.126+shift,1.01+.016*breath,-.227-.25*stride)
	var angle:=-.53
	var cant:=.21
	var draw:=0.
	var release:=smoothstep(.489,.551,attack)
	if kind==0:
		# Pell settles onto the crutch and draws his spear upright for relief.
		grip+=Vector3(-.066,.184,.108)*effort
		grip+=Vector3(.119*hit,.272*hit+.197*wind,.41*wind-.468*hit)
		angle=-.77-.79*hit-.45*wind+.58*effort-.19*settle+.053*stride
		cant=.21*(1.-hit)
		var lift:=maxf(0.,-cos(phase))*run
		rig.crutch.rotation=Vector3(-.205*stride+.04+.087*hit,-.46,-.046*effort)
		var tip:=Vector3(.349,.079*lift,-.128+.27*stride)
		free=tip+rig.crutch.basis*UP*.9896
	elif kind==1:
		# Linn drags a wrist across her brow, then opens her hand in offer.
		grip+=Vector3(.18*hit,.702*wind+.182*hit,-.166*wind-.41*hit)
		grip+=Vector3(.197,-.019,-.124)*settle
		angle=-.36+.83*wind-1.77*hit-.45*settle-.17*effort
		cant=.55-.39*hit
		free+=Vector3(-.113,.161+.21*wind,-.162+.32*hit)
		var wipe:=_beat(cycle,2.03,2.77,3.04,4.18)
		free=free.lerp(rig.body.transform*Vector3(-.069+.24*wipe,.787,-.284),effort)
		free+=Vector3(-.14,.13,-.221)*listen
		rig.palm1.rotation=Vector3(.45*effort,-.59*effort,1.36*listen-.48*effort)
	else:
		# Tern checks the strap, looks past the blind side, then draws to cheek.
		free=free.lerp(rig.body.transform*Vector3(.112,.458,-.237),effort)
		free+=Vector3(.066,.091,-.028)*listen
		draw=_beat(attack,0.,.35,.61,.99)
		grip=grip.lerp(Vector3(-.117,1.699-.076*settle,-.767+.054*settle),draw)
		angle=(-.23+.17*effort)*(1.-draw)-.082*settle
		cant=.32*(1.-draw)
		var pull:=smoothstep(.13,.475,attack)
		var anchor:=Vector3(.019,.034,.148+.405*pull)
		var nock:=anchor.lerp(Vector3(.019,.034,.148),release)
		var bow_basis:=Basis.from_euler(Vector3(angle,-.63*(1.-draw),cant))
		free=free.lerp(grip+bow_basis*anchor+Vector3(.23,-.047,.165)*smoothstep(.49,.68,attack),draw)
		rig.palm1.rotation=Vector3(.38*draw,-.39*effort,.24*effort)
		for s:int in [-1,1]: _aim(rig["string"+str(s)],UP*.772*s-F*.113,nock,1.)
		rig.arrow.position=nock
		rig.arrow.visible=pose=="strike" and p<.546
	rig.weapon.rotation=Vector3(angle+.51*hurt,.98*(1.-hit)-.64*settle if kind==1 else (-.63 if kind==2 else 0.)*(1.-draw),cant).lerp(Vector3(0,0,1.48),fall)
	rig['palm-1'].basis=rig.weapon.basis
	if kind==0:
		rig.palm1.basis=rig.crutch.basis*Basis(X,PI*.5)
	else:
		for i in 4:
			var curl:=.22+.11*i+.13*breath-.32*fall+.19*effort-.47*listen
			curl+=draw*(.64-1.15*release) if kind==2 else .52*wind-.41*hit
			rig['finger'+str(i)].rotation=Vector3((1.5-i)*.064,curl,0)
	for s:int in [-1,1]:
		var id:=str(s)
		var step_z:=stride*s*(.218 if kind==0 and s==1 else .36)
		if kind==1: step_z*=.57
		var swing:=maxf(0.,-s*cos(phase))*run
		var step_in:=_beat(attack,.14,.44,.7,1.)*maxi(0,-s)
		var foot:=Vector3(s*width*.62,.098+.191*swing*swing+.057*absf(sin(PI*step_in)),.074*s+step_z-.142*step_in)
		var thigh:=hip+X*s*width*.48
		var knee:=_bend(thigh,foot,F+X*.15*s,.461)
		if kind==1:
			knee.z=clampf(knee.z,hip.z-.044,hip.z+.126)
			knee.x=s*.159
		_aim(rig["thigh"+id],thigh,knee,.46)
		_aim(rig["shin"+id],knee,foot,.46)
		rig["boot"+id].position=foot
		rig["boot"+id].rotation=Vector3(-.15*fall-.43*swing*s*stride,-s*.127,0)
		var shoulder:Vector3=rig.body.transform*Vector3(s*width,.527,0)
		var hand:Vector3=grip if s<0 else free
		hand+=Vector3(s*.101,.124,.16)*hurt
		hand=hand.lerp(Vector3(s*.577,1.062,.118),fall)
		var elbow:=_bend(shoulder,hand,Vector3(.53*s,-.46,1.),.363)
		_aim(rig["arm"+id],shoulder,elbow,.347)
		_aim(rig["wrist"+id],elbow,hand,.361)
		rig["hand"+id].position=hand

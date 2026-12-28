extends Node3D

# Istra, King of the Sold Company. Each joint batches its own hammered planes.
const PLATE = Color("66727dcc")
const GOLD = Color("e5bb73da")
const BRASS = Color("94704bbf")
const GILT = Color("cab28ccf")
const IRON = Color("353440bc")
const ROOT = Color("451d1944")
const COPPER = Color("a3452444")
const EDGE = Color("e4f4ffce")
const STEEL = Color("69768cc0")
const BLACK = Color("17131e55")
const HIDE = Color("47232a44")
const TEAL = Color("09313928")
const SILK = Color("19616a29")
const RED = Color("89122220")
const EYE = Color("ff550cff")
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
	if library.has(0):
		for r in library[0]:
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
 vec3 p=point*vec3(293.,379.,301.);
 float grain=fract(sin(dot(floor(p*3.8),vec3(13.51,57.73,41.23)))*4189.);
 float oxide=smoothstep(.45,1.8,sin(p.x*.18+sin(p.y*.42))+cos(p.y*.29+p.z*.12)+grain*.44);
 float scuff=smoothstep(.94,1.,sin(p.y*1.72+p.x*.5+sin(.34*p.z)))*oxide;
 float rim=pow(1.-max(0.,dot(n,VIEW)),3.);
 vec3 dye=pow(COLOR.rgb,vec3(1.95));
 ALBEDO=dye*(.93+.12*grain)*mix(vec3(1.),vec3(.72,.59,.52),oxide*metal)+metal*scuff*.049;
 METALLIC=metal*(.69-.23*oxide);
 ROUGHNESS=.84-metal*(.52-.22*oxide)+.07*grain;
 EMISSION=dye*(.038+rim*(.19+.29*metal)+step(.95,COLOR.a)*2.);
}
"""
		_cuirass()
		_mask()
		for s:int in [-1,1]:
			_leg(s)
			_arm(s)
			_mantle(s)
		_flush()
		library[0] = recipe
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
	var shade := .95 + .042*normal.y + .022*sin(a.x*92+a.y*34+a.z*67)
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
		_loop(a.lerp(b,f)-UP*4*sag*f*(1-f),axis*.73/count,side*.014,.004,GILT if j%3 else BRASS,10)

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

func _seal(c:Vector3,r:float) -> void:
	_oval(c,r,r,r*.48,BRASS,12)
	_loop(c+F*r*.29,X*r*.86,UP*r*.86,r*.065,GOLD,20)
	_loop(c+F*r*.45,X*r*.59,UP*r*.59,r*.06,IRON,16)
	for i in 12:
		var d:=UP.rotated(F,TAU*i/12)
		_blade(c+d*r*.47+F*r*.49,c+d*r*.98+F*r*.36,d.cross(F)*r*.107,GOLD)
	_blade(c+UP*r*.65+F*r*.5,c-UP*r*.72+F*r*.5,X*r*.32,RED)

func _cuirass() -> void:
	_begin("hips","",UP*1.03)
	_lathe(ZERO,[[.77,.27,.175],[.96,.223,.152],[1.14,.17,.13]],BLACK,24,.09)
	for i in 12:
		var ray := F.rotated(UP,TAU*i/12)
		var v := ray.cross(UP)
		var a := UP*1.086+ray*.18
		var b := UP*(.75+.055*cos(i*PI))+ray*.286
		b.z*=.71
		a.z*=.78
		for j in 3:
			var c := a.lerp(b,j*.31)
			var d := a.lerp(b,(j+1)*.31)+ray*.018
			var w := v*(.044+j*.009)
			var lip:=d-UP*.023+ray*.012
			for side:int in [-1,1]:
				var k:=d+w*side*1.23
				_quad(c+ray*.012,c+w*side,k,lip,PLATE if i%3 else IRON)
				_rod(k,lip,.004,.004,GOLD)
				_oval(k.lerp(lip,.19)+UP*.016,.006,.006,.006,BRASS)
			_blade(lip,c+ray*.02,w*.18,BRASS)
	_lathe(ZERO,[[1.045,.22,.161],[1.113,.204,.157]],HIDE)
	_seal(Vector3(0,1.076,-.167),.059)
	_begin("body","hips",UP*1.09)
	_lathe(ZERO,[[1.07,.165,.125],[1.41,.221,.14],[1.63,.25,.14],[1.76,.083,.08],[1.9,.085,.085]],BLACK)
	for i in 4:
		var w := .178+i*.014
		var h := 1.103+.067*i
		_lathe(ZERO,[[h,w,.146+i*.009],[h+.013,w+.003,.151+i*.009],[h+.086,w-.008,.132+i*.009]],IRON if i%2 else PLATE,24)
		_lathe(ZERO,[[h,w,.147+i*.009],[h+.007,w+.005,.153+i*.009]],BRASS,24)
		for j in range(-4,5):
			var ray:=F.rotated(UP,j*.29)
			var k:=UP*(h+.022)+ray*Vector3(w+.005,0,.153+i*.009)
			_blade(k-UP*.014,k+UP*.033-ray*.007,ray.cross(UP)*.009,GOLD)
	_lathe(ZERO,[[1.31,.196,.162],[1.49,.268,.207,.014],[1.58,.279,.171],[1.688,.173,.115],[1.7,.085,.08]],PLATE,20)
	_lathe(ZERO,[[1.626,.245,.159],[1.694,.135,.134],[1.765,.149,.132]],IRON,28)
	for i in 3: _loop(UP*(1.7+i*.032),X*(.136+i*.007),F*.134,.005,GOLD if i!=1 else BRASS,28)
	for i in 28:
		var ray:=F.rotated(UP,i*TAU/28)
		var k:=UP*1.748+ray*Vector3(.151,0,.136)
		_blade(k-UP*.027,k+UP*.016,ray.cross(UP)*.01,BRASS)
	for i in 6:
		_loop(UP*(1.766+i*.016),X*.094,F*.096,.009,IRON,20)
	for s:int in [-1,1]:
		var u := X*s
		for j in 5:
			var a := UP*(1.53-j*.042)+F*(.23-absf(j-1)*.011)
			var b := UP*(1.642-j*.044)+u*(.238-j*.016)+F*(.099+j*.012)
			var m:=a.lerp(b,.56)+F*.037
			_line([a,m,b],.006,BRASS)
			_blade(a+F*.008,a.lerp(b,.8)+F*.038,UP*.014,GOLD)
			for l in 5:
				var k:=m.lerp(b,l*.17)
				_blade(k,k+UP*.023+u*.031-F*.008,UP*.006,GILT)
		var pin := UP*1.642+u*.211+F*.142
		_seal(pin,.05)
		_chain(pin,UP*1.548+F*.244,.037,9)
		_chain(pin,UP*1.548+F*.244,.088,11)
	# Three blood-price coins suspended from the broken company badge.
	_seal(UP*1.55+F*.237,.061)
	for i in 3:
		var coin := UP*(1.457-.047*i)+F*(.244-i*.016)
		_oval(coin,.023,.027,.009,GOLD)
		_rod(coin+F*.01-UP*.014,coin+F*.01+UP*.014,.003,.003,BRASS)

# Tapered sweeps for hair, raised chasing and seams.
func _strand(path:Array,r:float,col:Color,tip:=.08,n:=6) -> void:
	var prev := PackedVector3Array()
	var side := X
	for i in path.size():
		var axis:Vector3=(path[mini(path.size()-1,i+1)]-path[maxi(0,i-1)]).normalized()
		if absf(side.dot(axis))>.98: side=UP if absf(axis.y)<.9 else F
		side=(side-axis*axis.dot(side)).normalized()
		var w:=r*lerpf(1.,tip,pow(float(i)/(path.size()-1),2.))
		var ring:=PackedVector3Array()
		for j in n: ring.append(path[i]+side.rotated(axis,TAU*j/n)*w)
		if i:
			for j in n: _quad(prev[j-1],ring[j-1],ring[j],prev[j],col)
		prev=ring

func _plait(path:Array,r:float,turns:float) -> void:
	var ribbon:=Curve3D.new()
	for i in path.size():
		var d:Vector3=(path[mini(path.size()-1,i+1)]-path[maxi(0,i-1)])*.17
		ribbon.add_point(path[i],-d,d)
	ribbon.bake_interval=.004
	var length:=ribbon.get_baked_length()
	var steps:=int(turns*18)
	for j in 3:
		var lock:=[]
		var light:=[]
		for i in steps+1:
			var f:=float(i)/steps
			var a:=TAU*(f*turns+j/3.)
			var w:=r*(1.-.67*f*f)
			var k:=ribbon.sample_baked(f*length)+X*w*sin(a)+F*w*.54*sin(2*a)
			lock.append(k)
			light.append(k+F*w*.61+X*w*.17)
		_strand(lock,r*.74,[ROOT,Color('732c1844'),Color('84391f44')][j],.32,8)
		_strand(light,r*.12,COPPER,.13,4)
	var end:Vector3=path.back()
	for i in 3: _loop(end+UP*r*i*.26,X*r*.67,F*r*.52,r*.12,GOLD if i!=1 else IRON)
	for i in 6:
		var dx:=X*r*sin(i*8.)
		_strand([end+dx*.22,end-UP*r*1.4+dx*.59,end-UP*r*(2.4+.76*sin(i*5.))+dx+X*r],r*.32,COPPER if i==3 else ROOT)

func _mask() -> void:
	var h := Vector3(0,1.946,-.026)
	_begin("head","body",h-UP*.145)
	_oval(h-F*.024,.119,.15,.136,ROOT,24)
	_lathe(h,[[-.141,.039,.062,.045],[-.094,.073,.089,.032],[-.03,.101,.103,.015],[.045,.109,.108,.012],[.113,.081,.083]],BLACK,28)
	# Each column follows a cheek meridian. Leave openings in the casting
	# for the eyes, lancet vents and the lip (the film targets the tooth).
	for s:int in [-1,1]:
		var u:=X*s
		var prev:=PackedVector3Array()
		for i in 21:
			var a:=i*.074
			var x:=sin(a)
			var z:=cos(a)
			var eye:=.012*sin(PI*clampf((i-2)/11.,0,1))
			var brow:=.022*x*x-.008
			var lip:=.007*maxf(0.,1.-i*.2)
			var row:=PackedVector3Array()
			var mouth:= -.086-.01*x+.027*x*x
			for yz in [[.102,.113,.118],[.053,.118,.137],
				[brow+eye+.009,.115,.147],[brow+eye,.114,.139],
				[brow-eye,.115,.14],[brow-eye-.008,.116,.147],
				[-.039+.024*x,.114,.146],[-.074+.033*x,.103,.13],
				[mouth+lip,.096,.139],[mouth-lip,.096,.14],
				[-.103+.026*x*x,.084,.135],[-.133+.046*x*x,.069,.128],
				[-.147+.063*x*x,.049,.111]]:
				row.append(h+u*x*yz[1]+UP*yz[0]+F*(yz[2]*z+.012*x))
			if i:
				for j in 12:
					var gap:bool=(j==3 and i>2 and i<=13) or (j==8 and i<=5) or (j==6 and i in [7,9,11,13,15])
					if gap:
						for e in [j,j+1]: _quad(prev[e],row[e],row[e]-F*.009,prev[e]-F*.009,IRON)
						continue
					_quad(prev[j],row[j],row[j+1],prev[j+1],BRASS if j in [2,9] or (j==6 and i>5) else GILT)
				for j in [2,4,7,11]:
					_rod(prev[j],row[j],.0017,.0017,GOLD if j!=4 else IRON)
			if i in [6,8,10,12,14,16]:
				_oval(row[7]+F*.002,.0024,.0024,.0024,GOLD)
				_strand([row[6],row[5]+F*.002,row[4]+u*.006],.0015,BRASS)
			if i in [7,9,11,13,15,17]:
				var k:=row[8]+F*.001
				_strand([row[7],k,row[10],row[11]],.0016,BRASS)
				_blade(k-UP*.008,k+UP*.011,u*.003,GOLD)
			if i==17: _line([row[1],row[5],row[8],row[11],row[12]],.004,BRASS)
			prev=row
		var iris:=h+u*.043+F*.126-UP*.005
		_oval(iris,.008,.008,.004,EYE,12)
		_oval(iris+F*.004,.002,.006,.001,BLACK)
		var bridge:=h+F*.155+UP*.026
		var nose:=h+F*.174-UP*.053
		var wing:=h+u*.019+F*.146-UP*.057
		_quad(bridge,nose,wing,h+u*.011+F*.146+UP*.02,GILT)
		_tri(nose,wing,h+F*.142-UP*.064,BRASS)
		_line([bridge,h+u*.034+F*.144+UP*.042,h+u*.078+F*.112+UP*.051,h+u*.113+F*.057+UP*.06],.003,BRASS,true)
		for j in 15:
			var f:=j/15.
			var path:=[]
			for i in range(3 if j<12 else 0,15):
				var a:=PI*i/16.
				path.append(h+u*(.009+.119*f+.009*sin(a*2.))+UP*(.151-.089*f*f)*sin(a)+F*((.141-.075*f*f)*cos(a)-.018))
			path.append(h+u*(.073+f*.056)-F*.114-UP*(.14+.045*sin(j)))
			_strand(path,.014,ROOT.lerp(COPPER,.24+.21*cos(j*8.)),.15)
		_plait([h+u*.108+UP*.071+F*.063,h+u*.125+F*.047,h+u*.123-UP*.099+F*.057,h+u*.155-UP*(.165+.021*s)+F*.11,h+u*.141-UP*(.245+.035*s)+F*.164],.013,2.6)
		for j in 5:
			_strand([h+u*.107+F*.077+UP*.079,h+u*(.112+.004*j)+F*.085,h+u*.126+F*(.077+.008*j)-UP*.075,h+u*(.138+.007*cos(j))+F*.081-UP*(.115+.017*j)],.003,COPPER if j%2 else ROOT)
	_oval(h+X*.02+F*.151-UP*.086,.0065,.007,.003,Color('ffb619ff'),10)
	# A tarnished openwork diadem with one broken tine.
	_lathe(h,[[.058,.143,.157],[.078,.141,.156],[.091,.143,.157]],IRON,36)
	for j in 2: _loop(h+UP*(.058+j*.033),X*.143,F*.157,.004,GOLD,36)
	for i in 12:
		var ray:=F.rotated(UP,TAU*i/12)
		var v:=ray.cross(UP)
		var a:=h+UP*.076+ray*Vector3(.144,0,.158)
		var b:=a+UP*(.176 if i==0 else .049 if i==10 else .117+.041*cos(i*PI))+ray*.038
		for side in [-1,1]:
			_strand([a+v*side*.038,a.lerp(b,.23)+v*side*.02,a.lerp(b,.56)+v*side*.01,b],.007,GOLD)
		_blade(a-UP*.031,b,v*.012,BRASS)
		_oval(a+ray*.005,.009,.014,.009,RED)
	_begin("braid","head",h-F*.128)
	_plait([h-F*.108+UP*.073,h-F*.173,h-F*.266-X*.081-UP*.214,h-F*.34-X*.19-UP*.48,h-F*.432-X*.14-UP*.746],.033,4.7)

func _leg(s:int) -> void:
	var id := str(s)
	var hip := UP*1.03+X*s*.127
	var knee := hip-UP*.463
	var ankle := knee-UP*.455
	_begin("leg"+id,"hips",hip)
	_lathe(hip,[[-.47,.082,.085],[-.23,.112,.116],[-.08,.116,.107],[0,.092,.085]],BLACK)
	for i in 3:
		var a := knee+UP*(.072+.082*i)
		_lathe(a,[[0,.104,.117],[.012,.109,.122],[.096,.113,.115]],PLATE)
		_loop(a,X*.105,F*.118,.007,BRASS)
	_begin("shin"+id,"leg"+id,knee)
	_lathe(knee,[[-.474,.072,.079],[-.352,.064,.072],[-.143,.1,.109],[-.044,.091,.098]],PLATE)
	_blade(knee+F*.119,knee-UP*.445+F*.082,X*.038,GOLD)
	_oval(knee,.115,.115,.132,BRASS)
	_blade(knee+UP*.144+F*.104,knee-UP*.169+F*.122,X*.117,PLATE)
	_seal(knee+F*.149,.041)
	_blade(knee+X*s*.088,knee+X*s*.192+UP*.124,F*.058,GOLD)
	for i in 2: _loop(ankle+UP*(.06+i*.244),X*(.071+i*.027),F*(.078+i*.029),.013,HIDE)
	_begin("boot"+id,"shin"+id,ankle)
	_lathe(ankle,[[-.112,.091,.189,.091],[-.081,.094,.192,.09],[.009,.083,.14,.038],[.055,.066,.073]],BLACK)
	for i in 5:
		var a := ankle+F*(.042+i*.045)-UP*(.012+i*.014)
		_oval(a,.089-i*.005,.064-i*.008,.072,PLATE if i%2 else BRASS)
	_lathe(ankle,[[-.11,.091,.189,.091],[-.096,.093,.19,.09]],IRON,20)
	_loop(ankle-UP*.09+F*.09,X*.093,F*.192,.005,BRASS,24)

func _arm(s:int) -> void:
	var id := str(s)
	var u := X*s
	var a := UP*1.57+u*.273
	var b := a-UP*.344
	var c := b-UP*.344
	_begin("arm"+id,"body",a)
	_rod(a,b,.108,.073,BLACK)
	for i in 4:
		var w := .09+.014*i
		var k := a-UP*(.262-i*.069)
		_lathe(k,[[0,w,w],[.026,w+.003,w+.003],[.112,w-.012,w-.012]],PLATE if i!=2 else IRON,20)
		_loop(k,X*w,F*w,.005,GOLD,20)
		_loop(k+UP*.014,X*(w+.002),F*(w+.002),.003,BRASS,20)
		for j in 9:
			var ray:=F.rotated(UP,-s*(j-1)*.393)
			var rivet:=k+ray*(w+.004)+UP*.03
			_oval(rivet,.006,.006,.006,GOLD,6)
			_blade(rivet,rivet+UP*.038-ray*.005,ray.cross(UP)*.012,BRASS)
	_oval(a+UP*.039,.149,.122,.143,IRON,20)
	for j in 9:
		var ray:=F.rotated(UP,-s*j*PI/8)
		var k:=a+ray*.146
		var tip:=a+ray*(.148+.062*sin(j*PI/8))+UP*(.115+.068*sin(j*PI/8))
		_blade(k-UP*.045,tip,ray.cross(UP)*.046,PLATE)
		_strand([k,k+UP*.058+ray*.016,tip],.006,GOLD)
	_seal(a+F*.148,.048)
	_begin("elbow"+id,"arm"+id,b)
	_oval(b,.087,.091,.089,BLACK,16)
	_oval(b+u*.046,.061,.092,.093,IRON,16)
	_loop(b+u*.093,UP*.053,F*.053,.005,BRASS)
	_lathe(b,[[-.312,.067,.068],[-.216,.072,.076],[-.076,.102,.106],[-.035,.108,.108]],PLATE,20)
	_oval(c+UP*.028,.064,.063,.065,BLACK,16)
	_blade(b+u*.106+UP*.069,b+u*.076-UP*.304,F*.054,GOLD)
	for i in 4: _loop(b-UP*(.227+i*.023),X*.074,F*.076,.009,BRASS if i%2 else GOLD)
	_begin("wrist"+id,"elbow"+id,c)
	_oval(c+UP*.015+u*.014,.052,.053,.066,BLACK,16)
	for i in 4:
		var k := c+F*(i*.028-.042)
		var r:=.012+i*.001
		var knuckle:=k+u*.045-UP*.019
		var joint:=k+u*.012-UP*.045
		_strand([k+u*.035+UP*.032,knuckle,joint,k-u*.025-UP*.031,k-u*.032+UP*.002],r,HIDE,.76,9)
		_oval(knuckle,r*1.08,r,r,IRON)
		_rod(knuckle,joint,r*.98,r*.89,PLATE)
		_oval(joint,r,r,r,BLACK)
		_rod(k+u*.05+UP*.027,knuckle+u*.013,.003,.002,BRASS)
	_strand([c+UP*.037+F*.043,c-u*.032+UP*.028+F*.052,c-u*.047+F*.031,c-u*.039-UP*.023+F*.014],.02,HIDE,.68,10)
	_weapon(c,s==1)

func _weapon(c:Vector3,long:bool) -> void:
	var guard := c+F*(.112 if long else .093)
	var end := c-F*(.192 if long else .117)
	_rod(end,guard,.021,.021,HIDE)
	_oval(end,.034,.037,.049,BRASS,12)
	for i in 12:
		var a := end.lerp(guard,i/12.)
		_loop(a,X*.021,UP*.021,.002,BRASS,8)
	for s:int in [-1,1]:
		var v := UP*s
		var q := guard+v*(.146 if long else .086)
		_strand([guard,guard.lerp(q,.58)-F*.023,q-F*.015,q+v*.026+F*.056],.023,BRASS,.22,10)
		_blade(guard,guard+F*(.219 if long else .117),v*.036,GOLD)
		_oval(guard+X*s*.023,.012,.026,.032,RED)
	var prev := PackedVector3Array()
	for i in 65:
		var f := i/64.
		var k := guard+F*f*(1.43 if long else .53)
		var taper := 1.-smoothstep(.80,1.,f)
		k.y+=.054*f*f if long else -.104*f*f
		var w := (.043-.022*f)*taper*(1. if long else .78)
		var ridge:=X*.015*taper
		var row := PackedVector3Array([k-UP*w,k-UP*w*.69+ridge*.5,k+ridge,k+UP*w*.69+ridge*.5,k+UP*w,k+UP*w*.69-ridge*.5,k-ridge,k-UP*w*.69-ridge*.5])
		if i:
			for j in 8: _quad(prev[j-1],prev[j],row[j],row[j-1],EDGE if j in [0,1,4,5] else STEEL)
		if i>2 and i<46:
			for side:int in [-1,1]:
				var p:=k+ridge*side
				_rod(p,p-F*(.023 if long else .009),.0028,.0028,IRON)
				if i%4==0: _blade(p-F*.017,p+F*.017,UP*.007,BRASS)
		prev=row

func _mantle(s:int) -> void:
	var a := UP*1.664-F*.113+X*s*.151
	_begin("cape"+str(s),"body",a)
	var prev := PackedVector3Array()
	for j in 19:
		var f := j/18.
		var row := PackedVector3Array()
		for i in 21:
			var u := i/20.
			var x := .294*u+f*(.15*smoothstep(.21,1.,f)+.375*u)
			var y := 1.677-f*1.574+pow(f,7)*(.16*u+.036*sin(i*14.)+.027*(i%2))
			var z := .17+.48*f*f+.088*sin(f*PI)+(.034+f*.058)*cos(u*24.+f*2.)-.082*u
			var k := Vector3(s*x,y,z)
			row.append(k)
			if j and i: _quad(prev[i-1],prev[i],k,row[i-1],SILK if i%5==1 or j==17 else TEAL)
			if j and i in [1,3,17,19]: _rod(prev[i],k,.004,.004,GOLD if i in [1,19] else BRASS)
			if j and i in [2,3,18,19]:
				var a0:=prev[i-1] if (i+j)%2 else prev[i]
				var b0:=k if (i+j)%2 else row[i-1]
				_rod(a0,b0,.003,.003,GILT)
			if j in [16,17] and i: _rod(row[i-1],k,.005,.005,BRASS)
			# Gilt feather barbs couched directly along the folds.
			if j and i in range(5,16):
				var rank:=j-absi(i-10)
				if rank in [1,3,5]:
					var start:=prev[i-1] if i>10 else prev[i]
					var end:=k if i>10 else row[i-1]
					_rod(start-F*.009,end-F*.009,.006,.006,GOLD)
					_blade(start-F*.01,end-F*.01,X*.019,GILT)
			if j in range(5,13) and i==10:
				_rod(prev[i],k,.007,.007,GOLD)
				_blade(prev[i],k,X*.015,GILT)
		prev=row

# Seekable three-beat cut, offhand hook, returning execution stroke.
func animate(pose:String,p:float,t:float) -> void:
	if not base: return
	p=clampf(p,0,1)
	var run := float(pose=="run")
	var wind := smoothstep(0,1,p) if pose=="wind" else 0.
	var cut := 0.
	var hook := 0.
	var finish_cut := 0.
	if pose=="strike":
		wind=1.-smoothstep(.04,.31,p)
		cut=smoothstep(.04,.31,p)*(1.-smoothstep(.58,.82,p))
		hook=smoothstep(.29,.49,p)*(1.-smoothstep(.52,.71,p))
		finish_cut=smoothstep(.58,.79,p)*(1.-smoothstep(.8,1.,p))
	var hit := cut+finish_cut
	var hurt := sin(PI*pow(p,.61)) if pose=="hurt" else 0.
	var dead := smoothstep(0,1,p) if pose=="dead" else 0.
	var breath := sin(t*2.55)*(1.-dead)
	var phase := t*10.
	var stride := sin(phase)*run
	var twist := .61*wind-.59*cut+.92*hook+.39*finish_cut+.15*stride
	var pitch := .017*breath-.19*run+.13*wind-.24*hit-.13*hook+.39*hurt
	var bend := .34*wind+.28*hit+.19*hook
	rig.hips.position=origin.hips-UP*(.045+.29*bend+.76*dead+.042*run)+F*(.158*hit-.09*wind-.14*hurt)
	rig.hips.rotation.x=dead*1.53
	rig.body.rotation=Vector3(pitch,twist,.13*hurt-.09*hook)
	rig.head.rotation=Vector3(-pitch*.65-.094*wind+.19*hurt,-twist*.79+.046*sin(t*1.42)*(1.-dead),.03*breath)
	rig.braid.rotation=Vector3(-.09*breath-.53*run-.26*hit+.42*dead,0,.17*breath-.42*twist)
	for s:int in [-1,1]:
		var id := str(s)
		var knee := run*maxf(0.,cos(phase)*s)
		var thigh := .11+.125*s+.64*stride*s+.48*knee+bend
		var shin := -.22-.97*knee-2.*bend
		rig["leg"+id].rotation=Vector3(thigh,-.14*s,.123*s)
		rig["shin"+id].rotation.x=shin
		rig["boot"+id].rotation.x=-thigh-shin-.28*knee
		# Solve both legs against fixed sole marks through the weight shift.
		if run==0 and dead==0:
			var leg:Node3D=rig["leg"+id]
			var foot:=Vector3(.237*s,.112,-.143*s)
			var delta:Vector3=foot-rig.hips.position-leg.position
			var reach:=clampf(delta.length(),.01,.918)
			var axis:=delta.normalized()
			var right:=axis.cross(F.rotated(UP,-.21*s)).normalized()
			var hinge:=acos(clampf((reach*reach-.463*.463-.455*.455)/(2*.463*.455),-1.,1.))
			var lift:=atan2(.455*sin(hinge),.463+.455*cos(hinge))
			leg.basis=Basis(right,-axis,right.cross(-axis))*Basis(X,lift)
			var calf:Node3D=rig["shin"+id]
			calf.rotation.x=-hinge
			rig["boot"+id].basis=(leg.basis*calf.basis).inverse()*Basis(UP,-.21*s)
		rig["cape"+id].rotation=Vector3(-.054*breath-.56*run-.2*hit-pitch+.32*dead,-twist*.66,.047*s*sin(t*3+s)+.09*s*run)
		var arm := Vector3(-.13-.43*stride*s+.05*breath+.42*hurt,0,.24*s)
		var elbow := .73
		var blade := Vector3(-.43,-.57,.12)
		if s==1:
			arm+=Vector3(1.62*wind+1.72*hit,-.48*wind+.92*cut-.43*finish_cut,.58*wind+.27*finish_cut)
			elbow+=.53*wind-.48*hit
			blade+=Vector3(1.49*wind+.24*cut+.42*finish_cut,-.48*wind+1.11*cut-.08*finish_cut,1.31*cut-.96*finish_cut)
		else:
			arm+=Vector3(.36+1.53*hook-.36*hit,.15-.64*hook,-.4*wind-.29*hit)
			elbow+=.34-.83*hook
			blade=Vector3(.43-.63*hook,.52-.81*hook,-.67)
		rig["arm"+id].rotation=arm.lerp(Vector3(-.12,0,.94*s),dead)
		rig["elbow"+id].rotation.x=lerpf(elbow,.22,dead)
		var fore:Node3D=rig["elbow"+id]
		rig["wrist"+id].basis=fore.global_basis.inverse()*base.global_basis*Basis.from_euler(blade.lerp(Vector3(-.05,-1.29*s,.12),dead)+Vector3(.041*breath+.24*run,.2*hurt,0))

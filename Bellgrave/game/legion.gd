extends Node3D

# The black levy. Author in a common two-unit space, then scale the rig,
# never the gameplay node. Each pivot owns a single vertex-painted surface.
var kind := 0
const HEIGHT = [1.91,1.82,1.86,2.08,3.4,1.72]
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
const HIDE = Color("623d3134")
const SKIN = Color("bb896a20")
const STEEL = Color("232631b0")
const CLOTH = [Color("22243123"),Color("46223924"),Color("34464320"),Color("65213127"),Color("8d102624"),Color("92705221")]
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
var wool:Color
var plate:Color
var trim:Color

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
 ALBEDO=COLOR.rgb*(.88+.25*grain);
 METALLIC=.57*metal;
 ROUGHNESS=.81-.42*metal+.14*grain;
 EMISSION=COLOR.rgb*(.05+rim*(.16+.24*metal)+step(.95,COLOR.a)*5.);
}
"""
		_muster()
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
	surface.set_color(Color(col.r*shade,col.g*shade,col.b*shade,col.a).srgb_to_linear())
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

func _muster() -> void:
	wool=CLOTH[kind]
	plate=[STEEL,STEEL,HIDE,IRON,STEEL,wool][kind]
	trim=GOLD if kind in [3,4] else (BONE if kind in [2,5] else EDGE)
	_begin("body","",UP*1.02)
	var wide:float=[1.,.91,.92,1.06,1.17,.87][kind]
	_lathe(ZERO,[[.89,.2,.144],[1.14,.156,.122],[1.32,.19,.152],[1.49,.244*wide,.17,.012],[1.59,.238*wide,.124],[1.68,.084,.085]],plate,16)
	_lathe(ZERO,[[.7,.256,.19],[.935,.224,.16],[1.13,.169,.134]],wool,28,.095)
	for i in 3:
		var y:=1.15+i*.064
		var w:=.185+i*.012
		_lathe(ZERO,[[y,w,.154+i*.009],[y+.012,w,.154+i*.009],[y+.078,w-.009,.144+i*.009]],plate if i%2 else plate.lightened(.055),14)
		if kind in [0,3,4]: _lathe(ZERO,[[y,w,.155+i*.009],[y+.007,w,.155+i*.009]],trim,14)
	_lathe(ZERO,[[1.061,.194,.158],[1.148,.187,.15]],HIDE if kind!=5 else WOOL)
	_loop(UP*1.103+F*.16,X*.053,UP*.036,.009,trim,8)
	_rod(UP*1.1+F*.16,UP*1.1+F*.17+X*.061,.007,.006,trim)
	for s:int in [-1,1]:
		var u:=X*s
		var brooch:=UP*1.56+u*.174+F*.118
		_oval(brooch,.038,.041,.019,trim,8)
		_oval(brooch+F*.015,.022,.023,.011,RED,6)
		_line([brooch,u*.109+UP*1.47+F*.163,UP*1.413+F*.19],.012,trim)
		if kind in [0,3,4]:
			for i in 3:
				var c:=UP*(.82+i*.083)+u*.146+F*(.143-i*.009)
				_quad(c-u*.091-UP*.058,c+u*.086-UP*.027-F*.068,c+u*.067+UP*.066-F*.05,c-u*.081+UP*.062,plate.lightened(i*.04))
				_rod(c-u*.091-UP*.058,c+u*.086-UP*.027-F*.068,.007,.006,trim)
				_oval(c-u*.066-UP*.033,.01,.01,.01,GOLD,5)
		else:
			_oval(UP*.992+u*.192+F*.083,.074,.099,.067,HIDE)
			_oval(UP*1.03+u*.194+F*.102,.073,.055,.061,BRASS)
	_lathe(ZERO,[[1.58,.192,.156],[1.64,.156,.143],[1.716,.125,.117]],wool,20,.08)
	for i in 3: _oval(UP*(1.615+i*.03)+F*(.098+i*.014),.151-i*.012,.049,.077,wool.lightened(.034*i))
	if kind in [0,3,4]:
		_blade(UP*1.5+F*.188,UP*1.25+F*.181,X*.034,trim)
		_rod(UP*1.449+F*.192-X*.071,UP*1.449+F*.192+X*.071,.009,.009,trim)
	if kind in [1,3,4,5]: _mantle()
	if kind==4: _gallows()
	if kind==2:
		var end:=UP*1.77-X*.322-F*.19
		_rod(UP*.99+X*.127-F*.151,end,.074,.104,HIDE)
		_rod(end,end+UP*.027,.109,.11,BRASS)
		for i in 7:
			var tail:=end+Vector3(-.062+i*.02,0,.04*sin(i*3.))
			var tip:=tail+Vector3(-.154+i*.011,.218+.038*sin(i*2.),0)
			_rod(tail,tip,.006,.006,BONE,5)
			_blade(tip,tip.lerp(tail,.47),X*.019,IVORY)
	if kind==5:
		# A tied parcel clutched close; undyed linen over a russet travel coat.
		var parcel:=UP*1.281+F*.249
		_oval(parcel,.156,.143,.106,Color("64332817"),12)
		for s:int in [-1,1]:
			_loop(parcel+X*s*.051,UP*.137,F*.106,.009,BONE,12)
		_lathe(ZERO,[[.563,.258,.191],[.65,.263,.202],[1.05,.198,.154]],Color("79503919"),24,.093)
		_lathe(ZERO,[[.59,.264,.2],[.608,.266,.203]],BONE,24,.093)
		_oval(UP*1.348-F*.227,.24,.294,.133,HIDE)
		_rod(UP*1.574-F*.218-X*.289,UP*1.574-F*.218+X*.289,.108,.108,BONE,12)
		for s:int in [-1,1]:
			_loop(UP*1.574-F*.218+X*s*.165,UP*.112,F*.112,.016,HIDE)
	_face()
	for s:int in [-1,1]:
		_limbs(s,wide)

func _mantle() -> void:
	var length:float=[0,.82,0,1.26,1.42,1.08][kind]
	for j in range(-10,10):
		var pair:=[]
		for k in [j,j+1]:
			var x:float=k*.1
			var depth:=.055*cos(k*PI)
			pair.append([Vector3(x*.27,1.623,.11-.11*x*x),Vector3(x*.31,1.36,.212+depth-.208*x*x),Vector3(x*.405,1.,.295+depth-.21*x*x),Vector3(x*.5+.07,1.62-length+.106*sin(k*8.)+.06*x*x,.423+depth-.239*x*x)])
		for i in 3:
			_quad(pair[0][i],pair[1][i],pair[1][i+1],pair[0][i+1],wool.lightened(.042) if j%2 else wool)
		if abs(j)==9: _line(pair[0],.009,trim)

func _face() -> void:
	var c:=UP*1.846+F*.064
	_begin("head","body",UP*1.692)
	var helm:=kind in [0,3,4]
	var shell:=plate if helm else wool
	_lathe(c,[[-.172,.122,.107],[-.018,.136,.135],[.076,.123,.137],[.13,.081,.088],[.154,0,0]],shell,16)
	_lathe(c,[[-.145,.053,.081,.048],[-.093,.09,.104,.044],[.031,.114,.118,.037],[.082,.096,.083,.038]],SKIN if kind in [2,5] else BLACK,14)
	for s:int in [-1,1]:
		var u:=X*s
		var eye:=c+u*.048+F*.148
		_rod(eye-u*.034-UP*.009,eye+u*.034+UP*.008-F*.021,.013,.016,BLACK)
		_rod(eye-u*.021+F*.01,eye+u*.014+F*.004+UP*.006,.004,.003,EYE if kind in [1,4] else IVORY)
		if kind in [2,5]:
			_oval(eye+F*.009,.006,.006,.006,BLACK,6)
			_blade(eye-u*.038+UP*.009,eye+u*.058+UP*.023-F*.031,UP*.011,HIDE)
			for j in 3:
				_blade(c+u*(.069+j*.014)+UP*.075+F*.107,c+u*(.067+j*.018)-UP*(.104+.033*j)+F*.116,u*.022,HIDE if kind==2 else BONE)
		else:
			_blade(eye+UP*.028-u*.054+F*.023,eye+u*.088+UP*.055-F*.108,UP*.036,trim if kind==1 else IRON)
			_blade(c+u*.115+F*.085,c+u*.069-UP*.156+F*.113,u*.042,plate)
		if kind==1:
			_blade(c+u*.086+UP*.038,c+u*.151+UP*.237-F*.018,u*.049,BONE)
			_blade(c+u*.079+UP*.054+F*.011,c+u*.145+UP*.214,u*.028,BLACK)
			_blade(eye+u*.059-F*.047,c+u*.034+F*.242-UP*.087,UP*.045,IVORY)
			for j in 4:
				var fang:=c+u*(.057-j*.007)+F*(.168+j*.022)-UP*.087
				_rod(fang,fang-UP*(.055 if j==2 else .026),.011,0,IVORY)
	if kind in [2,5]:
		_blade(c+UP*.022+F*.154,c-UP*.063+F*.191,X*.018,SKIN.lightened(.11))
		_rod(c-UP*.082+F*.151-X*.031,c-UP*.082+F*.151+X*.031,.005,.004,HIDE)
		if kind==5: _blade(c-UP*.094+F*.138,c-UP*.213+F*.146,X*.067,BONE)
		_lathe(c,[[.041,.13,.166],[.09,.121,.148],[.153,.043,.052],[.158,0,0]],wool,16,.046)
	elif kind==1:
		_rod(c+F*.132,c+F*.254-UP*.077,.071,.041,BONE)
		_oval(c+F*.255-UP*.067,.044,.029,.029,BLACK)
	else:
		_lathe(c,[[-.152,.078,.111,.031],[-.055,.119,.162,.023],[-.017,.125,.152,.022]],plate,14)
		_blade(c+UP*.114+F*.109,c-UP*.145+F*.15,X*.019,trim)
		for i in range(-3,4):
			var v:=c+X*i*.021+F*(.187-.004*i*i)-UP*.041
			_rod(v,v-UP*.076-F*.024,.006,.004,BLACK,5)
		_lathe(c,[[.025,.149,.177],[.038,.151,.18],[.055,.126,.143]],trim)
		if kind==0: _lathe(c,[[.02,.192,.207],[.035,.192,.207],[.081,.118,.131]],STEEL,16)
		if kind==3:
			for j in 10:
				_line([c+UP*.116,c+UP*(.292-j*.01)-F*j*.012,c+UP*(.265-j*.014)-F*.256,c-UP*(.108+j*.02)-F*(.245+j*.012)],.046,RED.lightened(.018*j),true)
		if kind==4:
			for i in range(-3,4):
				var v:=c+X*i*.036+F*(.146-.008*i*i)+UP*.039
				_blade(v,v+UP*(.113-.009*absf(i))+X*i*.012,X*.022,BRASS)

func _limbs(s:int,wide:float) -> void:
	var u:=X*s
	var k:=str(s)
	var hip:=u*.111*wide+UP*.98
	var knee:=u*.143*wide+UP*.544+F*.046
	var foot:=u*.185*wide
	_begin("leg"+k,"body",hip)
	_rod(hip,knee,.129,.085,WOOL,10)
	_rod(hip.lerp(knee,.61),hip.lerp(knee,.69),.109,.106,HIDE,10)
	_begin("shin"+k,"leg"+k,knee)
	_lathe(foot,[[0,.082,.168,.066],[.032,.084,.17,.066],[.083,.08,.159,.065],[.137,.067,.095,.006],[.19,.063,.073],[.342,.09,.098],[.459,.081,.097,.014],[.546,.074,.076,.039]],HIDE if kind in [2,5] else BLACK,10)
	_lathe(foot,[[0,.084,.172,.066],[.025,.085,.172,.066]],BLACK,10)
	_oval(knee,.092,.097,.094,plate)
	_blade(knee+F*.129+UP*.047,foot+F*.089+UP*.125,u*.067,plate.lightened(.09))
	for y:float in [.146,.194,.409]:
		_lathe(foot,[[y,.09,.099,.012],[y+.024,.09,.1,.012]],HIDE if kind!=5 else BONE,10)
		_oval(foot+UP*(y+.012)+u*.081+F*.04,.01,.015,.017,trim,5)
	var shoulder:=UP*1.529+u*.252*wide
	var elbow:=UP*1.194+u*.336*wide-F*.024
	var hand:=UP*1.017+u*.32*wide+F*.25
	if s==1 and kind in [0,3,4]: hand=UP*1.197+u*.394*wide+F*.311
	if s==-1 and kind==3: hand=UP*1.196+u*.244+F*.289
	if kind==1: hand=UP*.955+u*.399+F*.199
	if kind==5: hand=UP*1.294+u*.119+F*.289
	if kind==2:
		elbow=Vector3(-.185,1.513,-.324) if s<0 else Vector3(.371,1.556,.089)
		hand=Vector3(-.109,1.537,-.667) if s<0 else Vector3(.125,1.56,-.182)
	_begin("arm"+k,"body",shoulder)
	_rod(shoulder,elbow,.101,.071,wool,10)
	_oval(shoulder,.121*wide,.115,.129,plate)
	if kind in [0,3,4]:
		for i in 3:
			var r:=wide*(.139-i*.009)
			var at:=shoulder+u*i*.032-UP*i*.066
			_lathe(at,[[-.038,r,.151],[-.009,r,.15],[.078,r*.74,.109],[.121,0,0]],plate.lightened(.04*(2-i)))
			_lathe(at,[[-.04,r+.003,.154],[-.026,r+.003,.154]],trim)
			_oval(at+F*.15-UP*.009,.012,.012,.009,GOLD,5)
		if kind==4:
			for i in 3: _blade(shoulder+u*.073+F*(.077-i*.079),shoulder+u*(.196+i*.023)+UP*.208+F*(.101-i*.099),X*.056,IRON)
	_begin("wrist"+k,"arm"+k,elbow)
	_oval(elbow,.078,.082,.082,plate)
	_rod(elbow,hand,.081,.048,plate,10)
	for i in 4:
		var f:=.176+i*.192
		var r:=.087-.032*f
		_rod(elbow.lerp(hand,f),elbow.lerp(hand,f+.069),r,r,trim if i in [0,3] else HIDE)
	var glove:=SKIN if kind==5 else HIDE
	_oval(hand,.061,.078,.069,glove)
	for i in 4:
		var v:=hand+UP*(.042-.028*i)+F*.054
		_rod(v-u*.038,v+u*.026,.016,.015,glove.lightened(.087),5)
	_oval(hand-u*.043+F*.034,.022,.046,.023,glove)
	if kind==5: return
	_begin("grip"+k,"wrist"+k,hand)
	if kind==0 and s==1:
		_rod(hand-UP*1.165,hand+UP*1.49,.023,.018,HIDE,10)
		_rod(hand-UP*1.165,hand-UP*1.04,.032,.024,IRON)
		_rod(hand+UP*1.237,hand+UP*1.484,.024,.035,IRON)
		_blade(hand+UP*1.398,hand+UP*1.901,X*.066,EDGE)
		for j in [-1,1]: _blade(hand+UP*1.36,hand+UP*1.492+X*j*.122,UP*.029,IRON)
		for i in 5: _blade(hand+UP*1.31,hand+X*(.15+.044*i)+UP*(.994+.091*i),UP*.066,RED)
	elif kind==1 or (kind==3 and s==1):
		var d:Vector3=(u*.37-UP*.71+F*.62).normalized() if kind==1 else UP
		var h:=u*.88+UP*.42 if kind==1 else X
		var guard:=hand+d*.127
		_rod(hand-d*.155,guard,.023,.024,HIDE)
		_oval(hand-d*.156,.04,.046,.04,trim)
		_rod(guard-h*.142,guard+h*.142,.018,.018,trim)
		_blade(guard-d*.077,guard+d*(.525 if kind==1 else .96),h*.05,EDGE)
	elif kind==2 and s==-1:
		for j:int in [-1,1]:
			var end:=hand+UP*j*.924-F*.171
			_line([hand,hand+UP*j*.351+F*.034,hand+UP*j*.633-F*.021,hand+UP*j*.81-F*.124,end],.019,HIDE)
			_rod(end,end-UP*j*.088+F*.038,.013,.018,BONE)
			_rod(end,Vector3(.125,1.56,-.182),.003,.003,IVORY,4)
		_rod(hand-UP*.136,hand+UP*.136,.026,.026,BRASS)
	elif kind==2:
		var tip:=Vector3(-.215,1.555,-.91)
		_rod(hand,tip,.007,.007,BONE)
		_blade(tip.lerp(hand,.098),tip,X*.019,EDGE)
	elif kind==3: _shield(hand+F*.115)
	elif kind==4 and s==1: _axe(hand)
	else: _loop(hand,UP*.077,F*.064,.008,IRON,10)

func _shield(c:Vector3) -> void:
	var outline:=[Vector2(0,.54),Vector2(.338,.446),Vector2(.324,-.131),Vector2(.216,-.396),Vector2(0,-.664),Vector2(-.216,-.396),Vector2(-.324,-.131),Vector2(-.338,.446)]
	for i in 8:
		var a:Vector3=c+X*outline[i-1].x+UP*outline[i-1].y
		var b:Vector3=c+X*outline[i].x+UP*outline[i].y
		_tri(c+F*.104,a,b,STEEL if i%2 else WOOL)
		_quad(a,b,b-F*.046,a-F*.046,IRON)
		_rod(a,b,.024,.024,GOLD)
		for j in 4: _oval(a.lerp(b,j*.25)+F*.022,.011,.011,.012,IVORY,5)
	_oval(c+F*.108,.117,.117,.07,BRASS)
	_loop(c+F*.133,X*.111,UP*.111,.009,GOLD)
	for s:int in [-1,1]:
		_blade(c+F*.121,c+UP*s*.507+F*.041,X*.048,GOLD)
		for i in 4: _blade(c+F*.123+UP*(.031-i*.06),c+X*s*(.291-i*.029)+UP*(.313-i*.109)+F*.05,UP*.041,GOLD)

func _axe(h:Vector3) -> void:
	var a:=h+UP*.802
	_rod(h-UP*.72,a+UP*.161,.032,.039,HIDE,10)
	for j in 12: _rod(h+UP*(j*.107-.583),h+UP*(j*.107-.559),.043,.043,BRASS)
	_blade(a-UP*.072,a+UP*.367,X*.055,EDGE)
	_blade(a+X*.03,a-X*.266+UP*.092,UP*.077,IRON)
	var rim:=[Vector2(.397,.306),Vector2(.483,.167),Vector2(.5,-.044),Vector2(.435,-.273),Vector2(.312,-.438)]
	for i in 4:
		var b:Vector3=a+X*rim[i].x+UP*rim[i].y
		var c:Vector3=a+X*rim[i+1].x+UP*rim[i+1].y
		var root:=a+UP*(.131-.067*i)
		_quad(root,root-UP*.067,c,b,IRON)
		_quad(b+F*.002,c+F*.002,c.lerp(root,.17)+F*.002,b.lerp(root,.17)+F*.002,EDGE)
		for j in 6:
			var v:=b.lerp(c,j/6.)+F*.004
			_tri(v,v.lerp(c,.26),v.lerp(root,.14+.32*absf(sin(i*43+j*8.))),GORE if j%2 else RED)
	_oval(a,.089,.14,.068,BRASS)
	_loop(a+F*.06,X*.047,UP*.079,.008,GOLD)

func _gallows() -> void:
	var crossbar:=UP*2.218-F*.193
	_rod(crossbar-X*.686,crossbar+X*.686,.064,.064,IRON,4)
	for s:int in [-1,1]:
		var u:=X*s
		var v:=crossbar+u*.295
		_rod(v-UP*.812,v+UP*.093,.064,.064,STEEL,4)
		_rod(v-UP*.232,v+u*.229,.036,.036,IRON,4)
		for i in 3:
			_rod(v-UP*i*.271,v-UP*i*.271+UP*.032,.071,.071,BRASS,4)
		_blade(v,v+UP*.223,u*.054,IRON)
		var hook:=crossbar+u*.593
		_rod(hook,hook-UP*.28,.014,.014,BONE)
		for i in 6: _rod(hook-UP*(.19+i*.016),hook-UP*(.205+i*.016),.027,.027,HIDE if i%2 else BONE)
		_loop(hook-UP*.389,X*.082,UP*.121,.015,BONE)
		_chain(v-UP*.62+F*.272,UP*1.267+F*.172,.104,10)
	for i in range(-8,9):
		var x:=i*.023
		var z:=.187-.73*x*x
		var hem:=Vector3(x,.434+.146*absf(sin(6.6*i)), -z-.037)
		var top:=Vector3(x,1.074,-z+.032)
		_quad(top-X*.014,top+X*.014,hem+X*.016,hem-X*.016,wool.lightened(.034*(i%3)))
		_tri(hem-X*.016+F*.002,hem+X*.016+F*.002,hem.lerp(top,.17+.45*absf(sin(i*17.)))+F*.002,Color("400e1912"))

# Seekable poses; leave gameplay placement and facing untouched.
func animate(pose:String,p:float,t:float) -> void:
	if not base: return
	p=clampf(p,0,1)
	var wind:=smoothstep(0,1,p) if pose=="wind" else 0.
	var hit:=0.
	if pose=="strike":
		wind=1.-smoothstep(0,.32,p)
		hit=smoothstep(0,.33,p)*(1.-smoothstep(.41,1,p))
	var hurt:=sin(PI*pow(p,.61)) if pose=="hurt" else 0.
	var dead:=smoothstep(0,1,p) if pose=="dead" else 0.
	var breath:=sin(t*2.86)*(1.-dead)
	var run:=float(pose=="run")
	var phase:=t*(12. if kind==1 else (7. if kind in [3,4] else 9.6))
	var step:=sin(phase)*run
	var crouch:=.38 if kind==1 else (.19 if kind==5 else .04)
	var pitch:=-crouch*.52-.186*run+.137*wind-.234*hit+.32*hurt+.011*breath
	var twist:=.105*step-.43*wind+.41*hit
	if kind==2:
		twist=.045*step
		pitch=-.11*run+.14*hurt+.031*hit
	rig.body.position=origin.body+UP*(-.84*dead-.044*absf(step)-.067*wind-.026*hit-.34*crouch*crouch)+F*(.206*hit-.1*wind-.146*hurt)
	rig.body.rotation=Vector3(pitch+1.51*dead,twist,.136*hurt+.09*dead)
	rig.head.rotation=Vector3(-pitch*.74+.11*hurt-.16*wind,-twist*.78+.059*sin(t*1.3)*(1.-dead),.027*breath)
	for s:int in [-1,1]:
		var k:=str(s)
		var bend:=maxf(0.,cos(phase)*s)*run
		var knee:=crouch+.354*wind+.211*hit+.46*bend
		rig["leg"+k].rotation=Vector3(.546*step*s+knee-pitch,-twist*.91-s*.12,s*.143*dead)
		rig["shin"+k].rotation.x=-2.*knee
		var arm:=Vector3(-.43*step*s+.33*hurt,.0,s*(.043+.13*dead))
		var wrist:=Vector3(.036*breath,0,0)
		var grip:=Vector3.ZERO
		if kind==2:
			wrist.x=0.
			arm=Vector3(-.28*(1.-wind-hit)-.16*run,.065*hit*s,0)
			if s==1: wrist.y=.34*hit
			arm.z=0.
		elif kind==1:
			arm.x+=1.16*hit+.38*wind
			arm.z+=s*(.38*wind+.28*hit)
			wrist.y=s*(.41*hit-.47*wind)
			grip.x=.72*hit
		elif s==1 and kind==0:
			arm.x=.07*step-.481*wind+1.09*hit
			grip.x=-.43-1.09*wind-2.04*hit-.23*run
		elif s==1 and kind in [3,4]:
			arm.x=.088*step+1.96*wind+.8*hit
			arm.z+=.36*wind
			if kind==4: grip.z=-.39*(1.-wind-hit)
			grip.x=-.29-1.42*wind-2.13*hit
		elif kind==3: arm.x=.19*wind+.11*hit
		elif kind==5: arm.x=.13*step*s+.24*hurt
		rig["arm"+k].rotation=arm
		rig["wrist"+k].rotation=wrist
		if kind!=5:
			rig["grip"+k].rotation=grip
			if kind==2 and s==1: rig["grip"+k].visible=hit<.45

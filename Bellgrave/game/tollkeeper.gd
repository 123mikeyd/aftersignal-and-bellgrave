extends Node3D

# The Empty Office. The figure wearing the crown is hollow; the clapper is alive.
var kind := 5
var current_phase := 1
const U = Vector3.UP
const F = Vector3.FORWARD
const X = Vector3.RIGHT
const O = Vector3.ZERO
const IRON = Color('474755bd')
const EDGE = Color('aaacb7b8')
const SOOT = Color('19141f69')
const BRASS = Color('896037c2')
const GOLD = Color('e2b36abf')
const ASH = Color('97655012')
const BLOOD = Color('831d3017')
const SCAR = Color('ce514122')
const FIRE = Color('ff6c21ff')
const LIGHT = Color('ffce66ff')
const GLASS = [Color('137e94ff'),Color('bc203aff'),Color('284ababf'),Color('f7a639ff')]
const ARC = TAU/16.
static var meshes := {}
static var finish: ShaderMaterial
var st: SurfaceTool
var offset: Vector3
var body: Node3D
var halo: Node3D
var mask: Node3D
var heart: Node3D
var head: Node3D
var legs: Array[Node3D] = []
var plates: Array[Node3D] = []
var arms: Array[Node3D] = []
var hands: Array[Node3D] = []
var wings: Array[Node3D] = []
var bells: Array[Node3D] = []
var previous := 1
var epoch := -1.0
var changing := false

func _ready() -> void:
	if not finish:
		finish = ShaderMaterial.new()
		finish.shader = Shader.new()
		finish.shader.code = """shader_type spatial;
render_mode cull_disabled;
varying vec3 q;
void vertex(){q=VERTEX;}
void fragment(){
 vec3 c=COLOR.rgb;
 float m=COLOR.a;
 float grain=fract(sin(dot(floor(q*137.),vec3(23.1,52.7,9.4)))*4375.1);
 float x=atan(q.x,-q.z)*32.; float y=q.y*18.;
 float scroll=sin(x+1.8*sin(y))+cos(y*2.+1.3*cos(x));
 float etch=(1.-smoothstep(.05,.06+fwidth(scroll),abs(scroll-.28)))*step(.5,m);
 float hot=step(.96,m);
 float stain=.5+.25*sin(21.*q.x+sin(q.y*29.)+q.z*17.)+.25*cos(34.*q.y+2.*sin(q.z*24.)+q.x*8.);
 float pit=smoothstep(.62,.91,stain*.76+grain*.24);
 float metal=step(.5,m)*(1.-hot);
 float skin=1.-step(.36,m);
 c=mix(c,pow(c,vec3(1.85,1.96,1.9)),skin);
 c=mix(c,vec3(.028,.065,.055),metal*pit*.85);
 c*=1.-skin*(.18*stain+.39*pit);
 ALBEDO=c*(.77+.25*grain-.63*etch)+vec3(.045,.024,.012)*etch;
 METALLIC=m*(1.-hot)*.85;
 ROUGHNESS=.36+.14*grain+.21*etch+.21*pit+.17*skin;
 EMISSION=c*(hot*(.84+.19*grain)+.034);
}"""
	body = Node3D.new()
	add_child(body)
	body.position = U*3
	# All authored coordinates are in metres from ground; each surface is pivot local.
	_part(body,'frame',U*3,U*3,_frame)
	halo = _part(body,'crucible',U*4.46,U*3,_crucible)
	mask = _part(body,'veil',U*4.25,U*3,_veil)
	heart = _part(body,'prisoner',U*2.5,U*3,_prisoner)
	head = _part(heart,'witness',U*3.26+F*.38,U*2.5,_witness)
	for i in 16:
		var plate := _part(body,'casting',U*3,U*3,_casting)
		plates.append(plate)
	for s:int in [-1,1]:
		var suffix := str(s)
		legs.append(_part(self,'leg'+suffix,U*1.59+X*s*.48,O,_leg.bind(s)))
		wings.append(_part(body,'choir'+suffix,U*3.84+X*s*.56,U*3,_choir.bind(s)))
		for j in 3:
			var key := suffix+'_'+str(j)
			var shoulder := Vector3(.78*s,4.04-j*.61,.1-j*.12)
			var wrist := Vector3(s*[1.76,2.52,1.84][j],[4.67,2.94,1.48][j],-.64-j*.22)
			var arm := _part(body,'arm'+key,shoulder,U*3,_arm.bind(s,j,shoulder,wrist))
			arms.append(arm)
			hands.append(_part(arm,'hand'+suffix,wrist,shoulder,_hand.bind(s,wrist)))
			var hook := Vector3(s*(2.04+j*.36),4.07+j*.12,.73)
			bells.append(_part(wings.back(),'chime'+str(j),hook,U*3.84+X*s*.56,_chime.bind(j,hook)))
	animate('idle',0,0)

func _part(parent:Node3D,key:String,pivot:Vector3,origin:Vector3,build:Callable) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	parent.add_child(part)
	part.position = pivot-origin
	if not meshes.has(key):
		offset = pivot
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		build.call()
		st.index()
		meshes[key] = st.commit()
		st = null
	part.mesh = meshes[key]
	part.material_override = finish
	return part

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color) -> void:
	st.set_normal((c-a).cross(b-a).normalized())
	st.set_color(col)
	st.add_vertex(a-offset)
	st.add_vertex(b-offset)
	st.add_vertex(c-offset)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color) -> void:
	_tri(a,b,c,col)
	_tri(a,c,d,col)

func _rod(a:Vector3,b:Vector3,r:float,h:float,col:Color,n:=7) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(X if absf(axis.x)<.9 else U).normalized()
	var v := axis.cross(u)
	var prev := u
	for i in range(1,n+1):
		var d := u*cos(TAU*i/n)+v*sin(TAU*i/n)
		_tri(a,a+prev*r,a+d*r,col)
		_tri(b,b+d*h,b+prev*h,col)
		_quad(a+prev*r,b+prev*h,b+d*h,a+d*r,col)
		prev=d

func _orb(a:Vector3,size:Vector3,col:Color,n:=10) -> void:
	for j in 6:
		var lo := PI*(j/6.-.5)
		var hi := lo+PI/6
		var prev := F
		for i in range(1,n+1):
			var d := F.rotated(U,TAU*i/n)
			_quad(a+size*(U*sin(lo)+prev*cos(lo)),a+size*(U*sin(hi)+prev*cos(hi)),a+size*(U*sin(hi)+d*cos(hi)),a+size*(U*sin(lo)+d*cos(lo)),col)
			prev=d

func _blade(a:Vector3,b:Vector3,w:Vector3,col:Color,ridge:=.06) -> void:
	var mid := a.lerp(b,.38)
	for s:int in [-1,1]:
		var k := mid+F*ridge*s
		_tri(a,mid+w,k,col)
		_tri(mid+w,b,k,col)
		_tri(b,mid-w,k,col.darkened(.32))
		_tri(mid-w,a,k,col.darkened(.32))

func _frame() -> void:
	_rod(U*3.9,U*4.28,.86,.42,IRON,24)
	_rod(U*4.19,U*4.28,.61,.59,GOLD,24)
	_rod(U*1.28,U*4,.35,.48,BLOOD,16)
	for i in 16:
		var d := F.rotated(U,i*ARC)
		_rod(d*.68+U*4.06,d*.88+U*(4.4+.2*(i%2)),.085,.004,BRASS)
		var a := d*.34+U*1.18
		var b := d.rotated(U,.62)*.66+U*(2.35+.2*sin(i))
		_rod(a,b,.07,.094,BLOOD)
		_rod(b,U*4+d*.45,.096,.029,SCAR if i%3==0 else BLOOD)

func _casting() -> void:
	# Profile of a cast bell, with a discontinuous, chipped parting line.
	var profile := [Vector2(1.55,1.08),Vector2(1.61,1.15),Vector2(1.59,1.24),Vector2(1.5,1.26),Vector2(1.29,1.54),Vector2(1.31,1.59),Vector2(1.23,1.65),Vector2(1.09,2.05),Vector2(.96,2.72),Vector2(.94,3.49),Vector2(.98,3.54),Vector2(.96,3.61),Vector2(.94,3.64),Vector2(.91,3.91),Vector2(.81,4.07),Vector2(.47,4.24)]
	var colors := [BRASS,GOLD,SOOT,IRON,GOLD,BRASS,IRON,IRON,IRON,BRASS,GOLD,SOOT,BRASS,IRON,BRASS]
	for j in profile.size()-1:
		var a:Vector2=profile[j]
		var b:Vector2=profile[j+1]
		for k in 4:
			var l := ARC*(k*.25-.497)
			var r := l+ARC*.2485
			var d := F.rotated(U,l+.022*sin(j*4.))
			var e := F.rotated(U,r+.022*sin(j*4.))
			var f := F.rotated(U,l+.022*sin((j+1)*4.))
			var g := F.rotated(U,r+.022*sin((j+1)*4.))
			_quad(d*a.x+U*a.y,f*b.x+U*b.y,g*b.x+U*b.y,e*a.x+U*a.y,colors[j])
			if k==0:
				_quad(d*a.x+U*a.y,d*(a.x-.085)+U*a.y,f*(b.x-.085)+U*b.y,f*b.x+U*b.y,BRASS)
			if j==0:
				_quad(d*a.x+U*a.y,e*a.x+U*a.y,e*1.38+U*a.y,d*1.38+U*a.y,BRASS)
	var tip := U*3.45+F*.97
	var foot := U*1.71+F*1.25
	var rose := U*2.76+F*.997
	for s:int in [-1,1]:
		var corner := U*2.94+F*.97+X*.124*s
		var sill := U*2.05+F*1.12+X*.15*s
		_tri(tip,corner,rose,GLASS[0 if s==1 else 1])
		_tri(rose,corner,sill,GLASS[2])
		_tri(rose,sill,foot,GLASS[1 if s==1 else 0])
		_rod(tip,corner,.019,.033,GOLD,5)
		_rod(corner,sill,.032,.036,BRASS,5)
		_rod(sill,foot,.036,.019,GOLD,5)
		_rod(rose,sill,.014,.016,SOOT,4)
		_rod(rose,corner,.014,.016,SOOT,4)
	_blade(rose-U*.28+F*.062,rose+U*.34+F*.012,X*.099,GOLD)
	_orb(rose+F*.11-U*.053,Vector3(.052,.077,.038),LIGHT,7)
	_blade(U*1.25+F*1.53,U*1.55+F*1.32,X*.17,BRASS)
	_orb(U*3.78+F*.93,Vector3(.076,.08,.052),GOLD,7)
	# Overlapping scalloped gorget, incised chevrons and rolled rims.
	for j in 3:
		for s:int in [-1,1]:
			var a := U*(3.49+.135*j)+F*(1.005-.018*j)
			var b := a+X*s*.169+U*.077-F*.028
			_quad(a,b,b+U*.115-F*.031,a+U*.137-F*.028,BRASS if j!=1 else IRON)
			_rod(a,b,.014,.008,GOLD,5)
			_rod(a+U*.041,b+U*.041-F*.006,.007,.004,SOOT,4)
			_rod(a+U*.074,b+U*.074-F*.012,.004,.002,GOLD,4)

func _crucible() -> void:
	var c := U*4.46-F*.48
	for i in 48:
		var a := U.rotated(F,TAU*i/48.)
		var b := U.rotated(F,TAU*(i+1)/48.)
		_rod(c+a*1.18,c+b*1.18,.064,.064,BRASS,6)
		_rod(c+a*1.08,c+b*1.08,.022,.022,LIGHT,5)
		_rod(c+a*1.29,c+b*1.29,.019,.019,GOLD,5)
		var tip := c+a*(1.54 if i%4==0 else 1.35)
		_blade(c+a*1.11,tip,a.cross(F)*.062,GOLD if i%2==0 else FIRE)
		if i%4==0:
			_blade(c+a*.78,c+a*1.18,a.cross(F)*.088,FIRE)

func _veil() -> void:
	var c := U*4.61+F*.36
	_orb(c,Vector3(.42,.5,.39),IRON,16)
	for s:int in [-1,1]:
		var v := X*s
		_blade(c+v*.43+U*.15,c+F*.57-U*.53,v*.197,GOLD,.16)
		_rod(c+v*.314+U*.071+F*.29,c+F*.45-U*.04,.046,.016,LIGHT)
		for i in 5:
			var a := c+v*(.078*i)+F*(.39-.029*i)+U*.14
			_blade(a-U*.135,a+U*(.74-.085*i)+v*.18,X*.079,BRASS if i%2 else GOLD)
			_rod(a-U*.22,a-U*(.69+.05*i)+F*.15,.049,.006,IRON)
	_blade(c+F*.46-U*.38,c+F*.418+U*.79,X*.104,GOLD,.13)
	_orb(c+F*.55+U*.2,Vector3(.054,.11,.043),FIRE)

func _prisoner() -> void:
	_orb(U*2.68+F*.46,Vector3(.444,.59,.278),BLOOD,18)
	_rod(U*1.21+F*.28,U*2.62+F*.44,.21,.29,BLOOD,12)
	_rod(U*2.92+F*.37,U*3.45+F*.42,.195,.135,ASH,10)
	for s:int in [-1,1]:
		var v := X*s
		var a := U*3.01+F*.42+v*.36
		var b := U*3.26+F*.23+v*.734
		var c := U*3.87+F*.17+v*.62
		_orb(a,Vector3(.17,.16,.167),ASH)
		_rod(a,b,.139,.083,ASH)
		_rod(b,c,.105,.058,ASH)
		_rod(c-U*.16,c,.115,.11,BRASS)
		_rod(c+F*.21,c-F*.28,.047,.021,IRON)
		for i in 6:
			var r := U*(3.01-.117*i)+F*.723
			var last := r+v*.054
			for j in range(1,10):
				var t := j/9.
				var rib := r+v*(.054+(.387-.017*i)*sin(t*1.76))-F*.291*t*t+U*(.086*sin(t*PI)-.149*t*t)
				_rod(last,rib,.035,.039,ASH.lerp(BLOOD,t*.81),7)
				last=rib
		for i in 5:
			var last := a
			for j in 26:
				var t := j/25.
				var twist := i*TAU/5.+t*10.*s
				var cord := v*(.39-.23*sin(t*PI)+.064*cos(twist))+U*(3.16-t*1.51)+F*(.596+.193*sin(t*PI)+.065*sin(twist))
				_rod(last,cord,.031-.016*t,.031-.016*t,SCAR if i==2 else BLOOD.lerp(ASH,.12*i),6)
				last=cord
		for i in 5:
			_rod(U*2.57+v*(.07*i)+F*.61,U*(1.04+.17*sin(i))+v*(.34+i*.08)+F*(.52-.09*i),.066,.009,SCAR if i%2 else BLOOD)
	_orb(U*2.84+F*.766,Vector3(.128,.184,.129),FIRE)
	_rod(U*2.72+F*1.01,U*2.96+F*.34,.048,.018,SOOT)

# Work in half-widths and half-heights. The lids, lips and brow share the
# underlying skin surface so the expression holds up in three-quarter view.
const WAX = Color('98695112')
const UMBER = Color('35171c12')
const SKULL = U*3.52+F*.51

func _hill(x:float,y:float) -> float:
	return exp(-x*x-y*y)

func _skin(x:float,y:float) -> Vector3:
	var a := absf(x)
	var width := (.98-.18*smoothstep(.32,.79,-y))*sqrt(maxf(.001,1.-pow(absf(y),4.)))
	var z := .244*sqrt(maxf(0.,1.-pow(x/width,2.)))
	z *= 1.-.67*smoothstep(.55,1.,y)
	z += .085*smoothstep(.59,1.,-y)
	# Corrugator, orbital hollow, malar crest and wasted cheek.
	z += .039*_hill((a-.32)/.31,(y-.235+.14*a)/.079)
	z -= .044*_hill((a-.414)/.245,(y-.055)/.116)
	z += .031*_hill((a-.58)/.238,(y+.142)/.114)
	z -= .046*_hill((a-.596)/.149,(y+.392)/.21)
	z += .021*_hill((a-.665)/.121,(y+.565)/.174)
	# Bridge, tip, alar wings, philtrum and nasolabial folds.
	z += .078*_hill(x/.119,(y+.071)/.252)+.067*_hill(x/.14,(y+.222)/.083)
	z += .053*_hill((a-.146)/.078,(y+.248)/.058)
	z -= .012*_hill(x/.042,(y+.337)/.051)
	z -= .023*_hill((a-.063+.65*y)/.041,(y+.388)/.142)
	var lip := y+.473+.49*a*a-.044*x
	z += .021*_hill(x/.335,lip/.177)+.023*_hill(x/.284,(absf(lip)-.086)/.045)
	z -= .016*_hill(x/.268,(y+.655)/.046)
	z += .036*_hill(x/.313,(y+.77)/.121)
	return SKULL+X*(.239*x+.013*smoothstep(.38,.86,-y))+U*.344*y+F*z

func _complexion(x:float,y:float) -> Color:
	var a := absf(x)
	var orbit := _hill((a-.421)/.326,(y-.044)/.147)
	var hollow := _hill((a-.61)/.187,(y+.396)/.246)
	var tear := _hill((a-.355+.13*y+.018*sin(y*31.))/.047,(y+.193)/.29)
	var col := WAX.lerp(UMBER,clampf(.94*orbit+.53*hollow+.74*tear,0.,1.))
	col = col.lerp(Color('5a252412'),.87*_hill(a/.354,(y+.473+.49*a*a-.044*x)/.108))
	return col.darkened(.46*smoothstep(.69,.94,a)+.29*smoothstep(.67,.89,-y))

func _witness() -> void:
	var row := PackedVector3Array()
	for j in 101:
		var y := -.99+1.98*j/100.
		var width := (.98-.18*smoothstep(.32,.79,-y))*sqrt(1.-pow(absf(y),4.))
		var next := PackedVector3Array()
		for i in 105:
			var x := width*(i/52.-1.)
			next.append(_skin(x,y))
			if j>0 and i>0:
				_quad(row[i-1],row[i],next[i],next[i-1],_complexion(x-.009,y-.01))
		row=next
	_orb(SKULL-F*.094+U*.066,Vector3(.248,.298,.216),SOOT,22)
	for s:int in [-1,1]:
		var v := X*s
		for i in 8:
			var root := SKULL+v*(.153+.012*i)+U*(.247-.015*i)+F*(.115-.029*i)
			var turn := root+v*.052-U*.221+F*.022
			_rod(root,turn,.045,.027,SOOT)
			_rod(turn,turn-U*(.363+.056*sin(i*4.))+F*(.074*sin(i)),.028,.002,SOOT)
		_orb(_skin(.137*s,-.267)+F*.002,Vector3(.014,.007,.007),UMBER)
		var brow:Vector3
		var lid:Vector3
		var bag:Vector3
		for i in 21:
			var t := i/20.
			var arch := sin(t*PI)
			var x := s*(.192+.454*t)
			var y := .063-.043*t+.012*s
			var b := _skin(s*(.138+.618*t),.246-.134*t+.045*arch+.014*s)+F*.004
			var l := _skin(x,y+.061*arch)+F*.007
			var k := _skin(x,y-.098*arch)+F*.003
			if i:
				_rod(brow,b,.016-.012*t,.015-.012*t,SOOT,5)
				_rod(lid,l,.007,.007,UMBER,5)
				_rod(bag,k,.004,.003,UMBER,5)
			brow=b
			lid=l
			bag=k
			if i==20:break
			var dx := s*.454/20.
			var h := sin((t+.05)*PI)
			var iris := Color('aa764659') if absf(t-.47)<.16 else Color('91786745')
			if absf(t-.47)<.068:iris=SOOT
			_quad(l,_skin(x,y-.038*arch)+F*.006,_skin(x+dx,y-.00215-.038*h)+F*.006,_skin(x+dx,y-.00215+.061*h)+F*.007,iris)
		_orb(_skin(s*.386,.057+s*.012)+F*.009,Vector3(.006,.006,.005),LIGHT,6)
		for i in 3:
			var a := _skin(s*(.038+.051*i),.222)+F*.002
			_rod(a,_skin(s*(.071+.086*i),.387-.034*i),.004,.001,UMBER,5)
	# Pulled mouth corners, exposed uneven incisors and a heavy lower lip.
	var top:Vector3
	var bottom:Vector3
	for i in 41:
		var x := (i-20)*.019
		var y := -.473-.49*x*x+.044*x
		var h := maxf(0.,1.-pow(x/.38,2.))
		var a := _skin(x,y+.061*h-.015*exp(-x*x*420.))+F*.007
		var b := _skin(x,y-.081*h)+F*.007
		if i:
			_quad(top,a,b,bottom,Color('14091112'))
			_rod(top,a,.006,.006,UMBER,5)
			_rod(bottom,b,.008*h,.008*h,Color('76363312'),5)
			if i>8 and i<33 and i%4!=0:
				_quad(top+F*.002,a+F*.002,a.lerp(b,.29)+F*.003,top.lerp(bottom,.31)+F*.003,Color('ad8d6712'))
		top=a
		bottom=b

func _leg(s:int) -> void:
	var ankle := X*s*.68+U*.22
	var knee := X*s*.65+U*.89+F*.182
	_rod(ankle,knee,.125,.239,IRON)
	_rod(knee,U*1.62+X*s*.48,.181,.233,BRASS)
	_orb(ankle-U*.06+F*.153,Vector3(.223,.16,.417),IRON)
	_blade(ankle+U*.08,ankle+F*.74-U*.164,X*.196,BRASS,.138)
	_blade(ankle+F*.142,knee+F*.26+U*.19,X*.17,GOLD)
	for i in 4:
		var a := ankle.lerp(knee,.22*i)
		_rod(a,a+U*.069,.157+.024*i,.177+.024*i,BRASS)

func _choir(s:int) -> void:
	var v := X*s
	var a := U*3.85+v*.55-F*.37
	for i in 11:
		var b := v*(1.72+.191*i)+U*(5.87-.08*i-.016*i*i)-F*(.64+.04*i)
		var root := a+v*.105*i-U*.045*i
		var w := (b-root).cross(F).normalized()
		_blade(root,b,w*.24,IRON if i%2 else EDGE,.094)
		_rod(root+F*.09,b,.048,.004,BRASS,5)
		_blade(root+F*.104,b.lerp(root,.28)+F*.09,w*.084,GLASS[i%3],.018)
	_rod(a,v*2.92+U*4.34-F*.73,.19,.026,GOLD)

func _chime(j:int,a:Vector3) -> void:
	var b := a-U*(.92-.088*j)
	_rod(a,b,.016,.016,GOLD,5)
	_rod(b,b-U*.34,.047,.081,EDGE)
	_rod(b-U*.34,b-U*.45,.081,.15,BRASS)
	_rod(b-U*.45,b-U*.49,.154,.155,GOLD)
	_orb(b-U*.51,Vector3(.041,.071,.041),FIRE,7)

func _arm(s:int,j:int,a:Vector3,c:Vector3) -> void:
	var b := Vector3(s*[1.49,1.83,1.57][j],[3.89,3.46,2.21][j],.02)
	_rod(a,b,.256,.131,IRON,10)
	_orb(b,Vector3(.173,.181,.182),BRASS)
	_rod(b,c,.205,.097,IRON,10)
	for i in 4:
		var d := b.lerp(c,.19*i)
		_rod(d,d.lerp(c,.144),.226-.03*i,.19-.026*i,BRASS if i%2 else EDGE,10)
	_blade(c+F*.088,b+X*s*.34+F*.1,X*.131,GOLD)
	_rod(c.lerp(b,.14),c,.159,.187,GOLD,10)

func _hand(s:int,w:Vector3) -> void:
	var palm := w+U*.279
	_orb(palm,Vector3(.253,.327,.137),IRON)
	_orb(palm+F*.113,Vector3(.126,.157,.048),BRASS)
	_orb(palm+F*.147,Vector3(.103,.066,.038),SOOT,14)
	_orb(palm+F*.161,Vector3(.082,.041,.036),Color('a57744a1'),14)
	_orb(palm+F*.19,Vector3(.024,.039,.013),UMBER)
	_orb(palm+F*.204+X*.012+U*.018,Vector3(.009,.009,.006),FIRE,6)
	for side:int in [-1,1]:
		var prev := palm-X*.115+F*.145
		for j in range(1,13):
			var curve := sin(PI*j/12.)
			var rim := palm+X*(j/6.-1.)*.115+U*side*.063*curve+F*(.145+.031*curve)
			_rod(prev,rim,.012,.011,GOLD,5)
			prev=rim
	for i in 5:
		var thumb := i==4
		var x := s*(-.208 if thumb else (i-1.5)*.112)
		var a := palm+X*x+U*(-.034 if thumb else .184-.027*absf(x*9))
		var b := a+X*x*(.91 if thumb else .54)+U*(.097 if thumb else .318-.047*absf(i-1))+F*(.084+.046*sin(i))
		var c := b+U*(.176-.019*i)+F*.142-X*x*.14
		_rod(a,b,.075,.05,EDGE)
		_rod(a+F*.063,b+F*.048,.022,.009,BRASS,5)
		for j in 3:
			var t := .24+.193*j
			_rod(a.lerp(b,t),a.lerp(b,t+.052),.08-.022*t,.08-.022*t,SOOT if j==1 else BRASS,8)
		_orb(b,Vector3(.069,.069,.069),BRASS,6)
		_rod(b,c,.057,.041,IRON)
		_rod(c,c+F*.178-U*(.056+.03*i)-X*x*.27,.049,.002,GOLD)
		_rod(a,w+U*.058,.038,.012,BRASS,5)

func ascend(phase:int) -> void:
	var target := clampi(phase,1,3)
	if target==current_phase: return
	previous=current_phase
	current_phase=target
	changing=target>previous
	epoch=-1.

func animate(pose:String,p:float,t:float) -> void:
	if not body: return
	p=clampf(p,0,1)
	var wind := smoothstep(0,1,p) if pose=='wind' else 0.
	var hit := 0.
	if pose=='strike':
		wind=1.-smoothstep(0,.32,p)
		hit=smoothstep(0,.33,p)*(1.-smoothstep(.41,1,p))
	var hurt := sin(PI*pow(p,.61)) if pose=='hurt' else 0.
	var dead := smoothstep(0,1,p) if pose=='dead' else 0.
	var live := 1.-dead
	var breath := sin(t*2.55)*live
	var step := sin(t*7.)*float(pose=='run')
	if changing and epoch<0: epoch=t
	var u := clampf((t-epoch)/2.25,0,1) if changing else 1.
	if u>=1.: changing=false
	var crouch := smoothstep(0,.22,u)*(1.-smoothstep(.22,.34,u))*live
	var burst := smoothstep(.215,.35,u)*(1.-smoothstep(.42,.98,u))*live
	var tremor := sin(56.*t)*crouch
	var open := lerpf(previous-1,current_phase-1,smoothstep(.24,.59,u)) if changing else float(current_phase-1)
	body.position=U*(3+.044*breath+.102*absf(step)-.33*crouch+.59*burst-2.26*dead)+F*(.64*hit-.18*wind-.25*hurt)
	body.rotation=Vector3(.018*breath+.18*wind-.32*hit+.26*hurt-.29*crouch+.19*burst+.07*tremor-1.41*dead,.084*step+.17*wind-.21*hit,.101*hurt+.13*dead)
	halo.rotation.z=.065*t*live+TAU*smoothstep(.2,.96,u)
	halo.scale=Vector3.ONE*(1.-.22*crouch+.6*burst+.051*open)
	mask.rotation=Vector3(-.082+.044*breath+.22*wind-.25*hit+.39*burst+.17*open,.089*sin(t)*live,.083*open)
	heart.position=U*(-.5+.031*breath)+F*(.144*open+.27*burst)
	heart.scale=Vector3.ONE*(1.+.025*sin(t*6.)*live+.08*open)
	head.rotation=Vector3(-.53+.33*open+.16*breath+.62*burst-.55*dead,.2*sin(t*1.53)*live,.14*breath)
	for i in 16:
		var k := i if i<8 else 15-i
		var side := -1 if i<8 else 1
		var a := ARC*(i+.5)
		var split := clampf(open-.5*k,0,1)*(.42+.58*maxf(0.,open-1.))
		var wave := burst*(.73+.27*sin(i*3.54+t*4.))*(.7 if current_phase==2 else 1.25)
		var plate := plates[i]
		plate.position=F.rotated(U,a)*(.13*split+wave*(1.15+.35*(i%3)))+X*side*split*(.11+.36*open)+U*(split*(.32*sin(i*4.)-.2)+wave*sin(i*7.1))
		plate.rotation=Vector3(.28*split*sin(i*5.)+.93*wave,a-side*(.13*split+.53*wave),side*(.19*split+.48*wave))
	for i in 2:
		var s := i*2-1
		legs[i].rotation.x=.42*step*s+.83*dead
		legs[i].position.y=1.59+.28*maxf(0,cos(t*7.)*s)*float(pose=='run')-1.24*dead
		wings[i].rotation=Vector3(.11*burst,s*(.09*breath-.21*wind+.36*hit+.42*crouch-.59*burst),s*(.044*breath+.14*wind-.25*crouch+.34*burst-.59*dead))
	for i in 6:
		var s := -1 if i<3 else 1
		var j := i%3
		var ripple := sin(t*2.26+j*1.62+s*.47)*live
		arms[i].rotation=Vector3(.13*ripple+.27*wind+(.16+j*.23)*hit,s*(-.39*wind+(.89-.14*j)*hit+.37*crouch-.29*burst),s*(.104*ripple+.39*wind-.31*hit-.63*crouch+(.63-.36*j)*burst-.59*dead))
		hands[i].rotation=Vector3(-.16-.21*ripple-.43*hit+.34*wind,s*(.23*ripple+.61*hit),-s*(j*1.33+.16+.11*ripple-.29*wind+.18*hit))
		bells[i].rotation=Vector3(.18*ripple+.52*hit+.51*burst,s*.17*ripple,s*(.16*ripple+.52*burst))

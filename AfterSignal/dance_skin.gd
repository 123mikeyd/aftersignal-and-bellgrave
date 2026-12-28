extends Node3D
## Runtime-only faceted company. The caller owns motion, heading and animation time.
## Coordinates: soles at Y=0, forward -Z. No external meshes, textures or skeleton.
const IDS = ["asmongold", "tectone", "esfand", "xqc", "emiru", "extraemily"]
# cloth, enamel, trim, skin, hair, accent, width, height
const LIVERY = [
	["38232e","5b555e","c59563","d5a280","51342e","f88948",1.03,1.02],
	["293941","475c63","b68959","ce9577","44332e","55c6c1",1.18,1.06],
	["382b47","515676","cfaa63","bd8464","322731","e9bc60",1.15,1.02],
	["253f43","355357","b4a07a","edbc9a","ecc889","bce781",0.90,1.04],
	["382b49","50415e","a596ab","ebbd9e","302834","eb7a9f",0.89,0.96],
	["24404b","41646c","caab79","d4a383","44312e","76e3d4",0.92,0.99]]
const INK = "292733"
const LEATHER = "583c39"
const STEEL = "9eaab2"
const EDGE = "dae1dc"
var kin:int
var cloth:String
var plate:String
var gilt:String
var skin:String
var hair:String
var jewel:String
var rig:Node3D
var hips:Node3D
var spine:Node3D
var head:Node3D
var mantle:Node3D
var skirt:Node3D
var arm:Array[Node3D]=[]
var elbow:Array[Node3D]=[]
var hand:Array[Node3D]=[]
var thigh:Array[Node3D]=[]
var shin:Array[Node3D]=[]
var foot:Array[Node3D]=[]
var grip:Node3D
var off_grip:Node3D
var flare:Node3D
var builders:Dictionary={}
static var shared_mat:StandardMaterial3D

func _joint(parent:Node3D, title:String, at:Vector3=Vector3.ZERO)->Node3D:
	var n:=Node3D.new()
	n.name=title
	parent.add_child(n)
	n.position=at
	return n

# Bake all painted components on a bone into one flat-shaded surface.
func _tri(p:Node3D,a:Vector3,b:Vector3,c:Vector3,color:Color)->void:
	if not builders.has(p):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		builders[p]=st
	var st:SurfaceTool=builders[p]
	var n:=(c-a).cross(b-a).normalized()
	for v:Vector3 in [a,b,c]:
		st.set_color(color)
		st.set_normal(n)
		st.add_vertex(v)

func _loft(p:Node3D,at:Vector3,rows:Array,col:String,sides:int=8,basis:Basis=Basis.IDENTITY)->void:
	var bands:Array=[]
	var base:=Color(col)
	for row:Vector3 in rows:
		var ring:=PackedVector3Array()
		for i in sides:
			var a:float=(i+0.5)*TAU/sides
			ring.append(at+basis*Vector3(sin(a)*row.y,row.x,-cos(a)*row.z))
		bands.append(ring)
	for j in bands.size()-1:
		for i in sides:
			var k:=(i+1)%sides
			var tint:=base.darkened(0.025*((i*3+j)%4))
			_tri(p,bands[j][i],bands[j][k],bands[j+1][k],tint)
			_tri(p,bands[j][i],bands[j+1][k],bands[j+1][i],tint)
	for i in range(1,sides-1):
		_tri(p,bands[0][0],bands[0][i+1],bands[0][i],base)
		_tri(p,bands[-1][0],bands[-1][i],bands[-1][i+1],base)

func _gem(p:Node3D,at:Vector3,r:Vector3,c:String,sides:int=7)->void:
	_loft(p,at,[Vector3(-r.y,0.12*r.x,0.12*r.z),Vector3(-r.y*0.32,r.x,r.z),Vector3(r.y*0.46,r.x*.88,r.z*.88),Vector3(r.y,.34*r.x,.34*r.z)],c,sides)

func _rod(p:Node3D,a:Vector3,b:Vector3,r1:float,r2:float,c:String,segments:int=6)->void:
	var d:=b-a
	if d.length_squared()<0.000001: return
	_loft(p,a,[Vector3(0,r1,r1),Vector3(d.length(),r2,r2)],c,segments,Basis(Quaternion(Vector3.UP,d.normalized())))

# A chased-metal / leather cutout. Polygon is ordered CCW in front view;
# a raised central ridge catches the rim light independently of the bevel.
func _badge(p:Node3D,at:Vector3,xy:Array,depth:float,c:String)->void:
	var center:=Vector3.ZERO
	var area:=0.0
	for i in xy.size():
		var v:Vector2=xy[i]; var w:Vector2=xy[(i+1)%xy.size()]
		center+=Vector3(v.x,v.y,0)
		area+=v.cross(w)
	center=at+center/xy.size()
	for i in xy.size():
		var j:=(i+1)%xy.size()
		var u:Vector2=xy[i if area>0 else j]; var v:Vector2=xy[j if area>0 else i]
		var a:=at+Vector3(u.x,u.y,0); var b:=at+Vector3(v.x,v.y,0)
		var tip:=Vector3.FORWARD*depth; var back:=-tip*.42
		var tint:=Color(c).darkened(.045*(i%3))
		_tri(p,a,b,center+tip,tint)
		_tri(p,b,a,center+back,tint)

func _kite(p:Node3D,at:Vector3,w:float,h:float,d:float,c:String)->void:
	_badge(p,at,[Vector2(0,h),Vector2(w,.14*h),Vector2(0,-h),Vector2(-w,.14*h)],d,c)

func setup(id:String)->void:
	if is_instance_valid(rig): rig.free()
	arm.clear(); elbow.clear(); hand.clear(); thigh.clear(); shin.clear(); foot.clear(); builders.clear()
	shown=""; transition.clear(); last_phase=-1.
	kin=maxi(0,IDS.find(id.to_lower()))
	var palette:Array=LIVERY[kin]
	cloth=palette[0]; plate=palette[1]; gilt=palette[2]; skin=palette[3]; hair=palette[4]; jewel=palette[5]
	rig=_joint(self,"Effigy")
	rig.scale=Vector3(palette[6],palette[7],palette[6])
	hips=_joint(rig,"Pelvis",Vector3(0,.91,0)); spine=_joint(hips,"Ribcage",Vector3(0,.09,0))
	head=_joint(spine,"Face",Vector3(0,.555,0)); mantle=_joint(spine,"Mantle",Vector3(0,.44,.112)); skirt=_joint(hips,"Tassets",Vector3(0,.055,0))
	_body(); _face()
	for i in 2: _limbs(i)
	grip=_joint(hand[0],"Implement"); off_grip=_joint(hand[1],"Offhand")
	_equip(); _vestments()
	flare=_joint(grip,"Wake")
	var fx_y:float=[1.02,1.0,.48,.52,.41,1.04][kin]
	for i in 4:
		var a:=TAU*i/4.0
		_kite(flare,Vector3(cos(a)*.17,fx_y+.09*sin(a),sin(a)*.15),.022,.105,.012,jewel)
	if not shared_mat:
		shared_mat=StandardMaterial3D.new()
		shared_mat.vertex_color_use_as_albedo=true
		shared_mat.vertex_color_is_srgb=true
		shared_mat.roughness=.78
	for bone:Node3D in builders:
		var vis:=MeshInstance3D.new(); vis.name="Carving"
		var tool:SurfaceTool=builders[bone]; tool.index(); vis.mesh=tool.commit(); vis.material_override=shared_mat
		bone.add_child(vis)
	builders.clear(); pose("idle",0.0)

func _body()->void:
	_loft(spine,Vector3.ZERO,[Vector3(-.12,.19,.134),Vector3(.06,.162,.115),Vector3(.32,.245,.149),Vector3(.47,.255,.124),Vector3(.52,.125,.105)],cloth)
	_loft(spine,Vector3.ZERO,[Vector3(.13,.193,.132),Vector3(.33,.254,.16),Vector3(.44,.24,.142)],plate)
	_loft(hips,Vector3.ZERO,[Vector3(-.095,.215,.147),Vector3(.02,.209,.143),Vector3(.13,.163,.115)],cloth)
	_loft(hips,Vector3.ZERO,[Vector3(.055,.20,.146),Vector3(.123,.185,.131)],LEATHER)
	_kite(hips,Vector3(0,.088,-.14),.061,.044,.014,gilt)
	_loft(head,Vector3.ZERO,[Vector3(-.095,.077,.077),Vector3(.053,.075,.068)],skin)
	# Raised collar with a break for the throat and a three-piece chest device.
	_loft(spine,Vector3(0,.49,0),[Vector3(-.045,.144,.116),Vector3(.023,.122,.099)],gilt)
	_loft(spine,Vector3(0,.49,0),[Vector3(-.031,.148,.121),Vector3(.035,.119,.10)],cloth)
	var pend:=Vector3(.015,.311,-.16)
	for s in [-1.0,1.0]:
		_rod(spine,Vector3(s*.207,.424,-.112),pend,.022,.013,gilt)
	_kite(spine,pend,.048,.076,.021,gilt); _kite(spine,pend+Vector3(0,.006,-.019),.026,.046,.014,jewel)
	var drop:float=[.43,.27,.60,.38,.32,.68][kin]
	var sw:float=[.125,.18,.155,.095,.10,.145][kin]
	_badge(skirt,Vector3(0,0,-.145),[Vector2(-sw,.005),Vector2(sw,.005),Vector2(sw*.9,-drop*.75),Vector2(0,-drop),Vector2(-sw*.81,-drop*.70)],.018,cloth)
	_kite(skirt,Vector3(0,-drop*.59,-.167),sw*.36,drop*.24,.008,gilt)
	var length:float=[.79,.42,.72,.66,.47,.88][kin]
	var hem:float=[.29,.30,.32,.19,.20,.28][kin]
	for i in 5:
		var u:float=(i-2)/2.0
		var x:=u*.19
		# Lobed hem, outward flare keeps the cloth clear of the backs of the knees.
		var a:=Vector3(x-.052,.018-.02*absf(u),.02); var b:=Vector3(x+.052,.018-.02*absf(u),.02)
		var d:=Vector3(u*hem-.073,-length*(1-.22*absf(u)),.122); var e:=Vector3(u*hem+.073,d.y+.035,.122)
		var mid:=(d+e)*.5+Vector3(0,-.045,.024)
		for pair in [[a,b,mid],[b,e,mid],[d,a,mid]]:
			_tri(mantle,pair[0],pair[1],pair[2],Color(cloth).lightened(.028*(i%2)))
			_tri(mantle,pair[1],pair[0],pair[2],Color(cloth))
		_rod(mantle,d,mid,.007,.006,gilt); _rod(mantle,mid,e,.006,.007,gilt)
	if kin==3: # back quiver and fletchings
		var q:=Vector3(.12,.55,.22); _rod(spine,Vector3(-.19,.02,.20),q,.058,.075,LEATHER)
		_rod(spine,q-Vector3(.014,.02,0),q,.08,.08,gilt)
		for i in 3:
			var t:=q+Vector3((i-1)*.03,0,(i%2)*.018)
			_rod(spine,t,t+Vector3(.080,.15,0),.007,.007,gilt)
			_kite(spine,t+Vector3(.07,.14,0),.018,.045,.009,jewel)

func _limbs(i:int)->void:
	var s:=1.0 if i==1 else -1.0
	var t:=_joint(hips,"Thigh%d"%i,Vector3(s*.118,0,0)); thigh.append(t)
	var k:=_joint(t,"Knee",Vector3(0,-.413,0)); shin.append(k)
	var f:=_joint(k,"Heel",Vector3(0,-.403,0)); foot.append(f)
	_loft(t,Vector3.ZERO,[Vector3(-.401,.076,.081),Vector3(-.16,.101,.104),Vector3(.012,.110,.108)],INK)
	_gem(k,Vector3(0,-.012,-.013),Vector3(.088,.09,.095),plate)
	_loft(k,Vector3.ZERO,[Vector3(-.406,.067,.072),Vector3(-.226,.073,.088),Vector3(-.078,.091,.093)],LEATHER)
	_kite(k,Vector3(0,-.171,-.078),.063,.155,.018,plate)
	_loft(k,Vector3.ZERO,[Vector3(-.137,.089,.096),Vector3(-.108,.091,.097)],gilt)
	_gem(f,Vector3(0,-.039,-.048),Vector3(.084,.063,.144),INK,8)
	var a:=_joint(spine,"Shoulder%d"%i,Vector3(s*.235,.419,0)); arm.append(a)
	var e:=_joint(a,"Elbow",Vector3(0,-.285,0)); elbow.append(e)
	var h:=_joint(e,"Palm",Vector3(0,-.258,0)); hand.append(h)
	_loft(a,Vector3.ZERO,[Vector3(-.27,.066,.074),Vector3(-.117,.088,.088),Vector3(.023,.097,.094)],cloth)
	var pauldron:float=[.12,.145,.155,.10,.096,.106][kin]*(1.16 if i==0 and kin!=2 else 1.0)
	_gem(a,Vector3(s*.015,-.018,0),Vector3(pauldron,.106,pauldron),plate)
	_loft(a,Vector3(s*.012,0,0),[Vector3(-.082,pauldron*.85,pauldron*.85),Vector3(-.059,pauldron*.97,pauldron*.97)],gilt)
	_loft(e,Vector3.ZERO,[Vector3(-.235,.05,.061),Vector3(-.162,.071,.072),Vector3(-.035,.078,.074),Vector3(0,.061,.065)],LEATHER)
	_kite(e,Vector3(0,-.125,-.069),.049,.094,.013,plate)
	_loft(e,Vector3.ZERO,[Vector3(-.224,.058,.065),Vector3(-.19,.066,.07)],gilt)
	_gem(h,Vector3(0,-.012,0),Vector3(.061,.076,.061),skin if kin in [3,5] else LEATHER)
	_gem(h,Vector3(-s*.037,-.012,-.033),Vector3(.028,.043,.028),skin if kin in [3,5] else LEATHER)

func _face()->void:
	var wide:float=[.134,.146,.147,.123,.126,.128][kin]
	var chin:float=[.077,.102,.103,.068,.066,.073][kin]
	_loft(head,Vector3.ZERO,[Vector3(.005,chin,.085),Vector3(.069,wide*.91,.110),Vector3(.170,wide,.128),Vector3(.26,wide*.97,.124),Vector3(.315,wide*.81,.107),Vector3(.346,wide*.45,.062)],skin,10)
	for s in [-1.0,1.0]:
		_gem(head,Vector3(s*wide*.98,.157,0),Vector3(.028,.049,.028),skin)
		var x:float=s*wide*.43
		_badge(head,Vector3(x,.170,-.119),[Vector2(-.032,0),Vector2(-.015,.013),Vector2(.022,.011),Vector2(.031,.002),Vector2(.009,-.011),Vector2(-.017,-.009)],.004,"ece0cb")
		_gem(head,Vector3(x-s*.004,.171,-.126),Vector3(.011,.013,.005),INK,6)
		_rod(head,Vector3(x-s*.031,.188,-.127),Vector3(x+s*.034,.198+.005*(kin%2),-.111),.011,.014,hair)
		if kin in [0,3,4,5]:
			_gem(head,Vector3(s*wide,.112,-.01),Vector3(.014,.020,.015),gilt)
	_gem(head,Vector3(0,.141,-.124),Vector3(.023,.042,.031),skin,5)
	_rod(head,Vector3(-.029,.083,-.111),Vector3(.032,.086,-.111),.005,.005,"865757")
	if kin!=1:
		_loft(head,Vector3(0,0,.007),[Vector3(.219,wide*1.045,.135),Vector3(.299,wide*1.06,.129),Vector3(.36,wide*.76,.103),Vector3(.372,wide*.32,.039)],hair,9)
	if kin in [0,2,4,5]:
		for i in 7:
			var a:float=PI*(i-3)/6.0
			var x:=sin(a)*wide; var z:=cos(a)*.094+.008
			var end:float=[-.024,0,.025,0,-.087,-.036][kin]
			_rod(head,Vector3(x,.26,z),Vector3(x*1.12,end+.035*absf(sin(a)),z+.025),.057,.026,hair)
	if kin in [0,1,2]:
		# A solid jaw mass under the lock tips keeps the beard joined in profile.
		var beard_base:float=[-.021,.017,-.068][kin]
		_loft(head,Vector3(0,0,-.013),[Vector3(beard_base,wide*.47,.068),Vector3(.039,wide*.78,.098),Vector3(.078,wide*.86,.097)],hair,9)
		for i in 7:
			var f:float=(i-3)/3.0
			var end:float=[-.023,.023,-.085][kin]
			var z:float=-.102+.054*absf(f)
			_rod(head,Vector3(f*wide*.84,.073+.051*absf(f),z),Vector3(f*wide*.73,end+.052*absf(f),z-.011),.034,.017,hair)
		for s in [-1.0,1.0]:
			_rod(head,Vector3(s*.008,.105,-.125),Vector3(s*.055,.092,-.107),.011,.015,hair)
	match kin:
		0: # split iron circlet over parted long hair
			for s in [-1.0,1.0]:
				_rod(head,Vector3(s*.014,.274,-.127),Vector3(s*.12,.205,-.068),.028,.043,hair)
				_rod(head,Vector3(0,.236,-.130),Vector3(s*.133,.255,-.042),.012,.014,gilt)
			_kite(head,Vector3(0,.234,-.134),.017,.029,.007,jewel)
		1: # temple bands on bare crown; one ear cuff
			for i in 3:
				_rod(head,Vector3(.087+i*.008,.232+i*.016,-.099+i*.004),Vector3(.132,.24+i*.016,-.049),.006,.006,plate)
			_gem(head,Vector3(.148,.132,-.015),Vector3(.019,.031,.016),gilt)
		2:
			for i in 9:
				var a:=i*TAU/9.0
				_gem(head,Vector3(sin(a)*.112,.264+.024*cos(a),cos(a)*.104),Vector3(.057,.069,.054),hair)
		3: # long asymmetric flax forelock, darker undercut
			for i in 4:
				_rod(head,Vector3(-.072+i*.051,.301,-.084),Vector3(-.123+i*.044,.178+i*.016,-.116),.049,.009,hair)
		4: # tied twin knots, rose ribbons and veil under the eyes
			for s in [-1.0,1.0]:
				_gem(head,Vector3(s*.129,.291,.034),Vector3(.069,.076,.067),hair)
				_kite(head,Vector3(s*.143,.249,-.011),.029,.049,.015,jewel)
			_badge(head,Vector3(0,.124,-.113),[Vector2(-.105,.017),Vector2(0,-.006),Vector2(.105,.017),Vector2(.085,-.062),Vector2(0,-.098),Vector2(-.086,-.062)],.033,cloth)
		5: # votive headpiece, side braid with brass sleeve
			for i in 5:
				var a:float=(i-2)*.61
				_kite(head,Vector3(sin(a)*.146,.305+cos(a)*.022,cos(a)*.086),.031,.082+.019*cos(a),.014,gilt)
			for i in 5:
				_gem(head,Vector3(.115+.009*(i%2),.17-i*.047,-.055-i*.008),Vector3(.040,.046,.035),hair)
			_gem(head,Vector3(.119,-.060,-.086),Vector3(.027,.024,.027),gilt)

func _equip()->void:
	match kin:
		0: # The Cinder Ledger: hammered spine, stepped shoulders, burning fuller.
			_rod(grip,Vector3(0,-.25,0),Vector3(0,.13,0),.035,.038,LEATHER)
			for i in 6: _rod(grip,Vector3(0,-.22+i*.054,0),Vector3(0,-.211+i*.054,0),.038,.038,gilt)
			_gem(grip,Vector3(0,-.275,0),Vector3(.060,.066,.043),gilt)
			_badge(grip,Vector3(0,.13,0),[Vector2(-.225,.073),Vector2(-.196,-.011),Vector2(0,-.039),Vector2(.197,-.011),Vector2(.225,.073),Vector2(0,.005)],.038,gilt)
			_badge(grip,Vector3(0,.145,0),[Vector2(-.066,0),Vector2(-.108,.164),Vector2(-.085,.227),Vector2(-.079,.83),Vector2(0,1.09),Vector2(.079,.83),Vector2(.085,.227),Vector2(.108,.164),Vector2(.066,0)],.041,STEEL)
			_kite(grip,Vector3(0,.58,-.035),.023,.39,.01,plate)
			_kite(grip,Vector3(0,.295,-.046),.026,.066,.008,jewel)
		1:
			_rod(grip,Vector3(0,-.70,0),Vector3(0,.86,0),.029,.036,LEATHER)
			for y in [-.68,-.37,.15,.56,.71,.82]: _rod(grip,Vector3(0,y,0),Vector3(0,y+.041,0),.040,.041,gilt)
			_kite(grip,Vector3(0,.99,0),.060,.278,.034,STEEL)
			_badge(grip,Vector3(0,.8,0),[Vector2(0,.064),Vector2(-.168,.115),Vector2(-.255,.265),Vector2(-.267,.015),Vector2(-.166,-.211),Vector2(-.139,-.078),Vector2(0,-.05)],.037,STEEL)
			_badge(grip,Vector3(0,.81,0),[Vector2(0,.065),Vector2(.104,.092),Vector2(.194,-.041),Vector2(.075,.008),Vector2(0,-.032)],.026,gilt)
			_kite(grip,Vector3(-.066,.812,-.03),.033,.045,.008,jewel)
		2:
			_rod(grip,Vector3(0,-.13,0),Vector3(0,.43,0),.033,.035,LEATHER)
			_rod(grip,Vector3(0,.09,0),Vector3(0,.43,0),.024,.036,gilt)
			_gem(grip,Vector3(0,.46,0),Vector3(.117,.113,.11),plate,8)
			for n in 8:
				var a:=n*TAU/8.0; var d:=Vector3(cos(a),.32 if n%2==0 else -.32,sin(a)).normalized()
				_rod(grip,Vector3.UP*.46+d*.075,Vector3.UP*.46+d*.193,.044,.003,STEEL,5)
			_rod(grip,Vector3.UP*.53,Vector3.UP*.66,.04,.003,gilt)
			var rim=[Vector2(-.22,.20),Vector2(-.14,.302),Vector2(0,.268),Vector2(.14,.302),Vector2(.22,.2),Vector2(.202,-.10),Vector2(.12,-.253),Vector2(0,-.353),Vector2(-.12,-.253),Vector2(-.202,-.1)]
			_badge(off_grip,Vector3(0,0,-.061),rim,.058,gilt)
			var inset:Array=[]
			for xy:Vector2 in rim: inset.append(xy*.90)
			_badge(off_grip,Vector3(0,0,-.080),inset,.056,plate)
			_kite(off_grip,Vector3(0,-.012,-.137),.052,.228,.023,gilt)
			_kite(off_grip,Vector3(0,.064,-.14),.14,.029,.016,gilt)
			_gem(off_grip,Vector3(0,.054,-.161),Vector3(.041,.05,.022),jewel)
		3: # recurved branches, brass nocks, separately posed bowstring
			for s in [-1.0,1.0]:
				var pts=[Vector3.ZERO,Vector3(-.061,s*.166,0),Vector3(-.036,s*.358,0),Vector3(.075,s*.531,0),Vector3(.16,s*.64,0),Vector3(.145,s*.693,0)]
				for j in pts.size()-1: _rod(grip,pts[j],pts[j+1],.031-j*.003,.031-(j+1)*.003,gilt if j in [0,4] else LEATHER)
				var string:=_joint(grip,"Silk%d"%int(s),pts[-1]); _rod(string,Vector3.ZERO,Vector3.DOWN,.005,.005,"e7d9bc",4)
			_rod(grip,Vector3.DOWN*.078,Vector3.UP*.078,.038,.038,plate)
			var arrow:=_joint(grip,"Nocked"); _rod(arrow,Vector3.ZERO,Vector3(-.78,0,0),.008,.008,gilt)
			_rod(arrow,Vector3(-.76,0,0),Vector3(-.855,0,0),.022,.001,STEEL,4)
		4:
			for p:Node3D in [grip,off_grip]:
				_rod(p,Vector3(0,-.105,0),Vector3(0,.071,0),.029,.031,LEATHER)
				_gem(p,Vector3(0,-.112,0),Vector3(.038,.046,.031),jewel)
				_kite(p,Vector3(0,.07,0),.099,.035,.022,gilt)
				_badge(p,Vector3(0,.077,0),[Vector2(-.040,0),Vector2(-.065,.102),Vector2(-.035,.252),Vector2(.092,.427),Vector2(.037,.236),Vector2(.047,.059),Vector2(.038,0)],.021,STEEL)
		5: # hollow reliquary with suspended lantern pearl
			_rod(grip,Vector3(0,-.79,0),Vector3(0,.73,0),.029,.033,LEATHER)
			for y in [-.78,-.31,.17,.56,.68]: _rod(grip,Vector3(0,y,0),Vector3(0,y+.039,0),.038,.041,gilt)
			for i in 4:
				var a:=TAU*i/4.0; var d:=Vector3(cos(a),0,sin(a)); var tip:=Vector3.UP*1.072
				_rod(grip,Vector3.UP*.676,d*.134+Vector3.UP*.834,.032,.021,gilt)
				_rod(grip,d*.134+Vector3.UP*.834,d*.085+Vector3.UP*.971,.022,.019,gilt)
				_rod(grip,d*.085+Vector3.UP*.971,tip,.020,.010,gilt)
			_gem(grip,Vector3.UP*.864,Vector3(.065,.119,.064),jewel,6)
			_gem(grip,Vector3.UP*1.082,Vector3(.025,.039,.025),EDGE)
			_kite(off_grip,Vector3(0,-.006,-.049),.032,.039,.01,jewel)

# Three-sided hanging cloth, open sides and an individually cut point.
func _panel(p:Node3D,top:Vector3,bottom:Vector3,w:float,h:float,color:String)->void:
	var fold:=Vector3.FORWARD*signf(-bottom.z)*.018
	var a:=top+Vector3.LEFT*w; var b:=top+Vector3.RIGHT*w
	var c:=bottom+Vector3.LEFT*h; var d:=bottom+Vector3.RIGHT*h
	var peak:=bottom+Vector3.DOWN*.048+fold
	for tri in [[a,b,peak],[b,d,peak],[c,a,peak]]:
		_tri(p,tri[0],tri[1],tri[2],Color(color)); _tri(p,tri[1],tri[0],tri[2],Color(color).darkened(.12))
	_rod(p,c,peak,.007,.005,gilt); _rod(p,peak,d,.005,.007,gilt)

func _vestments()->void:
	# Each order has its own pattern in the rear camera as well as a front silhouette.
	var device:=_joint(mantle,"OrderMark",Vector3(0,-.16,.067)); device.rotation.y=PI
	var glyphs=[[[0,.11,-.07,.0],[-.07,.0,0,-.14],[0,-.14,.07,.0]], [[-.09,.10,0,-.08],[0,-.08,.09,.10]], [[0,.14,0,-.13],[-.08,.044,.08,.044]], [[-.065,-.12,.07,.12],[-.03,.03,.07,.12]], [[-.07,.12,.07,-.12],[-.07,-.12,.07,.12]], [[0,.12,-.07,0],[-.07,0,0,-.12],[0,-.12,.07,0],[.07,0,0,.12]]]
	for line in glyphs[kin]: _rod(device,Vector3(line[0],line[1],.0),Vector3(line[2],line[3],-.031),.012,.010,gilt)
	match kin:
		0: # Ember wolf pelt: a single shaggy shoulder over an articulated cuirass.
			for i in 9:
				var a:=i*TAU/9.; var d:=Vector3(cos(a),0,sin(a))
				_rod(arm[0],d*.072+Vector3.UP*.052,d*.138+Vector3.DOWN*(.094+.033*(i%3)),.053,.007,"6f574c" if i%2 else "7f6557",5)
			for i in 3:
				var w:=.157+i*.012; _badge(spine,Vector3(0,.075+i*.061,-.123-i*.007),[Vector2(-w,.031),Vector2(w,.031),Vector2(w*.8,-.015),Vector2(0,-.052),Vector2(-w*.8,-.015)],.031,plate)
		1: # Riveted forge apron, chevron gorget, towered lamellar shoulder.
			_panel(skirt,Vector3(0,.013,-.151),Vector3(-.025,-.374,-.177),.18,.151,LEATHER)
			for i in 3:
				var r:=.164-.018*i; _loft(arm[0],Vector3(-.025,.003+i*.041,0),[Vector3(-.041,r,r*.86),Vector3(.015,r*.92,r*.79)],plate,6)
			for s:float in [-1.,1.]:
				for i in 4: _gem(skirt,Vector3(s*(.132-i*.002),-.046-i*.086,-.172-i*.004),Vector3(.012,.012,.009),gilt)
				_rod(spine,Vector3(s*.194,.451,-.119),Vector3(s*.011,.374,-.173),.037,.026,STEEL)
		2: # Cloister knight wears a split cream surcoat and an episcopal gorget.
			for s:float in [-1.,1.]:
				_panel(skirt,Vector3(s*.122,.004,-.147),Vector3(s*.157,-.432,-.156),.065,.076,"af977a")
				_panel(spine,Vector3(s*.177,.453,-.112),Vector3(s*.121,.09,-.141),.063,.046,"af977a")
			_loft(spine,Vector3(0,.49,0),[Vector3(-.037,.187,.146),Vector3(.044,.128,.107)],plate,10)
		3: # Layered leaf-shaped leather scales and archer's baldric.
			for i in 3:
				for j in 3:
					_kite(arm[1],Vector3((j-1)*.044,-.018-i*.045,-.086+.016*absf(j-1)),.031,.063,.013,"527063" if (i+j)%2 else plate)
			_rod(spine,Vector3(-.18,.46,-.113),Vector3(.143,.09,-.15),.033,.025,LEATHER,5)
			_panel(skirt,Vector3(.095,0,-.14),Vector3(.214,-.28,-.12),.063,.052,plate)
		4: # Cowl, crossed sash, and two throwing-knife sheaths at the hip.
			_loft(spine,Vector3(0,.47,0),[Vector3(-.071,.227,.150),Vector3(.005,.198,.138),Vector3(.072,.125,.097)],"69374e",9)
			for i in 3:
				_rod(spine,Vector3(-.135,.11+i*.043,-.115),Vector3(.14,.14+i*.036,-.125),.021,.019,LEATHER)
			for i in 2:
				_rod(skirt,Vector3(-.177-i*.039,-.022,-.036),Vector3(-.217-i*.039,-.238,-.051),.030,.009,INK)
			_panel(mantle,Vector3(.109,.01,.045),Vector3(.281,-.395,.14),.052,.035,"803e59")
		5: # Overlapping tide-priest vestments, bell cuffs and a tall split stole.
			for s:float in [-1.,1.]:
				_panel(skirt,Vector3(s*.093,.0,-.080),Vector3(s*.165,-.623,-.113),.092,.116,plate)
				_panel(skirt,Vector3(s*.111,.0,-.128),Vector3(s*.166,-.564,-.154),.050,.048,"b7ad8f")
				_panel(spine,Vector3(s*.147,.46,-.124),Vector3(s*.102,.085,-.14),.051,.035,"b7ad8f")
			for e:Node3D in elbow:
				_loft(e,Vector3.ZERO,[Vector3(-.212,.089,.087),Vector3(-.151,.070,.069),Vector3(-.048,.076,.074)],cloth)
				_loft(e,Vector3.ZERO,[Vector3(-.217,.091,.089),Vector3(-.201,.088,.086)],gilt)

# Two-link solve in the proximal pivot's parent space. Pole is an elbow/knee
# preference, not a look target. The distal frame is deliberately independent.
func _reach(a:Node3D,b:Node3D,end:Node3D,goal:Vector3,pole:Vector3,orient:Basis)->void:
	var delta:=goal-a.position
	var axis:=delta.normalized()
	if delta.length_squared()<.000001: axis=Vector3.DOWN
	var upper:float=-b.position.y; var lower:float=-end.position.y
	var distance:=clampf(delta.length(),absf(upper-lower)+.001,upper+lower-.0001)
	var bend:=pole-axis*axis.dot(pole)
	if bend.length_squared()<.00001: bend=axis.cross(Vector3.RIGHT)
	var along:float=(upper*upper-lower*lower+distance*distance)/(2.0*distance)
	var midpoint:=axis*along+bend.normalized()*sqrt(maxf(0.0,upper*upper-along*along))
	var first:=Basis(Quaternion(Vector3.DOWN,midpoint.normalized()))
	var second:=Basis(Quaternion(Vector3.DOWN,(axis*distance-midpoint).normalized()))
	a.basis=first; b.basis=first.transposed()*second; end.basis=second.transposed()*orient

# Keep the pose that was actually shown. A buffered link skips the outgoing
# endpoint, and a late link can arrive halfway through the return to idle.
var previous_wrist:=Vector3.ZERO
var wrist:=Vector3.ZERO
var carry:=Vector3.ZERO
var mixed:=false
var shown := ""
var last_phase := -1.0
var shown_heading := Basis.IDENTITY
var transition := {}
var release_age := 0.0

func _capture_pose()->Dictionary:
	var bones := [hips,spine,head,mantle,skirt,thigh[0],shin[0],foot[0],thigh[1],shin[1],foot[1]]
	var transforms := []
	for bone:Node3D in bones: transforms.append(bone.transform)
	# The motor can turn on the same tick as a link. Keep the old facing at
	# the pelvis, then let the new beat turn into the requested heading.
	var correction := global_basis.orthonormalized().transposed()*shown_heading
	transforms[0]=Transform3D(correction,Vector3.ZERO)*transforms[0]
	return {"bones":bones,"from":transforms,"palm":arm[0].transform*elbow[0].transform*hand[0].transform}

func _blend_outgoing(w:float)->void:
	for i in transition.bones.size():
		var bone:Node3D=transition.bones[i]
		bone.transform=transition.from[i].interpolate_with(bone.transform,w)
	var target:Transform3D=arm[0].transform*elbow[0].transform*hand[0].transform
	var palm:Transform3D=transition.palm.interpolate_with(target,w)
	if mixed:palm.origin+=carry*(4.*w*(1.-w))
	_dance_hands(palm.origin,palm.basis)

func pose(action:String,phase:float)->void:
	if not is_instance_valid(rig): return
	if kin!=0:
		_sample_pose(action,phase)
		return
	var changed:=action!=shown or (DANCE.has(action) and phase<last_phase)
	if changed:
		mixed=DANCE.has(action) and DANCE.has(shown) and ((action in ["overhead","rise","slam"])!=(shown in ["overhead","rise","slam"]))
		carry=(wrist-previous_wrist).limit_length(.045)*1.25 if mixed else Vector3.ZERO
		transition=_capture_pose() if not shown.is_empty() and (DANCE.has(action) or DANCE.has(shown) or not transition.is_empty()) else {}
		release_age=0.
	elif phase!=last_phase:
		release_age+=get_physics_process_delta_time()
	_sample_pose(action,phase)
	if not transition.is_empty():
		var w:=smoothstep(0.,.32 if mixed else .24,phase) if DANCE.has(action) else smoothstep(0.,.16,release_age)
		if w<1.: _blend_outgoing(w)
		else: transition.clear()
	previous_wrist=wrist;wrist=(arm[0].transform*elbow[0].transform*hand[0].transform).origin
	shown=action; last_phase=phase; shown_heading=global_basis.orthonormalized()

func _sample_pose(action:String,phase:float)->void:
	var t:=clampf(phase,0,1)
	if kin==0 and DANCE.has(action):
		_dance_pose(action,t)
		return
	hips.rotation=Vector3.ZERO
	var wave:=sin(t*TAU); var b:=sin(t*TAU+.3)
	var swell:=sin(t*PI)
	var lead:=smoothstep(.0,.27,t)*(1.0-smoothstep(.27,.49,t))
	var cut:=smoothstep(.27,.51,t)*(1.0-smoothstep(.62,.98,t))
	var heavy:=1.0 if action=="heavy" else 0.0
	var gait:=1.16 if action=="sprint" else (1.0 if action=="run" else 0.0)
	var y:=.879+.004*b; var shift:=0.0; var lean:=-.035; var twist:float=[.14,.07,-.12,-.16,.12,-.04][kin]; var tilt:=.0
	var gaze:=Vector3(-.015+.018*b,-twist*.45,.015*b)
	var right:Vector3=[Vector3(-.105,.084,-.234),Vector3(-.105,.087,-.254),Vector3(-.316,.014,-.159),Vector3(-.34,.027,-.17),Vector3(-.344,.012,-.150),Vector3(-.335,.104,-.151)][kin]
	var left:Vector3=[Vector3(.134,.075,-.193),Vector3(.145,.079,-.2),Vector3(.268,.12,-.208),Vector3(.205,.035,-.141),Vector3(.335,.056,-.179),Vector3(.236,.108,-.224)][kin]
	var angle:Vector3=[Vector3(-.15,-.10,.53),Vector3(-.09,-.10,.39),Vector3(-.10,.17,.43),Vector3(.03,-.42,.29),Vector3(-.63,.12,.80),Vector3(-.04,.02,.20)][kin]
	var other:Vector3=[Vector3.ZERO,Vector3.ZERO,Vector3(-.11,-.24,-.14),Vector3.ZERO,Vector3(-.76,-.25,-1.12),Vector3(.18,-.12,.12)][kin]
	var draw:=.145; var nocked:=false; var bind:bool=kin in [0,1]
	var step_z:=0.0; var stance:=.0
	left.y+=.013*b; right.y+=.009*b
	match action:
		"run","sprint":
			y-=.065+.029*cos(t*TAU*2.0); lean-=.235; twist+=.15*wave; tilt+=.044*wave
			right+=Vector3(-.02,.075+.047*wave,-.1*wave); left+=Vector3(.015,.06-.04*wave,.15*wave)
			angle.x+=.19+.11*wave; angle.z+=.09*wave; gaze.x=.15
		"light","heavy":
			y-=lead*(.045+.037*heavy)+.045*cut; lean+=.15*lead-(.18+.10*heavy)*cut; twist+=(-.52-.20*heavy)*lead+(.68+.18*heavy)*cut
			shift+=.056*(cut-lead); step_z=-.13*cut; stance=.028*lead
			right+=Vector3(-.13,.21+.22*heavy,.115)*lead+Vector3(.16,.14,-.23)*cut
			left+=Vector3(.067,.11,.02)*lead+Vector3(.12,.08,.086)*cut
			angle+=Vector3(.42+.60*heavy,-.23,.85-.62*heavy)*lead+Vector3(-1.25-.42*heavy,.43,-.98+.49*heavy)*cut
			if kin==2: other+=Vector3(.2,.63,.11)*cut
			if kin==4:
				var echo:=smoothstep(.50,.68,t)*(1-smoothstep(.76,.99,t))
				left+=Vector3(-.37,.11,-.37)*echo; other+=Vector3(-.73,.46,1.86)*echo
		"guard":
			var g:=.78+.17*swell
			y-=.081*g; stance=.044*g; lean-=.12*g; gaze.x=.095; twist-=.24*g
			right+=Vector3(.065,.235,-.047)*g; left+=Vector3(-.154,.21,-.114)*g
			angle+=Vector3(-.02,.19,-1.05)*g; other+=Vector3(.12,.21,.20)*g
		"dodge":
			y-=.283*swell; shift=.18*swell; lean-=.47*swell; tilt-=.50*swell; twist+=.42*swell; stance=.083*swell; step_z=.116*swell
			right+=Vector3(-.028,.16,.03)*swell; left+=Vector3(-.086,.20,.04)*swell; angle+=Vector3(.53,-.25,.44)*swell; gaze.z=.22*swell
		"hit":
			var shock:=smoothstep(0,.13,t)*(1-smoothstep(.14,.96,t))
			y-=.091*shock; lean+=.45*shock; tilt+=.20*shock; twist-=.34*shock; gaze.x+=.23*shock
			right+=Vector3(-.13,.135,.18)*shock; left+=Vector3(.14,.06,.14)*shock; angle.z+=.65*shock; other.z-=.64*shock; bind=false
		"special":
			y-=.115*lead+.054*cut; twist-=.48*lead; twist+=cut*(1.04 if kin==4 else .45); lean+=.10*lead-.16*cut; stance=.049*swell
			right+=Vector3(-.11,.11,.085)*lead+Vector3(-.13,.42,-.09)*cut
			left+=Vector3(-.04,.09,-.04)*lead+Vector3(.18,.30,-.07)*cut
			angle+=Vector3(.30,.14,.61)*lead+Vector3(-.42,-.23,.07)*cut
			if kin==1: angle+=Vector3(-1.18,.13,.64)*cut
			if kin==2: left+=Vector3(-.25,-.05,-.20)*cut
			if kin==4: other+=Vector3(-.9,.41,-.85)*cut; angle.z+=1.1*cut
			if kin==5: left+=Vector3(-.13,.15,-.14)*cut; gaze.x=.14*cut
	var tuck:=smoothstep(.0,.25,t)*(1.-smoothstep(.70,1.,t)) if kin==0 and action=="dodge" else 0.
	if tuck>0.:
		var rotation_phase:=smoothstep(.06,.86,t)
		hips.rotation.x=-TAU*rotation_phase
		y=lerpf(.879,.73,tuck); shift=0.; lean=-.035-.72*tuck; twist=.14; tilt=.09*tuck
		gaze.x=-.48*tuck
		right=right.lerp(Vector3(-.06,.30,-.31),tuck)
		angle=angle.lerp(Vector3(.04,0.,1.52),tuck)
	if kin==3 and action in ["light","heavy","special"]:
		var lift:=smoothstep(.00,.30,t)*(1-smoothstep(.69,1,t))
		var tension:=smoothstep(.04,.48,t)*(1-smoothstep(.49,.53,t))
		right=right.lerp(Vector3(-.573,.402,-.228),lift)
		angle=angle.lerp(Vector3(.02,-.43,.06),lift)
		draw+=.48*tension; nocked=t<.51; twist=lerpf(twist,-.25,lift); gaze.y=.94*lift
		left=left.lerp(Vector3(.13,.35,-.20),lift)
	hips.position=Vector3(shift,y,0); spine.rotation=Vector3(lean,twist,tilt); head.rotation=gaze
	mantle.rotation=Vector3(-.07-gait*(.32+.095*wave)-.24*cut,-twist*.22,.028*b+tilt*.29)
	skirt.rotation=Vector3(.10+.122*gait+.082*cut,-twist*.10,-.06*wave*gait)
	for i in 2:
		var side:float=-1.0 if i==0 else 1.0
		var swing:=side*wave; var swing_lift:=maxf(0.0,side*cos(t*TAU))
		var f:=Vector3(side*(.161+stance)-shift,.102-y+gait*.142*swing_lift,-side*(.066+step_z)+gait*.25*swing)
		if tuck>0.: f=f.lerp(Vector3(side*.16,-.22,-.18+side*.06),tuck)
		_reach(thigh[i],shin[i],foot[i],f,Vector3(side*.17,0,-1),Basis.from_euler(Vector3(.30*gait*swing_lift,side*-.09,0)))
	var mat:=Basis.from_euler(angle)
	var lower_grip:=Vector3.DOWN*(.213 if kin==0 else .33)
	if bind:
		# Keep BOTH palms on the haft even at the outer limits of the swing.
		var off_center:Vector3=arm[1].position-mat*lower_grip
		for pass_index in 8:
			right=off_center+(right-off_center).limit_length(.54)
			right=arm[0].position+(right-arm[0].position).limit_length(.54)
	_reach(arm[0],elbow[0],hand[0],right,Vector3(-1,-.41,.43),mat)
	var actual:Transform3D=arm[0].transform*elbow[0].transform*hand[0].transform
	if bind: left=actual*lower_grip
	if kin==3:
		var anchor:=Vector3(draw,0,0)
		for s:float in [-1.,1.]:
			var silk:Node3D=grip.get_node("Silk%d"%int(s)); var d:=anchor-silk.position
			silk.basis=Basis(Quaternion(Vector3.DOWN,d.normalized())).scaled_local(Vector3(1,d.length(),1))
		var arrow:Node3D=grip.get_node("Nocked"); arrow.position=anchor; arrow.visible=nocked
		if nocked: left=actual*anchor
	_reach(arm[1],elbow[1],hand[1],left,Vector3(1,-.42,.35),Basis.from_euler(other))
	flare.visible=action=="special" and t>.18 and t<.84
	flare.rotation.y=t*TAU; flare.scale=Vector3.ONE*(.72+.30*swell)

# Cinder Ledger dance. Each row is palm XYZ, blade azimuth/elevation (degrees
# from forward), chest yaw/pitch, weight shift and pelvis height. Consecutive
# moves share their boundary shape; strike samples sit on a moving curve.
const DANCE = {
	"thrust": [
		[-0.105,0.084,-0.234,-74,59,8,-2,0,0.879],
		[-0.19,0.17,-0.21,6,12,-28,5,-0.06,0.8],
		[-0.03,0.33,-0.54,2,3,16,-18,0.02,0.77],
		[0.03,0.31,-0.45,-12,-5,24,-14,0.04,0.76],
		[0.105,0.31,-0.335,40.5,-4.5,33.5,-8.5,0.055,0.775],
	],
	"return_cut": [
		[0.105,0.31,-0.335,40.5,-4.5,33.5,-8.5,0.055,0.775],
		[0.18,0.31,-0.22,93,-4,43,-3,0.07,0.79],
		[-0.04,0.35,-0.43,-11,6,-12,-8,-0.02,0.8],
		[-0.19,0.41,-0.18,-98,23,-47,-2,-0.08,0.84],
		[-0.185,0.475,-0.18,-87.0,46.5,-43.0,2.0,-0.07,0.845],
	],
	"diagonal": [
		[-0.185,0.475,-0.18,-87.0,46.5,-43.0,2.0,-0.07,0.845],
		[-0.18,0.54,-0.18,-76,70,-39,6,-0.06,0.85],
		[0.02,0.3,-0.41,12,-11,12,-13,0.03,0.78],
		[0.19,0.14,-0.24,76,-33,48,-19,0.08,0.74],
		[0.13,0.205,-0.25,93.0,-7.5,40.0,-11.5,0.0625,0.77],
	],
	"turn": [
		[0.13,0.205,-0.25,93.0,-7.5,40.0,-11.5,0.0625,0.77],
		[0.07,0.27,-0.26,110,18,32,-4,0.045,0.8],
		[-0.08,0.41,-0.39,-45,12,-22,-6,-0.03,0.82],
		[-0.15,0.38,-0.24,-82,34,-37,3,-0.05,0.84],
		[-0.175,0.285,-0.205,-92.0,5.5,-41.0,-7.5,-0.0575,0.78],
	],
	"sweep": [
		[-0.175,0.285,-0.205,-92.0,5.5,-41.0,-7.5,-0.0575,0.78],
		[-0.2,0.19,-0.17,-102,-23,-45,-18,-0.065,0.72],
		[0.0,0.13,-0.4,-8,-19,7,-19,0.02,0.71],
		[0.18,0.21,-0.2,90,-9,43,-12,0.07,0.75],
		[0.09,0.445,-0.2,122.5,27.5,28.0,-1.5,0.0425,0.81],
	],
	"overhead": [
		[0.09,0.445,-0.2,122.5,27.5,28.0,-1.5,0.0425,0.81],
		[0.0,0.68,-0.2,155,64,13,9,0.015,0.87],
		[-0.05,0.41,-0.44,-7,17,-9,-13,-0.02,0.81],
		[-0.12,0.15,-0.31,-25,-47,-23,-21,-0.04,0.74],
		[-0.14,0.135,-0.255,-47.0,-47.0,-29.5,-19.5,-0.05,0.73],
	],
	"rise": [
		[-0.14,0.135,-0.255,-47.0,-47.0,-29.5,-19.5,-0.05,0.73],
		[-0.16,0.12,-0.2,-69,-47,-36,-18,-0.06,0.72],
		[0.01,0.38,-0.38,17,38,8,-5,0.01,0.81],
		[0.13,0.59,-0.19,78,76,32,10,0.05,0.86],
		[0.095,0.665,-0.175,108.0,74.5,26.0,10.5,0.0375,0.87],
	],
	"slam": [
		[0.095,0.665,-0.175,108.0,74.5,26.0,10.5,0.0375,0.87],
		[0.06,0.74,-0.16,138,73,20,11,0.025,0.88],
		[0.02,0.2,-0.42,6,-27,3,-22,0.025,0.72],
		[0.04,0.115,-0.27,15,-54,8,-26,0.02,0.68],
		[-0.105,0.084,-0.234,-74,59,8,-2,0,0.879],
	],
}

const DANCE_TIMES = [0.0,.19,.40,.61,1.0]
# Stepping boot, lateral step, fore/aft travel and clearance; other boot stays put.
const STEPS = {"thrust":[1,.045,-.25,.09],"return_cut":[0,-.14,-.09,.08],
 "diagonal":[1,.12,-.15,.10],"turn":[0,-.09,-.14,.20],
 "sweep":[0,-.17,-.04,.07],"overhead":[1,.02,-.18,.10],
 "rise":[0,-.06,-.14,.08],"slam":[1,.10,-.21,.17]}

func _dance_pose(action:String,t:float)->void:
	var weight:=action in ["slam","rise","overhead"]
	# Keep the authored strike at .40. Load late, then drive through contact.
	if weight and t<.40:
		t=.19*smoothstep(0.,.285,t) if t<.285 else lerpf(.19,.40,inverse_lerp(.285,.40,t))
	var keys:Array=DANCE[action]
	var i:=0
	while i<3 and t>DANCE_TIMES[i+1]: i+=1
	var u:=inverse_lerp(DANCE_TIMES[i],DANCE_TIMES[i+1],t)
	var q:=PackedFloat32Array()
	for j in 9:
		var a:float=keys[i][j]; var b:float=keys[i+1][j]
		# Carry velocity through contact, soften anticipation and the shared endpoints.
		var m:=0.0; var n:=0.0
		if i==2: m=(b-keys[i-1][j])*.42
		if i==1: n=(keys[i+2][j]-a)*.42
		if not weight:
			# Unevenly spaced Hermite tangents carry the blade through interior poses.
			var span:float=DANCE_TIMES[i+1]-DANCE_TIMES[i]
			if i>0:m=(b-keys[i-1][j])*span/(DANCE_TIMES[i+1]-DANCE_TIMES[i-1])*.82
			if i<3:n=(keys[i+2][j]-a)*span/(DANCE_TIMES[i+2]-DANCE_TIMES[i])*.82
		q.append(lerpf(a,b,u*u*(3.-2.*u))+u*(1.-u)*((1.-u)*m-u*n))
	if weight:
		var brace:=smoothstep(.04,.18,t)*(1.-smoothstep(.19,.40,t));var land:=smoothstep(.29,.40,t)*(1.-smoothstep(.48,.78,t))
		q[8]-=.074*brace+(.065 if action!="rise" else -.045)*land
		q[6]+=8.*brace-6.*land
	var step:Array=STEPS[action]
	var stride:=smoothstep(.025,.38,t)*(1.-smoothstep(.70,.99,t))
	var lift:=sin(PI*smoothstep(.025,.38,t))+sin(PI*smoothstep(.70,.99,t))
	var spin:=TAU*smoothstep(.015,.505,t) if action=="turn" else 0.
	# Pivot around the planted boot, not the centre of a sliding model.
	var pivot:=Vector3(.161,0,-.066)
	hips.rotation=Vector3(0,spin,0)
	var orbit:=pivot-hips.basis*pivot
	hips.position=orbit+hips.basis*Vector3(q[7],q[8],-.065*stride)
	spine.rotation=Vector3(deg_to_rad(q[6]),deg_to_rad(q[5]),-q[7]*1.15)
	head.rotation=Vector3(-spine.rotation.x*.48,-spine.rotation.y*.62,-spine.rotation.z*.55)
	mantle.rotation=Vector3(-.07-.24*stride,-spine.rotation.y*.25,.10*lift)
	skirt.rotation=Vector3(.10+.12*stride,-spine.rotation.y*.14,.06*lift)
	for k in 2:
		var side:=float(k*2-1)
		var boot:=Vector3(side*.161,.102,-side*.066)
		if k==int(step[0]): boot+=Vector3(step[1]*stride,step[3]*lift,step[2]*stride)
		boot-=Vector3(q[7],q[8],-.065*stride)
		_reach(thigh[k],shin[k],foot[k],boot,Vector3(side*.17,0,-1),Basis.from_euler(Vector3(.17*lift if k==int(step[0]) else 0.,side*-.09,0)))
	# Open the actual weapon path at anticipation and follow-through. Preserve
	# the contact direction at .40 and project each palm further out along
	# the stroke (rather than inflating the gameplay cone).
	var wing:=sin(PI*smoothstep(0.,.40,t))-sin(PI*smoothstep(.40,1.,t))
	var spread:float={"thrust":-28.,"return_cut":19.,"diagonal":-24.,"turn":18.,"sweep":-15.,"overhead":17.,"rise":-24.,"slam":22.}[action]
	var az:=deg_to_rad(q[3]+wing*spread); var el:=deg_to_rad(q[4])
	var blade:=Basis(Vector3.UP,-az)*Basis(Vector3.RIGHT,el-PI*.5)
	var mat:=spine.basis.transposed()*blade
	var right:=Vector3(q[0]*1.45,q[1],q[2])
	var reach:=mat.y*Vector3(.17,.085,.16)
	_dance_hands(right+reach,mat)
	flare.visible=false

func _dance_hands(right:Vector3,mat:Basis)->void:
	var haft:=Vector3.DOWN*.213
	var off:=arm[1].position-mat*haft
	for k in 12:
		right=off+(right-off).limit_length(.539)
		right=arm[0].position+(right-arm[0].position).limit_length(.539)
	_reach(arm[0],elbow[0],hand[0],right,Vector3(-1,-.41,.43),mat)
	_reach(arm[1],elbow[1],hand[1],right+mat*haft,Vector3(1,-.42,.35),mat)
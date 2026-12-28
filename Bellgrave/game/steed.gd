extends Node3D
## Metres, ground origin, facing -Z. Drive once per tick with elapsed seconds.
const COAT = "20212a"
const HAIR = "10111a"
const IRON = "414d61"
const EDGE = "a9b3bb"
const GOLD = "dda54e"
const RED = "821023"
const HIDE = "442323"
const HIP = Vector3(0,1.81,0.045)
var trunk: Node3D
var neck: Node3D
var tail: Node3D
var legs := []
var reins := []
var phase := 0.0
var last := -1.0
var batches := {}
var materials := []

func seat() -> Vector3:
	return trunk.transform * (HIP-Vector3.UP*1.28) if trunk else HIP

func _part(parent: Node3D, pos := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = pos
	return n

# Batch the sculpture by moving bone and finish, not by individual rivet.
func _surface(n: Node3D, c: String) -> SurfaceTool:
	var metal := int(c in [IRON,EDGE,GOLD])
	if not batches.has(n): batches[n] = {}
	if not batches[n].has(metal):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(materials[metal])
		batches[n][metal] = st
	return batches[n][metal]

func _quad(n: Node3D,a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: String) -> void:
	var st := _surface(n,col)
	st.set_color(Color(col).srgb_to_linear())
	for v in [a,b,c,a,c,d]: st.add_vertex(v)

# Cross sections: longitudinal station, offset, transverse and sagittal radii.
func _loft(n: Node3D,col: String,rows: Array,origin := Vector3.ZERO,rot := 0.0,count := 16) -> void:
	var prev := []
	for row in rows:
		var ring := []
		for i in count:
			var a := TAU*i/count
			ring.append(origin+Vector3(row[2]*cos(a),row[0],row[1]+row[3]*sin(a)).rotated(Vector3.RIGHT,rot))
		if not prev.is_empty():
			for i in count: _quad(n,prev[i-1],prev[i],ring[i],ring[i-1],col)
		prev = ring

func _oval(n: Node3D,c: String,p: Vector3,r: Vector3,rot := 0.0) -> void:
	var rows := []
	for i in 9:
		var a := PI*(i/8.0-0.5)
		rows.append([sin(a)*r.y,0,r.x*cos(a),r.z*cos(a)])
	_loft(n,c,rows,p,rot,12)

func _cord(n: Node3D,c: String,pts: Array,r: float,end := -1.0) -> void:
	var prev := []
	for j in pts.size():
		var tangent: Vector3 = (pts[mini(j+1,pts.size()-1)]-pts[maxi(j-1,0)]).normalized()
		var u := tangent.cross(Vector3.RIGHT if abs(tangent.x)<0.95 else Vector3.UP).normalized()
		var radius := lerpf(r,r if end<0 else end,float(j)/(pts.size()-1))
		var ring := []
		for i in 7: ring.append(pts[j]+u.rotated(tangent,TAU*i/7)*radius)
		if j>0:
			for i in 7: _quad(n,prev[i-1],prev[i],ring[i],ring[i-1],c)
		prev = ring

func _loop(n: Node3D,p: Vector3,w: float,h: float,r: float) -> void:
	var pts := []
	for i in 21: pts.append(p+Vector3(0,h*cos(TAU*i/20),w*sin(TAU*i/20)))
	_cord(n,GOLD,pts,r)

func _ready() -> void:
	for i in 2:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.metallic = i*0.58
		mat.roughness = 0.67-i*0.36
		materials.append(mat)
	trunk = _part(self,Vector3.UP*1.28)
	# Geometry is authored in standing coordinates, with pitch around the rib cage.
	var shell := _part(trunk,Vector3.DOWN*1.28)
	_loft(shell,COAT,[[-.99,0,0,0],[-.95,.01,.19,.22],[-.82,0,.31,.35],[-.61,0,.36,.43],[-.36,.04,.38,.43],[-.09,.065,.39,.405],[.2,.04,.36,.35],[.39,.01,.34,.34],[.6,-.025,.38,.39],[.79,0,.35,.36],[.94,.02,.24,.27],[1.01,.03,0,0]],Vector3(0,1.29,0),PI/2,24)
	neck = _part(shell,Vector3(0,1.38,-.64))
	_head()
	_tack(shell)
	tail = _part(shell,Vector3(0,1.52,.88))
	for i in 21:
		var x := .066*sin(i*2.4)
		var z := .055*cos(i*2.4)
		_cord(tail,[HAIR,"242430","171821"][i%3],[Vector3.ZERO,Vector3(x,-.028,.139+z),Vector3(x,-.115,.218+z),Vector3(x*1.26,-.27,.274+z),Vector3(x*1.3,-.54,.32+z),Vector3(x*1.6,-.85,.39+z+.037*sin(i)),Vector3(x*1.8,-1.26+.22*sin(i*37),.48+z*2)],.048,.002)
	for front in [true,false]:
		for side in [-1,1]: _leg(front,side)
	for n in batches:
		var mesh := ArrayMesh.new()
		for st in batches[n].values():
			st.generate_normals()
			st.index()
			st.commit(mesh)
		var view := MeshInstance3D.new()
		view.mesh = mesh
		n.add_child(view)
	batches.clear()
	animate(0,0)
	last = -1

func _head() -> void:
	_loft(neck,COAT,[[-.36,-.04,0,0],[-.22,-.055,.26,.26],[0,-.075,.315,.325],[.24,-.16,.257,.32],[.43,-.29,.205,.27],[.6,-.425,.16,.216],[.71,-.53,.13,.16],[.77,-.59,.04,.05]],Vector3.ZERO,0,22)
	# Poll to lip, with dished nasal bridge and a heavy jowl.
	_loft(neck,COAT,[[.12,-.924,0,0],[.15,-.93,.102,.103],[.22,-.925,.125,.137],[.29,-.89,.104,.137],[.375,-.815,.104,.146],[.48,-.721,.144,.201],[.57,-.675,.165,.184],[.695,-.636,.149,.151],[.77,-.61,.103,.095],[.79,-.608,0,0]])
	_oval(neck,"34313a",Vector3(0,.211,-.938),Vector3(.131,.092,.141))
	for i in 27:
		var f := i/26.0
		var base := Vector3(0,.762-.49*f,-.56+.72*f-.085*f*f)
		for s in [-1,1]:
			_cord(neck,[HAIR,"22232d","15151f"][i%3],[base,base+Vector3(s*.035,.07,.05),base+Vector3(s*.09,.056,.135),base+Vector3(s*(.18+.067*f),-.118-.098*sin(i*14),.188+.07*sin(i*21))],.062,.001)
	for s in [-1,1]:
		_loft(neck,COAT,[[0,0,.038,.048],[.076,.005,.05,.043],[.158,-.005,.026,.026],[.213,-.03,0,0]],Vector3(s*.093,.727,-.608),0,10)
		_oval(neck,"573337",Vector3(.096*s,.839,-.648),Vector3(.025,.065,.012),-.14)
		_oval(neck,COAT,Vector3(.082*s,.484,-.638),Vector3(.095,.152,.138),-.42)
		_oval(neck,HAIR,Vector3(.149*s,.584,-.752),Vector3(.026,.035,.046),-.35)
		_oval(neck,"d37b28",Vector3(.171*s,.589,-.761),Vector3(.008,.015,.024))
		_oval(neck,HAIR,Vector3(.177*s,.59,-.766),Vector3(.004,.009,.015))
		_oval(neck,"09080c",Vector3(.089*s,.232,-1.033),Vector3(.029,.04,.022),.55)
		_cord(neck,HAIR,[Vector3(0,.155,-1.046),Vector3(.09*s,.16,-1.016),Vector3(.125*s,.18,-.943),Vector3(.11*s,.205,-.862)],.008)
		_cord(neck,HIDE,[Vector3(0,.76,-.543),Vector3(s*.144,.69,-.596),Vector3(s*.18,.501,-.704),Vector3(s*.135,.309,-.835),Vector3(s*.141,.212,-.893)],.023)
		_cord(neck,GOLD,[Vector3(s*.191,.504,-.714),Vector3(s*.149,.314,-.843),Vector3(s*.155,.213,-.901)],.006)
		_loop(neck,Vector3(.148*s,.212,-.894),.052,.052,.009)
		_oval(neck,GOLD,Vector3(s*.182,.51,-.7),Vector3(.019,.035,.035))
		_cord(neck,HIDE,[Vector3(0,.314,-1.028),Vector3(.098*s,.311,-.978),Vector3(.129*s,.293,-.87),Vector3(.077*s,.264,-.766),Vector3(0,.254,-.752)],.022)
		_cord(neck,GOLD,[Vector3(0,.324,-1.041),Vector3(.099*s,.321,-.992),Vector3(.144*s,.303,-.87)],.006)
		# Fluted chamfron, raised rim around the eye cutout.
		var rim := []
		var mid := []
		for row in [[.33,-1.02,.038,.02],[.485,-.935,.111,.059],[.598,-.854,.084,.025],[.661,-.821,.174,.103],[.748,-.759,.141,.08],[.785,-.705,.07,.044]]:
			rim.append(Vector3(s*row[2],row[0],row[1]+row[3]))
			mid.append(Vector3(0,row[0],row[1]-.019))
			if rim.size()>1: _quad(neck,mid[-2],mid[-1],rim[-1],rim[-2],IRON)
		_cord(neck,GOLD,rim,.01)
		if s==1: _cord(neck,EDGE,mid,.011)
		for j in [1,3,4]: _oval(neck,GOLD,rim[j],Vector3.ONE*.016)
		for j in 4:
			var q := Vector3(s*(.284-.031*j),.106+j*.104,-.13-j*.053)
			_oval(neck,IRON,q,Vector3(.044,.135,.238-j*.02),-.48)
			_cord(neck,GOLD,[q+Vector3(.034*s,.022,-.146),q+Vector3(.045*s,-.062,-.04),q+Vector3(.033*s,-.099,.093)],.008)
			_oval(neck,GOLD,q+Vector3(.045*s,-.027,.025),Vector3.ONE*.015)
	_oval(neck,GOLD,Vector3(0,.66,-.84),Vector3(.054,.062,.031),.48)
	_oval(neck,RED,Vector3(0,.66,-.865),Vector3(.031,.041,.016),.48)

func _tack(n: Node3D) -> void:
	_oval(n,HIDE,Vector3(0,1.63,0),Vector3(.316,.093,.399))
	_oval(n,"6d3928",Vector3(0,1.685,.045),Vector3(.252,.049,.292))
	for z in [-.25,.33]:
		_oval(n,HIDE,Vector3(0,1.711,z),Vector3(.265,.121,.072),-.32)
		_oval(n,GOLD,Vector3(0,1.752,z),Vector3(.262,.019,.076),-.32)
	for s in [-1,1]:
		# Two skirt panels separated by the girth; paired woven borders and split hem.
		for rear in [false,true]:
			var prev := []
			for i in 57:
				var f := i/56.0
				var z := lerpf(.08,1.01,f) if rear else lerpf(-.952,-.092,f)
				var taper := maxf(0,(absf(z)-.74)*3.5)
				var x := .417-.165*taper*taper+.012*sin(33*z)
				var top := 1.679-.185*taper*taper-.041*cos(5*z)
				var hem := (.762 if rear else .843)+.207*pow(2*f-1,2)
				var torn := hem-.056-.085*absf(sin(19*i+s))+.065*sin(2*i)
				if i%9==2: torn=hem+.018
				var column := []
				for a in [[.004,top],[.222,top-.038],[.328,top-.14],[.396,1.34],[.417,1.13],[.43,hem+.082],[.432,hem+.061],[.434,hem+.046],[.435,hem+.038],[.44,torn]]:
					var drop := maxf(0,1.2-a[1])
					var edge := Vector3(s*(a[0]+(x-.417)*minf(1,a[0]*3)+drop*.031*sin(42*z)),a[1],z+drop*drop*(.29+.018*sin(i)))
					column.append(edge)
					var k := column.size()-1
					if i>0 and k>0:
						var color := RED if rear else "720c20"
						if k in [6,8] or i in [2,55]: color=GOLD
						elif k==9: color="6e0e20"
						elif i in [1,56]: color=HIDE
						_quad(n,prev[k-1],prev[k],edge,column[k-1],color)
				prev=column
			# Sunburst with elongated spear rays and a garnet centre.
			var hub := Vector3(.458*s,1.124,.589 if rear else -.563)
			for j in 12:
				var ray := Vector3(0,cos(j*PI/6),sin(j*PI/6))
				var cross_ray := ray.cross(Vector3.RIGHT)
				var length := .242 if j%3==0 else .144
				_quad(n,hub+ray*.059,hub+ray*.105+cross_ray*.024,hub+ray*length,hub+ray*.105-cross_ray*.024,GOLD)
			_loop(n,hub,.094,.094,.009)
			_oval(n,GOLD,hub,Vector3(.014,.052,.052))
			_oval(n,RED,hub+Vector3(.014*s,0,0),Vector3(.008,.034,.034))
		_oval(n,HIDE,Vector3(.351*s,1.411,.017),Vector3(.086,.262,.226),.15)
		_cord(n,HIDE,[Vector3(.239*s,1.64,-.058),Vector3(.413*s,1.42,-.045),Vector3(.423*s,1.12,-.007),Vector3(.281*s,.895,.015),Vector3(0,.815,.016)],.058)
		_cord(n,"834531",[Vector3(.445*s,1.495,-.103),Vector3(.473*s,1.24,-.14),Vector3(.485*s,1.08,-.166)],.019)
		_loop(n,Vector3(.485*s,.988,-.166),.088,.099,.013)
		_cord(n,EDGE,[Vector3(.485*s,.901,-.238),Vector3(.485*s,.901,-.094)],.016)
		for j in 6: _oval(n,GOLD,Vector3(.437*s,1.449,.039*j-.073),Vector3.ONE*.012)
		for j in 3:
			var plate := Vector3(s*(.29-.04*j),1.455-.116*j,-.778-.058*j)
			_oval(n,IRON,plate,Vector3(.155,.171,.273),-.27)
			_cord(n,GOLD,[plate+Vector3(.021*s,-.061,-.252),plate+Vector3(.134*s,-.08,-.104),plate+Vector3(.136*s,-.082,.052),plate+Vector3(.065*s,-.115,.205)],.012)
			_oval(n,GOLD,plate+Vector3(.157*s,0,-.052),Vector3.ONE*.023)
		var line := []
		for i in 6:
			var link := _part(n)
			_cord(link,HIDE,[Vector3.ZERO,Vector3.DOWN],.011)
			line.append(link)
		reins.append(line)
	_cord(n,HIDE,[Vector3(-.104,1.983,-.345),Vector3(-.07,1.893,-.29),Vector3(0,1.83,-.257),Vector3(.07,1.893,-.29),Vector3(.104,1.983,-.345)],.012)
	_oval(n,IRON,Vector3(0,1.28,-.967),Vector3(.296,.265,.151))
	_oval(n,GOLD,Vector3(0,1.284,-1.111),Vector3(.109,.112,.037))
	_oval(n,RED,Vector3(0,1.284,-1.14),Vector3(.075,.079,.02))

func _leg(front: bool,s: int) -> void:
	var upper := _part(self)
	var lower := _part(self)
	var shoe := _part(self)
	legs.append([upper,lower,shoe,front,s])
	var radius := .143 if front else .188
	_loft(upper,COAT,[[-1.08,0,0,0],[-1,.0,.078,.084],[-.86,.0,.074,.078],[-.55,.014,.102,.116],[-.32,.016,radius,radius*1.24],[0,0,radius,radius*1.27],[.21,0,0,0]])
	_oval(lower,COAT,Vector3.ZERO,Vector3(.08,.187,.086))
	_loft(lower,COAT,[[-1.04,0,0,0],[-1,0,.058,.06],[-.871,0,.068,.078],[-.65,0,.048,.057],[-.18,0,.066,.071],[0,0,.075,.076]])
	_loft(lower,IRON,[[-.76,0,.062,.069],[-.68,0,.065,.071],[-.245,0,.079,.083],[-.15,0,.083,.086]])
	for q in [-.73,-.295,-.19]:
		var r: float = .089+.031*q
		_loft(lower,GOLD,[[q-.021,0,r,r+.005],[q+.021,0,r,r+.005]])
	_oval(shoe,COAT,Vector3(0,.139,.018),Vector3(.068,.099,.072),.33)
	_loft(shoe,"342e31",[[.004,-.025,0,0],[.004,-.025,.087,.113],[.029,-.025,.089,.115],[.11,0,.072,.078],[.125,0,.058,.058]])
	_loft(shoe,EDGE,[[.0,-.025,.089,.115],[.019,-.025,.09,.116]])

func _span(node: Node3D,a: Vector3,b: Vector3) -> void:
	var down := b-a
	node.transform=Transform3D(Basis(Quaternion(Vector3.DOWN,down.normalized())).scaled_local(Vector3(1,down.length(),1)),a)

func animate(speed: float,t: float) -> void:
	if not trunk: return
	var v := clampf(speed,0,25)
	var moving := smoothstep(0,1.6,v)
	var run := smoothstep(3,9,v)
	var power := moving*(.31+.69*sqrt(v/25))
	var rate := .69+.082*minf(v,10)+.045*maxf(0,v-10)
	# Integrate cadence so acceleration never jumps the stride phase.
	phase=fposmod(phase+TAU*rate*(t-last),TAU) if last>=0 and t>=last else fposmod(t*rate*TAU,TAU)
	last=t
	var bob := power*(.074*cos(phase-.64)+.017*cos(phase*2))
	trunk.position.y=1.28+bob+.009*sin(t*2.7)*(1-moving)
	trunk.rotation.x=.071*power*sin(phase)
	trunk.rotation.z=.018*power*cos(phase)
	neck.rotation.x=.022*sin(t*2.2)-power*(.25+.105*sin(phase+.72))
	neck.rotation.y=.026*sin(1.6*t)
	tail.rotation.x=-power*.87+.098*sin(phase-.8)
	tail.rotation.z=.124*sin(3.2*t)+power*.11*sin(phase)
	for i in 2:
		var s := i*2-1
		var p := neck.transform*Vector3(.148*s,.212,-.894)
		for j in 6:
			var f := (j+1)/6.0
			var q := (neck.transform*Vector3(.148*s,.212,-.894)).lerp(Vector3(.104*s,1.983,-.345),f)+Vector3(.176*s,-.15+.023*sin(phase+f),0)*sin(f*PI)
			_span(reins[i][j],p,q)
			p=q
	for leg in legs:
		var front: bool = leg[3]
		var s: int = leg[4]
		var sign_z := -1 if front else 1
		var angle := phase+(0.0 if front else PI)+s*lerpf(PI*.5,.39,run)
		var base := Vector3(s*.199,-.087,.609*sign_z)
		var joint := trunk.transform*base
		joint.z-=.158*power*cos(angle)
		# Keep the recovering hind hoof behind the fore hoof on the same track.
		var extension := smoothstep(-.65,.65,-sign_z*cos(angle))
		var reach := power*lerpf(.482,.86 if front else .906,extension)
		var airborne := smoothstep(-.43,.84,-sin(angle))
		var lifted := maxf(0.0,absf(cos(angle))-.36)/.64
		var lift := power*(.34*airborne+.275*lifted*lifted)
		var hoof := Vector3(s*.2,lift,sign_z*.629-reach*cos(angle)+s*.061*(1-moving))
		var roll := power*airborne*(.84*cos(angle)-.55)
		leg[2].position=hoof
		leg[2].rotation.x=roll
		var fetlock: Vector3 = leg[2].transform*Vector3(0,.182,.034)
		var knee := joint.lerp(fetlock,.558)
		knee.z+=sign_z*(.032 if front else .154)
		knee.z+=sign_z*power*airborne*.22
		knee.y+=power*airborne*.107
		_span(leg[0],joint,knee)
		_span(leg[1],knee,fetlock)

extends Node3D
# The Sold Company, before the oath breaks. Feet at origin; forward is -Z.
var kind = 0
static func V(x:float,y:float,z:float) -> Vector3: return Vector3(x,y,z)
const U = Vector3.UP
const F = Vector3.FORWARD
const X = Vector3.RIGHT
const O = Vector3.ZERO
const INK = Color('19141b')
const HIDE = Color('4a2723')
const BRASS = Color('ce9553')
const EDGE = Color('d0dde0')
const IRON = Color('39404a')
static var patterns := {}
static var finish: StandardMaterial3D
var rig := {}
var batch: SurfaceTool
var current: MeshInstance3D
var plate: Color
var cloth: Color
var skin: Color
var hair: Color
var trim: Color
var width: float

func _ready() -> void:
	plate = [Color('7b8587'),Color('68574d'),Color('345993')][kind]
	cloth = [Color('107170'),Color('843624'),Color('202449')][kind]
	skin = [Color('d39979'),Color('ae7254'),Color('dfaf90')][kind]
	hair = [Color('9f201d'),Color('51443e'),Color('d9b879')][kind]
	trim = EDGE if kind == 2 else BRASS
	width = [.198,.244,.206][kind]
	if not finish:
		finish = StandardMaterial3D.new()
		finish.vertex_color_use_as_albedo = true
		finish.vertex_color_is_srgb = true
		finish.cull_mode = BaseMaterial3D.CULL_DISABLED
		finish.roughness = .58
		finish.rim_enabled = true
		finish.rim = .32
	if patterns.has(kind):
		for row in patterns[kind]:
			_joint(row[0],row[1],row[2])
			current.mesh = row[3]
	else:
		patterns[kind] = []
		_body()
		_face()
		_mantle()
		for s in [-1,1]: _limbs(s)
		_weapon()
		_flush()
	animate('idle',0,0)

func _joint(id:String,parent:String,at:Vector3):
	current = MeshInstance3D.new()
	current.name = id
	rig[id] = current
	rig.get(parent,self).add_child(current)
	current.position = at

func _flush():
	if batch:
		batch.set_material(finish)
		current.mesh = batch.commit()
		patterns[kind].back().append(current.mesh)

func _start(id:String,parent:String,at:Vector3):
	_flush()
	_joint(id,parent,at)
	patterns[kind].append([id,parent,at])
	batch = SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color):
	var n = (c-a).cross(b-a).normalized()
	if n == O: return
	batch.set_normal(n)
	batch.set_color(col)
	batch.add_vertex(a)
	batch.add_vertex(b)
	batch.add_vertex(c)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color):
	_tri(a,b,c,col)
	_tri(a,c,d,col)

# Profiles run bottom to top: height, half width, depth, forward offset.
func _shell(at:Vector3,rows:Array,col:Color,n:=12,flute:=0.0):
	var prev = []
	for r in rows:
		var ring = []
		for i in n:
			var a = TAU*i/n
			var k = 1.0-flute*(i%2)
			ring.append(at+V(sin(a)*r[1]*k,r[0],-cos(a)*r[2]*k-r[3]))
		if prev:
			for i in n: _quad(prev[i-1],prev[i],ring[i],ring[i-1],col)
		else:
			for i in range(2,n): _tri(ring[0],ring[i],ring[i-1],col)
		prev = ring
	for i in range(2,n): _tri(prev[0],prev[i-1],prev[i],col)

func _rod(a:Vector3,b:Vector3,r:float,h:float,col:Color,n:=7):
	var axis = (b-a).normalized()
	var side = axis.cross(X if absf(axis.x)<.9 else U).normalized()
	var last = side
	for i in range(1,n+1):
		var next = side.rotated(axis,TAU*i/n)
		_quad(a+r*last,a+r*next,b+h*next,b+h*last,col)
		_tri(b,b+h*last,b+h*next,col)
		_tri(a,a+r*next,a+r*last,col)
		last = next

func _gem(at:Vector3,size:Vector3,col:Color):
	_shell(at,[[-size.y,0,0,0],[-size.y*.36,size.x,size.z,0],[size.y*.4,size.x,size.z,0],[size.y,0,0,0]],col,8)

func _body():
	_start('hips','',U*.92)
	_shell(O,[[-.135,.184,.129,0],[0,.19,.137,0],[.145,.135,.102,0]],INK)
	_start('chest','hips',O)
	var w = width
	_shell(O,[[0,w*.77,.116,0],[.21,w*.76,.12,0],[.39,w,.156,.016],[.48,w,.12,0],[.55,.09,.086,0]],plate,32,.068 if kind==2 else .012)
	for i in 3:
		var r = w*(.84-.025*i)
		_shell(U*(.084+.061*i),[[0,r,.139,0],[.012,r,.138,0],[.08,r-.014,.12,0]],IRON if kind==1 else plate.darkened(.19))
		_shell(U*(.084+.061*i),[[0,r,.14,0],[.007,r,.14,0]],trim)
	_shell(O,[[.006,w*.93,.15,0],[.086,w*.87,.14,0]],HIDE)
	_gem(F*.15+U*.044,V(.057,.047,.018),trim)
	_gem(F*.166+U*.044,V(.031,.026,.009),INK)
	_rod(U*.485,U*.654,.079,.065,skin,12)
	for i in 3:
		_rod(U*(.485+.026*i),U*(.52+.026*i),.145-.012*i,.118-.009*i,cloth.lightened(i*.05),14)
	for s in [-1,1]:
		var pin = V(s*w*.69,.465,-.099)
		_rod(pin,V(0,.335,-.169),.012,.007,trim)
		_gem(pin,V(.039,.039,.024),trim)
		_gem(pin+F*.021,V(.022,.022,.01),cloth.lightened(.18))
		for i in 3:
			var p = V(s*(w*.58+i*.013),.39-i*.018,-.15+i*.01)
			_rod(p,p+V(.037,-.046,.018)*s,.004,.0003,IRON)
		for i in 3:
			var p = V(s*(.062+i*.048),.015,-.136+.024*i)
			var q = p+V(s*.029,-.19+.022*i,-.025)
			_rod(q,p,.045,.029,plate.darkened(.24+i*.08),6)
			_gem(q+F*.041,V(.008,.008,.006),trim)
	if kind==1:
		_rod(V(-.155,.08,-.104),V(.02,.38,-.168),.039,.04,HIDE)
		_rod(V(.02,.38,-.168),V(.204,.502,-.062),.04,.042,HIDE)
		for i in 17:
			var a = i*TAU/17
			_rod(V(.24*sin(a),.397+.04*cos(4*a),-.17*cos(a)),V(.144*sin(a),.543,-.114*cos(a)),.008,.052,hair.lightened((i%3)*.063))
	else:
		_gem(V(0,.336,-.17),V(.03,.072,.014),trim)
		_gem(V(0,.337,-.181),V(.015,.04,.007),cloth)

# A swept, flattened lock with a convex ridge and an asymmetric glint.
func _lock(root:Vector3,bow:Vector3,tip:Vector3,r:float,dye:Color):
	var side = (tip-root).cross(bow-root).normalized()
	if side.length_squared()<.5: side=X
	var prev = []
	for i in 7:
		var u = i/6.0
		var a = root.lerp(bow,u)
		var b = bow.lerp(tip,u)
		var mid = a.lerp(b,u)
		var normal = side.cross(b-a).normalized()
		var w = r*(.71+.52*sin(PI*u))*(1-u*u)
		var ring = []
		for j in 8:
			var angle = j*PI*.25
			ring.append(mid+w*(side*cos(angle)+normal*.64*sin(angle)))
		if prev:
			for j in 8:
				_quad(prev[j-1],prev[j],ring[j],ring[j-1],dye.lightened(.13) if j%4==2 else dye)
		prev=ring

func _face():
	_start('head','chest',V(0,.67,-.018))
	var jaw = [.056,.088,.066][kind]
	_shell(O,[[-.132,.031,.042,.059],[-.11,jaw,.076,.03],[-.061,.094,.097,.017],[-.018,.106,.112,.004],[.008,.102,.107,.004],[.038,.106,.115,0],[.098,.093,.099,0],[.136,.042,.055,0]],skin,16)
	var shade = skin.darkened(.33)
	_shell(O,[[-.055,.016,.012,.112],[-.044,.018,.019,.124],[.028,.009,.007,.11]],skin,7)
	for s in [-1,1]:
		_gem(V(s*.101,-.024,.004),V(.017,.033,.016),skin)
		var a = V(s*.017,-.003,-.114)
		var b = V(s*.071,.008,-.089)
		var m = a.lerp(b,.48)+F*.007
		var lid = m+U*(.006 if kind==1 else .009)
		var lower = m-U*.009
		_quad(a,lid,b,lower,Color('f7dfc4'))
		_rod(a,lid,.001,.0035,INK)
		_rod(lid,b+X*s*.006,.0035,.001,INK)
		_gem(m+F*.002,V(.008,.009,.004),[Color('285550'),Color('6c351e'),Color('254478')][kind])
		_gem(m+F*.006,V(.004,.007,.002),INK)
		_gem(m+F*.008+U*.003+X*.002,V(.002,.002,.002),EDGE)
		_rod(V(.103*s,-.009,-.01),V(.112*s,-.036,-.009),.006,.003,shade)
		_rod(V(.026*s,-.037,-.112),V(.082*s,-.031,-.075),.004,.001,skin.darkened(.13))
		_rod(a+U*.013,m+U*.023,.005,.008,hair.darkened(.56))
		_rod(m+U*.023,b+U*.016,.008,.001,hair.darkened(.56))
		_rod(m-U*.017,b-U*.01,.002,.0005,shade)
		_rod(V(0,-.078,-.115),V(s*.031,-.082,-.106),.004,.001,Color('733535'))
		_rod(V(0,-.084,-.114),V(s*.024,-.083,-.11),.003,.001,skin.darkened(.18))
		_rod(V(s*.006,-.053,-.13),V(s*.017,-.05,-.121),.002,.001,shade)
		if kind==1:
			for i in 6:
				var f = i*.016
				_lock(V(s*f,-.09+f*.44,-.094+f*.54),V(s*f*1.2,-.166+f*.5,-.146+f*.47),V(s*f*.77,-.203+f*.65,-.089+f*.25),.027,hair.lightened(.09*(i%3)))
			_rod(V(0,-.066,-.118),V(s*.057,-.104,-.102),.011,.005,hair)
		else:
			_gem(V(.112*s,-.061,0),V(.007,.018,.008),trim)
	if kind==0:
		_rod(V(.076,-.052,-.081),V(.047,-.014,-.108),.002,.004,Color('934c41'))
		_rod(V(.047,-.014,-.108),V(.032,.056,-.111),.004,.001,Color('934c41'))
	_shell(O,[[-.094,.091,.067,-.061],[.041,.117,.114,-.019],[.101,.107,.117,0],[.146,.077,.085,0],[.162,.024,.031,0]],hair.darkened(.19),18)
	for i in 18:
		var a = TAU*i/18
		var lock = V(.115*sin(a),.068-.15*absf(sin(a))-.058*maxf(0,-cos(a))+.013*sin(7*a),-.113*cos(a))
		if kind==1: lock.y+=.059
		if kind==2:
			lock.y-=.045 if absf(lock.x)>.085 else .008
			lock.x+=.047*maxf(0,cos(a))
		elif kind==0:
			lock.x-=.036*maxf(0,cos(a))
			lock.y+=.043*maxf(0,cos(a))
		var mid = V(.091*sin(a),.106+.018*sin(3*a),-.102*cos(a))
		var dye = hair.lightened(.052*(i%3))
		var part = V([.041,0,-.048][kind],.143,.013)
		var out = V(sin(a),0,-cos(a))
		_lock(part,mid*.86+U*.095,mid.lerp(lock,.32)+out*.027,.036,dye)
		_lock(mid-U*.002,mid.lerp(lock,.5)+out*.048+X*(.021*sin(3*a)),lock,.031,dye)
	if kind==2:
		# Open silver diadem sits over the swept fringe.
		for s in [-1,1]:
			var prev = V(0,.039,-.142)
			for i in range(1,11):
				var a = i*.18
				var pt = V(s*.145*sin(a),.038+.035*sin(a*1.7),-.144*cos(a))
				_rod(prev,pt,.007,.007,trim)
				prev=pt
		_gem(V(0,.044,-.144),V(.019,.032,.009),trim)
		_gem(V(0,.044,-.154),V(.012,.022,.006),plate)
	if kind==0:
		_start('braid','head',V(0,.012,.109))
		for i in 12:
			var r = .042-.0019*i
			var s = 1-2*(i%2)
			var a = V(.018*s,-i*.049,.057+minf(i*.028,.136))
			_lock(a,a+V(.041*s,-.044,.028),a+V(-s*.035,-.096,.019),r,hair.lightened(.09*(i%2)))
		_rod(V(0,-.55,.2),V(0,-.585,.2),.034,.029,BRASS)
		_rod(V(0,-.58,.2),V(.02,-.681,.21),.029,.001,hair)

func _mantle():
	_start('cape','chest',V(0,.493,.087))
	var length = [1.14,.65,.87][kind]
	for i in 20:
		var pts = []
		for j in [i,i+1]:
			var x = j*.1-1
			var d = .05*cos(j*1.57)
			var hem = length*(1-.16*x*x)-(.21 if kind==1 else .066)*absf(sin(j*2.12))
			pts.append([V(x*width,0,0),V(x*.26,-.24,.119+d*.61),V(x*.354,-hem+.04,.26+d),V(x*.36,-hem,.27+d)])
		for k in 3:
			_quad(pts[0][k],pts[0][k+1],pts[1][k+1],pts[1][k],trim if kind!=1 and (i==0 or i==19 or k==2) else cloth.darkened((i%4)*.066))

func _limbs(s:int):
	var id = str(s)
	_start('leg'+id,'hips',V(s*.101,0,0))
	_shell(O,[[-.43,.067,.074,0],[-.32,.083,.087,.005],[-.16,.101,.106,.006],[-.05,.105,.115,-.009],[0,.097,.102,0]],INK)
	_rod(-U*.218,-U*.25,.092,.088,HIDE)
	_start('shin'+id,'leg'+id,-U*.423)
	_shell(O,[[-.414,.052,.061,0],[-.175,.079,.091,-.011],[-.066,.075,.079,0],[0,.065,.066,0]],plate if kind==0 else HIDE,10)
	_gem(F*.053,V(.081,.096,.048),plate)
	_rod(F*.097,F*.062-U*.348,.014,.006,trim)
	for y in [.087,.285,.363]: _rod(-U*y,-U*(y+.023),.092-y*.074,.091-y*.074,IRON)
	_start('boot'+id,'shin'+id,-U*.413)
	_shell(O,[[-.085,.072,.145,.061],[-.052,.072,.146,.061],[-.018,.065,.123,.051],[.046,.057,.067,0]],HIDE,12)
	_shell(O,[[-.084,.072,.15,.063],[-.061,.074,.15,.063]],INK)
	_gem(V(0,-.042,-.144),V(.069,.04,.078),IRON)
	_start('arm'+id,'chest',V(s*width,.437,0))
	_shell(O,[[-.315,.056,.059,0],[-.235,.061,.069,0],[-.171,.073,.082,.005],[-.093,.081,.079,0],[0,.077,.076,0]],cloth.darkened(.48))
	if not (kind==1 and s==-1):
		for i in 3:
			var r = (.106-.007*i)*(1.23 if s==1 and kind!=2 else 1.0)
			var at = V(s*.021,-.055*i,0)
			_shell(at,[[-.049,r,r,0],[.022,r*.94,r*.92,0],[.084,r*.52,r*.56,0],[.096,0,0,0]],plate.darkened(.09*i),16,.09 if kind==2 else 0.0)
			_rod(at-U*.051,at-U*.04,r*1.02,r*1.02,trim,16)
			_gem(at+F*r,V(.009,.01,.008),trim)
	_start('fore'+id,'arm'+id,-U*.307)
	_gem(O,V(.064,.069,.069),IRON)
	_rod(-U*.044,-U*.259,.072,.043,plate if s==1 else HIDE,10)
	for y in [.056,.19,.236]: _rod(-U*y,-U*(y+.018),.084-y*.13,.083-y*.13,trim if y==.19 else IRON,10)
	_gem(-U*.304,V(.053,.078,.061),HIDE)
	for i in 4: _rod(V(-.031,-.279-i*.019,-.049),V(.032,-.279-i*.019,-.049),.014,.014,IRON)
	_gem(V(-s*.04,-.28,-.026),V(.025,.042,.025),HIDE)

func _weapon():
	_start('blade','fore1',-U*.306)
	_rod(-F*.217,F*.17,.023,.023,HIDE)
	_gem(-F*.216,V(.038,.038,.057),trim)
	for i in 9: _rod(-F*(.164-i*.036),-F*(.154-i*.036),.025,.025,IRON)
	if kind==1:
		_rod(F*.12,F*.854,.032,.022,IRON)
		for i in 7:
			var d = X.rotated(F,i*TAU/7)
			var h = d.cross(F)*.024
			var a = F*.562
			var b = F*.722+d*.153
			var c = F*.83+d*.102
			var e = F*.91
			for s in [-1,1]: _quad(a+h*s,b,c,e+h*s,plate)
			_rod(b,c,.012,.009,EDGE)
		_rod(F*.526,F*.59,.043,.05,BRASS)
		_rod(F*.838,F*.99,.049,0,IRON)
		return
	for s in [-1,1]:
		_rod(F*.134,U*.184*s+F*(.133+.065*s),.032,.014,trim)
		if kind==2:
			var prev = -F*.139
			for i in range(1,15):
				var a = PI*i/14
				var pt = F*(-.14*cos(a))+U*sin(a)*s*.104+X*.042*sin(a*2)
				_rod(prev,pt,.01,.01,trim)
				prev = pt
	if kind==2: _rod(F*.127,F*.218,.103,.034,plate,16)
	var last = []
	for i in 19:
		var u = i/18.0
		var mid = F*(.14+u*(1.32 if kind==0 else 1.09))+U*(.21*pow(u,3) if kind==0 else 0.0)
		var r = (.068+.018*u if kind==0 else .019-.011*u)*minf(1,(1-u)*6)
		var section = [mid+U*r,mid+X*r*.31,mid-U*r,mid-X*r*.31]
		if last:
			for j in 4: _quad(last[j-1],last[j],section[j],section[j-1],EDGE if j in [2,3] else plate)
		last = section

func animate(pose:String,p:float,t:float) -> void:
	if not current: return
	var phase = t*10.8
	var run = float(pose=='run')
	var step = sin(phase)*run
	# Istra receives a single swing. The opponents deal damage exactly
	# at wind -> strike, so their release begins before the state changes.
	var beat = -1.0
	if pose=='wind': beat = p*.49
	if pose=='strike': beat = p if kind==0 else .49+p*.51
	var load_up = smoothstep(0,.29,beat)
	var drive_in = smoothstep(.29,.49,beat)
	var release = smoothstep(.355,.49,beat)
	var follow = smoothstep(.49,.68,beat)
	var settle = 1-smoothstep(.68,1,beat)
	var wind = load_up*(1-drive_in)
	var hit = drive_in*settle
	var carry = follow*settle
	var hurt = (1-smoothstep(.08,1,p)) if pose=='hurt' else 0.0
	var fall = smoothstep(0,.85,p) if pose=='dead' else 0.0
	var breath = sin(2.45*t+kind)*(1-fall)
	var drive = (hit-.22*carry)*(1.38 if kind==2 else 1.0)
	var h = .889-.052*run+.046*step*step-.043*wind-.078*drive-.041*hurt
	rig.hips.position = V(.023*step,lerpf(h,.178,fall),-.17*drive+.075*wind+.14*hurt)
	rig.hips.rotation = V(PI*.5*fall,0,0)
	var yaw = -.14-.24*step-.68*wind+.52*hit-.33*hurt+[.6,.2,-.09][kind]*carry
	rig.chest.rotation = V(-.035+.015*breath-.21*run+.084*wind-.24*hit+.29*hurt+.032*fall-.11*carry,yaw*(1-fall),-.052*step+.15*wind-.11*hurt-.13*carry)
	rig.head.rotation = V(-.046+.14*run-.13*hurt+.14*hit,.81*-yaw+.041*sin(t*1.53)*(1-fall)+.61*fall,.034*breath+.18*hurt)
	var drag = smoothstep(.41,.65,beat)*(1-smoothstep(.65,1,beat))
	rig.cape.rotation = V(-.045-.42*run-.26*drag-.036*breath+.31*fall,.09*step+.27*wind-.41*hit+.22*drag,.045*breath+.13*drag)
	if kind==0: rig.braid.rotation = V(-.13-.26*run-.41*drag+.08*breath+.38*fall,.16*breath,.17*step-.35*wind+.68*hit-.43*drag)
	for s in [-1,1]:
		var id = str(s)
		# Two-link sagittal solve, keeping the support sole level through the stride.
		var lift = maxf(0,cos(phase)*s)*run
		var z = .092*s*(1-run)-.342*step*s+.17*drive-.075*wind-.14*hurt
		if s==-1: z-=.21*drive
		var y = h-.085-.235*lift
		var bend = acos(clampf(Vector2(z,y).length()/.836,0,1))
		var thigh = lerpf(atan2(-z,y)+bend,.24+.1*s,fall)
		var knee = lerpf(-2*bend,-.37-.14*s,fall)
		rig['leg'+id].rotation = V(thigh,0,s*(.094+.094*wind+.065*fall))
		rig['shin'+id].rotation.x = knee
		rig['boot'+id].rotation = V(-thigh-knee-.55*lift,.13*-s,-s*.094)
		var arm = -.27-.59*step*s+.026*breath
		var elbow = .66+.54*run
		var spread = .215
		if s==1:
			arm += [1.04,1.59,-.22][kind]*wind+1.86*hit-.43*hurt-.31*carry
			elbow += [1.02,.91,.78][kind]*wind-.52*hit+.22*carry
			spread += .48*wind-.2*hit
		else:
			arm += .73*wind-.75*hit+.43*hurt
			elbow += .47*wind+.63*hurt
			spread += .43*hit
		rig['arm'+id].rotation = V(lerpf(arm,-.06,fall),0,s*lerpf(spread,.76,fall))
		rig['fore'+id].rotation.x = lerpf(elbow,.23,fall)
	# Set the edge in actor space, independent of the lunging shoulder.
	var guard = V((-.12 if kind==2 else -.41)+.031*breath+.27*run,-.23+.19*run,-.22)
	var loaded = [V(.82,-1.62,-.99),V(2.14,-.29,-.25),V(.43,-.79,-1.25)][kind]
	var contact = [V(-.11,.04,-1.24),V(-.12,.02,-.15),V(.035,.015,-1.4)][kind]
	var end = [V(-.39,1.31,-1.14),V(-.64,.39,-.31),V(.19,.44,-.86)][kind]
	var angles = guard.lerp(loaded,load_up).lerp(contact,release).lerp(end,follow).lerp(guard,1-settle)
	var grip:Basis = rig.chest.basis*rig.arm1.basis*rig.fore1.basis
	var edge = Basis.from_euler(angles)
	rig.blade.basis = grip.inverse()*edge.slerp(Basis.from_euler(V(-1.54,-.64,0)),fall)
	_trace(beat)

var ribbon: MeshInstance3D
var history: Array[Transform3D] = []
var times: Array[float] = []

# Trace the actual tip in actor space so a rush cannot stretch the arc
# across the field. Age by pose progress, not render frame count.
func _trace(beat:float):
	if beat<.31 or beat>.79 or (times and beat<times.back()):
		history.clear()
		times.clear()
		if ribbon: ribbon.visible=false
		return
	if times and beat==times.back(): return
	if not ribbon:
		ribbon=MeshInstance3D.new()
		ribbon.mesh=ImmediateMesh.new()
		ribbon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		ribbon.material_override=mat
		add_child(ribbon)
	while times and beat-times.front()>.115:
		times.pop_front()
		history.pop_front()
	times.append(beat)
	history.append(rig.hips.transform*rig.chest.transform*rig.arm1.transform*rig.fore1.transform*rig.blade.transform)
	ribbon.visible=times.size()>1
	if not ribbon.visible: return
	var mesh:ImmediateMesh=ribbon.mesh
	mesh.clear_surfaces()
	var tip = [V(0,.21,-1.46),F*.95,F*1.23][kind]
	var tint = [Color('85efe3'),Color('ffc281'),Color('bedaff')][kind]
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in times.size():
		var f = (1-smoothstep(.65,.79,beat))*smoothstep(.31,.4,beat)*(1-(beat-times[i])/.115)
		mesh.surface_set_color(Color(tint,.53*f))
		mesh.surface_add_vertex(history[i]*tip)
		mesh.surface_set_color(Color(tint,0))
		mesh.surface_add_vertex(history[i]*(tip*(1-.32*f)))
	mesh.surface_end()

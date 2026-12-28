extends Node3D

const LENGTH = 28.0
const BOOK = preload('res://fortbook.gd')
const ACCENT = [Color('ff472e'), Color('79dafa'), Color('f3bc89'), Color('ffc240')]
const IMPACT = [17.2, 12.4, 18.7, 21.1]
const REPLIES = [
	['A rook: Half a penny back, if you please.', 'You: Pell used to whistle through that gap.'],
	['Hobbett: Hear that little click?', 'You: I know it. She wore it round her neck.'],
	['You: That page is still warm.', 'Librarian: Hold it by the corners.'],
	['Caldrin: There. A hand against a day’s pay.', 'You: Pell could earn that with two fingers.']
]

func subs(v:int) -> Array:
	var tale = BOOK.TALES[6*v+5]
	var lines = [REPLIES[v][0], REPLIES[v][1], tale[0], tale[1], tale[2], tale[3]]
	if v >= 2:
		lines = [tale[0], tale[1], REPLIES[v][0], REPLIES[v][1], tale[2], tale[3]]
	if v == 3:
		lines[1] = 'You: That’s the king’s coat. I can hear the lining.'
	var cuts = [.65, 4.8, 8.8, 13.3, 17.8, 22.6, 27.6]
	var cues = []
	for i in 6:
		cues.append([cuts[i], cuts[i+1]-.22, lines[i]])
	return cues

var debris:Array[MeshInstance3D] = []
var rim:OmniLight3D
var key:OmniLight3D
var flare:MeshInstance3D

func _lamp(at:Vector3, tint:Color) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	add_child(lamp)
	lamp.position = at
	lamp.light_color = tint
	lamp.omni_range = 8.0
	lamp.light_specular = .045
	return lamp

func _make(mesh:Mesh, tint:Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tint
	n.mesh = mesh
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n

func _stage(v:int):
	rim = _lamp(Vector3(-1,4,-2), ACCENT[v])
	key = _lamp(Vector3(2.6,4.3,3.4), Color('ffe6cd'))
	var disc := CylinderMesh.new()
	disc.top_radius = .085
	disc.bottom_radius = .085
	disc.height = .017
	disc.radial_segments = 12
	var fleck := BoxMesh.new()
	for i in 64:
		var tint:Color = ACCENT[v] if i%3 else Color('170e17')
		debris.append(_make(disc if v==3 else fleck,tint))
	var ring := TorusMesh.new()
	ring.inner_radius = .976
	ring.outer_radius = 1.
	flare = _make(ring,ACCENT[v])

func _effects(v:int,t:float,hit:float,b):
	var wave := clampf(hit/1.2,0.,1.)
	var spark := exp(-absf(hit)*6.)
	var fade := 1.-smoothstep(25.,27.9,t)
	rim.light_energy = (6.+spark*14.+.4*sin(t*6.))*fade
	key.light_energy = (2.2+spark*3.)*fade
	flare.visible = hit>0. and hit<1.2
	flare.position = Vector3(0,.085,.7)
	flare.scale = Vector3.ONE*(.12+7.*sqrt(wave))
	for i in debris.size():
		var n := debris[i]
		var a := i*2.4
		var u := fposmod(i*.618+t*(.19+.013*(i%7)),1.)
		var d := Vector3(cos(a),0,sin(a))
		n.visible = fade>u
		match v:
			0: # A flock of black quills breaks formation on the shield clap.
				n.position = d*(2.2+u*2.7+wave*2.)+Vector3.UP*(5.8*(1.-u)+sin(a+t)*.35)
				n.rotation = Vector3(a+t,a,.6+sin(a+t))
				n.scale = Vector3(.048,.31,.012)
			1: # Teeth of a clock sweeping behind the jailer.
				var angle := TAU*i/64.+.55*sin(2.*t)
				n.position = Vector3(0,3.1,-1.5)+Vector3.UP.rotated(Vector3.BACK,angle)*(2.95+spark)
				n.rotation.z = angle
				n.scale = Vector3(.026,.52 if i%4==0 else .16,.03)
			2: # Loose leaves spiral up the binding, then scatter.
				n.position = d.rotated(Vector3.UP,t*.8)*(2.5+.7*sin(a+t)+wave*2.)+Vector3.UP*u*7.
				n.rotation = Vector3(t*2.+a,a,t+a)
				n.scale = Vector3(.22,.012,.34) if i%4 else Vector3(.08,.01,.09)
			3: # Follow the moving coin pan rather than a fixed stage mark.
				n.position = to_local(b.rig['pan-1'].global_position)+Vector3.DOWN*1.56+d*.44+Vector3.UP*(1.-u)*5.
				n.position += d*wave*3.+Vector3.UP*wave*(u*2.-1.)
				n.rotation = Vector3(t*4.+a,a,t)

func _frame(cam,eye:Vector3,aim:Vector3,lens:float,roll:float=0.):
	cam.position = position+eye
	cam.look_at(position+aim)
	cam.rotate_object_local(Vector3.BACK,roll)
	cam.fov = lens

func shot(g,t:float):
	var v:int = g.variant_id
	var b = g.actors.back()
	var cam = g.camera
	if not rim: _stage(v)
	var center:Vector3 = g.lifted(g.w.fort.points[6*v+5])
	var hit:float = t-IMPACT[v]
	var advance := smoothstep(4.6,8.6,t) if v==0 else 1.
	position = center+Vector3.FORWARD*(2.+(1.-advance)*3.)
	b.visible = true
	b.position = position
	b.rotation.y = PI+(.65*(1.-advance) if v==0 else 0.)
	var wind := smoothstep(-4.,-.24,hit)
	if v==0 and t>4.6 and t<8.6:
		b.animate('run',advance,t*.65)
	elif hit<-.24:
		b.animate('wind',wind,t)
	else:
		b.animate('strike',clampf((hit+.24)/.9,0.,1.),t)
	if v==1 and hit< -4.: b.rig.weight.rotation.z = .68*sin(t*2.)
	if v==2: b.rig.body.rotation.x -= .88*(1.-smoothstep(.4,4.6,t))
	g.avatar.visible = true
	g.avatar.position = center+Vector3.BACK*5.
	g.avatar.rotation.y = 0.
	g.avatar.animate('block' if hit>-.5 and hit<1.8 else 'idle',0.,t)
	_effects(v,t,hit,b)
	var face:Vector3 = to_local(b.rig.head.global_position)
	var p := smoothstep(0.,4.7,t)
	var q := smoothstep(4.7,8.7,t)
	var r := smoothstep(8.7,16.,t)
	match v:
		0:
			if t<4.7: _frame(cam,Vector3(-2.+p,1.,2.3),Vector3(-.73,1.45,.65),34.,-.13)
			elif t<8.7: _frame(cam,Vector3(3.-q*2.,.36,5.),Vector3.UP*1.55,43.)
			elif t<13.2: _frame(cam,Vector3(-.7+r,2.1,2.3),face,32.)
			else: _frame(cam,Vector3(1.7,.76,4.5),Vector3.UP*1.85,50.-wind*5.,.08)
		1:
			if t<4.7: _frame(cam,Vector3(-3.,.58+p,3.6),Vector3(-1.45,1.3,.65),45.,.09)
			elif t<8.7: _frame(cam,Vector3(2.5-q,1.65,2.7),Vector3(1.1,1.55,.65),38.)
			elif t<14.: _frame(cam,Vector3(-3.+r*4.,.44,6.),Vector3.UP*2.22,51.,-.1*sin(t*2.))
			else: _frame(cam,Vector3(1.,3.1,3.8),face,36.-.9*(t-14.))
		2:
			if t<4.7: _frame(cam,Vector3(1.,8.-p*6.,3.+p*3.),Vector3.UP*2.,49.,.36*(1.-p))
			elif t<8.7: _frame(cam,Vector3(-2.+q,3.,3.),face,34.)
			elif t<16.: _frame(cam,Vector3(4.,1.4+r,4.-r),Vector3.UP*2.5,42.,-.15)
			else: _frame(cam,Vector3(0,.5,5.8),Vector3.UP*2.3,51.+wind*7.)
		3:
			if t<8.7:
				var side := 1 if t<4.7 else -1
				var pan:Vector3 = to_local(b.rig['pan'+str(side)].global_position)-Vector3.UP*1.56
				_frame(cam,pan+Vector3(side*.95,1.3,2.8),pan,36.-5.*(p if side==1 else q))
			elif t<13.2: _frame(cam,Vector3(0,2.,6.5),Vector3.UP*2.6,49.)
			elif t<17.8: _frame(cam,Vector3(-1.6,3.7,3.6),face,33.)
			else: _frame(cam,Vector3(1.,.69,6.3),Vector3.UP*2.48,52.,-b.rig.beam.rotation.z*.42)
	if t>=22.55:
		var pull := smoothstep(22.55,28.,t)
		_frame(cam,Vector3(-1.2-pull,1.55+pull*1.8,8.8+pull*2.),Vector3(0,1.85+.21*v,1.),42.+pull*12.)
	elif hit>=0. and hit<.48:
		cam.position += Vector3(sin(hit*118.),cos(hit*84.),0)*.12*exp(-hit*7.)

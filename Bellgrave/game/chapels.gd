extends Node3D
## Set before adding to the tree. Local north is -Z; all bays face the offering.
@export_range(0, 2) var kind := 0
@export_range(0, 3) var chapter: int = 0
var memory: Node3D
var _parts: Array[Node3D] = []
var _batch := {}
var _materials: Array[StandardMaterial3D] = []
var _forms := {}
var _rng := RandomNumberGenerator.new()
const STONE := 0
const ASH := 1
const IRON := 2
const GOLD := 3
const LIGHT := 4
const GLASS := 5
const WAX := 6
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK

func fit(height: Callable) -> void:
	if _parts.is_empty():
		_build()
	for part in _parts:
		var p := part.global_position
		p.y = height.call(p.x, p.z)
		part.global_position = p

func _ready() -> void:
	if _parts.is_empty():
		_build()

func _build() -> void:
	_rng.seed = 739 + kind
	var tint: Color = [Color('50f3c6'), Color('91beff'), Color('ff6339')][kind]
	for color in [Color('393842'), Color('797676'), Color('292934'), Color('b58a51'), tint, tint.darkened(.59), Color('ffb85a')]:
		var m := StandardMaterial3D.new()
		var i := _materials.size()
		m.albedo_color = color
		m.metallic = .72 if i in [IRON,GOLD] else .04
		m.roughness = .3 if i in [IRON,GOLD,GLASS] else .88
		if i >= LIGHT:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = .68 if i == GLASS else 2.3
		_materials.append(m)
	var altar := _anchor('Altar', 0, 0)
	_offering(altar, tint)
	for q in 4:
		var angle := 45.0 + q * 90
		var bay := _anchor('Arcade%d' % q, angle, 15.8)
		_arcade(q)
		match kind:
			0: _widow(q)
			1: _knight(q)
			2: _vault(q)
		_flush(bay)
		for s: int in [-1,1]:
			# Seat each outer reliquary separately, not at the arch's uphill grade.
			var seat := _anchor('Relic%d_%d' % [q,s], angle, 14.02)
			seat.position += bay.basis.x * (2.98*s)
			_drum(-U*.37,.78,.63,1.6,STONE)
			_drum(U*.47,.69,.71,.15,ASH)
			_drum(U*.58,.55,.55,.09,GOLD)
			var rise := .24*((q+s+5)%3)
			match kind:
				0: _lark(s,rise)
				1: _nen(s,rise)
				2: _oda(s,rise)
			_flush(seat)
			var edge := _anchor('Fragment%d_%d' % [q,s], angle + s*23, 14.1)
			_fragment(q,s)
			_flush(edge)
	_forms.clear()

func _anchor(label: String, degrees: float, radius: float) -> Node3D:
	var part := Node3D.new()
	part.name = label
	part.rotation.y = deg_to_rad(degrees)
	part.position = part.basis * Vector3.FORWARD * radius
	add_child(part)
	_parts.append(part)
	return part

# Bake the masonry and metalwork into one mesh per independently seated cluster.
func _put(shape: Mesh, mat: int, p: Vector3, size: Vector3, rot := Basis.IDENTITY) -> void:
	if not _batch.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(_materials[mat])
		_batch[mat] = st
	_batch[mat].append_from(shape, 0, Transform3D(rot.scaled_local(size), p))

func _flush(parent: Node3D) -> void:
	var mesh := ArrayMesh.new()
	for key in _batch:
		_batch[key].commit(mesh)
	var model := MeshInstance3D.new()
	model.mesh = mesh
	parent.add_child(model)
	_batch.clear()

func _box(p: Vector3, size: Vector3, mat: int, tilt := 0.0) -> void:
	if not _forms.has('box'):
		_forms.box = BoxMesh.new()
	_put(_forms.box, mat, p, size, Basis(Z, tilt))

func _drum(p: Vector3, bottom: float, top: float, h: float, mat: int, rot := Basis.IDENTITY) -> void:
	var ratio := top / bottom
	if not _forms.has(ratio):
		var cylinder := CylinderMesh.new()
		cylinder.radial_segments = 10
		cylinder.rings = 0
		cylinder.height = 1
		cylinder.bottom_radius = 1
		cylinder.top_radius = ratio
		_forms[ratio] = cylinder
	_put(_forms[ratio], mat, p, Vector3(bottom,h,bottom), rot)

func _ring(p: Vector3, radius: float, width: float, mat: int) -> void:
	var key := Vector2(radius,width)
	if not _forms.has(key):
		var hoop := TorusMesh.new()
		hoop.inner_radius = radius - width
		hoop.outer_radius = radius + width
		hoop.rings = 24
		hoop.ring_segments = 6
		_forms[key] = hoop
	_put(_forms[key],mat,p,Vector3.ONE,Basis(X,PI/2))

func _rib(a: Vector3, b: Vector3, w: float, depth: float, mat: int) -> void:
	var d := b-a
	_box((a+b)*.5,Vector3(w,d.length()+.025,depth),mat,atan2(-d.x,d.y))

func _offering(altar: Node3D, tint: Color) -> void:
	_drum(-U*.29,1.39,1.39,.88,STONE)
	_drum(U*.23,1.22,1.1,.16,ASH)
	_drum(U*.37,1,.86,.12,GOLD)
	_drum(U*.68,.72,.56,.54,IRON)
	_drum(U*.97,.64,.92,.18,GOLD)
	_drum(U*1.08,.94,.94,.075,STONE)
	_drum(U*1.128,.69,.69,.025,LIGHT)
	for i in 10:
		var v := Z.rotated(U,i*TAU/10)
		_drum(v*.68+U*.67,.072,.052,.52,GOLD)
		var p := v*1.06+U*.31
		var h := .16+.12*(i%3)
		_drum(p+U*h*.5,.056,.049,h,ASH)
		_drum(p+U*(h+.08),.048,0,.16,WAX)
	_flush(altar)
	memory = Node3D.new()
	memory.name = 'Memory'
	altar.add_child(memory)
	memory.position.y = 1.8
	_ring(Vector3.ZERO,.51,.028,GOLD)
	for i in 12:
		var a := i*TAU/12
		_box(U.rotated(Z,a)*.55,Vector3(.026,.15 if i%3==0 else .07,.03),LIGHT,a)
	if kind == 0:
		_drum(-U*.16,.08,.21,.24,LIGHT)
		_drum(U*.03,.21,.085,.14,GLASS)
		_drum(U*.2,.085,.085,.2,LIGHT)
		_drum(U*.31,.12,.12,.08,GOLD)
	elif kind == 1:
		for s: int in [-1,1]:
			_ring(X*s*.114,.19,.043,LIGHT)
	else:
		_shears(Vector3.ZERO,.12)
	var glow := OmniLight3D.new()
	glow.light_color = tint
	glow.omni_range = 4.7
	glow.light_energy = 1.8
	memory.add_child(glow)
	_flush(memory)

func _arcade(q: int) -> void:
	_box(-U*.66,Vector3(7.2,2.46,1.48),STONE)
	_box(U*.64,Vector3(7.38,.23,1.6),ASH)
	for s: int in [-1,1]:
		var foot := X*3*s
		var ruined := q==2 and s==1
		var courses := 4 if ruined else 10
		for i in courses:
			_box(foot+U*(1.05+i*.61),Vector3(.98,.598,1.1),ASH if i%4==0 else STONE)
		var h := .75 + courses*.61
		_drum(foot+Z*.55+U*(h*.5),.27,.21,h,ASH)
		for y in [1.2,h-.28,h]:
			_box(foot+U*y,Vector3(1.24,.17,1.7),STONE)
		if ruined: continue
		_drum(foot+U*(h+1),.62,0,2,IRON)
		_drum(foot+U*(h+2),.1,0,.75,GOLD)
		var last := foot+U*5.4
		for i in range(1,9 if q!=2 else 4):
			var t := i/8.0
			var tip := foot*(1-t*t)+U*(5.4+4.4*t)
			_rib(last,tip,.62,.83,STONE)
			_rib(last+Z*.43,tip+Z*.43,.15,.12,ASH)
			last = tip
	if q!=2:
		_box(U*9.82,Vector3(.62,.62,.94),ASH,PI/4)
		_box(U*10.55,Vector3(.14,1.56,.14),IRON)
		_box(U*10.78,Vector3(.88,.15,.15),GOLD)

func _widow(q: int) -> void:
	# Leaded lancets, missing panes and a veiled figure under a rose halo.
	for i in range(-3,4):
		for j in 9-absi(i):
			if (i*7+j+q)%11==0 or (q==2 and i>0): continue
			_box(Vector3(i*.68,1.17+j*.77,-.14),Vector3(.64,.73,.08),GLASS if (j+i)%4 else IRON)
			_box(Vector3(i*.68,1.17+j*.77,-.08),Vector3(.17,.17,.05),GOLD,PI/4)
		if q!=2 or i<=0:
			var h := (9-absi(i))*.77
			_box(Vector3(i*.68+.335,.75+h/2,0),Vector3(.048,h,.14),IRON)
	if q!=2:
		_ring(U*7.66,1.04,.12,GOLD)
		for i in 6:
			_ring(U*7.66+U.rotated(Z,i*PI/3)*.58,.32,.045,GLASS)
	_ring(U*5.34+Z*.13,.85,.064,LIGHT)
	_drum(U*3.02+Z*.22,1.04,.35,3.78,IRON)
	_drum(U*5.23+Z*.22,.54,.32,.94,IRON)
	_drum(U*5.19+Z*.61,.15,.24,.53,ASH)
	for s: int in [-1,1]:
		_rib(Vector3(s*.29,4.55,.6),Vector3(s*1.51,3.76,.6),.27,.26,IRON)
		_box(Vector3(s*1.52,3.4,.6),Vector3(.035,.8,.035),GOLD)
		_drum(Vector3(s*1.52,2.94,.6),.14,.055,.29,LIGHT)
	# Strapped operating table
	_box(Vector3(0,.06,1.88),Vector3(1.92,1.55,.74),IRON)
	_box(Vector3(0,.9,1.88),Vector3(2.7,.18,1.06),ASH)
	for x in [-.91,.54]:
		_box(Vector3(x,.96,1.88),Vector3(.13,.14,1.1),IRON)

func _knight(q: int) -> void:
	var p := Z*.82
	_drum(p+U*.08,1.68,1.57,1.94,STONE)
	_drum(p+U*1.15,1.64,1.64,.2,ASH)
	for s: int in [-1,1]:
		var leg := p+X*.49*s
		_drum(leg+U*2.31,.32,.45,2.22,ASH)
		_box(leg+U*1.44+Z*.18,Vector3(.63,.39,1.04),STONE)
		_drum(leg+U*2.4,.43,.4,.43,STONE)
	_drum(p+U*3.54,1.15,.78,1.45,STONE)
	_drum(p+U*4.76,.76,1.22,1.56,ASH)
	_drum(p+U*4.11,.89,.88,.19,GOLD)
	if q!=2:
		for s: int in [-1,1]:
			if s==1 and q==3: continue
			_drum(p+X*1.22*s+U*5.25,.68,.36,.77,STONE)
			_rib(p+Vector3(s*1.23,5,1),p+Vector3(s*.22,4.26,1),.46,.6,ASH)
		var sword := p+Z*1.36
		_box(sword+U*2.87,Vector3(.28,3.23,.16),ASH)
		_box(sword+U*4,Vector3(1.55,.18,.31),GOLD)
		_drum(sword+U*4.58,.12,.12,.8,IRON)
		_drum(sword+U*5,.2,.15,.28,GOLD)
	if q < 2:
		_helm(p+U*6.13)
		_ring(U*6.27-Z*.34,1.29,.07,GOLD)
		for s: int in [-1,1]:
			_rib(Vector3(s*.4,6.43,.82),Vector3(s*.88,7.4,.82),.15,.24,ASH)
		_box(p+Vector3(0,4.99,1.05),Vector3(.46,.46,.18),GLASS,PI/4 if q==0 else 0)

func _helm(p: Vector3) -> void:
	_drum(p,.55,.65,1.23,ASH)
	_drum(p+U*.76,.65,.13,.33,STONE)
	_box(p+Z*.58+U*.1,Vector3(.91,.13,.16),IRON)
	_box(p+Z*.69,Vector3(.12,1,.12),GOLD)

func _shears(p: Vector3, k: float) -> void:
	for s: int in [-1,1]:
		var a := -.39*s
		var axis := U.rotated(Z,a)
		var pivot := p+Z*s*.105*k
		_ring(pivot-axis*1.97*k,.64*k,.145*k,GOLD)
		_rib(pivot-axis*1.36*k,pivot,.25*k,.19*k,IRON)
		_drum(pivot+axis*1.89*k,.32*k,0,3.84*k,ASH,Basis(Z,a))
		_rib(pivot+Z*.28*k,pivot+(axis*3.63+Z*.02)*k,.044*k,.04*k,LIGHT)
	_drum(p,.33*k,.33*k,.96*k,GOLD,Basis(X,PI/2))
	_drum(p+Z*.5*k,.21*k,.08*k,.13*k,LIGHT,Basis(X,PI/2))

func _vault(q: int) -> void:
	_box(U*.26+Z*.92,Vector3(4.8,2.9,1.95),IRON)
	for y in [.48,1.36,1.68]:
		_box(U*y+Z*.92,Vector3(4.92,.12,2.08),GOLD)
	for i in range(-4,5):
		var h := 5.94-absi(i)*.62
		var p := X*i*.51
		_drum(p+U*(1.66+h/2),.245,.245,h,IRON)
		_drum(p+U*(2.16+h),.25,0,1,GOLD)
		_box(p+U*1.06+Z*1.94,Vector3(.16,.16,.1),LIGHT,PI/4)
	_ring(U*4.78+Z*.48,2.29,.15,GOLD)
	_ring(U*4.78+Z*.48,2.03,.042,GLASS)
	_shears(U*4.63+Z*1.04,1.18 if q==0 else .98)

# All relics start at the brass cap. Mirror silhouettes toward the nave.
func _lark(s: int, rise: float) -> void:
	match chapter:
		0: # Window Hill: silver testing spoons inside radiating glass fans.
			var hub := U*(3.5+rise)
			_rib(U*.6,hub,.17,.2,GOLD)
			for i in range(-4,5):
				var ray := U.rotated(Z,i*.32)
				_drum(hub+ray*.88,.21,0,1.64,GLASS if i%2 else GOLD,Basis(Z,i*.32))
			_ring(hub,.7,.06,LIGHT)
			_drum(hub+Z*.22,.5,.36,.21,ASH,Basis(X,PI/2))
			_box(hub+Z*.35,Vector3(.18,.18,.04),LIGHT,PI/4)
		1: # Glass Hollow: wool laced across a split lancet.
			for side: int in [-1,1]:
				var foot := X*side*.57
				_rib(foot+U*.6,foot+U*4.3,.16,.25,GOLD)
				_rib(foot+U*4.3,U*(5.6+rise),.17,.25,GOLD)
				_box(foot*.78+U*2.43,Vector3(.34,3.6,.12),GLASS)
				for i in 6:
					var y := 1.02+i*.52
					_rib(foot+U*y+Z*.16,-foot+U*(y+.48)+Z*.16,.058,.05,LIGHT)
		2: # Pell's cairn, pierced by a fractured looking glass.
			for i in 7:
				var r := .89-i*.082
				_drum(Vector3(sin(i*4)*.11,.77+i*.34,0),r,r*.91,.37,ASH if i%2 else STONE)
			var lens := U*(3.85+rise)
			_rib(U*2.8,lens,.12,.16,GOLD)
			_ring(lens,1.06,.11,GOLD)
			_drum(lens,1,1,.1,GLASS,Basis(X,PI/2))
			var crack := lens+X*.22*s+Z*.1
			for i in [0,2,5,7]:
				_rib(crack,lens+U.rotated(Z,i*.79)+Z*.1,.055,.04,LIGHT)
		3: # Saint's Wake: funeral tapers under the open blades.
			_drum(U*2.6,.16,.09,4,IRON)
			_shears(U*(4.15+rise)+Z*.28,.73)
			for i in range(-3,4):
				var h := 2.28-absf(i)*.45+rise
				var base := Vector3(i*.21,.61,.33)
				_drum(base+U*h/2,.096,.092,h,ASH)
				_drum(base+U*(h+.22),.09,0,.44,WAX)

func _nen(s: int, rise: float) -> void:
	match chapter:
		0: # The Old Standard: ragged forked colours and cup device.
			var pole := X*.43*s
			_drum(pole+U*3.6,.095,.095,6,GOLD)
			_drum(pole+U*6.94,.2,0,.78,LIGHT)
			var hem := pole-X*s*.93+U*6
			_box(hem,Vector3(2.35,.13,.17),GOLD)
			for i in 7:
				var h := 3.6+rise+absf(i-3)*.38
				_box(hem+X*(i-3)*.26-U*h/2,Vector3(.258,h,.09),GLASS if i%3 else IRON)
			var cup := hem-U*1.44+Z*.13
			_drum(cup,.12,.46,.57,GOLD)
			_box(cup-U*.49,Vector3(.12,.46,.1),GOLD)
			_box(cup-U*.71,Vector3(.58,.08,.11),LIGHT)
		1: # First Grave: monumental two-handled drinking vessel.
			_drum(U*1.06,.58,.29,.92,STONE)
			_drum(U*1.88,.28,.17,.8,GOLD)
			_drum(U*2.96,.25,.95,1.43,ASH)
			_drum(U*3.68,1,1,.16,GOLD)
			_drum(U*3.78,.88,.88,.06,LIGHT)
			for side: int in [-1,1]:
				_ring(U*3.12+X*.89*side,.43,.087,GOLD)
				_rib(U*3.8+X*.2*side,U*(4.9+rise)+X*.46*side,.046,.04,GLASS)
		2: # Pit of Nails: cart wheel pinned through its hub.
			var hub := U*2.11
			_ring(hub,1.45,.15,IRON)
			_ring(hub,1.31,.05,GOLD)
			for i in 6:
				_box(hub,Vector3(.1,2.82,.16),ASH,i*PI/6)
			_drum(hub,.29,.29,.72,GOLD,Basis(X,PI/2))
			for i in range(-2,3):
				var axis := U.rotated(Z,i*.27)
				var tip := hub+axis*(3.44+rise-absf(i)*.48)-Z*.21
				_rib(hub-Z*.21,tip,.12,.13,IRON)
				_box(tip,Vector3(.45,.14,.19),LIGHT,i*.27)
		3: # Weathercross: the three notches and opposing pikes.
			_box(U*3.24,Vector3(.45,5.3,.36),ASH)
			_box(U*4.65,Vector3(3.1,.39,.38),ASH)
			for i in 3:
				_box(U*(3.1+i*.35)+Z*.2,Vector3(.47,.1,.07),LIGHT,s*.24)
			for side: int in [-1,1]:
				var tip := Vector3(side*1.33,5.7+rise,.33)
				_rib(U*.61+Z*.33,tip,.12,.12,GOLD)
				_drum(tip,.24,0,1.42,IRON,Basis(Z,-side*.25))

func _oda(s: int, rise: float) -> void:
	match chapter:
		0: # Rookery: pinned shroud and angular rooks in flight.
			_drum(U*3,.1,.1,4.8,GOLD)
			_drum(U*5.5,.29,.16,.48,LIGHT)
			_box(U*2.4,Vector3(1.15,3.48,.13),ASH)
			for i in 3:
				var bird := Vector3(s*(i-1)*.54,3.34+i*.87+rise,.24)
				for side: int in [-1,1]:
					var wing := bird+X*.55*side+U*.48
					_rib(bird,wing,.24,.15,IRON)
					_rib(wing,wing+X*.47*side-U*.16,.13,.12,IRON)
				_box(bird,Vector3(.14,.14,.19),LIGHT,PI/4)
		1: # Spindlewood: seven turns of debt on the bobbin.
			_drum(U*3.2,.19,.07,5.3,GOLD)
			_drum(U*6.07,.13,0,.6,LIGHT)
			for y in [1.32,4.57]:
				_drum(U*y,.94,.94,.23,GOLD)
			for i in 7:
				_drum(U*(1.66+i*.43),.74,.77,.406,GLASS,Basis(Z,.048*s))
			_rib(U*4.4+X*s*.68,U*.6+X*s*.43,.05,.05,LIGHT)
		2: # Cloth Field: a loom with a missing strip and slanting shuttle.
			for side: int in [-1,1]:
				_rib(U*.61+X*.43*side,U*5.24+X*.94*side,.15,.2,IRON)
			for y in [1.1,5.04]:
				_box(U*y,Vector3(2.19,.2,.25),GOLD)
			for i in range(-4,5):
				var h := 2.8+sin(i*3.7)+rise*.42
				_box(X*i*.16+U*3.06,Vector3(.03,4,.04),LIGHT)
				if i!=s: _box(X*i*.16+U*(5-h/2)+Z*.08,Vector3(.15,h,.07),ASH)
			_box(U*2.57+Z*.22,Vector3(2.02,.16,.14),GOLD,.42*s)
		3: # Silent Orchard: locked trunks bearing captive voices.
			_rib(U*.6,U*4.6,.33,.34,IRON)
			for i in 5:
				var side := s if i%2 else -s
				var fork := U*(2.2+i*.58)+X*side*.73
				var tip := fork+X*side*(.82-i*.1)+U*(.7+rise)
				_rib(U*(1.3+i*.64),fork,.18,.18,IRON)
				_rib(fork,tip,.13,.14,GOLD)
				_rib(tip,tip-U*.65,.04,.04,GOLD)
				_ring(tip-U*.88,.26,.045,GOLD)
				_drum(tip-U*.88,.16,.05,.31,LIGHT)
			_box(U*1.51+Z*.24,Vector3(1.25,.19,.18),GOLD)

func _fragment(q: int, s: int) -> void:
	for i in 9:
		var p := Vector3(_rng.randf_range(-1.42,1.42),.02,_rng.randf_range(-1.32,1.29))
		_box(p,Vector3(.48,.52,.38),STONE if i%3 else ASH,_rng.randf_range(-.7,.7))
	match kind:
		0:
			_drum(U*.52,1.03,1.16,2.36,IRON)
			for y in [.21,1.2,1.69]:
				_drum(U*y,1.19,1.19,.11,GOLD)
			_drum(U*1.75,1.04,1.04,.02,LIGHT)
			for i in 10:
				_box(Z.rotated(U,i*TAU/10)*1.12+U*.71,Vector3(.1,.83,.1),GLASS)
			for side in [-1,1]:
				_drum(Vector3(side*.89,1.46,-.94),.14,.14,4.18,GOLD)
				_rib(Vector3(side*.89,3.53,-.94),Vector3(side*.35,3.97,-.94),.22,.24,GOLD)
			_box(Vector3(0,3.97,-.94),Vector3(.84,.21,.22),GOLD)
			_drum(Vector3(0,3.39,-.94),.065,.065,1.2,GOLD)
			_drum(Vector3(0,2.55,-.94),.13,.04,.32,LIGHT)
		1:
			_box(-U*.23,Vector3(1.69,1.25,2.78),STONE)
			_box(U*.45,Vector3(1.8,.18,2.86),ASH)
			_box(Vector3(.02,1.39,-.93),Vector3(.29,2.16,.33),ASH,s*.14)
			_box(Vector3(-s*.05,1.91,-.93),Vector3(1.27,.26,.36),ASH,s*.14)
			if q>=2: _helm(Vector3(.14,1.12,.55))
			for i in 13:
				var stem := Vector3(s*_rng.randf_range(.89,1.28),0,_rng.randf_range(-1,1))
				var bud := stem+U*_rng.randf_range(.36,.94)+X*_rng.randf_range(-.19,.19)
				_rib(stem,bud,.034,.034,IRON)
				_drum(bud,.085,.035,.16,GLASS if i%3 else WAX)
		2:
			_drum(U*.14,1.12,.94,1.75,STONE)
			for i in range(-2,3):
				var h := 2.8+i*s*.58
				var base := X*i*.39+U
				_drum(base+U*h/2,.153,.153,h,IRON)
				_drum(base+U*(h+.44),.19,0,.88,GOLD)
				_drum(base+U*(h-.21),.17,.17,.11,LIGHT)
			_ring(U*1.89+Z*.28,.69,.11,GOLD)

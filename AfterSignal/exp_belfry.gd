extends Node3D
## After the cart / after the chalk. World-space contract; parent supplies an
## identity-transformed room, planar locomotion and input edges. Call step AFTER
## movement (it seats the feet on the ramps). No process loop and no save I/O.

const CHALK := Color('#f4e8c8')
const AMBER := Color('#ffbb54')
const SEA := Color('#36595a')
const BRASS := Color('#a76c3e')
const IRON := Color('#35404d')
const NIGHT := Color('#22283a')
const BLUE := Color('#63d8e8')
const RED := Color('#ea6852')
const INK := Color('#141a2c')
const SALT := Color('#c7c3a9')
const PLUM := Color('#705367')

var region := 2
var lit := false
var phase := 0
var timer := 0.0
var held := 0.0
var notice := ""
var notice_time := 0.0
var side := -1.0
var strips: Array[Dictionary] = []
var palette := {}
var joints := {}
var tower_faces:Array[PackedVector3Array] = []
var tower_edges:Array[PackedVector2Array] = []
var marker: Node3D
var plaque: Label3D
var gate: Node3D
var span: Node3D
var runner: Node3D
var motion: Node3D
var signal_lamp: MeshInstance3D
var tide: Node3D
var buoy_sites := [Vector3(-5,0,-39),Vector3(0,0,-40),Vector3(5,0,-39)]
var peeked := {}
var rescued := false
var runner_caption: Label3D

func setup(chapter:int, flags:Dictionary) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	region = chapter
	lit = int(flags.get('power',0)) == 1
	side = 1.0 if lit else -1.0
	phase = 0
	timer = 0
	held = 0
	notice = ''
	notice_time = 0
	rescued = false
	strips.clear()
	joints.clear()
	tower_faces.clear()
	tower_edges.clear()
	peeked.clear()
	palette.clear()
	if region == 2: _salt()
	else: _tower()
	_sky()
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55,-29,0)
	sun.light_color = Color('#f9e8c5') if region == 2 else Color('#d4ddff')
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45
	add_child(sun)
	marker = Node3D.new()
	add_child(marker)
	_ring(marker,Vector3.ZERO,.6,.79,AMBER)
	plaque = _label(marker,'',Vector3(0,2.45,0),AMBER)
	_sync_marker()

func spawn() -> Vector3:
	return Vector3(0,0,4)

func _flat(p:Vector3) -> Vector2:
	return Vector2(p.x,p.z)

func _footprint(pos:Vector3) -> Dictionary:
	if region == 3:
		var p := _flat(pos)
		var y := _tower_height(p)
		return {'ok':is_finite(y),'y':y if is_finite(y) else 0.0}
	var best := INF
	var height := 0.0
	for strip in strips:
		var a:Vector3 = strip.a
		var b:Vector3 = strip.b
		var ab := _flat(b-a)
		var t := clampf((_flat(pos)-_flat(a)).dot(ab)/ab.length_squared(),0.0,1.0)
		var c := a.lerp(b,t)
		var d := _flat(c).distance_to(_flat(pos))
		if d <= float(strip.width)*0.5-.18 and d < best:
			best = d
			height = c.y
	return {'ok': best != INF, 'y':height}

func passable(pos:Vector3) -> bool:
	if not bool(_footprint(pos).ok): return false
	if region == 2:
		if phase < 2 and pos.z < -9: return false
	else:
		var point := _flat(pos)
		for edge in tower_edges:
			if point.distance_squared_to(Geometry2D.get_closest_point_to_segment(point,edge[0],edge[1])) < .32*.32: return false
		if phase == 0 and pos.z < -5.5: return false
		if phase <= 1 and pos.x > -6.8 and pos.z < -18: return false
		if phase <= 2 and pos.z < -29.1: return false
	return true

func _target() -> Vector3:
	if region == 2:
		match phase:
			0: return Vector3(0,0,-2)
			1: return Vector3(side*10,0,-7)
			2: return Vector3(0,0,-23.5)
			3: return Vector3(0,0,-37.5)
		return Vector3(0,0,-47)
	match phase:
		0: return Vector3(0,0,-4)
		1: return Vector3(-10,3,-18.5)
		2: return Vector3(7,7,-25)
		3: return Vector3(-4,11,-36)
	return Vector3(1,11,-42)

func _words() -> Array:
	if region == 2:
		match phase:
			0: return ['Ask the tide clerk about the missing caller','E · Speak at the shutter. The cart kept the calls; the berth tags name their owners.','TIDE OFFICE']
			1:
				if lit: return ['Free the east lamp carriage','Road power is on. At the striped latch, tap Light (J) as the carriage lamp turns blue.','EAST LATCH']
				return ['Lower the west salvage span','Road power went to the lift. Break the salt crust on the chain drum with Heavy (K).','CHAIN DRUM']
			2: return ['Read the gauge at the mouth of the spillway','Follow your opened span to the black tide gauge. E · Read the surviving berth mark.','TIDE GAUGE']
			3: return ['Search the berths for the weather observer','Hold Guard (L) through a white surge. Inspect the '+('THREE' if lit else 'TWO')+'-hoop berth tag with E.','BERTH SEARCH']
			4: return ['Deliver the observer’s shutter code','She wants her forecast heard, not her door number. E · Pass her code through the bell stair grille.','BELL STAIR']
		return ['The weather desk answers','The observer is safe at the causeway.','CODE DELIVERED']
	match phase:
		0: return ['Hold the chalk door for the last runner','Stand in the amber seal and hold Guard (L). Stay braced until the runner is clear.','BRACE HERE']
		1: return ['Catch the pendulum at the west pawl','Climb the switchback. Tap Light (J) at the pawl when the bob reaches either end and its eye turns blue.','WEST PAWL']
		2: return ['Release the captive counterweight','Cross the stopped pendulum. At the red binding, Heavy (K) frees the hanging stair.','CUT BINDING']
		3: return ['Show the runner the safe opera stair','At the crown, use E to chalk an outward arrow. Mark the exit, not the way you came in.','CHALK THE CROWN']
		4: return ['Open the opera louvre','Follow the new chalk trail along the roof. E · Unbar the little door.','OPERA LOUVRE']
	return ['The opera stair is open','The chalk points the way out for everyone below.','STAIR OPEN']

func _sync_marker() -> void:
	marker.position = _target()+Vector3.UP*(.12+.055*sin(timer*3))
	plaque.text = str(_words()[2])
	marker.visible = phase < 5

func _say(s:String) -> void:
	notice = s
	notice_time = 3.2

func step(dt:float, player:Node3D, input:Dictionary) -> Dictionary:
	var pos := player.global_position
	timer += maxf(dt,0)
	notice_time -= maxf(dt,0)
	var floor_data := _footprint(pos)
	if floor_data.ok:
		pos.y = float(floor_data.y)
		player.global_position = pos
		if region==3: _seat_tower_boots(player)
	var near := _flat(_target()).distance_to(_flat(pos)) < 2.25
	var use := bool(input.get('interact',false))
	var guard := bool(input.get('guard',false))
	if region == 2:
		var catchable := cos(timer*2.1) > -.03
		if lit:
			motion.position.z = -7 + (0.0 if phase >= 2 else 2.1*sin(timer*2.1))
			signal_lamp.material_override = _mat(BLUE if catchable or phase >= 2 else RED,true)
		var surge := fmod(timer,4.3)
		tide.visible = phase >= 3
		tide.position.z = lerpf(-34,-25,minf(surge/1.5,1.0))
		tide.scale.y = 1.0 if surge < 1.5 else .08
		if phase == 3 and pos.z < -25 and pos.z > -34 and surge < 1.5 and absf(pos.z-tide.position.z)<1.45 and not guard:
			player.global_position = Vector3(0,0,-24.6)
			_say('The white front swept you onto the apron. Brace with L, or cross behind it.')
		match phase:
			0:
				if near and use:
					phase += 1
					_say('Tide clerk: Her shutter’s still up. Read the gauge; it records her mooring.')
			1:
				if near and ((not lit and input.get('heavy',false)) or (lit and input.get('light',false) and catchable)):
					phase += 1
					gate.hide()
					span.rotation.x = 0
				elif lit and near and input.get('light',false): _say('The carriage has drawn away. Watch the eye: blue means the latch is within reach.')
			2:
				if near and use:
					phase += 1
					_say('Gauge: WEATHER DESK — '+('THREE' if lit else 'TWO')+' HOOPS. Watch the white front on the crossing.')
			3:
				if use:
					for i in buoy_sites.size():
						if _flat(pos).distance_to(_flat(buoy_sites[i])) >= 2.2: continue
						if i == (2 if lit else 1):
							phase += 1
							runner.show()
							_say('Weather observer: Tell the bell desk “west wind.” That’s my call sign. Leave my address here.')
						else:
							peeked[i] = true
							_say(['Net mender’s berth. One hoop.','Ferry office. Two hoops.','Customs hut. Three hoops.'][i]+' Check the gauge mark.')
						break
			4:
				if near and use: phase += 1
	else:
		var wave := sin(timer*2)
		if phase <= 1:
			motion.rotation.z = wave*.73
			signal_lamp.material_override = _mat(BLUE if absf(wave)>.72 else RED,true)
		match phase:
			0:
				if near and guard: held = minf(1.8,held + dt)
				else: held = maxf(0,held-dt*1.5)
				runner.position = Vector3(2.1,0,-7).lerp(Vector3(1.3,0,-1.6),held/1.8)
				gate.scale.y = maxf(.04,1.0-held/1.8)
				if held >= 1.8:
					phase += 1
					rescued = true
					runner_caption.text = 'CLEAR'
					gate.hide()
					_say('Runner: Take the west pawl. I’ll send the others up after you!')
			1:
				if near and input.get('light',false):
					if absf(wave)>.72:
						phase += 1
						_say('Pawl set. The bob is pinned clear of the high bridge.')
					else: _say('Too early. Watch for blue at either end of the swing, then tap J.')
			2:
				if near and input.get('heavy',false):
					phase += 1
					span.rotation.x = 0
					_say('The counterweight drops. The stair is seated in its sockets.')
			3:
				if near and use:
					phase += 1
					_chalk_trail()
			4:
				if near and use: phase += 1
	_sync_marker()
	var words := _words()
	var hint:String = words[1]
	if notice_time>0: hint = notice
	elif region == 3 and phase == 0 and held > 0: hint = 'Keep Guard held · runner crossing %d%%' % roundi(held/1.8*100)
	return {'objective':words[0], 'hint':hint, 'distance':player.global_position.distance_to(_target()), 'done':phase == 5}

func _mat(color:Color,glow:=false) -> StandardMaterial3D:
	var key := color.to_html()+str(glow)
	if palette.has(key): return palette[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = .81
	if glow:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = .8
	palette[key] = m
	return m

func _mesh(parent:Node3D, geo:Mesh, at:Vector3, color:Color, glow:=false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = geo
	n.material_override = _mat(color,glow)
	n.position = at
	parent.add_child(n)
	return n

func _box(parent:Node3D,at:Vector3,size:Vector3,color:Color,glow:=false) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(parent,b,at,color,glow)

func _cone(parent:Node3D,at:Vector3,r1:float,r2:float,h:float,color:Color,glow:=false,n:=12) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r1
	c.top_radius = r2
	c.height = h
	c.radial_segments = n
	return _mesh(parent,c,at,color,glow)

func _ring(parent:Node3D,at:Vector3,ri:float,ro:float,color:Color) -> MeshInstance3D:
	var r := TorusMesh.new()
	r.inner_radius = ri
	r.outer_radius = ro
	r.rings = 24
	r.ring_segments = 6
	return _mesh(parent,r,at,color,true)

func _group(at:Vector3) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = at
	return n

func _label(parent:Node3D,s:String,at:Vector3,color:Color) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.pixel_size = .008
	l.font_size = 34
	l.outline_size = 8
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = at
	parent.add_child(l)
	return l

func _beam(a:Vector3,b:Vector3,w:float,h:float,color:Color,glow:=false) -> MeshInstance3D:
	var v := b-a
	var n := _box(self,(a+b)*.5,Vector3(w,h,v.length()),color,glow)
	n.basis = Basis.looking_at(v.normalized(),Vector3.UP)
	return n

func _path(a:Vector3,b:Vector3,w:float,color:Color,rail:=false) -> void:
	strips.append({'a':a,'b':b,'width':w})
	var bias := .21 + strips.size()*.004
	_beam(a-Vector3.UP*bias,b-Vector3.UP*bias,w,.42,color)
	for end in [a,b]:
		if joints.has(end):
			if joints[end].width >= w: continue
			joints[end].node.free()
		var joint := _cone(self,end-Vector3.UP*.255,w*.5,w*.5,.42,color,false,16)
		joints[end] = {'width':w,'node':joint}
	var norm := Vector3(b.z-a.z,0,a.x-b.x).normalized()
	for sign_value in [-1,1]:
		var edge := norm*w*.49*float(sign_value)
		_beam(a+edge,b+edge,.12,.12,BRASS)
		if rail:
			_beam(a+edge+Vector3.UP*.63,b+edge+Vector3.UP*.63,.09,.1,IRON)
			for j in 4: _box(self,a.lerp(b,float(j)/4)+edge+Vector3.UP*.33,Vector3(.1,.65,.1),BRASS)

func _lamp(at:Vector3,c:Color) -> void:
	_box(self,at+Vector3.UP*.7,Vector3(.16,1.5,.16),IRON)
	_cone(self,at+Vector3.UP*1.55,.27,.21,.46,c,true)
	_cone(self,at+Vector3.UP*1.86,.35,.05,.23,IRON)
	var l := OmniLight3D.new()
	l.position = at+Vector3.UP*1.6
	l.light_color = c
	l.light_energy = 1.2
	l.omni_range = 5.8
	add_child(l)

func _person(at:Vector3,coat:Color) -> Node3D:
	var n := _group(at)
	for x in [-.16,.16]: _box(n,Vector3(x,.26,0),Vector3(.22,.52,.27),NIGHT)
	_cone(n,Vector3(0,.92,0),.43,.29,.94,coat,false,8)
	_cone(n,Vector3(0,1.59,0),.21,.25,.35,Color('#bc916d'),false,10)
	_cone(n,Vector3(0,1.81,0),.36,.18,.19,coat)
	_box(n,Vector3(.3,1.11,.2),Vector3(.17,.44,.2),coat).rotation.z = .35
	_box(n,Vector3(-.29,1.05,.23),Vector3(.16,.37,.19),coat).rotation.x = -.52
	_box(n,Vector3(-.1,1.28,.31),Vector3(.12,.33,.06),CHALK)
	return n

func _salt() -> void:
	var a := Vector3(0,0,-3)
	var b := Vector3(side*10,0,-7)
	var c := Vector3(side*10,0,-17)
	var d := Vector3(0,0,-24)
	_path(spawn(),a,7,SALT)
	_path(a,b,4.6,SALT)
	_path(b,c,3.6,IRON,true)
	_path(c,d,4.3,SALT)
	_path(d,Vector3(0,0,-36),4.4,SEA)
	_path(Vector3(-5,0,-39),Vector3(5,0,-39),7,SALT)
	_path(Vector3(0,0,-36),Vector3(0,0,-47),4.4,SALT)
	_box(self,Vector3(0,-2.5,-22),Vector3(180,.5,175),Color('#416c72'))
	for i in 29:
		var k := float(i)
		var x := (15+fmod(k*7.4,22))*(1 if i%2 else -1)
		var z := 11-fmod(k*8.33,76)
		_cone(self,Vector3(x,-1.35,z),2.2+fmod(k,3),.38,1.2+fmod(k*2.1,3),SALT,false,5).rotation.z = .18*sin(k)
		_box(self,Vector3(x*.56,-2.18,z),Vector3(2+fmod(k,4),.06,.16),CHALK)
	# An abandoned viaduct traces the far bank; only the active salvage arm has a deck.
	for i in 7:
		var z := 5-i*9
		_box(self,Vector3(-24,1,z),Vector3(2.7,7,2.8),SEA)
		_box(self,Vector3(-24,4.6,z),Vector3(3.8,.8,7),SALT)
	_box(self,Vector3(2.6,.95,-3.1),Vector3(1.8,1.8,2.3),SEA)
	_box(self,Vector3(2.6,2,-3.1),Vector3(2.3,.24,2.7),BRASS)
	_person(Vector3(1.55,0,-2.8),BRASS)
	for i in 6:
		var v := b.lerp(c,i/5.0)+Vector3(side*1.8,0,0)
		if lit and i%2==0: _lamp(v,AMBER)
		else:
			_box(self,v+Vector3.UP*.52,Vector3(.25,1.05,.25),IRON)
			_box(self,v+Vector3.UP*.88,Vector3(.28,.24,.28),CHALK)
	gate = _group(Vector3(side*10,0,-9))
	_box(gate,Vector3(0,.75,0),Vector3(3.55,1.5,.35),IRON)
	for i in 5: _box(gate,Vector3(i*.6-1.2,.85,.19),Vector3(.26,.68,.04),AMBER).rotation.z = -.48
	span = _group(Vector3(side*10,-.10,-9.5))
	_box(span,Vector3(0,0,-1.8),Vector3(3.43,.2,3.6),BRASS)
	span.rotation.x = .98
	motion = _group(b+Vector3(side*1.55,0,0))
	_cone(motion,Vector3(0,.65,0),.49,.49,1.3,IRON)
	_ring(motion,Vector3(0,1.2,0),.42,.63,CHALK)
	signal_lamp = _cone(motion,Vector3(0,1.52,0),.23,.18,.45,BLUE,true)
	for i in 7: _box(self,Vector3(1.9,.18+i*.26,-23.5),Vector3(.39 if i%2==0 else .26,.14,.28),CHALK if i%2==0 else INK)
	_box(self,Vector3(1.9,.85,-23.6),Vector3(.18,2,.21),IRON)
	tide = _group(Vector3(0,.04,-34))
	for i in 9: _cone(tide,Vector3((i-4)*.65,.12,sin(i*1.9)*.25),.76,.03,.37,CHALK,true,5)
	for i in 3:
		var v:Vector3 = buoy_sites[i]
		var post := _group(v+Vector3(0,0,-.8))
		_box(post,Vector3(0,1.0,0),Vector3(.21,2.0,.24),IRON)
		for j in i+1: _ring(post,Vector3(0,.65+j*.4,0),.24,.32,BLUE)
		_box(post,Vector3(.93,.36,-.4),Vector3(1.3,.68,1.5),SEA)
		# Moored boats sit below the jetty. Their prows and cabins break the
		# horizon, but leave the hoop silhouettes and the search apron clear.
		var hull := _group(v+Vector3(-3.8 if i == 1 else (i-1)*2.8,-.83,-4.5-abs(i-1)*.4))
		hull.rotation.y = -.25+.25*i
		_cone(hull,Vector3.ZERO,.66,1.05,.86,IRON,false,8).scale = Vector3(1,1,2.5)
		_box(hull,Vector3(0,.53,.15),Vector3(1.73,.2,3.0),BRASS)
		_box(hull,Vector3(0,1.05,-.35),Vector3(1.48,1.05,1.38),SEA)
		_box(hull,Vector3(0,1.18,.36),Vector3(.92,.41,.08),BLUE if i == (2 if lit else 1) else INK)
		_box(hull,Vector3(0,1.63,-.35),Vector3(1.77,.17,1.69),BRASS)
		_box(hull,Vector3(.53,1.98,-.6),Vector3(.07,2.65,.07),IRON)
		var flag := _box(hull,Vector3(.79,3.15,-.6),Vector3(.5,.29,.05),AMBER if i == (2 if lit else 1) else CHALK)
		flag.rotation.z = -.14
	runner = _person(buoy_sites[2 if lit else 1]+Vector3(.8,0,.3),SEA)
	runner.hide()
	_box(self,Vector3(0,1.2,-49.4),Vector3(5.8,2.4,1),IRON)
	for i in 7: _box(self,Vector3((i-3)*.18,1.4,-48.85),Vector3(.06,.62,.07),BRASS)
	_lamp(Vector3(-2,0,-46),AMBER)

# Each corner has one shared cross-section. Its two adjacent deck segments
# meet edge to edge; no horizontal landing cap lies above an incoming ramp.
func _tower_deck(points:Array[Vector3],widths:Array) -> void:
	var offsets:Array[Vector3] = []
	for i in points.size():
		var j := maxi(0,i-1)
		var k := mini(i,widths.size()-1)
		var before := _flat(points[j+1]-points[j]).normalized()
		var after := _flat(points[k+1]-points[k]).normalized()
		var p := before.orthogonal()*float(widths[j])*.5
		var q := after.orthogonal()*float(widths[k])*.5
		if j != k: p += before*((q-p).cross(after)/before.cross(after))
		offsets.append(Vector3(p.x,0,p.y))
	for i in widths.size():
		var a := points[i]; var b := points[i+1]
		var l := a-offsets[i]; var r := a+offsets[i]
		var ll := b-offsets[i+1]; var rr := b+offsets[i+1]
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ramp := not is_equal_approx(a.y,b.y)
		var steps := 12 if ramp else 1
		for j in steps:
			var t0 := float(j)/steps; var t1 := float(j+1)/steps
			var u0 := l.lerp(ll,t0); var v0 := r.lerp(rr,t0)
			var u1 := l.lerp(ll,t1); var v1 := r.lerp(rr,t1)
			for tri in [[u0,v0,v1],[u0,v1,u1]]:
				tower_faces.append(PackedVector3Array(tri))
				_deck_triangle(st,tri[0],tri[1],tri[2],Vector3.UP)
				var base := Vector3.DOWN*.42
				_deck_triangle(st,tri[0]+base,tri[1]+base,tri[2]+base,Vector3.DOWN)
			if ramp and j>0:
				_beam(u0.lerp(v0,.1),u0.lerp(v0,.9),.09,.025,BRASS)

		var sides := [[l,ll],[rr,r]]
		if i==0: sides.append([r,l])
		if i==widths.size()-1: sides.append([ll,rr])
		for pair in sides:
			var u:Vector3=pair[0];var v:Vector3=pair[1]
			var down := Vector3.DOWN*.42
			var outside := ((u+v)-(a+b)).slide(Vector3.UP)
			_deck_triangle(st,u,v,v+down,outside)
			_deck_triangle(st,u,v+down,u+down,outside)
			tower_edges.append(PackedVector2Array([_flat(u),_flat(v)]))
		_mesh(self,st.commit(),Vector3.ZERO,IRON if ramp else PLUM)
		for edge in [[l,ll],[r,rr]]:
			var u:Vector3=edge[0]; var v:Vector3=edge[1]
			_beam(u,v,.12,.12,BRASS)
			if ramp:
				_beam(u+Vector3.UP*.63,v+Vector3.UP*.63,.09,.1,IRON)
				for j in 4: _box(self,u.lerp(v,j/4.)+Vector3.UP*.33,Vector3(.1,.65,.1),BRASS)

func _deck_triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,outward:Vector3) -> void:
	var normal := (c-a).cross(b-a).normalized()
	if normal.dot(outward)<0:
		var swap:=b; b=c; c=swap; normal=-normal
	for vertex:Vector3 in [a,b,c]:
		st.set_normal(normal); st.add_vertex(vertex)

# The motor and attack poses stay upright. Offset each already-posed boot by
# the deck rise at its own sole, retaining the swing clearance of that pose.
func _seat_tower_boots(player:Node3D) -> void:
	for skin in player.get_children():
		if not skin.has_method('_reach'): continue
		var goals:Array[Vector3]=[]; var frames:Array[Basis]=[]; var lower:=0.0; var on_slope:=false
		for heel:Node3D in skin.foot:
			var boot:MeshInstance3D=heel.get_child(0)
			var bounds:=boot.get_aabb()
			var sole:=boot.to_global(bounds.get_center()-Vector3.UP*bounds.size.y*.5)
			var floor_y:=_tower_height(_flat(sole))
			var rise:=floor_y-player.global_position.y if is_finite(floor_y) else 0.0
			goals.append(heel.global_position+Vector3.UP*rise)
			frames.append(skin.hips.global_basis.inverse()*heel.global_basis)
			lower=minf(lower,rise)
			on_slope=on_slope or absf(rise)>.0001
		if not on_slope: return
		# Lower the pelvis just enough for the downhill leg to keep its reach.
		skin.hips.global_position+=Vector3.UP*lower
		for i in goals.size():
			skin._reach(skin.thigh[i],skin.shin[i],skin.foot[i],skin.hips.to_local(goals[i]),Vector3(-.17 if i==0 else .17,0,-1),frames[i])
		return

func _tower_height(p:Vector2) -> float:
	for tri in tower_faces:
		var a:=_flat(tri[0]); var ab:=_flat(tri[1])-a; var ac:=_flat(tri[2])-a
		var area:=ab.cross(ac); var ap:=p-a
		var u:=ap.cross(ac)/area; var v:=ab.cross(ap)/area
		if u>=-.00001 and v>=-.00001 and u+v<=1.00001:
			return tri[0].y+u*(tri[1].y-tri[0].y)+v*(tri[2].y-tri[0].y)
	return -INF

func _tower() -> void:
	var a := Vector3(0,0,-8)
	var b := Vector3(-10,3,-14)
	var c := Vector3(-10,3,-20)
	var d := Vector3(7,7,-25)
	var e := Vector3(7,7,-29)
	var f := Vector3(-4,11,-36)
	var exit := Vector3(1,11,-42)
	_tower_deck([spawn()+Vector3.BACK*3,a,b,c,d,e,f,exit+f.direction_to(exit)*2.4],[6,4.3,5.1,3.8,4.8,4.0,4.8])
	_box(self,Vector3(0,-4,-22),Vector3(190,1,160),NIGHT)
	# The tower rises in offset bays, so its masonry never fills the follow camera.
	for i in 5:
		var z := -7-i*8
		for s in [-1,1]:
			var x := (16.0+sin(i)*1.1)*float(s)
			var h := 7+i*2.4
			_box(self,Vector3(x,h*.5-2,z),Vector3(2.7,h,3.3),PLUM)
			_box(self,Vector3(x,h-2,z),Vector3(3.4,.7,3.7),IRON)
			_cone(self,Vector3(x,h-.1,z),1.95,.05,3.2,INK,false,4).rotation.y = PI/4
			_box(self,Vector3(x,h*.64-2,z+1.7),Vector3(.42,1.7,.08),AMBER,true)
	for i in [a,b,c,d,e,f]:
		var v:Vector3 = i
		# The pier's four corners must all stay under the adjoining deck faces.
		var top := v.y
		for x in [-1.25,1.25]:
			for z in [-1.2,1.2]:
				var corner := _tower_height(_flat(v)+Vector2(x,z))
				if is_finite(corner): top=minf(top,corner)
		top-=.06
		_box(self,Vector3(v.x,(top-3.2)*.5,v.z),Vector3(2.5,top+3.2,2.4),PLUM)
	gate = _group(Vector3(0,0,-5.7))
	for i in 7: _box(gate,Vector3((i-3)*.83,.95,0),Vector3(.07,1.9,.07),CHALK,true)
	_box(gate,Vector3(0,1.73,0),Vector3(5.3,.08,.08),CHALK,true)
	runner = _person(Vector3(2.1,0,-7),RED)
	runner_caption = _label(runner,'STILL INSIDE',Vector3(0,2.2,0),CHALK)
	motion = _group(Vector3(-7.9,8.2,-19.8))
	_box(motion,Vector3(0,-1.65,0),Vector3(.16,3.3,.2),BRASS)
	_cone(motion,Vector3(0,-3.63,0),.75,.34,.87,BRASS)
	signal_lamp = _cone(motion,Vector3(0,-3.92,.38),.22,.19,.28,RED,true)
	box_pawl(c+Vector3(-1.15,0,.3))
	_lamp(b+Vector3(-1.8,0,0),BLUE)
	_lamp(d+Vector3(1.8,0,0),AMBER)
	var bind := _group(d+Vector3(1.25,0,-.85))
	_cone(bind,Vector3(0,.85,0),.44,.42,1.7,BRASS)
	for i in 4: _ring(bind,Vector3(0,.5+i*.26,0),.38,.53,RED)
	# In its lowered state this counterweight leaf nests under the first tread.
	span = _group(e-Vector3.UP*.12)
	span.rotation.y = atan2(-(f.x-e.x),-(f.z-e.z))
	_box(span,Vector3(0,0,-1.55),Vector3(3.7,.2,3.1),BRASS)
	span.rotation.x = .95
	# Hang the bell from the west pier. The former east upright cut directly
	# across the chase camera's sight line on the final approach.
	_box(self,f+Vector3(-2.7,-2.8,-2.5),Vector3(.58,17.6,.7),IRON)
	_box(self,f+Vector3(-1.3,6,-2.5),Vector3(3.4,.55,.8),BRASS)
	_beam(f+Vector3(-2.7,4.3,-2.5),f+Vector3(-.7,5.9,-2.5),.26,.26,IRON)
	_cone(self,f+Vector3(0,4.83,-2.5),1.37,.62,1.94,BRASS,false,20)
	_ring(self,f+Vector3(0,3.9,-2.5),1.23,1.44,AMBER)
	var door := Vector3(1,11,-44)
	_box(self,door+Vector3.UP*1.2,Vector3(2.5,2.4,.45),IRON)
	for i in 5: _box(self,door+Vector3(0,.7+.24*i,.25),Vector3(1.5,.13,.1),BRASS)

func box_pawl(pos:Vector3) -> void:
	_box(self,pos+Vector3.UP*.47,Vector3(.8,.94,.76),IRON)
	_box(self,pos+Vector3.UP*1.04,Vector3(1.2,.18,.22),BRASS).rotation.z = .35

func _chalk_trail() -> void:
	for i in 4:
		var p := Vector3(-4,11.07,-36).lerp(Vector3(1,11.07,-42),.15+i*.22)
		_beam(p+Vector3(-.52,0,.12),p,.11,.055,CHALK,true)
		_beam(p+Vector3(.06,0,.53),p,.11,.055,CHALK,true)

func _sky() -> void:
	# Respect a retained camera/world environment in the integrating game.
	if is_inside_tree() and get_world_3d().environment != null: return
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color('#446575') if region == 2 else Color('#202638')
	sky_mat.sky_horizon_color = Color('#dbd7b9') if region == 2 else Color('#a77d7c')
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
	sky_mat.ground_bottom_color = SEA if region == 2 else INK
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = .8
	env.fog_enabled = true
	env.fog_light_color = sky_mat.sky_horizon_color
	env.fog_density = .011 if region == 2 else .009
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

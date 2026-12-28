extends Node3D
## Feet at y=0, local forward -Z. Target, source and blocked() use world space.
## All clocks advance through step(), so a pause also freezes the aimed markers.

const GOLD := Color("ffd46f")
const ICE := Color("85efff")
const VIOLET := Color("cf96ff")
# HP, approach speed, acquisition distance, windup, recovery, base damage.
const STATS := {
	"husk": [32, 3.65, 1.70, .52, .76, 10],
	"warden": [64, 1.90, 2.02, .87, 1.08, 16],
	"sentinel": [46, 2.65, 4.2, .75, .97, 15],
	"choir": [38, 2.25, 4.5, 1.03, 1.25, 14],
	"hasanabi": [172, 2.15, 8.0, 1.12, 1.25, 26], "ludwig": [182, 2.5, 5.4, 1.16, 1.38, 24], "pokimane": [152, 2.85, 6.2, 1.22, 1.15, 23], "mizkif": [200, 2.1, 7.5, 1.15, 1.42, 27]}
var hp: float
var max_hp: float
var cue: String = ""
var action: String = "idle"
var phase: float = 0.0
var _id := "hasanabi"
var _stats: Array
var _damage: float
var _time := 0.0
var _seq := 0
var _mark := Vector3.ZERO
var _forward := Vector3.FORWARD
var _fx: Node3D
var _clock_ring: MeshInstance3D
var _materials := {}
var _jelly: MeshInstance3D
var _shell: MeshInstance3D
var _glint := 0.0
var _launch := Vector3.ZERO

func setup(id: String, chapter: int) -> void:
	_id = id.to_lower() if STATS.has(id.to_lower()) else "husk"
	_stats = STATS[_id]
	var tier := clampi(chapter - 1, 0, 5)
	max_hp = roundf(float(_stats[0]) * (1.0 + tier * 0.07))
	_damage = float(_stats[5]) + tier
	hp = max_hp
	_seq = 0
	_reset_state("idle")
	_clear_fx()

func _reset_state(next: String) -> void:
	action = next
	phase = 0.0
	_time = 0.0
	cue = ""

func _flat(v: Vector3) -> Vector3: return Vector3(v.x, 0.0, v.z)

func _face(dir: Vector3) -> void:
	if dir.length_squared() > 0.00001:
		_forward = dir.normalized()
		global_rotation = Vector3(0, atan2(-_forward.x, -_forward.z), 0)

func _move(offset: Vector3, blocked: Callable) -> void:
	var pos := _flat(global_position) + offset
	if not blocked.is_valid() or not blocked.call(pos): global_position = pos

func _clear_lane(target: Vector3, blocked: Callable) -> bool:
	if not blocked.is_valid(): return true
	var from := _flat(global_position)
	var segments := maxi(1, ceili(from.distance_to(target) / 0.24))
	for i in range(1,segments):
		if blocked.call(from.lerp(target, float(i)/segments)): return false
	return true

func _approach(stride: float, blocked: Callable) -> void:
	# Cast ahead farther than one tick so a flanker keeps walking along a corner.
	for angle in [0.0, .6, -.6, 1.15, -1.15, PI*.5, -PI*.5]:
		var dir := _forward.rotated(Vector3.UP, angle)
		if not blocked.is_valid() or not blocked.call(_flat(global_position) + dir * maxf(stride,.52)):
			_move(dir*stride, blocked)
			return

func step(dt: float, target: Vector3, blocked: Callable) -> Dictionary:
	if hp <= 0.0 or _stats.is_empty() or dt <= 0.0: return {}
	var tick := minf(dt, 0.1)
	target = _flat(target)
	_time += tick
	match action:
		"idle", "walk":
			var offset := target - _flat(global_position)
			_face(offset)
			if _id == "choir" and offset.length() < 1.25 and (not blocked.is_valid() or not blocked.call(global_position - _forward*0.35)):
				action = "walk"
				phase = fmod(_time * 1.8, 1.0)
				_move(-_forward * float(_stats[1]) * tick, blocked)
			elif offset.length() <= float(_stats[2]) and _clear_lane(target, blocked): _begin(target, blocked)
			else:
				action = "walk"
				phase = fmod(_time * 1.8, 1.0)
				_approach(float(_stats[1]) * tick, blocked)
		"windup":
			phase = minf(_time / float(_stats[3]), 1.0)
			_animate_tell(phase, tick, blocked)
			if phase >= 1.0:
				var hit := _contact(target) and _clear_lane(target, blocked)
				_reset_state("recover")
				_impact()
				if hit: return {"damage": _damage}
		"recover":
			phase = minf(_time / float(_stats[4]), 1.0)
			if phase > (0.68 if _id == "mizkif" else 0.24): _clear_fx()
			if phase >= 1.0: _reset_state("idle")
	return {}

func _begin(target: Vector3, blocked: Callable) -> void:
	_seq += 1
	_mark = target
	_reset_state("windup")
	if _id in ["husk", "warden", "sentinel", "choir"]:
		_formation_tell()
		return
	if _id == "pokimane":
		_mirror_tell(target, blocked)
		return
	_new_fx(_mark)
	if _id == "mizkif":
		_wall(false)
		return
	if _id == "ludwig":
		_launch = _flat(global_position)
		cue = "Glass jelly • hold fire, sidestep the bounce"
		_ring(_fx, 1.32, ICE)
		_clock_ring = _ring(_fx, 1.20, VIOLET)
		_jelly = _ring(_fx, 0.8, ICE)
		_jelly.global_position = _launch + Vector3.UP
		var sphere := SphereMesh.new()
		sphere.radius = .91; sphere.height = 1.82; sphere.radial_segments = 20; sphere.rings = 10
		_shell = _mesh(_fx,sphere,Color(.40,.92,.97,.27),Vector3.ZERO)
		_shell.name = "JellyShell"
		_shell.global_position = _jelly.global_position
		_shell.scale = Vector3(1.15,.83,1.15)
		_glint = 0.0
		return
	cue = "Storm seal • leave the circle"
	_ring(_fx, 1.55, GOLD)
	_clock_ring = _ring(_fx, 1.44, ICE)

func _formation_tell() -> void:
	_new_fx(global_position)
	match _id:
		"choir":
			cue = "Resonance • step inside the inner ring"
			_ring(_fx,1.4,ICE); _ring(_fx,4.6,VIOLET)
			_clock_ring = _ring(_fx,4.53,VIOLET)
		"sentinel":
			cue = "Needle charge • sidestep"
			for x in [-0.48,0.48]:
				_bar(_fx,Vector3(.065,.05,4.35),Vector3(x,.07,-2.175),ICE)
			_bar(_fx,Vector3(.98,.05,.06),Vector3(0,.07,-4.35),ICE)
		_:
			var radius := float(_stats[2]) + 0.10
			var arc := _arc_angle()
			cue = "Shield sweep • flank or break guard" if _id=="warden" else "Raking claw • step behind"
			var prev := Vector3.UP*.09
			for i in 15:
				var a := lerpf(-arc,arc,i/14.0)
				var point := Vector3(sin(a)*radius,.09,-cos(a)*radius)
				_beam(_fx,prev,point,.055,GOLD)
				prev = point
			_beam(_fx,prev,Vector3.UP*.09,.055,GOLD)

func _arc_angle() -> float: return 1.26 if _id=="warden" else .79

# Three figures point at three lanes. The grounded gold pin identifies the solid one.
func _mirror_tell(target: Vector3, blocked: Callable) -> void:
	var mid := _flat(global_position)
	var side := _forward.cross(Vector3.UP)
	var spots: Array[Vector3] = [mid, mid + side*2.1, mid - side*2.1]
	var real_slot := (_seq % 3)
	if blocked.is_valid() and blocked.call(spots[real_slot]): real_slot = 0
	global_position = spots[real_slot]
	_face(target - _flat(global_position))
	_new_fx(global_position)
	cue = "Mirror choir • strike the gold-pinned wing or leave its lane"
	for i in spots.size():
		if i != real_slot and blocked.is_valid() and blocked.call(spots[i]): continue
		var figure := Node3D.new()
		figure.name = "TrueWing" if i == real_slot else "Echo%d" % i
		_fx.add_child(figure)
		figure.global_position = spots[i]
		var real := i == real_slot
		var tint := GOLD if real else VIOLET
		if not real:
			var body := PrismMesh.new()
			body.size = Vector3(0.65,1.05,0.48)
			_mesh(figure,body,Color("75548e"),Vector3.UP*1.04)
			var head := SphereMesh.new()
			head.radius=0.23; head.height=0.46; head.radial_segments=8; head.rings=4
			_mesh(figure,head,VIOLET,Vector3.UP*1.83)
		for sign_x in [-1.0,1.0]:
			for j in 3:
				var feather := PrismMesh.new()
				feather.size = Vector3(0.21,0.95-j*0.13,0.12)
				var wing := _mesh(figure,feather,tint,Vector3(sign_x*(0.38+j*0.27),1.48+j*0.12,j*0.1))
				wing.rotation.z = -sign_x*(0.47+j*0.18)
		if real:
			_clock_ring = _ring(figure,0.64,GOLD)
			_bar(figure, Vector3(.08,1.4,.08), Vector3(0,.72,.3),GOLD)
		# Echoes suggest parallel attacks; only the lane with twin rails is real.
		for edge in [-0.50,0.50] if real else [0.0]:
			_bar(figure,Vector3(.045,.04,8.8),Vector3(edge,.085,-4.4),tint)

func _gate_x() -> float: return 1.55 if _seq % 2 == 1 else -1.55

func _wall(raised: bool) -> void:
	cue = "Beetle wall • cross at the open gate" if not raised else "Wall raised"
	for bounds in [Vector2(-4.3, _gate_x()-0.88),Vector2(_gate_x()+0.88,4.3)]:
		var width: float = bounds.y - bounds.x
		var mid: float = (bounds.x + bounds.y)*0.5
		var height := 1.52 if raised else 0.07
		_bar(_fx,Vector3(width,height,1.12),Vector3(mid,height*0.5+0.02,0),Color("343653"))
		for edge in [-0.52,0.52]:
			_bar(_fx,Vector3(width,0.05,0.08),Vector3(mid,height+0.035,edge),VIOLET)
		var tiles := maxi(1,int(width/.53))
		for i in tiles:
			var x:float=lerpf(bounds.x,bounds.y,(i+0.5)/tiles)
			var shell := PrismMesh.new()
			shell.size=Vector3(0.40,0.21,0.67)
			_mesh(_fx,shell,ICE,Vector3(x,height+0.11,0))
			_bar(_fx,Vector3(0.09,0.16,0.24),Vector3(x,height+0.12,-0.37),GOLD)
	for x in [_gate_x()-0.88,_gate_x()+0.88]:
		_bar(_fx,Vector3(.09,.48,.09),Vector3(x,.24,0),GOLD)

func _in_wall(at: Vector3) -> bool:
	if not is_instance_valid(_fx): return false
	var pt := _fx.to_local(_flat(at))
	return absf(pt.z) <= 0.56 and absf(pt.x) <= 4.3 and absf(pt.x - _gate_x()) >= 0.88

## Optional world-space movement query; damaging contact is still resolved only once.
func wall_blocks(at: Vector3) -> bool:
	return _id == "mizkif" and action == "recover" and _in_wall(at)

func _contact(target: Vector3) -> bool:
	var delta := target - _flat(global_position)
	match _id:
		"choir": return delta.length() >= 1.4 and delta.length() <= 4.6
		"sentinel":
			var pt := _fx.to_local(target)
			return absf(pt.x)<=.48 and pt.z<=0.0 and pt.z>=-4.35
		"husk", "warden":
			return delta.length() <= float(_stats[2])+.10 and (delta.length_squared()<.001 or delta.normalized().dot(_forward)>=cos(_arc_angle()))
	if _id == "mizkif": return _in_wall(target)
	if _id == "pokimane":
		var pt := _fx.to_local(target)
		return absf(pt.x) <= 0.5 and pt.z <= 0.0 and pt.z >= -8.8
	if _id == "ludwig": return target.distance_to(_flat(global_position)) <= 1.32 and target.distance_to(_mark) <= 1.32
	return target.distance_to(_mark) <= 1.55

func _animate_tell(p: float, dt: float, blocked: Callable) -> void:
	if _id == "ludwig":
		var travel := clampf((p - 0.37) / 0.55, 0.0, 1.0)
		var destination := _launch.lerp(_mark, travel)
		_move((destination - _flat(global_position)).limit_length(12.0 * dt), blocked)
		_jelly.global_position = _flat(global_position) + Vector3.UP * (0.48 + sin(PI * travel) * 1.65)
		_jelly.scale = Vector3.ONE * (0.88 + 0.19 * sin(p * TAU * 2.0))
		var air := sin(PI * travel)
		_glint = maxf(0.0, _glint - dt * 4.0)
		var breadth := 1.18 - air*.28 + _glint*.22
		_shell.scale = Vector3(breadth,.80+air*.57,breadth)
		_shell.global_position = _jelly.global_position
	if is_instance_valid(_clock_ring): _clock_ring.scale = Vector3.ONE * lerpf(0.18, 1.0, p)

func _impact() -> void:
	match _id:
		"sentinel":
			_beam(_fx,Vector3.UP*.78,Vector3(0,.53,-4.35),.14,ICE)
			return
		"choir":
			for i in 4: _ring(_fx,lerpf(1.4,4.6,i/3.0),ICE)
			return
		"husk", "warden":
			var r := float(_stats[2])*.8
			_beam(_fx,Vector3(-r*.55,1.25,-r*.48),Vector3(r*.55,.59,-r),.105,GOLD)
			return
	if _id == "mizkif":
		_new_fx(_mark)
		_wall(true)
		return
	if _id == "pokimane":
		_bar(_fx,Vector3(.92,.10,8.8),Vector3(0,.28,-4.4),GOLD)
		return
	if _id == "ludwig":
		_jelly.visible = false
		_shell.visible = false
		_ring(_fx, 0.91, VIOLET)
		cue = "Jelly spent • strike now"
		return
	var path := [Vector3(0,5,0), Vector3(-0.28,3.65,0.14), Vector3(0.25,2.2,0), Vector3(-0.19,1.45,-0.1), Vector3.ZERO]
	for i in range(1,path.size()): _beam(_fx,path[i-1],path[i],0.10,ICE)

func struck(damage: float, kind: String, source: Vector3) -> Dictionary:
	if hp <= 0.0 or damage <= 0.0: return {}
	if _id == "warden" and action != "recover" and _flat(source-global_position).normalized().dot(_forward) > 0.35:
		if kind.to_lower() in ["crush", "counter", "heavy", "charged", "break"]:
			_clear_fx()
			_reset_state("recover")
			cue = "Guard broken"
		else: damage *= 0.28
	if _id == "ludwig" and action == "windup" and phase < 0.37:
		_glint = 1.0
		return {"reflect": clampf(damage * 0.45, 1.0, 12.0)}
	if _id == "pokimane" and action == "windup" and _flat(source - global_position).length() <= 2.85:
		_clear_fx()
		_reset_state("recover")
		cue = "Mirrors broken"
	hp = maxf(0.0, hp - damage)
	if hp <= 0.0:
		_reset_state("dead")
		_clear_fx()
	return {}

func _clear_fx() -> void:
	_clock_ring = null
	if is_instance_valid(_fx): _fx.free()
	_fx = null

func _new_fx(at: Vector3) -> void:
	_clear_fx()
	_fx = Node3D.new()
	_fx.name = "AttackTell"
	add_child(_fx)
	_fx.top_level = true
	_fx.global_position = _flat(at)
	_fx.global_rotation = Vector3(0, atan2(-_forward.x, -_forward.z), 0)

func _mesh(parent: Node3D, shape: Mesh, tint: Color, at: Vector3) -> MeshInstance3D:
	if not _materials.has(tint):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = tint
		if tint.a < 1.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_materials[tint] = m
	var mesh_node := MeshInstance3D.new()
	mesh_node.mesh = shape
	mesh_node.material_override = _materials[tint]
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh_node)
	mesh_node.position = at
	return mesh_node

func _ring(parent: Node3D, radius: float, tint: Color) -> MeshInstance3D:
	var shape := TorusMesh.new()
	shape.inner_radius = maxf(0.01, radius - 0.065)
	shape.outer_radius = radius
	shape.rings = 48
	shape.ring_segments = 6
	return _mesh(parent, shape, tint, Vector3.UP * 0.065)

func _bar(parent: Node3D, size3: Vector3, at: Vector3, tint: Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size3
	return _mesh(parent, box, tint, at)

func _beam(parent: Node3D, a: Vector3, b: Vector3, width: float, tint: Color) -> MeshInstance3D:
	var v := b-a
	var node := _bar(parent, Vector3(width,v.length(),width), (a+b)*0.5, tint)
	node.quaternion = Quaternion(Vector3.UP,v.normalized())
	return node

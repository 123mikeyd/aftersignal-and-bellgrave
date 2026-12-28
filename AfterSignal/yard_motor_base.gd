extends Node3D
## Ground-plane motor; the parent owns input edges and all contact resolution.

# HP, endurance, walk speed, endurance/second, guard chip fraction, dodge cost.
const STATS := {
	"asmongold": [138, 105, 4.6, 24, 0.35, 22], "tectone": [116, 110, 5.0, 26, 0.38, 21],
	"esfand": [155, 120, 4.4, 24, 0.10, 24], "xqc": [88, 105, 5.9, 30, 0.55, 20],
	"emiru": [92, 120, 6.2, 34, 0.53, 13], "extraemily": [102, 100, 5.3, 26, 0.43, 20],
}
# Light, heavy, special: [windup sec, recovery sec, stamina, damage, reach,
# half-angle degrees, kind]. Only the returned arc is in radians.
# melee: ordinary contact; crush: impact; sweep: broad contact; hook: pull on
# contact; projectile: directional ranged contact (FX has no collider);
# flurry: one aggregated dagger burst; counter: empowered shield riposte;
# heal: actual HP already restored by motor (informational, never reapply). Parent tests range, facing and sight BEFORE enemy effects.
const MOVES := {
	"asmongold": [[0.23,0.34,14,26,2.8,57,"melee"], [0.47,0.58,27,49,3.1,45,"crush"], [0.60,0.69,37,58,3.6,125,"sweep"]],
	"tectone": [[0.15,0.27,12,18,3.4,32,"melee"], [0.36,0.45,23,35,3.7,76,"sweep"], [0.31,0.49,30,27,5.5,24,"hook"]],
	"esfand": [[0.17,0.31,12,21,2.35,51,"melee"], [0.37,0.53,23,39,2.65,47,"crush"], [0.25,0.51,29,33,2.8,73,"crush"]],
	"xqc": [[0.15,0.24,12,16,12.0,10,"projectile"], [0.40,0.42,23,32,16.0,8,"projectile"], [0.48,0.55,32,42,18.0,15,"projectile"]],
	"emiru": [[0.075,0.18,8,13,1.95,61,"melee"], [0.20,0.32,17,26,2.25,42,"melee"], [0.19,0.38,25,36,2.5,86,"flurry"]],
	"extraemily": [[0.14,0.26,10,16,2.3,55,"melee"], [0.31,0.41,20,29,2.65,65,"sweep"], [0.60,0.43,38,0,0.0,180,"heal"]],
}
const INPUTS := ["light", "heavy", "special"]
var _elapsed := 0.0
var _duration := 0.0
var _move:Array = []
var _released := false
var _counter_time := 0.0
var _counter_attack := false
var _roll_dir := Vector3.ZERO
var _marker:MeshInstance3D
var _marker_age := 0.0
var _marker_span := 0.0
var _marker_origin := Vector3.ZERO
var _marker_dir := Vector3.FORWARD
var hp:float = 138.0
var max_hp:float = 138.0
var stamina:float = 105.0
var max_stamina:float = 105.0
var action:String = "idle"
var phase:float = 0.0
var _id:String = "asmongold"

func setup(id:String) -> void:
	var key := id.strip_edges().to_lower().replace("_", "").replace(" ", "")
	_id = key if STATS.has(key) else "asmongold"
	var life_ratio := clampf(hp / max_hp, 0.0, 1.0)
	var energy_ratio := clampf(stamina / max_stamina, 0.0, 1.0)
	max_hp = STATS[_id][0]
	max_stamina = STATS[_id][1]
	hp = max_hp * life_ratio
	stamina = max_stamina * energy_ratio
	action = "idle" if hp > 0.0 else "dead"
	phase = 0.0

	_counter_time = 0.0
	_counter_attack = false
	_elapsed = 0.0
	_duration = 0.0
	_move = []
	if _marker != null:
		_marker.hide()

## Commands except guard are just-pressed edges supplied by the caller. Target
## and blocked positions use world space (Vector3.INF means no target). Returns
## {} until release, then ONE flat event; phase is normalized over the action.
func step(dt:float, move_dir:Vector3, cmd:Dictionary, target:Vector3, blocked:Callable) -> Dictionary:
	if dt <= 0.0 or not is_finite(dt): return {}
	_tick_marker(dt)
	var at := global_position
	if at.y != 0.0:
		at.y = 0.0
		global_position = at
	if hp <= 0.0:
		action = "dead"
		return {}
	var stick := Vector3(move_dir.x, 0.0, move_dir.z).limit_length(1.0)
	var aim := target - at if target.is_finite() else Vector3.ZERO
	aim.y = 0.0
	if _duration <= 0.0:
		var began := false
		if cmd.get("dodge", false) and stamina >= float(STATS[_id][5]):
			_roll_dir = stick.normalized() if stick.length_squared() > 0.001 else -global_basis.z.normalized()
			_face(_roll_dir)
			_begin("dodge", 0.36 if _id == "emiru" else 0.52, STATS[_id][5])
			began = true
		else:
			for i in INPUTS.size():
				var m:Array = MOVES[_id][i]
				if cmd.get(INPUTS[i], false) and stamina >= float(m[2]):
					_face(aim if aim.length_squared() > 0.001 else stick)
					_counter_attack = _id == "esfand" and INPUTS[i] == "special" and _counter_time > 0.0
					_counter_time = 0.0
					_move = m
					_begin(INPUTS[i], m[0] + m[1], m[2])
					began = true
					break
		if not began:
			var guarding := bool(cmd.get("guard", false)) and stamina > 0.0
			action = "guard" if guarding else ("run" if stick.length_squared() > 0.001 else "idle")
			var sprinting := action == "run" and bool(cmd.get("sprint",false))
			phase = fmod(phase + dt * (2.85 if sprinting else (1.85 if action == "run" else 0.65)), 1.0)
			_counter_time = maxf(0.0, _counter_time - dt)
			_face(aim if guarding and aim.length_squared() > 0.001 else stick)
			_travel(stick * float(STATS[_id][2]) * (0.43 if guarding else (1.72 if sprinting else 1.0)) * dt, blocked)
			_recover(dt * (0.2 if guarding else 1.0))
			return {}
	_counter_time = maxf(0.0, _counter_time - dt)
	var elapsed_before := _elapsed
	_elapsed = minf(_duration, _elapsed + dt)
	phase = _elapsed / _duration
	var event:Dictionary = {}
	if action == "dodge":
		# Front-loaded travel, then a vulnerable stationary recovery.
		var travel_time := _duration * 0.69
		var travel_dt := minf(_elapsed, travel_time) - minf(elapsed_before, travel_time)
		_travel(_roll_dir * travel_dt * (13.8 if _id == "emiru" else 8.1), blocked)
	elif not _move.is_empty() and not _released and _elapsed + 0.000001 >= float(_move[0]):
		_released = true
		event = {"damage":float(_move[3]), "reach":float(_move[4]), "arc":deg_to_rad(_move[5]), "kind":_move[6]}
		if event.kind == "heal":
			event.heal = minf(34.0, max_hp - hp)
			hp += event.heal
		if _counter_attack:
			event.kind = "counter"
			event.damage += 18.0
		if event.kind == "projectile": _show_marker(event.reach, target, blocked)
	if _elapsed + 0.000001 >= _duration:
		_recover(maxf(0.0, elapsed_before + dt - _duration))
		_duration = 0.0
		_move = []
		action = "idle"
		phase = 0.0
	return event

func _begin(next:String, duration:float, cost:float) -> void:
	action = next
	_duration = duration
	_elapsed = 0.0
	phase = 0.0
	_released = false
	stamina -= cost

func _recover(seconds:float) -> void:
	stamina = minf(max_stamina, stamina + seconds * float(STATS[_id][3]))

func _face(direction:Vector3) -> void:
	if direction.length_squared() > 0.0001:
		global_rotation = Vector3(0.0, atan2(-direction.x, -direction.z), 0.0)

func _travel(delta:Vector3, blocked:Callable) -> void:
	if delta.is_zero_approx(): return
	var at := global_position
	var steps := maxi(1, ceili(delta.length() / 0.12))
	var stride := delta / steps
	for i in steps:
		var next := at + stride
		if not blocked.is_valid() or not blocked.call(next): at = next
		elif absf(stride.x) > 0.0001 and not blocked.call(at + Vector3.RIGHT * stride.x): at.x += stride.x
		elif absf(stride.z) > 0.0001 and not blocked.call(at + Vector3.BACK * stride.z): at.z += stride.z
		else: break
	global_position = at

func _show_marker(reach:float, target:Vector3, blocked:Callable) -> void:
	if _marker == null:
		_marker = MeshInstance3D.new()
		_marker.name = "BowMarker"
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.065,0.065,0.76)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.55, 1.0, 0.88)
		mesh.material = mat
		_marker.mesh = mesh
		_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_marker.top_level = true
		add_child(_marker)
	_marker_dir = -global_basis.z.normalized()
	_marker_origin = global_position + Vector3.UP * 1.13
	_marker_span = reach
	if target.is_finite():
		_marker_span = clampf((target - global_position).dot(_marker_dir), 0.0, reach)
	if blocked.is_valid():
		for i in range(1, ceili(_marker_span / 0.2) + 1):
			if blocked.call(global_position + _marker_dir * minf(i * 0.2, _marker_span)):
				_marker_span = (i - 1) * 0.2
				break
	_marker_age = 0.0
	_marker.global_transform = Transform3D(global_basis.orthonormalized(), _marker_origin)
	_marker.visible = _marker_span > 0.0

func _tick_marker(dt:float) -> void:
	if _marker == null or not _marker.visible: return
	_marker_age += dt
	if _marker_age >= 0.17:
		_marker.hide()
	else:
		_marker.global_position = _marker_origin + _marker_dir * _marker_span * (_marker_age / 0.17)

## Actual HP lost after mitigation; never negative or more than current HP.
func hurt(damage:float) -> float:
	if damage <= 0.0 or not is_finite(damage) or hp <= 0.0: return 0.0
	if action == "dodge" and phase <= (0.72 if _id == "emiru" else 0.48): return 0.0
	var incoming := damage
	if action == "guard":
		var chip := float(STATS[_id][4])
		var demand := damage * (0.75 if _id == "esfand" else 1.0)
		var paid := minf(demand, stamina)
		stamina -= paid
		incoming = damage * lerpf(1.0, chip, paid / demand)
		_counter_time = 0.85 if _id == "esfand" and stamina > 0.0 else 0.0
		if stamina <= 0.0:
			_move = []
			_begin("hurt", 0.48, 0.0)
	elif _id == "extraemily" and action == "special" and not _released:
		_move = []
		_begin("hurt", 0.24, 0.0)
	var lost := minf(incoming, hp)
	hp -= lost
	if hp <= 0.0:
		action = "dead"
		_duration = 0.0
		phase = 0.0
		_move = []
	return lost
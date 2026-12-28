extends "res://yard_motor_base.gd"
## Lab-only combo layer. HeroMotor still owns release, phase, HP and defenses.
## Beat data: contact tick, total ticks (60 Hz), stamina, damage, reach, half-angle, kind.
const BEATS := {
	"thrust": [6,16,7,16,2.7,42,"melee"],
	"return_cut": [7,18,7,18,2.8,86,"melee"],
	"diagonal": [8,20,8,21,3.0,70,"melee"],
	"turn": [9,22,8,22,2.95,105,"melee"],
	"sweep": [12,30,12,31,3.35,123,"sweep"],
	"overhead": [22,54,14,46,2.9,44,"crush"],
	"rise": [18,46,15,44,2.95,69,"launch"],
	"slam": [25,62,18,72,3.2,78,"ground_slam"],
}
const ROUTES := {"L":"thrust", "LL":"return_cut", "LLL":"diagonal", "LLLL":"turn", "LLLLL":"sweep", "H":"overhead", "HH":"rise", "HHH":"slam", "LLH":"rise", "HL":"return_cut", "HLL":"sweep"}
# Meters of committed travel, finished at contact; no homing during recovery.
const STRIDE := {"thrust":0.72,"return_cut":0.40,"diagonal":0.56,"turn":0.44,"sweep":0.58,"overhead":0.52,"rise":0.66,"slam":0.75}
const LINK_TICK={"thrust":12,"return_cut":13,"diagonal":15,"turn":17,"sweep":24,"overhead":35,"rise":31,"slam":51}
const HEAVIES=["overhead","rise","slam"]
# Use the current blade position, not an ever-growing input history.
const EXIT_ROUTE={"thrust":["LL","H"],"return_cut":["LLL","LLH"],"diagonal":["LLLL","H"],"turn":["LLLLL","HH"],"sweep":["L","H"],"overhead":["HL","HH"],"rise":["LLL","HHH"],"slam":["L","H"]}
const GRACE := 0.20
var _route := ""
var _queued := ""
var _grace := 0.0

func setup(id:String) -> void:
	super.setup(id)
	_clear_route()

func _clear_route() -> void:
	_route = ""
	_queued = ""
	_grace = 0.0

func _start_beat(edge:String, stick:Vector3, target:Vector3) -> void:
	var route := _route + edge
	if not ROUTES.has(route):
		var previous:String=ROUTES.get(_route, "")
		route=EXIT_ROUTE[previous][int(edge=="H")] if EXIT_ROUTE.has(previous) else edge
	var pose:String = ROUTES[route]
	var beat:Array = BEATS[pose]
	if stamina < float(beat[2]):
		_clear_route()
		return
	_route = route
	_grace = 0.0
	var direction := Vector3(stick.x,0,stick.z)
	if direction.length_squared() < 0.001 and target.is_finite():
		direction = target - global_position
		direction.y = 0.0
	_face(direction)
	_move = [float(beat[0])/60, float(beat[1]-beat[0])/60, beat[2], beat[3], beat[4], beat[5], beat[6]]
	_counter_attack = false
	_counter_time = 0.0
	_begin(pose, float(beat[1])/60, beat[2])

func step(dt:float, move_dir:Vector3, cmd:Dictionary, target:Vector3, blocked:Callable) -> Dictionary:
	if dt <= 0 or not is_finite(dt): return {}
	var edge := "L" if cmd.get("light", false) else ("H" if cmd.get("heavy", false) else "")
	var rest := cmd.duplicate()
	rest.erase("light")
	rest.erase("heavy")
	if hp <= 0:
		_clear_route()
	elif BEATS.has(action):
		if _queued.is_empty(): _queued = edge
	elif _duration <= 0:
		if cmd.get("dodge", false) or cmd.get("special", false): _clear_route()
		elif not edge.is_empty(): _start_beat(edge, move_dir, target)
		else:
			_grace -= dt
			if _grace <= 0.000001 or cmd.get("guard", false): _clear_route()
	var swinging := BEATS.has(action) and hp > 0
	if swinging:
		var contact:float = _move[0]
		var advance := clampf(contact - _elapsed, 0.0, dt) / contact
		if action in ["return_cut","diagonal","turn","sweep"]:
			# Carry the step through the cut rather than stopping at the contact key.
			var a:=_elapsed/_duration; var b:=minf(1.,(_elapsed+dt)/_duration)
			advance=(b-a)+.38*(sin(TAU*(b-.1))-sin(TAU*(a-.1)))/TAU
		_travel(-global_basis.z.normalized() * float(STRIDE[action]) * advance, blocked)
	var outgoing:=action
	var event := super.step(dt, move_dir, rest, target, blocked)
	var cross_link:=false
	if swinging and _duration>0 and not _queued.is_empty():
		cross_link=((outgoing in HEAVIES)!=(_queued=="H")) and _elapsed*60.0+.0001>=float(LINK_TICK[outgoing]) and event.is_empty()
	if swinging and (_duration <= 0 or cross_link):
		_grace = GRACE
		if not _queued.is_empty():
			var next := _queued
			_queued = ""
			_start_beat(next, move_dir, target)
	return event
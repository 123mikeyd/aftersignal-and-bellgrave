extends Node3D
## World-space feet and -Z-forward yaw. Simulation advances only through step().
## The renderer owns the distant host; every record sent to it here can be hit.

const HOST = preload("res://orc_host.gd")
const CAP := 72
const WAVE_TIME := 22.0
const ROLES := ["raider", "runner", "brute"]
const HP := [19.0, 13.0, 37.0]
const SPEED := [3.25, 4.15, 2.75]
const WINDUP := [0.65, 0.48, 1.04]
const IMPACT := [6.0, 4.0, 11.0]

var cross=preload('res://crossover.gd').new()
var contacts=0
var wave:int = 0
var kills:int = 0
var _mode:String
var _land:Node3D
var _host:Node3D
var _fighters:Array[Dictionary] = []
var _clock := 0.0
var _wave_age := 0.0
var _packet := 0
var _serial := 0

func setup(mode:String, land:Node3D) -> void:
	_mode = mode
	_land = land
	_fighters.clear()
	wave = 1
	kills = 0
	_clock = 0.0
	_wave_age = 0.0
	_packet = 0
	_serial = 0
	if not is_instance_valid(_host):
		_host = HOST.new()
		_host.name = "OrcHost"
		add_child(_host)
	_spawn_packet()
	_draw()

func active_count() -> int:
	return _fighters.size()

func _ground(p:Vector3) -> Vector3:
	p.y = _land.call("height_at",p.x,p.z)
	return p

func _flat(v:Vector3) -> Vector3:
	return Vector3(v.x,0.0,v.z)

func _draw() -> void:
	_host.call("draw_host",_fighters,_mode,_land,_clock)

func _spawn_packet() -> void:
	var lead := (wave - 1) % ROLES.size()
	var size := mini(CAP - _fighters.size(), 5 + mini(wave - 1, 19))
	for i in size:
		var r := lead if i % 4 != 3 else (lead + 1) % 3
		var file := i % 5 - 2
		var rank := floori(i / 5.0)
		var side := 1.0 if (wave + _packet) % 2 == 0 else -1.0
		# A broad axe line, an oblique running wedge, or compact heavy ranks.
		var x := file * [2.65,1.8,1.40][lead] as float
		var z := -28.4 - rank*1.6 - _packet*0.65
		if lead == 1:
			x += side * 6.0
			z -= absf(file) * 1.15
		elif lead == 2:
			x += side * 2.8
		else:
			z -= absf(file) * 0.25
		var p := Vector3(x,0,clampf(z,-40,-28))
		if not _land.call("passable",p):
			p.x = file * 0.6
			if not _land.call("passable",p): continue
		var vital:float = HP[r] + (wave-1)*0.9
		_serial += 1
		_fighters.append({"pos":_ground(p),"yaw":PI,"role":ROLES[r],"action":"run",
			"phase":fmod(_serial*0.382,1.0),"hp_ratio":1.0,"r":r,"hp":vital,
			"max_hp":vital,"speed":float(SPEED[r])*(1.0 + 0.025*mini(12,wave-1))*(1.0+0.012*file),
			"lane":file*0.85,"flank":x,"slot":((_serial*7)%13-6)*0.19,
			"state_time":0.0,"blows":0,"stage":0,"power":float(IMPACT[r])*(1.0+0.045*(wave-1))})
	_packet += 1

func nearest(pos:Vector3) -> Vector3:
	var best := Vector3.INF
	var distance := INF
	for f in _fighters:
		var d := _flat(f.pos-pos).length_squared()
		if d < distance:
			best = f.pos
			distance = d
	return best

func _clear(a:Vector3,b:Vector3) -> bool:
	var length := _flat(b-a).length()
	var n := ceili(length/0.35)
	for j in range(1,n):
		if not _land.call("passable",a.lerp(b,float(j)/n)): return false
	return true

func strike(pos:Vector3,forward:Vector3,event:Dictionary) -> int:
	contacts=0
	var damage := float(event.get("damage",0.0))
	var reach := float(event.get("reach",0.0))
	var arc := clampf(float(event.get("arc",0.0)),0.0,PI)
	var kind := String(event.get("kind","melee"))
	var axis := _flat(forward).normalized()
	if damage<=0.0 or reach<=0.0 or axis.is_zero_approx() or kind=="heal": return 0
	var projectile := -1
	var nearest_d := INF
	var down := 0
	for i in range(_fighters.size()-1,-1,-1):
		var f:Dictionary = _fighters[i]
		var offset := _flat(f.pos-pos)
		var d := offset.length_squared()
		if d > reach*reach or (d > (.1225 if event.has('beat') else .00001) and axis.dot(offset.normalized()) < cos(arc)): continue
		if not _clear(pos,f.pos) or f.get('air',0)>1.9: continue
		if kind == "projectile":
			if d < nearest_d:
				nearest_d = d
				projectile = i
		else:
			down += _hit(i,damage,kind,pos,event)
	if projectile >= 0: down += _hit(projectile,damage,kind,pos,event)
	kills += down
	return down

func _hit(i:int,damage:float,kind:String,source:Vector3,event:Dictionary) -> int:
	contacts+=1
	var f:Dictionary = _fighters[i]
	f.hp -= damage
	if f.hp <= 0.0:
		_fighters.remove_at(i)
		return 1
	if event.has('beat'):f.pos=_ground(cross.impact(f,event,f.pos,source,func(pt):return not _land.passable(pt)));f.pos.y+=f.get('air',0)
	f.hp_ratio = f.hp / f.max_hp
	_set_state(f,"hurt")
	if kind == "hook":
		var p:Vector3 = f.pos
		var tug := p + _flat(source-p).limit_length(0.8)
		if _clear(p,tug) and _land.call("passable",tug): f.pos = _ground(tug)
	return 0

func _set_state(f:Dictionary,action:String) -> void:
	f.action = action
	f.phase = 0.0
	f.state_time = 0.0

func step(dt:float,player_pos:Vector3) -> Dictionary:
	var out := {"damage":0.0,"leaks":0}
	if _land == null or not is_finite(dt) or dt <= 0: return out
	# Bounded strides preserve wall collision and one-shot contact on slow frames.
	var left := dt
	while left > 0.000001:
		var tick := minf(left,0.08)
		left -= tick
		_clock += tick
		_wave_age += tick
		if _wave_age >= WAVE_TIME:
			_wave_age -= WAVE_TIME
			wave += 1
			_packet = 0
		if _packet < 3 and _wave_age >= _packet * 6.35: _spawn_packet()
		for i in range(_fighters.size()-1,-1,-1):
			if _advance(_fighters[i],tick,player_pos,out): _fighters.remove_at(i)
	_draw()
	return out

func _advance(f:Dictionary,dt:float,player:Vector3,out:Dictionary) -> bool:
	if f.has('stun'):
		var reaction=cross.react(f,dt);f.pos=_ground(f.pos);f.pos.y+=f.get('air',0)
		if reaction!='':f.action=reaction;f.phase=1.-clampf(f.get('crumple',0)/.95 if reaction=='crumple' else f.stun/.65,0,1);return false
		f.erase('stun');_set_state(f,'run')
	var p:Vector3 = f.pos
	var r:int = f.r
	var delta := _flat(player-p)
	var player_dist := delta.length()
	var objective := Vector3(f.slot,0,10.0 if _mode=="breach" else 5.0)
	f.state_time += dt
	match f.action:
		"windup":
			f.phase = minf(1.0,f.state_time / WINDUP[r])
			if f.phase >= 1.0:
				# The blow faces the original direction; stepping through or away evades it.
				var facing := Vector3(-sin(f.yaw),0,-cos(f.yaw))
				if player_dist <= 2.05 and facing.dot(delta.normalized()) >= 0.28 and _clear(p,player):
					out.damage += f.power
				f.blows += 1
				_set_state(f,"recover")
			return false
		"recover", "hurt":
			var span := 0.38 if f.action=="hurt" else 1.0 + 0.18*r
			f.phase = minf(1.0,f.state_time/span)
			if f.phase >= 1.0: _set_state(f,"run")
			return false
		"breach":
			# A visible, interruptible occupation; one completed enemy costs ONE seal point.
			f.phase = minf(1.0,f.state_time / (2.9 if _mode=="hill" else 2.1))
			if f.phase >= 1.0:
				out.leaks += 1
				return true
			return false
	var goal := objective
	if f.stage == 0:
		goal = Vector3(f.flank*0.6,0,-15.0)
		if p.z >= -15.2: f.stage = 1
	if f.stage == 1:
		goal = Vector3(f.lane,0,-7.6)
		if p.z >= -7.8: f.stage = 2
	if f.stage == 2:
		goal = Vector3(f.lane*0.8,0,-2.6)
		if p.z >= -2.8: f.stage = 3
	if f.stage == 3: goal = objective
	# In the breach the runners try to pass the defender; other ranks pin them
	# for a limited number of blows before resuming their push to the seal.
	var engage:bool = (_mode=="hill" or f.blows < (1 if r==1 else 2))
	if engage and player_dist <= 1.5 and _clear(p,player):
		if player_dist>0.001: f.yaw = atan2(-delta.x,-delta.z)
		_set_state(f,"windup")
		return false
	if f.stage==3 and _flat(objective-p).length()<=0.28:
		_set_state(f,"breach")
		return false
	if engage and f.stage==3 and player_dist < (3.7 if r!=1 else 2.6) and _clear(p,player):
		goal = player + Vector3(f.slot*0.52,0,-0.5)
	var dir := _flat(goal-p).normalized()
	if dir.is_zero_approx(): return false
	var travel := minf(float(f.speed)*dt,_flat(goal-p).length())
	for angle in [0.0,0.56,-0.56,1.10,-1.10,1.5,-1.5]:
		var heading := dir.rotated(Vector3.UP,angle)
		var next := p + heading*travel
		if _land.call("passable",next):
			f.pos = _ground(next)
			f.yaw = atan2(-heading.x,-heading.z)
			f.phase = fmod(f.phase + travel*0.59,1.0)
			break
	return false

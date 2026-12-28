extends SceneTree
# Run in an imported scratch copy: godot --headless --path COPY -s res://balance_test.gd
# Controller trials, not player win probabilities. All damage, costs, AI and stops run in War.
const War = preload('res://war.gd')
const Orders = preload('res://orderbook.gd')
const BLADES = ['Gravedigger','Tithe axe','Flamberge','Oathsteel','Halberd','Iron penance','Widow hook','Last Word']
const DT = 1.0/60
const LIMIT = 60*90
var failures = 0
var rows = 0

func check(ok, message):
 if not ok:
  failures += 1
  printerr('FAIL ',message)

func setup(zone, gap, blade, order):
 var w = War.new()
 w.travel(maxi(0,zone),0)
 w.profess(order)
 w.weapon = blade
 w.inv = 0 # No spawn protection at contact.
 if zone >= 0:
  var boss = w.foes.back()
  w.foes = [boss] # Keep the authored crown, phase gates and tolls.
  w.arena = true
  w.at = boss.at + Vector3.BACK*gap
 else:
  w.foes.clear()
  w.at = Vector3.ZERO
  for i in 3:
   var x = (i-1)*(1.6 if zone == -1 else 4.0)
   w.spawn(i, Vector3(x,0,-gap-i*1.2))
 for e in w.foes: e.hate = true
 return w

func choose(w, distance, attack, mode):
 if w.hp < w.maxhp()*0.54 and w.flasks > 0: return 'drink'
 if w.danger() and w.stamina >= 21: return 'roll'
 if mode == 'art' and distance <= 4.4 and w.tech_cd <= 0 and w.stamina >= 36: return 'art'
 if mode in ['kit','nova'] and distance <= 6 and w.fury >= 55 and w.cooldowns[2] <= 0 and w.stamina >= 44: return 'sign2'
 if mode in ['kit','ward'] and distance <= 5 and w.cooldowns[1] <= 0 and w.stamina >= 32: return 'sign1'
 if mode in ['kit','bolt'] and w.cooldowns[0] <= 0 and w.stamina >= 23: return 'sign0'
 if mode == 'fury' and distance <= 5 and w.fury >= 100: return 'cast'
 return attack if distance <= 3.2 else ''

func trial(zone, gap, blade, order, attack, mode):
 var w = setup(zone,gap,blade,order)
 var ticks = 0
 var casts = [0,0,0]
 var arts = 0
 var hits_taken = 0
 var start_hp = remaining(w)
 while ticks < LIMIT and not w.dead:
  var target = w.closest(1000)
  if target == null: break
  var delta = target.at-w.at
  var d = delta.length()
  var aim = delta.normalized()
  var action = choose(w,d,attack,mode)
  var motion = aim if d > 2.6 else Vector3.ZERO
  if action == 'roll': motion = aim.rotated(Vector3.UP,PI/2)
  w.tick(DT,motion,aim,action,false,false)
  ticks += 1
  for event in w.events:
   match event[0]:
    'sign': casts[event[3]] += 1
    'technique': arts += 1
    'hurt': hits_taken += 1
 var left = remaining(w)
 var outcome = 'dead' if w.dead else ('clear' if left == 0 else 'timeout')
 check(ticks > 0 and start_hp > 0 and (outcome != 'clear' or w.kills == w.foes.size()),'invalid encounter')
 rows += 1
 print('ROW,',zone,',',gap,',',BLADES[blade],',',Orders.NAMES[order],',',attack,',',mode,',',outcome,',',ticks,',',snappedf(w.time,0.001),',',start_hp,',',snappedf(left,0.01),',',w.hp,',',w.potions()-w.flasks,',',hits_taken,',',arts,',',casts[0],',',casts[1],',',casts[2])

func remaining(w):
 var total = 0.0
 for e in w.foes: total += maxf(0,e.hp)
 return total

func timing():
 # Single input vs alert boss; hold AI in recovery only in this contact control.
 for blade in 8:
  for a in ['light','heavy','art','sign0','sign2','cast']:
   if blade and a not in ['light','heavy','art']: continue
   var w = setup(0,2.5,blade,0)
   var e = w.foes[0]
   w.switch(e,'idle',4.0)
   w.fury = 100
   var contacts = []
   var ready = 0
   for frame in range(1,121):
    var before = e.hp
    w.tick(DT,Vector3.ZERO,Vector3.FORWARD,a if frame == 1 else '',false,false)
    if before != e.hp: contacts.append(frame)
    if w.length == 0 and ready == 0: ready = frame
   check(contacts.size() == 1 and ready > 0 and contacts[0] < ready,[blade,a,contacts,ready])
   print('CONTACT ',BLADES[blade],' ',a,' damage=',e.cap-e.hp,' frames=',contacts,' free=',ready)
 # Same incoming cut during startup. Delayed spells can survive a hurt interrupt.
 for a in ['heavy','sign0','sign2']:
  var w = setup(0,2.5,0,0)
  var e = w.foes[0]
  e.reach = 3.9
  w.switch(e,'wind',0.1)
  w.fury = 100
  for frame in range(1,41):
   w.tick(DT,Vector3.ZERO,Vector3.FORWARD,a if frame == 1 else '',false,false)
   for ev in w.events:
    if ev[0] in ['hit','hurt']: print('INTERRUPT ',a,' ',ev[0],' frame=',frame,' pose=',w.pose)
 # A legal cast from outside the arena trigger, while the boss is inactive.
 var gate = setup(0,19,0,0)
 gate.arena = false
 gate.foes[0].hate = false
 for frame in 60: gate.tick(DT,Vector3.ZERO,Vector3.FORWARD,'sign0' if frame == 0 else '',false,false)
 print('GATE active=',gate.arena,' stamina=',gate.stamina,' cooldown=',gate.cooldowns[0],' damage=',gate.foes[0].cap-gate.foes[0].hp)

func controls():
 # Separate fully charged opening casts from the zero-fury trials.
 for order in 6:
  for action in ['sign2','cast']:
   var w = setup(-1,3,0,order)
   w.fury = 100
   var first = 0
   for frame in range(1,61):
    w.tick(DT,Vector3.ZERO,Vector3.FORWARD,action if frame == 1 else '',false,false)
    if first == 0 and w.kills > 0: first = frame
   print('CHARGED ',Orders.NAMES[order],' ',action,' first_kill=',first,' kills=',w.kills,' fury_left=',w.fury)
 # Track actual HP losses between direct contacts. Refreshing fire may defer ticks.
 for weapon in [3,7]:
  for repeat in [false,true]:
   var w = setup(2,2.5,weapon,0)
   w.inlays[weapon] = 0
   var e = w.foes[0]
   w.switch(e,'idle',5.0)
   var burns = []
   var direct = []
   for frame in range(1,121):
    var hp = e.hp
    w.tick(DT,Vector3.ZERO,Vector3.FORWARD,'light' if repeat or frame == 1 else '',false,false)
    if is_equal_approx(hp-e.hp,6.0): burns.append(frame)
    elif hp > e.hp: direct.append(frame)
   print('FIRE ',BLADES[weapon],' repeat=',repeat,' direct=',direct,' burn=',burns)

func _initialize():
 timing()
 controls()
 print('ROW,zone,gap,blade,order,attack,mode,result,ticks60,active_seconds,start_hp,enemy_left,hp,flasks_used,hurt,arts,bolt,ward,nova')
 # Two group spreads and five campaign bosses; paired near/far starts.
 for zone in range(-2,5):
  for gap in [3,9]:
   for blade in 8:
    for attack in ['light','heavy']: trial(zone,gap,blade,0,attack,'plain')
    trial(zone,gap,blade,0,'heavy','art')
   trial(zone,gap,0,0,'heavy','fury')
   for order in 6:
    for mode in ['bolt','ward','nova','kit']: trial(zone,gap,0,order,'heavy',mode)
 check(rows == 14*49,'incomplete matrix')
 print('BALANCE_DONE rows=',rows,' failures=',failures)
 quit(1 if failures else 0)

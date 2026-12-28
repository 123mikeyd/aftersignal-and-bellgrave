extends SceneTree
# Run in a disposable project: godot --headless -s res://vaultwalk_test.gd
# Simulation seconds, including hit stops, excluding builds and rendering.
const HZ = 60
var m
var w
var frames = 0
var splits = []
var phase = ''
var fighting = 0

func _initialize():
 call_deferred('suite')

func suite():
 m = preload('res://main.tscn').instantiate()
 m.testing = true
 root.add_child(m)
 m.music.mute(true)
 m.music.set_process(false)
 var passed = 0
 var totals = [0,0,0,0,0]
 for i in 16:
  m.change('play')
  w = preload('res://war.gd').new()
  m.w = w
  w.fresh()
  w.descend(i)
  m.build()
  frames = 0
  fighting = 0
  splits = []
  if walk(i):
   passed += 1
   var row = [splits[0],splits[1]-splits[0],fighting,frames-splits[1],frames]
   for j in row.size():totals[j] += row[j]
   report('Vault %02d' % (i+1),row)
  else:
   print('FAIL vault ',i+1,' phase ',phase,' seconds ',frames/60.0,' position ',w.at,' hp ',w.hp,' mode ',m.mode,' splits ',splits)
  await process_frame
 report('Total',totals)
 print('PASS' if passed == 16 else 'FAIL',' vaultwalk ',passed,'/16')
 if passed == 16:await m.shutdown()
 else:quit(1)

func report(label,row):
 print(label,' key=%.2f return=%.2f route_combat=%.2f gate_to_kill=%.2f total=%.2f' % row.map(func(n):return float(n)/HZ))

func walk(i):
 var maze = w.maze
 var gate = maze.pos(maze.gate)
 var boss = w.foes.back()
 phase = 'entry'
 if w.vault != i or w.at != Vector3.ZERO or maze.open or maze.passable(gate) or i in w.keys or i in w.slain or boss.k < 3:return false
 phase = 'key'
 if not travel(maze.key):return false
 if m.vault_hint() != 'Take the ward key' or w.arena:return false
 m.press(KEY_E)
 if i not in w.keys or not maze.open or not maze.passable(gate):return false
 splits.append(frames)
 phase = 'gate'
 if not travel(maze.gate) or maze.tile(w.at) != maze.gate or w.arena or boss.hp != boss.cap:return false
 splits.append(frames)
 phase = 'arena'
 if not travel(maze.sanctum) or not w.arena:return false
 phase = 'keeper'
 for n in HZ*180:
  if w.dead or m.mode != 'play':return false
  if i in w.slain:return boss.hp <= 0 and not w.arena and w.vault == i
  step(boss.at,boss)
 return false

func travel(target):
 var maze = w.maze
 var path = maze.grid.get_id_path(maze.tile(w.at),target)
 if path.is_empty():return false
 for cell in path:
  var goal = maze.pos(cell)
  var start = frames
  while w.at.distance_to(goal) > 0.3:
   if w.dead or m.mode != 'play' or frames-start > HZ*45:return false
   if w.arena:return target == maze.sanctum
   var foe = w.closest(4.1)
   if foe != null and (foe.k >= 3 or not maze.line(w.at,foe.at)):foe = null
   if foe != null:fighting += 1
   step(goal,foe)
 return not w.dead

func step(goal,foe):
 var move = w.at.direction_to(goal)
 var aim = move
 var action = ''
 var guard = false
 if foe != null:
  aim = w.at.direction_to(foe.at)
  var dist = w.at.distance_to(foe.at)
  move = aim if dist > 2.6 else Vector3.ZERO
  if w.danger():guard = true
  elif w.fury >= 100 and dist < 6:action = 'cast'
  elif w.tech_cd <= 0 and dist < 3.8 and w.stamina >= 36:action = 'art'
  elif dist < 3.5 and w.stamina >= 32:action = 'heavy'
 if not guard and w.hp < w.maxhp()*0.55 and w.flasks > 0:action = 'drink'
 w.tick(1.0/HZ,move,aim,action,guard,false)
 m.consume()
 frames += 1

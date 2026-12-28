extends SceneTree
func _initialize():
 var w=load('res://war.gd').new()
 if not w.has_method('descend'):print('FAIL missing labyrinth');quit(1);return
 w.fresh()
 var plans=[]
 var count=0
 for i in 16:
  w.descend(i)
  var maze=w.maze
  assert(maze.cells.size()>90 and not maze.cells in plans)
  plans.append(maze.cells)
  count+=maze.cells.size()
  for target in [maze.key,maze.gate]:
   var path=maze.grid.get_point_path(Vector2i.ZERO,target)
   assert(path.size()>1)
  assert(not maze.open and not maze.passable(maze.pos(maze.gate)))
  w.keys.append(i)
  w.respawn()
  assert(w.maze.open)
  w.strike(w.foes.back(),100000,4)
  assert(i in w.slain and not w.cleared.has(true))
  w.collect_relic()
  assert(w.relic==i and w.unlocked(3+i%5))
 print('PASS ',plans.size(),' unique vaults, ',count,' cells, keys, rewards')
 quit()

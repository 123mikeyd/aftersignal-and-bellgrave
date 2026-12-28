extends SceneTree
func _initialize():
 var w=load('res://war.gd').new()
 w.fresh()
 w.stats=[9,8,6]
 w.pledge(1)
 for i in 16:
  w.descend(i)
  var m=w.maze
  var ticks=0
  for goal in [m.key,m.sanctum]:
   var target=m.pos(goal)
   for frame in 50000:
    if w.dead:break
    if goal==m.key and w.at.distance_to(target)<2.2:
     w.keys.append(i)
     m.open=true
     break
    if i in w.slain:break
    ticks+=1
    var path=m.grid.get_id_path(m.tile(w.at),goal)
    var aim=target
    if path.size()>1:
     aim=m.pos(path[1])
     if not m.line(w.at,aim):aim=m.pos(path[0])
    var near=w.closest(6)
    var a=''
    if w.hp<110 and w.flasks>0:a='drink'
    if near!=null and m.line(w.at,near.at):
     aim=near.at
     if w.fury>=100:a='cast'
     elif w.danger():a='roll'
     elif aim.distance_to(w.at)<3.3:a='heavy'
    var dir=(aim-w.at).normalized()
    w.tick(1.0/60,dir if aim.distance_to(w.at)>2.5 or a=='' else Vector3.ZERO,dir,a,false,false)
  print(i,' ',w.at,' ',ticks,' ',w.hp,' ',m.open,' ',i in w.slain)
  if w.dead or i not in w.slain:quit(1);return
  w.collect_relic()
 print('PASS all 16 vaults traversed and bosses defeated')
 quit()

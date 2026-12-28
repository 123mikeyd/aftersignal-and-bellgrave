extends RefCounted
const KINDS=[3,4,5,6,7,3,4,5,6,3,4,5,6,7,3,4,5,6,3,4,5,6,3,6,4,7,5,3,3,4,5,6]
func rehearse(g):
 if g.practice<0:
  if g.beast_index not in g.w.hunts:return
  if not g.w.home:g.notify('Practice at the company camp.');return
  g.pilgrim=g.w
  g.save_game()
  g.practice=g.beast_index
  g.drill_round=0
 g.drill_round+=1
 g.drill_time=0
 g.drill_hits=0
 g.drill_damage=0
 var names=Array(g.Story.BOSSES)+Array(g.ExileBook.BOSSES)+Array(g.TideBook.LORDS)+Array(preload('res://snowbook.gd').KINGS)+Array(preload('res://abyss.gd').BOSSES)+Array(g.Book.NAMES)
 names.append_array(g.FortBook.LORDS)
 g.practice_name=names[g.practice]
 var w=g.War.new()
 g.w=w
 w.restore(g.pilgrim.pack())
 w.travel(0,0)
 w.sparring=true
 w.token=-1
 w.foes.clear()
 w.obstacles.clear()
 w.at=Vector3.BACK*9
 w.spawn(KINDS[g.practice],Vector3.ZERO)
 w.arena=true
 w.focus=w.foes.back()
 g.change('play')
 g.build()
func model(practice):
 var n
 if practice<5:
  if practice==3:return preload('res://captain.gd').new()
  if practice==4:return preload('res://worm.gd').new()
  if practice==2:return preload('res://tollkeeper.gd').new()
  n=preload('res://monsters.gd').new();n.kind=practice+3
 elif practice<9:n=preload('res://exiles.gd').new();n.kind=practice+1
 elif practice<14:n=preload('res://thalass.gd').new();n.kind=practice-3
 elif practice<18:n=preload('res://wardens.gd').new();n.kind=practice-14
 elif practice<22:n=preload('res://hollowactors.gd').new();n.kind=practice-18
 elif practice<28:n=preload('res://preceptor.gd').new();n.kind=practice-22
 else:n=preload('res://ironmen.gd').new();n.kind=practice-22
 return n

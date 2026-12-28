extends RefCounted
var cells=[]
var open=false
var key=Vector2i.ZERO
var gate=Vector2i(6,-13)
var sanctum=Vector2i(6,-16)
var grid=AStarGrid2D.new()
var visited={}
var encounters=[]
var tiles={}
var rng=RandomNumberGenerator.new()
func add(v):
 if tiles.has(v):return
 tiles[v]=true
 cells.append(v)
func pos(v):return Vector3(v.x*8,0,v.y*8)
func tile(p):return Vector2i(roundi(p.x/8),roundi(p.z/8))
func _init(id,unsealed):
 open=unsealed
 rng.seed=81027+id*811
 add(Vector2i.ZERO)
 var stack=[Vector2i.ZERO]
 while stack.size():
  var c=stack.back()
  var options=[]
  for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
   var b=c+d*2
   if b.x>=0 and b.x<=12 and b.y<=0 and b.y>=-12 and not tiles.has(b):options.append(d)
  if options.is_empty():stack.pop_back();continue
  var step=options[rng.randi_range(0,options.size()-1)]
  add(c+step)
  add(c+step*2)
  stack.append(c+step*2)
 for j in 10:
  var p=Vector2i(rng.randi_range(1,11),-rng.randi_range(1,11))
  if p.x%2==0 or p.y%2==0:add(p)
 for i in range(-2,3):
  for j in range(-2,3):add(sanctum+Vector2i(i,j))
 add(gate)
 _wings(id)
 grid.region=Rect2i(-6,-18,33,19)
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
 grid.update()
 grid.fill_solid_region(grid.region,true)
 for c in cells:grid.set_point_solid(c,false)
 var arrival=_distances(Vector2i.ZERO)
 var return_trip=_distances(gate)
 var best=0
 for c in cells:
  if c.x<14:continue
  var score=arrival[c]+return_trip[c]
  if score>best:key=c;best=score
 _hide_caches(arrival,return_trip)
 encounters.append(key)
 for c in cells:
  if c.y< -12 or arrival[c]<5 or c.x%2!=0 or c.y%2!=0:continue
  if c!=key and not pos(c) in _caches and rng.randf()<0.23:encounters.append(c)

# Keep the original survey intact. The two galleries join it only at even
# boundary cells; row -13 stays empty except for the ward itself.
const GALLERIES=[
 # Cloister: processional outer walk, crossed nave and side chapels.
 [".............",
  ".#####.#####.",
  ".#...#.#...#.",
  ".#...#.#...#.",
  ".##.##.##.##.",
  ".##.##.##.##.",
  ".#.........#.",
  ".##.##.##.##.",
  ".##.##.##.##.",
  ".#...#.#...#.",
  ".#...#.#...#.",
  ".#####.#####.",
  "............."],
 # Cistern: long parallel sluices, alternating locks and settling pools.
 [".............",
  ".#########...",
  "...#.........",
  "...#.########",
  ".###.........",
  ".###########.",
  ".#...........",
  ".#####.#####.",
  "...#.........",
  "...#.########",
  ".#.#.........",
  ".#.#######...",
  "...#........."],
 # Roots: staggered clearings around a broken central spine.
 ["...#.....#...",
  "...#..##.#...",
  ".#....##...#.",
  ".###.#####.#.",
  "...#...#...#.",
  "##.###.#..##.",
  "...#.....#...",
  ".#...#.#.#..#",
  ".#####.#...##",
  "...#...###...",
  ".#.#.###...#.",
  ".#...#...#.#.",
  "...###.....#."],
 # Furnace: nested square flues with offset vents.
 [".............",
  ".###########.",
  ".#.........#.",
  ".#.#######.#.",
  ".#.#.....#.#.",
  ".#.#.###.#.#.",
  "...#.#...#...",
  ".#.#.#...#.#.",
  ".#.#.#####.#.",
  ".#.#.......#.",
  ".#.#######.#.",
  ".#.........#.",
  "............."]
]
func _wings(id):
 var plan=GALLERIES[id%4]
 var flip=id%8>=4
 for row in 13:
  for x in 13:
   if plan[row][x]==".":add(Vector2i(14+x,row-12 if flip else -row))
 # Pick distant thresholds to avoid a shortcut straight out of the entry.
 var start=_distances(Vector2i.ZERO)
 var finish=_distances(gate)
 var ports=[]
 for y in range(-12,1,2):
  var p=Vector2i(12,y)
  if tiles.has(p+Vector2i(2,0)):ports.append(p)
 ports.sort_custom(func(a,b):return start[a]+finish[a]>start[b]+finish[b])
 add(ports[0]+Vector2i.RIGHT)
 for p in ports:
  if absi(p.y-ports[0].y)>=4:
   add(p+Vector2i.RIGHT)
   break
 # Optional west ossuary: two burial chambers off a ring, with a single
 # approach so a mapped route through the old maze never needs this detour.
 for y in range(-12,1):
  for x in range(-6,-1):
   if y>=-2 or y<=-10 or y in [-8,-4] or x in [-6,-2]:add(Vector2i(x,y))
 add(Vector2i(-1,-rng.randi_range(2,4)*2))

# Unit-cost flood fields avoid running A* once per candidate cell.
func _distances(origin):
 var queue=[origin]
 var distance={origin:0}
 for c in queue:
  for step in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
   var n=c+step
   if tiles.has(n) and not distance.has(n):
    distance[n]=distance[c]+1
    queue.append(n)
 return distance

var _caches=[]
func secrets()->Array:
 return _caches.duplicate()

func _hide_caches(arrival,return_trip):
 var ward=_distances(key)
 # One hiding place per district, away from every shortest path on both legs.
 for district in [-1,0,1]:
  var best=-1
  var spot=Vector2i.ZERO
  for c in cells:
   var wing=-1 if c.x<0 else (1 if c.x>12 else 0)
   if c.y< -12 or wing!=district:continue
   var extra=mini(arrival[c]+ward[c]-arrival[key],return_trip[c]+ward[c]-return_trip[key])
   if extra>best and arrival[c]>=5:best=extra;spot=c
  _caches.append(pos(spot))
func passable(p):
 var c=tile(p)
 return tiles.has(c) and (open or c!=gate)
func clamp_point(p,arena):
 var c=tile(p)
 if not passable(p):
  var best=INF
  for other in cells:
   if not open and other==gate:continue
   var dist=pos(other).distance_squared_to(p)
   if dist<best:c=other;best=dist
  p=pos(c)+(p-pos(c)).clamp(Vector3(-3.45,0,-3.45),Vector3(3.45,0,3.45))
 var center=pos(c)
 for d in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
  var extent=(p-center).dot(d)
  if extent>3.46 and not passable(center+d*8):p-=d*(extent-3.46)
 if arena:p.z=minf(p.z,-108.6)
 return p
func line(a,b):
 var length=a.distance_to(b)
 if length>24:return false
 var steps=ceili(length*1.6)
 for i in range(1,steps):
  if not passable(a.lerp(b,float(i)/steps)):return false
 return true
func route(a,b):
 if line(a,b):return (b-a).normalized()
 var path=grid.get_id_path(tile(a),tile(b))
 if path.size()<2:return (b-a).normalized()
 var target=pos(path[1])
 if not line(a,target):target=pos(path[0])
 return (target-a).normalized()
func mark(p):
 var c=tile(p)
 for dx in range(-2,3):
  for dz in range(-2,3):
   var k=c+Vector2i(dx,dz)
   if tiles.has(k):visited[k]=true

extends RefCounted
static func mark(c,g,point,hostile=false):
 var cam=g.camera
 var delta=point-g.w.at
 var center=c.size*0.5
 var limit=center-Vector2(98,235)
 var at=point+Vector3.UP*(2.98 if hostile else 2.65)
 var off=cam.is_position_behind(at) or (delta.length()>3.5 and delta.dot(cam.global_basis.z)>0.35)
 var p=center if off else cam.unproject_position(at)
 var edge=off or absf(p.x-center.x)>limit.x or absf(p.y-center.y)>limit.y
 var color=Color('ffd580')
 var black=Color('180e0b')
 if edge:
  var right=delta.dot(cam.global_basis.x)
  var forward=-delta.dot(cam.global_basis.z)
  var dir=Vector2(right,-forward).normalized()
  if dir.length()<0.2:dir=Vector2.DOWN
  p=center+dir/maxf(absf(dir.x)/limit.x,absf(dir.y)/limit.y)
  var tangent=dir.orthogonal()
  c.draw_circle(p,25,black)
  c.draw_colored_polygon(PackedVector2Array([p+dir*17,p-dir*12+tangent*14,p-dir*6,p-dir*12-tangent*14]),color)
 else:
  var v=PackedVector2Array([p+Vector2.UP*15,p+Vector2.RIGHT*10,p+Vector2.DOWN*15,p+Vector2.LEFT*10,p+Vector2.UP*15])
  c.draw_colored_polygon(v,black)
  c.draw_polyline(v,color,3,true)
  c.draw_circle(p,3,Color.WHITE)
 if edge and delta.dot(cam.global_basis.z)>0.35:
  c.txt('Turn around',clampf(p.x,110,c.size.x-110),p.y-57,22,color)
 if delta.length()>4:
  c.txt('%d m'%ceili(delta.length()),p.x,p.y-32,22,color)

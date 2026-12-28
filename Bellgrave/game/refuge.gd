extends 'res://hearth.gd'
func _ready():
 name='House of Ash'
 dice.seed=6673
 add_child(body)
 _disc(26,-.25,.5)
 _disc(1.6,.48,.96)
 batch.begin(Mesh.PRIMITIVE_TRIANGLES)
 batch.set_smooth_group(-1)
 _firepit()
 var stone=Color('656478')
 for i in range(-11,12):
  for j in range(-11,12):
   var p=Vector3(i*2,0,j*2)
   _box(p-U*.085,Vector3(1.992,.17,1.99),stone.darkened(_rand(.25,.55)))
 for i in 16:
  var angle=i*TAU/16
  frame=Transform3D(Basis(U,angle),-Z.rotated(U,angle)*21.7)
  var broken=i in [2,3,6,10,13]
  var base=Vector3(-4.21,0,0)
  for j in 13 if not broken else 5:
   _rod(base+U*j*.92,base+U*(j+1)*.92,.79,stone.darkened(_rand(.12,.41)),.76,12)
   for k in 6:
    var foot=base+Z.rotated(U,k*PI/3)*.73
    _rod(foot+U*j*.92,foot+U*(j+1)*.92,.145,stone,.14,6)
  for y in [0.28,1.14,4.58,10.9]:
   if y>5 and broken:continue
   _box(base+U*y,Vector3(2.06,.27,2.06),stone)
  for j in 4:
   for k in 8:
    _box(Vector3((k-3.5)*1.06,.36+j*.72,-.4),Vector3(1.052,.71,1.08),stone.darkened(_rand(.1,.5)))
  if not broken:
   for side in [-1,1]:
    for rib in [0.,.4]:
     var last=Vector3(side*4.21,8.8,rib)
     for j in range(1,14):
      var t=float(j)/13
      var top=Vector3(side*4.21*(1-t*t),8.8+t*6.1,rib)
      _rod(last,top,.36 if rib==0 else .16,stone if rib==0 else BRASS)
      last=top
   for k in range(-2,3):
    var height=7.8-abs(k)*.85
    _box(Vector3(k*1.03,2.8+height*.5,-.7),Vector3(.95,height,.11),Color('33405f') if k%2 else Color('572640'))
    _box(Vector3(k*1.03+.5,2.8+height*.5,-.55),Vector3(.09,height,.14),BRASS)
   for j in 32:
    var p=U*7.45+Vector3(cos(j*PI/16),sin(j*PI/16),0)*2.42
    var q=U*7.45+Vector3(cos((j+1)*PI/16),sin((j+1)*PI/16),0)*2.42
    _rod(p,q,.095,BRASS)
    if j%2==0:_rod(U*7.45,p,.044,BRASS)
  for j in 13:
   var cp=Vector3(_rand(-3,3),0,_rand(.4,1.6))
   var ht=_rand(.16,.78)
   _rod(cp,cp+U*ht,.066,FLAX)
   _rod(cp+U*ht,cp+U*(ht+.16),.042,LIT,.002)
  if i%2==0:_lamp(Vector3(0,1.5,1.8),6,2.4)
 frame=Transform3D.IDENTITY
 _woods()
 batch.generate_normals()
 _display(batch.commit(),INK,'Broken nave')
 batch.clear()
 _effects()
 _night.call_deferred()

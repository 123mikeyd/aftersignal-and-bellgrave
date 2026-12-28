extends Node3D
## Armory, first watch. The counter faces +Z. Nothing here changes the account.
const LENGTH = 58.0
const SUBS = [
 [1.6, 4.6, "PELL:  Half a penny back, if you please."],
 [5.3, 8.4, "YOU:  Lark? Bring Orret’s slip over here."],
 [9.1, 12.0, "YOU:  Same number. Look. Pell."],
 [12.6, 16.6, "LARK:  There’s his mark. A little hammer."],
 [17.1, 20.6, "YOU:  He could write. I taught him."],
 [21.0, 24.9, "LARK:  I know. He wrote on every bandage I put on him."],
 [25.4, 28.4, "YOU:  What did he write?"],
 [29.0, 31.1, "LARK:  ‘This end up.’"],
 [32.0, 35.8, "YOU:  Three winters’ pay. Caldrin bought the lot."],
 [36.1, 38.9, "LARK:  Turn it over. Who stood surety?"],
 [39.6, 42.4, "THE BELL:  Who stands surety for this crown?"],
 [43.2, 45.4, "ISTRA:  My company."],
 [46.5, 50.6, "YOU:  I had my arms round her when she said it."],
 [51.2, 53.6, "YOU:  I held her still."],
 [54.5, 57.6, "PELL:  Half a penny back, if you please."]
]
const U = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const O = Vector3.ZERO
const INK = "301d20"
const RED = "87241f"
const GOLD = "cb9046"
const PAPER = "d6b889"
const TYPE = preload("res://title.ttf")
var art = preload("res://opening.gd").new()
var leaf: Node3D
var flame: Node3D
var fire: OmniLight3D
var cold: OmniLight3D
var memory: Node3D
var lens: Camera3D
var initial: Transform3D
var focus: CameraAttributesPractical

func _ready():
 add_child(art)
 visibility_changed.connect(func():
  if not visible: _release())

func _exit_tree():
 _release()

func _release():
 if is_instance_valid(lens):
  lens.transform = initial
  if lens.attributes == focus: lens.attributes = null
  lens = null

func _ink(parent,at,text,size,tone=INK):
 var label = Label3D.new()
 parent.add_child(label)
 label.font = TYPE
 label.font_size = 72
 label.pixel_size = size/72.
 label.text = text
 label.outline_size = 0
 label.modulate = Color(tone)
 label.position = at
 label.rotation.x = -PI/2
 label.shaded = true
 return label

func _book():
 var book = art._group(self,U*.99)
 art._box(book,O,Vector3(.91,.032,.59),"482421")
 for side in [-1,1]:
  var x = X*.218*side
  for i in 6:
   art._box(book,x+U*(.021+i*.009),Vector3(.428-.002*(i%3),.009,.557-i*.001),["846444","a98659","bb9561",PAPER][mini(i,3)])
  for i in 11:
   art._box(book,x+U*.071+Z*(i-5)*.044,Vector3(.376,.001,.0013),"a67b50")
  for k in [-1,1]:
   art._box(book,x+U*.071+X*k*.181,Vector3(.001,.001,.49),RED)
   art._box(book,x+U*.071+X*k*.176,Vector3(.001,.001,.49),RED)
  for i in 4:
   art._rod(book,X*side*.009+Z*(i*.134-.2)+U*.073,X*(-side)*.009+Z*(i*.134-.194)+U*.073,.002,"7a4933")
 var left = art._group(book,Vector3(-.218,.073,0))
 _ink(left,-Z*.156,"ROLL   /   017",.029,RED)
 _ink(left,-Z*.068,"Pell",.074)
 _ink(left,Z*.022,"III   winters",.034)
 _ink(left,Z*.109,"Surety",.024,RED)
 _ink(left,Z*.185,"The company",.034)
 var right = art._group(book,Vector3(.218,.073,0))
 _ink(right,-Z*.15,"CROWN",.042,RED)
 _ink(right,-Z*.067,"Surety",.031)
 _ink(right,Z*.034,"Istra",.073)
 _ink(right,Z*.113,"Captain",.028)
 _seal(right,Z*.19)
 leaf = art._group(book,U*.088)
 art._box(leaf,X*.218,Vector3(.418,.003,.548),"e2c593")
 var front = art._group(leaf,X*.218+U*.003)
 for i in [-1,1]:
  art._box(front,X*.18*i,Vector3(.002,.001,.494),RED)
  art._box(front,Z*.247*i,Vector3(.36,.001,.002),RED)
 _ink(front,-Z*.19,"Wages",.038)
 _ink(front,-Z*.114,"Sold to",.025,RED)
 _ink(front,-Z*.05,"Caldrin",.052)
 _ink(front,Z*.024,"1d. in the pound",.029)
 var mark = art._group(front,Z*.143)
 mark.rotation.y = -.42
 art._box(mark,O,Vector3(.012,.001,.103),INK)
 art._box(mark,-Z*.042,Vector3(.086,.001,.026),INK)
 art._box(mark,X*.039-Z*.042,Vector3(.013,.001,.034),INK)
 var slip = art._group(book,Vector3(-.536,.014,.095))
 slip.rotation.y = -.19
 art._box(slip,O,Vector3(.154,.003,.29),"eed6a3")
 _ink(slip,U*.003-Z*.088,"017",.046,RED)
 _ink(slip,U*.003-Z*.027,"Pell",.035)
 _seal(slip,Z*.067)

func _seal(parent,at):
 art._rod(parent,at,at+U*.008,.038,RED,.036)
 art._ring(parent,at+U*.009,.029,.003,"b43624")
 for i in 5:
  var ray = X.rotated(U,i*TAU/5)
  art._rod(parent,at+U*.01,at+U*.01+ray*.022,.002,"c34a30")

func _counter():
 for i in 5:
  art._box(self,U*.923+Z*(i-2)*.167,Vector3(1.86,.1,.165),["503029","603a27","573121"][i%3])
 for side in [-1,1]:
  for k in [-1,1]:
   var p = X*side*.784+Z*.31*k
   art._box(self,p+U*.45,Vector3(.112,.9,.112),"39201c")
   art._rod(self,p+U*.68,p+U*.745,.09,GOLD)
   art._oval(self,p+U*.977,Vector3(.016,.005,.016),GOLD)
  art._box(self,X*side*.843+U*.925,Vector3(.051,.112,.846),"2c2024")
 _book()
 var stem = art._group(self,Vector3(-.685,.976,-.183))
 for ring in [[0.,.032,.108,.084],[.032,.065,.067,.028],[.065,.195,.026,.021],[.195,.225,.034,.074],[.225,.243,.074,.071]]:
  art._rod(stem,U*ring[0],U*ring[1],ring[2],GOLD,ring[3])
 art._rod(stem,U*.24,U*.406,.048,"ead1a5",.041)
 for i in 9:
  art._oval(stem,X.rotated(U,i*.7)*.041+U*.378,Vector3(.009,.031+.027*sin(i*4),.009),"f3dcb1")
 art._rod(stem,U*.4,U*.427,.003,INK)
 flame = art._group(stem,U*.427)
 art._oval(flame,U*.029,Vector3(.017,.043,.017),"ffbe58")
 art._oval(flame,U*.015,Vector3(.012,.024,.012),"fff6dc")
 fire = _light(stem.position+U*.51,"ffac60",3.3)
 cold = _light(Vector3(.63,2.25,-.88),"82b5ff",4.)

func _light(at,tone,radius):
 var light = OmniLight3D.new()
 add_child(light)
 light.position = at
 light.light_color = Color(tone)
 light.omni_range = radius
 return light

func _stage(g):
 position = g.w.fort.points[0]+Z*4.2+U*g.w.fort.heights[0]
 lens = g.camera
 initial = lens.transform
 art.lens = lens
 art.old_fov = lens.fov
 art._remember(g.avatar)
 focus = CameraAttributesPractical.new()
 focus.dof_blur_far_enabled = true
 focus.dof_blur_far_transition = 1.5
 focus.dof_blur_amount = .14
 lens.attributes = focus
 _counter()
 art._portrait(false)
 art._portrait(true)
 memory = art._group(self,Vector3(.08,1.67,-.76))
 art.heads[1][0].reparent(memory,false)
 art._oval(memory,-U*.47,Vector3(.34,.31,.194),"163036")
 for i in [-1,1]:
  art._oval(memory,X*.243*i-U*.334,Vector3(.168,.157,.214),"183438")
  art._rod(memory,X*i*.22-U*.255+Z*.12,-U*.4+Z*.187,.009,GOLD)
 art._oval(memory,-U*.39+Z*.19,Vector3(.039,.048,.013),GOLD)

func _act(g,t):
 var a = g.avatar
 var approach = smoothstep(0.,6.,t)
 var bend = smoothstep(5.,10.,t)-smoothstep(37.,41.,t)
 var smile = smoothstep(28.9,29.8,t)-smoothstep(30.,31.7,t)
 var turn = smoothstep(37.4,39.,t)
 var flinch = smoothstep(45.3,46.6,t)-smoothstep(50.,54.,t)
 var hear = smoothstep(54.3,56.4,t)
 a.show()
 a.position = position+Vector3(-.065,0,.68+3.2*(1.-approach))
 a.rotation.y = -.52*hear
 a.animate('idle',0.,t)
 a.helm.hide()
 a.blade.hide()
 a.torso.rotation = Vector3(-.06-.31*bend+.08*flinch+.016*sin(3*t),-.12*bend,.045*smile)
 for i in 2:
  var stride = sin(t*6.28+i*PI)*sin(PI*approach)
  a.legs[i].rotation.x += .42*stride
  a.knees[i].rotation.x -= .44*maxf(0.,-stride)
  a.arms[i].rotation.x -= .31*stride
 var reach = smoothstep(5.4,7.3,t)-smoothstep(39.,40.8,t)
 var sweep = smoothstep(36.5,37.4,t)-smoothstep(39.,40.,t)
 if reach>0.:
  var p = Vector3(.37,1.1,.35).lerp(Vector3(.36*cos(PI*turn),1.12+.36*sin(PI*turn),.23),sweep)
  var q = a.blade.global_position.lerp(to_global(p),reach)
  art._arm(a.arms[0],a.elbows[0],q,X-U+Z)
 leaf.rotation.z = PI*turn
 var hero = art.heads[0][0]
 hero.position = to_local(a.helm.global_position)+U*.139-Z*(.035+.065*bend)
 hero.rotation = Vector3(.11+.55*bend+.23*flinch+.024*sin(2*t),PI-.23*bend-1.06*hear+.045*sin(t),-.095*smile-.14*flinch)
 memory.visible = t>=39.5 and t<45.9
 var cap = art.heads[1][0]
 cap.rotation = Vector3(.24-.21*smoothstep(40.3,43.,t)+.027*sin(4*t),-.21+.11*sin(t),.055)
 for i in 2:
  var voice = 0.
  for line in SUBS:
   if line[0]<=t and t<line[1] and line[2].begins_with('ISTRA' if i else 'YOU'):
    voice = 15.*absf(sin(t*14.)*cos(t*6.))
  var blink = pow(maxf(0.,cos(1.71*t+i)),105.)
  var shut = smoothstep(44.6,45.1,t) if i else flinch*.86
  art.heads[i][1].set_shader_parameter('pose',Vector4(maxf(0.,1.-blink-shut),2.*sin(t),-3.+2.*smile,voice))
  art.heads[i][1].set_shader_parameter('warmth',smile if not i else 0.)
 flame.rotation.z = .13*sin(14.*t)+.09*sin(23.*t)
 fire.light_energy = (.77+.042*sin(14.*t)+.023*sin(19.*t))*(.42 if memory.visible else 1.)
 cold.light_energy = 2.6 if memory.visible else .82

func _frame(eye,aim,fov):
 lens.position = position+eye
 lens.look_at(to_global(aim),U)
 lens.fov = fov
 focus.dof_blur_far_distance = eye.distance_to(aim)+.22

func shot(g,t:float):
 if lens==null: _stage(g)
 _act(g,t)
 var face = art.heads[0][0].position
 if t<7.:
  var k = smoothstep(0.,7.,t)
  _frame(Vector3(-3.9,2.9,-2.1).lerp(Vector3(-1.46,1.47,-1.02),k),Vector3(0,1.30,1.8-k*1.49),45.-10.*k)
 elif t<16.9:
  var k = smoothstep(7.,17.,t)
  _frame(Vector3(-.38+.59*k,2.04,.16),Vector3(-.36+.57*k,1.06,.05+.035*k),36.-9.*k)
 elif t<31.6:
  var k = smoothstep(17.,31.6,t)
  _frame(face+Vector3(-.77+.57*k,.03,-.76),face-U*.045-X*.066,29.-4.*k)
 elif t<39.5:
  var k = smoothstep(32.,39.5,t)
  _frame(Vector3(.38-.2*k,2.05,.39),Vector3(.21,1.06,.04),29.+6.*k)
 elif t<45.9:
  var k = smoothstep(39.5,46.,t)
  _frame(Vector3(.49-.33*k,1.64,.36-.30*k),memory.position-U*.042,30.-5.*k)
 elif t<54.:
  var k = smoothstep(45.9,54.,t)
  _frame(face+Vector3(.29+.27*k,.013,-.73-.24*k),face-U*.052+X*.05,26.)
 else:
  var k = smoothstep(54.,58.,t)
  _frame(Vector3(1.28+2.3*k,1.58+.69*k,-.79-1.5*k),Vector3(.14+.75*k,1.34,.4),35.+10.*k)

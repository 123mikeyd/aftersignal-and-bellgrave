extends Node3D

const LENGTH = 42.0
const CODA = preload("res://choir.gd").CODA
const X = Vector3.RIGHT
const U = Vector3.UP
const Z = Vector3.BACK
const O = Vector3.ZERO
const LINEN = "d1bd99"
const GOLD = "cb9046"
const EXTRA = [
 ["I told her Pell liked the blue darn next to his feet.", "She turned the sheet round for me."],
 ["I used to know Pell's breath. A little hitch in the middle.", "There's the hitch. Now there's another."],
 ["He cut it just that size the night he took me for his son.", "Leave room underneath. I'll put the drivers there."],
 ["That third nick in the buckle catches on my nail.", "I can taste the honey under it."],
 ["Sella always led with the wrong foot.", "I did it her way. They all did it her way."],
 ["I turned the duck so she'd feel the crooked bill.", "Oda. It's Oda, love."]
]

func subs(v:int) -> Array:
 var rows=CODA[v >> 1][v % 2]
 var who=rows[0].get_slice(":",0)+": "
 return [[1.2,7.1,rows[0]],[7.8,14.7,rows[1]],[15.6,20.4,who+EXTRA[v][0]],
  [21.2,27.5,rows[2]],[28.6,35.4,rows[3]],[36.4,40.6,who+EXTRA[v][1]]]

var art
var body:Node3D
var face:Node3D
var hand:Node3D
var upper:Node3D
var lower:Node3D
var token:Node3D
var echo:Node3D
var key:OmniLight3D
var v_id = -1
var lines:Array

func _lamp(at:Vector3,tint:String,power:float):
 var bulb=OmniLight3D.new()
 art.add_child(bulb)
 bulb.position=at
 bulb.light_color=Color(tint)
 bulb.light_energy=power
 bulb.omni_range=3.5
 return bulb

func _build(v:int):
 if art: art.free()
 v_id=v
 lines=subs(v)
 global_position=Vector3(0,1500,0)
 art=preload("res://opening.gd").new()
 add_child(art)
 var id=v >> 1
 var dark=v%2==1
 var cloth=["195958","803621","242743"][id]
 # Shutters behind a cot, cart slats, or the brass founder's door.
 art._box(art,-Z*2,Vector3(12,10,.2),"101320")
 for j in range(-10,11):
  var p=X*j*.33-Z*1.43
  art._box(art,p,Vector3(.314,6,.09),["293238","362124","221a2d"][id])
  if j%3==0:
   art._box(art,p+Z*.06,Vector3(.054,6,.07),"18131b")
  elif abs(j)<6:
   art._box(art,p+X*.164-Z*.14,Vector3(.035,4,.01),"714334" if dark else "dea567")
  for h in [1.08,2.03]:
   art._oval(art,p+Z*.064+U*h,Vector3.ONE*.018,GOLD)
 for h in [1.08,2.03]:art._box(art,U*h-Z*1.38,Vector3(9,.08,.024),"4e3026")
 key=_lamp(Vector3(-.64,1.89,.81),"ffb17e" if dark else "ffdeba",1.)
 _lamp(Vector3(.46,1.86,-.37),"72baff" if dark else "ffc783",1.5)
 _lamp(Vector3(.78,1.2,1),"96bcff",.28)
 body=art._group(art,O)
 art._portrait(id!=1)
 face=art.heads[0][0]
 face.reparent(body,false)
 if id!=1:
  var count=face.get_child_count()
  for j in range(count-13,count):face.get_child(j).hide()
  if id==0:
   art._weave(art._oval(face,U*.094-Z*.048,Vector3(.158,.134,.166),LINEN))
   for j in 3:art._weave(art._oval(face,U*(.096+j*.017),Vector3(.155,.031,.165),["83735f","cec3a6","afa082"][j]))
   for j in 4:art._oval(face,Vector3(0,.201-.006*j,.068-j*.045),Vector3(.018,.048,.035),"ba2425")
  else:
   face.scale=Vector3(1.065,.99,1.)
   art._oval(face,U*.109-Z*.077,Vector3(.15,.133,.158),cloth)
   for j in 4:art._oval(face,U*(.1+j*.016),Vector3(.157,.029,.171),["aab4c8",cloth,"363859",cloth][j]).rotation.z=-.16
   art._oval(face,Vector3(.068,.087,.155),Vector3(.012,.021,.009),GOLD)
 var coat=art._rod(body,U*.36,U*1.31,.31,cloth,.225)
 coat.scale.z=.74
 art._weave(coat)
 art._weave(art._oval(body,U*1.285,Vector3(.308,.129,.17),cloth))
 for j in 5:
  var collar=art._ring(body,U*(1.302+j*.025),.19-j*.022,.031,LINEN if id==2 else cloth)
  collar.scale.z=1.04
  collar.rotation.z=.061*sin(1.3+j*.65)
 art._rod(body,-X*.225+U*1.3,-X*.31+U*.81,.089,cloth,.055)
 upper=art._rod(body,O,U,.084,cloth,.063)
 lower=art._rod(body,O,U,.068,cloth,.046)
 hand=art._group(body,O)
 art._glove(hand,true)
 token=art._group(hand,Z*.044)
 echo=art._group(body,O)
 _props(v)

func _props(v:int):
 match v:
  0:
   art._rod(token,-U*.051,U*.113,.016,"efe2bf")
   for j in 2:art._ring(token,U*(.057+j*.055),.019,.005,LINEN)
   for j in 9:art._ring(token,U*(.063+j*.0054),.019,.003,"2872ac")
   art._box(art,Vector3(-.24,1.14,-.36),Vector3(1.12,1.13,.11),"582e20")
   for s in [-1,1]:
    var post=Vector3(-.24+.55*s,1.73,-.36)
    art._rod(art,post-U*1.15,post,.044,"45251a")
    art._oval(art,post,Vector3.ONE*.052,GOLD)
   art._oval(echo,O,Vector3(.34,.178,.121),LINEN)
   for j in 8:art._rod(echo,X*(.016*j)-U*.018+Z*.12,X*(.016*j+.012)+U*.023+Z*.12,.003,"285e8f")
  1:
   art._rod(token,-U*.068,U*.124,.008,"bdc7d3")
   art._oval(token,U*.155,Vector3(.042,.062,.012),"bdc7d3")
   art.mats["bdc7d3"].roughness=.19
   art._oval(token,U*.155+Z*.006,Vector3(.036,.054,.009),"708594")
   echo.reparent(token,false)
   echo.position=U*.156+Z*.016
   for j in 8:art._oval(echo,.015*(X*sin(j*4.)+U*cos(j*4.)),Vector3(.016,.022,.001),"deffff65")
  2:
   art._rod(token,-U*.062,U*.093,.046,"72371f",.077)
   for j in 2:
    art._ring(token,U*(.092-j*.152),.076-j*.029,.006,GOLD)
    art._ring(token,X*(.078-j*.156)+U*.027,.04,.007,GOLD).rotation.x=PI/2
   for s in [-1,1]:
    art._ring(token,Vector3(.014*s,.052,.072),.012,.003,GOLD).rotation.x=PI/2
    art._rod(token,Vector3(.014*s,.04,.071),Vector3(-.023*s,-.022,.057),.003,GOLD)
   art._rod(body,-X*.31+U*.81,-X*.197+U*1.067+Z*.26,.06,"803621",.048)
   art._ring(body,-X*.197+U*1.067+Z*.26,.042,.009,GOLD)
  3:
   art._box(token,O,Vector3(.37,.061,.015),"552919")
   for s in [-1,1]:
    art._box(token,X*.061*s+Z*.012,Vector3(.009,.086,.011),GOLD)
    art._box(token,U*.04*s+Z*.012,Vector3(.122,.009,.011),GOLD)
   for j in 3:art._box(token,X*(j-1)*.023+Z*.009,Vector3(.006,.031,.003),"ffd17f" if j==2 else "160d0a").rotation.z=-.37
   for s in [-1,1]:
    var ghost=art._group(echo,X*s*.213)
    art._glove(ghost,false)
    ghost.rotation.x=-.37
    art._rod(ghost,-Z*.065,-Z*.57,.052,"392a39",.084)
  4,5:
   art._rod(token,-U*.055,U*.075,.003,GOLD)
   art._oval(token,U*.084,Vector3(.031,.018,.012),GOLD)
   art._oval(token,U*.105-X*.02,Vector3.ONE*.014,GOLD)
   art._rod(token,U*.104-X*.026,U*.098-X*.049,.006,"e7aa49",.003)
   art._oval(token,Vector3(-.023,.108,.013),Vector3.ONE*.003,"201622")
   if v==4:
    art._finger(hand,Vector3(-.05,.022,-.01),Vector3(-.057,.064,.012),.015,"956449")
    art._weave(art._box(echo,O,Vector3(.065,.57,.009),LINEN))
    for j in 7:art._rod(echo,Vector3(.009*j-.027,-.28,0),Vector3(.009*j-.029,-.31-.012*sin(j),0),.002,LINEN)
   else:
    art._glove(echo,false)
    art._rod(echo,-Z*.054,-Z*.56,.045,"272037",.084)
    for j in 17:
     var a=TAU*j/17.
     art._oval(echo,Vector3(.052*cos(a),.052*sin(a),-.09),Vector3(.006,.012,.007),GOLD).rotation.z=a

func _span(n:Node3D,a:Vector3,b:Vector3):
 n.position=(a+b)*.5
 n.quaternion=Quaternion(U,(b-a).normalized())
 n.scale.y=a.distance_to(b)

func _beat(t:float,a:float,b:float,c:float,d:float)->float:
 return smoothstep(a,b,t)-smoothstep(c,d,t)

func shot(g,t:float):
 var v:int=g.variant_id
 if v!=v_id:_build(v)
 var breath=sin(t*1.68+v)
 var recall=_beat(t,13.8,16.,19.,21.)
 var break_at=_beat(t,21.9,24.6,26.7,29.8)
 var finish=smoothstep(30.,37.,t)
 var dark=v%2==1
 var look=.31-.22*_beat(t,5.,7.,12.,14.)
 var turn=.23
 var lean=.0
 var shut=.0
 var smile=.15*recall
 var palm=Vector3(.16,1.23,.31)
 var pivot=.0
 body.position=O
 body.rotation=O
 match v:
  0:
   var startle=_beat(t,26.6,27.1,29.,32.)
   body.position.y=-.085*break_at+.068*startle-.14*finish
   body.rotation.z=.18*finish
   echo.global_position=to_global(Vector3(-.325,1.392,-.19))
   echo.rotation.z=.13-body.rotation.z
   turn-=.68*startle+.55*finish
   lean=.23*finish
   shut=.75*break_at+finish
   smile+=.56*finish
   palm+=U*(.087*recall-.11*finish)-X*.119*finish
  1:
   var wipe=sin(10*t)*_beat(t,27.8,29.,34.,35.4)
   palm+=U*(.139+.069*break_at)+X*(.025*wipe+.049-.028*break_at)
   pivot=.17+.17*wipe
   echo.scale=Vector3.ONE*(.015+.97*pow(.5+.5*sin(t*2.6),2.))
   look=.16-.17*finish
   turn=.25-.49*finish
   shut=.52*recall
   smile=-.28*finish
  2:
   var bow=_beat(t,23.,25.8,27.6,32.)
   turn=-.41+.6*recall+.34*bow
   look=.125+.34*bow-.18*finish
   shut=.9*bow
   lean=-.133*bow
   smile=.56*recall+.27*finish
   body.position.y=-.063*bow
   palm+=U*(.14*recall+.052*bow)-X*.078*bow
  3:
   var lift=smoothstep(21.,27.,t)
   echo.position=U*(1.04+.38*lift)+Z*.075
   body.position.y=.113*lift+.027*sin(t*5.)*lift
   body.rotation.z=.046*sin(5.*t)*lift
   palm=Vector3(.085,1.213+.237*lift,.225)
   turn=.36-.68*break_at-.34*lift
   look=.31-.38*lift
   shut=break_at
   smile=.26*recall-.36*lift
  4:
   var step=sin(2.42*t)*(1.-break_at)
   body.position.x=.106*step
   body.rotation.y=.26*step
   body.rotation.z=.046*step
   turn=-.23+.3*step
   look=.12+.29*break_at-.21*finish
   lean=.18*step-.15*break_at
   shut=.69*break_at+.5*finish
   smile=.52-.69*break_at+.32*finish
   palm+=U*(.104+.053*step-.102*break_at)+X*(.045-.043*step)
   echo.rotation.z=.26*step-.72*finish
   echo.position=palm+Vector3(-.038,.028,.055)-echo.basis.y*.285
  5:
   var touch=_beat(t,8.,13.,29.,36.)
   echo.position=Vector3(-.39+.215*touch,1.47+.083*touch+.014*breath,.076)
   echo.rotation=Vector3(.38,1.25,.17)
   turn=-.18-.28*touch+.25*finish
   lean=.18*touch
   look=.23-.26*touch-.16*finish
   shut=.91*break_at
   smile=.39*break_at-.25*finish
   palm+=U*(.059+.094*recall)-X*.12
 palm.y+=.004*breath
 hand.position=palm
 hand.rotation=Vector3(-.18,.05,pivot+.043*breath)
 var elbow=Vector3(.328,1.002+.45*(palm.y-1.2),.116)
 _span(upper,Vector3(.231,1.293,0),elbow)
 _span(lower,elbow,palm-Z*.048)
 var talk=0.
 for cue in lines:
  talk+=_beat(t,cue[0],cue[0]+.2,cue[1]-.29,cue[1])
 var jaw=talk*(4.7+2.35*sin(t*21.)+1.72*sin(t*13.8))
 var blink=pow(maxf(0.,cos(1.43*t+v+.37*sin(t*1.9))),115.)
 face.position=U*(1.58+.006*breath-.019*break_at)
 face.rotation=Vector3(look+.018*breath+.002*jaw,turn+.025*sin(t*2.),lean+.031*sin(t*.84))
 var skin=art.heads[0][1]
 skin.set_shader_parameter("pose",Vector4(clampf(.86+.12*finish-shut-blink,0,1),turn*9.+1.25*sin(t*2.3),3.*recall-3.*break_at+jaw*.16,jaw))
 skin.set_shader_parameter("warmth",smile)
 key.light_energy=(.91 if dark else 1.42)+.047*sin(t*7.2)+finish*(-.42 if dark else .26)
 _frame(g.camera,t,v)

# The film controller resets the lens on exit. Keep the foreground out of wide-angle distortion.
func _frame(camera:Camera3D,t:float,v:int):
 camera.fov=29.
 var head=face.global_position
 var item=token.global_position+U*[.076,.138,.024,0.,.085,.085][v]
 var target=head-U*.115
 var height=.79-.019*t
 var side:float=[-.27,-.21,-.44,.26,-.18,-.36][v]
 var rise=.05
 if t>=7.4 and t<14.9:
  height=.48-.009*(t-7.4)
  target=head+Z*.063-U*.008
  side=-side+.018*(t-7.4)
 elif t>=14.9 and t<20.9:
  height=(.173 if v>=4 else .244)-.007*(t-14.9)
  target=item
  rise=.19
  side*=.55
 elif t>=20.9 and t<28.1:
  height=.68-.035*(t-20.9)
  target=head+Z*.05-U*.078
  side=-.52+.04*(t-20.9)
 elif t>=28.1:
  var settle=smoothstep(28.1,42.,t)
  height=lerpf(.61,[.79,.41,.47,.55,.91,.393][v],settle)
  target=head+Z*.06-U*lerpf(.077,[.117,.024,.032,.066,.145,.0][v],settle)
  side*=1.-.91*settle
  rise=.12 if v==0 else -.033
 camera.global_position=target+Vector3(side,rise,1).normalized()*(height*.5/tan(deg_to_rad(camera.fov*.5))+.086)
 camera.look_at(target,U)

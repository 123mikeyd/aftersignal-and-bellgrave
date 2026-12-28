extends RefCounted

const TITLE = preload("res://title.ttf")
const BODY = preload("res://body.ttf")
const GOLD = Color("edbf78")
const BONE = Color("fff0d8")
const ALERT = Color("ff8768")
const OPEN = Color("86e1ca")
const TIPS = {
 "cut": "Roll past the blade",
 "rush": "Roll sideways",
 "slam": "Roll through impact",
 "bolt": "Dodge the fan at range",
 "burial": "Keep moving off the marks"
}

func _text(c:Control, x:float, y:int, width:int, text:String, color:Color, size:int, font:Font=BODY):
 while size>18 and font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
  size-=1
 c.draw_string(font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_CENTER,width,size,color)

# war.enemy slows the pose clock only for the remaining duration of ice.
func _seconds(e):
 var chilled=minf(maxf(0,e.get('ice',0)),e.timer/0.63)
 return maxf(0,e.timer+0.37*chilled)

func _cue(w):
 if w.foes.is_empty() or w.foes.back().hp<=0:return ["Clear", "E to restart", GOLD, 0.0]
 var e=w.foes.back()
 var left=_seconds(e)
 var danger=INF
 for mark in w.marks:
  if w.at.distance_to(mark.at)<mark.radius:danger=minf(danger,mark.life)
 if danger<INF and (e.pose!="wind" or e.move in ["bolt","burial"] or danger<=left):
  return ["Rupture   %.2f s"%danger,"Leave the marked ground",ALERT,1.0]
 if e.pose=="wind":
  var launch=e.move in ["bolt","burial"]
  var tip=TIPS.get(e.move,"Watch the weapon")
  if not launch and left<=0.20 and not w.blocking:
   tip="Face foe  ·  tap L to parry"
  return ["%s%s   %.2f s"%[e.move," cast" if launch else "",left],tip,ALERT if left<0.29 else GOLD,e.p]
 if not w.shots.is_empty():return ["Bolts in flight","Dodge across the fan",ALERT,1.0]
 if not w.marks.is_empty():return ["Marked ground","Stay outside the circles",GOLD,0.0]
 if e.pose in ["strike","hurt"]:
  return ["%s   %.2f s"%["Stagger" if e.pose=="hurt" else "Recovery",left],"Counter if in reach",OPEN,1.0-e.p]
 if e.pose=="run":return ["Closing  /  "+e.move,TIPS.get(e.move,"Watch the weapon"),BONE,0.0]
 return ["Ready","Q   Lock on     ·     Space   Roll",BONE,0.0]

func panel(c:Control,g):
 if g.practice<0:return
 # Reserve the upper centre between vitals and currency, above the wind label.
 var x=maxf(640,roundf(c.size.x*0.5)-370)
 var box=Rect2(x,18,740,144)
 c.draw_rect(box,Color("100e15f5"))
 c.draw_rect(box,Color("886849"),false,1)
 var t=int(g.drill_time*10)
 _text(c,x+12,51,154,"Drill %02d / 28"%(g.practice+1),GOLD,21,TITLE)
 _text(c,x+170,51,402,g.practice_name,BONE,26,TITLE)
 _text(c,x+576,51,150,"Round %d"%g.drill_round,GOLD,21,TITLE)
 _text(c,x+12,87,130,"%02d:%02d.%d"%[int(t/600),int(t/10)%60,t%10],BONE,29)
 _text(c,x+143,87,183,"%.0f damage"%g.drill_damage,BONE,26)
 _text(c,x+326,87,164,"%d hits taken"%g.drill_hits,OPEN if g.drill_hits==0 else BONE,26)
 _text(c,x+490,87,238,"E   Restart    ·    Esc   Leave",GOLD,24)
 var cue=_cue(g.w)
 c.draw_rect(Rect2(x+1,99,738,62),Color(cue[2],0.08))
 _text(c,x+14,135,310,cue[0],cue[2],27,TITLE)
 _text(c,x+330,135,396,cue[1],BONE,29)
 c.draw_rect(Rect2(x+16,148,708,5),Color("493f3b"))
 if cue[3]>0:c.draw_rect(Rect2(x+16,148,708*cue[3],5),cue[2])

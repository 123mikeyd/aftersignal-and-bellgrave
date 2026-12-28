extends 'res://whole.gd'
# Headless dispatch audit, not a screening. No saves in default mode.
# Optional -- --trace runs whole.gd (use isolated QA user data); films are skipped.
var measured={}
var trace_seconds=0.0
var starts=0

func _initialize():
 if '--trace' in OS.get_cmdline_user_args():
  node_added.connect(observe)
  super._initialize()
 else:call_deferred('audit')

func observe(n):
 if m==null or n!=m.movie:return
 # film_start adds the director before assigning runtime. Query that same director.
 var v=m.w.zone
 if m.mode=='winterking':v=int(m.w.city.current/8)
 var seconds=n.duration(v) if m.mode in ['duel','winterking'] else n.LENGTH
 trace_seconds+=seconds
 starts+=1
 print('TRACE ',starts,' ',m.mode,' ',seconds,'s cumulative ',trace_seconds,'s')

func sample(id,v=-1):
 m.runtime=-1.0
 m.dialogue(id,'',[''])
 if m.movie==null or m.runtime<=0 or not is_finite(m.runtime) or (v>=0 and m.variant_id!=v):
  failed=true
  printerr('FAIL dispatch ',id,' expected ',v,' got ',m.variant_id,' runtime ',m.runtime)
  return 0.0
 var director=m.movie
 var seconds=director.duration(v) if id in ['duel','winterking'] else director.LENGTH
 if seconds!=m.runtime or m.subtitles.is_empty():
  failed=true
  printerr('FAIL timing or captions ',id,' ',v)
 measured[id]=true
 print(id,'[',v,'] ',director.get_script().resource_path,' ',m.runtime,'s')
 # Ritual attaches its lights on the first shot, which this dispatch-only probe omits.
 if id=='ritual':
  for light in [director.lamp,director.rim]:
   if light.get_parent()==null:director.add_child(light)
 m.film_stop()
 return m.runtime

func choices(id,key,counts):
 # Test every outcome, but return just one slot; reject divergent lengths.
 var duration=-1.0
 for i in counts.size():
  var state=w.get(key)
  state.fill(1)
  for j in counts[i]:state[j]=0
  var seconds=sample(id,i)
  if duration>=0 and duration!=seconds:failed=true;printerr('Split timing required: ',id)
  duration=seconds
 return duration

func bosses(id,region):
 var total=0.0
 for room in region.BOSSES:
  region.current=room
  total+=sample(id,int(room/6))
 return total

func report(label,seconds):
 print(label,': ',seconds,'s (%d:%04.1f)'%[int(seconds/60),fmod(seconds,60)])

func audit():
 m=load('res://main.tscn').instantiate()
 m.testing=true
 root.add_child(m)
 m.muted=true
 m.practice=0 # suppress all slot writes
 w=m.w
 w.exile=preload('res://exile.gd').new(w)
 w.fort=preload('res://fortress.gd').new(w)
 w.tide=preload('res://tide.gd').new(w)
 w.city=preload('res://winter.gd').new()
 w.hollow=preload('res://underworld.gd').new(w)
 var company=sample('intro')
 for i in m.Company.TITLES.size():
  w.march_id=i
  company+=sample('march',i)
 company+=sample('triumph')+sample('night')
 var capital=sample('awakening')+bosses('cityking',w.exile)
 for i in m.Survivors.EXIT.size()-1:
  w.road.ransom=i
  var dawn=sample('dawn',i)
  if i==0:capital+=dawn
 var castle=sample('writ')+bosses('creditor',w.fort)+choices('settlement','deeds',[0,2,3])
 var sea=sample('pearldoor')+bosses('seaking',w.tide)+choices('pearlend','seals',[0,2,4])
 var duel=[]
 for i in m.Story.BOSSES.size():
  w.zone=i
  duel.append(sample('duel',i))
 var roads=duel[0]+duel[1]+duel[2]+sample('laststand',0)
 var common=company+capital+castle+sea+roads
 report('Company through betrayal',company)
 report('Capital',capital)
 report('Fortress',castle)
 report('Undertow',sea)
 report('Three road duels and phase two',roads)
 for ending in [1,2,3]:
  w.ending=ending
  var base=common+sample('end',ending)
  var label='ABC'[ending-1]
  # C needs Pell (before the mine arena) and Istra spared. B needs only six books.
  if ending!=3:
   report(label+' direct',base)
   report(label+' + Worm',base+duel[4])
  report(label+' + Istra',base+duel[3])
  report(label+' + both',base+duel[3]+duel[4])
 var winter=sample('voyage')
 for i in 4:
  w.city.current=i*8+7
  winter+=sample('winterking',i)
 w.laws=[1,1,1,1]
 report('Optional North',winter+choices('winterend','laws',[0,2,3]))
 var rituals=0.0
 for i in preload('res://frontier.gd').ALTARS.size():
  w.trial=i
  rituals+=sample('ritual',i)
 report('Optional trials once each',rituals)
 var witnesses=0.0
 for i in w.threads.size():
  m.speaker_id=i
  w.pacts.fill(0)
  var mercy=sample('witness',2*i)
  w.pacts.fill(1)
  if sample('witness',2*i+1)!=mercy:failed=true
  witnesses+=mercy
 report('Optional companion finales',witnesses)
 var mirror=sample('mirror',0)
 for i in 3:
  w.hollow.outcome=i
  report('Postcredits outcome '+str(i),mirror+sample('lastfilm',i))
 for table in [m.Films,m.MemoryFilms,m.CastleFilms,m.SeaFilms,['laststand','witness','ritual']]:
  for id in table:
   if not measured.has(id):failed=true;printerr('Unclassified film: ',id)
 m.free()
 await process_frame
 print('FAIL duration' if failed else 'PASS duration dispatch: '+str(measured.size())+' modes')
 quit(int(failed))

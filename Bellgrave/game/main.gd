extends Node3D
const Feast=preload("res://feast.gd")
const Lanes=preload("res://lanes.gd")
class Landmark extends Node3D:
 var kind=11
var blood
var party=[]
var companion
var being
var contact=0
var furious=false
var guest=-1
var last_ally=Vector3.ZERO
var blood_on=true
const Revolt=preload("res://revolt.gd")
const Choir=preload("res://choir.gd")
var story_selection=0
var arts
var statement=0
var speaker_id=0
var pact_index=0
var witness_music
func testimony():
 speaker_id=w.active_thread
 pact_index=w.chapter()
 statement=w.quest_step
 var arc=Choir.ARC[pact_index]
 var script_lines=[]
 if statement==0:
  script_lines=Choir.recall(w,speaker_id,pact_index)+arc.start
  script_lines.append("Seek the altar at "+w.DESTS[pact_index]+". Follow the blue compass mark.")
 elif statement==1:script_lines=arc.found.duplicate()
 else:
  script_lines=arc.result[w.pacts[pact_index]].duplicate()
  if w.threads[speaker_id]==3:script_lines.append_array(Choir.CODA[speaker_id][0 if w.mercies(speaker_id)>=3 else 1])
 dialogue("testimony",arc.title,Choir.testimony_lines(w,speaker_id,pact_index,script_lines))
func dismiss_statement():
 if statement==0:w.start_hunt()
 elif statement==1:change("pact");return
 else:
  w.settle()
  notify("A vow answered    /    N   Journal")
 change("play")
 frontier.route_story()
 save_game()
 if statement==2 and w.threads[speaker_id]==4:
  dialogue('witness','',[''])
const Films={"intro":preload("res://opening.gd"),"night":preload("res://sacrifice.gd"),"duel":preload("res://challenge.gd"),"end":preload("res://requiem.gd"),"voyage":preload("res://winterfilm.gd"),"winterking":preload("res://winterkings.gd"),"winterend":preload("res://aftermath.gd"),"mirror":preload("res://mirrorfilm.gd"),"lastfilm":preload("res://afterfilm.gd")}
const Book=preload("res://orderbook.gd")
const Rite=preload("res://ritual.gd")
var vigil=preload("res://vigilscore.gd").new()
var insignia_ui=preload("res://orderui.gd").new()
var booklet=preload("res://booklet.gd").new()
var guide_page=0
var pad=preload('res://pad.gd').new()
var pad_id=0
var record_page=0
var history=preload('res://chronicle.gd').new()
var hidden_loot={}
var order_selection=0
var talent_selection=0
var clothing
var signs
var dressed=-1
var mirrors
var ruins
var surf
var walls
const FortBook=preload('res://fortbook.gd')
func abbey_road():
 if w.keep.get('passed',false) or 2 in w.camps:
  w.travel(1,0)
  change('play')
  build()
 else:
  w.siege()
  build()
  dialogue('writ','',[''])
 save_game()
var court_art
var god_model
var stage_seen=-1
var battle_time=0.0
var battle_playing=false
var finale=preload('res://finalscore.gd').new()
func battle_music(dt):
 var active=mode=='play' and not w.dead and w.bell_stage()>0 and not muted and movie==null and not closing
 if not active:
  if battle_playing:
   finale.stop()
   music.set_process(true)
   battle_playing=false
  return
 if not battle_playing:
  music.set_process(false)
  finale.start('finalwar',0)
  battle_playing=true
 battle_time+=dt
 finale.cue(battle_time)
const SeaFilms={'pearldoor':preload('res://pearldoor.gd'),'seaking':preload('res://seakings.gd'),'pearlend':preload('res://pearlend.gd')}
var sea_music=preload('res://pearlscore.gd').new()
const CastleFilms={'writ':'res://writ.gd','creditor':'res://creditors.gd','settlement':'res://settlementfilm.gd'}
var debt_music
func final_tide():
 var count=w.seals.count(0)
 return 0 if count<2 else (1 if count<4 else 2)
const TideBook=preload('res://tidebook.gd')
func flood():
 w.submerge()
 build()
 save_game()
 dialogue('pearldoor','',[''])
const ExileBook=preload('res://exilebook.gd')
var after_score=preload("res://after_score.gd").new()
const Alloy=preload("res://alloy.gd")
var forge=preload("res://forge.gd").new()
var magic
var active_rune=-2
var artisan_return="play"
var regular_score=preload("res://score.gd").new()
var frost_score=preload("res://wintermusic.gd").new()
var variant_id=0
func open_smith():
 artisan_return=mode
 if not w.met_smith:
  w.met_smith=true
  dialogue("smith_voice","Ysabel",Alloy.INTRO)
  save_game()
 else:change("artisan")
func transact(i):
 if i==6:change(artisan_return);return
 if i==5:change("craftbook");return
 if not w.craft(i):
  notify("Already applied or missing materials")
  return
 music.play("level")
 save_game()
 if i==0:
  var script_lines=[Alloy.TEMPER[w.weapon][w.temper[w.weapon]-1]]
  if w.temper.count(5)==8:script_lines.append_array(Alloy.CODA)
  dialogue("smith_voice",BLADES[w.weapon]+"   +"+str(w.temper[w.weapon]),script_lines)
 else:notify("Bound to "+w.INLAYS[i-1])
var movie
var score=regular_score
var suspended=false
var runtime=0.0
var playhead=0.0
var caption=""
var subtitles=[]
var cast_state=[]
var restoring=false
var rebel_scene
var captain
const Company=preload('res://companybook.gd')
const Survivors=preload('res://survivors.gd')
var cityscore=preload('res://cityscore.gd').new()
const MemoryFilms={'march':preload('res://march.gd'),'triumph':preload('res://victoryfilm.gd'),'awakening':preload('res://awakening.gd'),'cityking':preload('res://citykings.gd'),'dawn':preload('res://dawn.gd')}
var drums=preload('res://wardrums.gd').new()
var court=0
var continuation=""
func film_start():
 playhead=0
 suspended=false
 caption=""
 cast_state.clear()
 for n in [avatar,echo,being,companion,captain]+actors+party:
  if is_instance_valid(n):cast_state.append([n,n.transform,n.visible])
 if mode=='laststand':
  battle_music(0)
  movie=preload('res://laststand.gd').new()
 elif mode in SeaFilms:movie=SeaFilms[mode].new()
 elif mode in CastleFilms:movie=load(CastleFilms[mode]).new()
 elif mode=='witness':movie=load('res://witnessfilm.gd').new()
 else:movie=MemoryFilms[mode].new() if mode in MemoryFilms else (Rite.new() if mode=="ritual" else Films[mode].new())
 scene.add_child(movie)
 score=frost_score if mode in ["voyage","winterking","winterend"] else regular_score
 if mode in ["mirror","lastfilm"]:score=after_score
 variant_id=w.ending if mode=="end" else w.zone
 if mode=='laststand':score=finale;variant_id=0
 if mode=='witness':
  if witness_music==null:
   witness_music=load('res://witnessmusic.gd').new()
   add_child(witness_music)
  score=witness_music
  variant_id=speaker_id*2+int(w.mercies(speaker_id)<3)
 if mode in CastleFilms:
  if mode=='settlement':
   for enemy in actors:enemy.hide()
  if debt_music==null:
   debt_music=load('res://debtscore.gd').new()
   add_child(debt_music)
  score=debt_music
  variant_id=int(w.fort.current/6) if mode=='creditor' else 0
  if mode=='settlement':variant_id=clampi(w.deeds.count(0)-1,0,2)
 if mode=="ritual":variant_id=w.trial;score=vigil
 if mode in SeaFilms:
  score=sea_music
  variant_id=final_tide() if mode=='pearlend' else (int(w.tide.current/6) if mode=='seaking' else 0)
 if mode in MemoryFilms:
  variant_id=maxi(0,w.march_id)
  score=drums
  if mode in ['awakening','cityking','dawn']:
   score=cityscore
   variant_id=int(w.exile.current/6) if mode=='cityking' else w.road.get('ransom',0)
  if mode=='triumph' and is_instance_valid(echo):echo.visible=false
 if mode=="mirror":variant_id=clampi(w.ending,1,3)
 if mode=="lastfilm":variant_id=w.hollow.outcome
 if mode=="winterking":variant_id=int(w.city.current/8)
 if mode=="winterend":variant_id=0 if w.laws.count(0)<2 else (1 if w.laws.count(0)<3 else 2)
 runtime=movie.duration(variant_id) if mode in ["duel","winterking"] else movie.LENGTH
 if mode=="duel":subtitles=movie.subs(w.zone)
 elif mode=='settlement':subtitles=movie.personalized(w,variant_id)
 elif mode in ['seaking','pearlend','creditor','witness']:subtitles=movie.subs(variant_id)
 elif mode in ["winterking","winterend","mirror","lastfilm","ritual","march","cityking","dawn"]:subtitles=movie.subs(variant_id)
 elif mode=="end":subtitles=movie.consequences(w)
 else:subtitles=movie.SUBS
 music.mute(true)
 if not muted:score.start(mode,variant_id)
 if companion!=null:companion.visible=false
 if mode in ["duel","winterking","mirror"]:
  for a in actors:a.visible=a==actors.back()
 if mode=="night" and being!=null:being.visible=true
func film_stop():
 if movie==null:return
 score.stop()
 music.mute(muted)
 if is_instance_valid(movie):
  movie.visible=false
  movie.queue_free()
 movie=null
 camera.fov=65
 camera.near=0.08
 camera.h_offset=0
 camera.v_offset=0
 camera.attributes=null
 camera.environment=null
 for record in cast_state:
  if is_instance_valid(record[0]):
   record[0].transform=record[1]
   record[0].visible=record[2]
 cast_state.clear()
 caption=""
 suspended=false
func film_end():
 var old=mode
 film_stop()
 if old=='pearldoor':dialogue('read','The Undertow',TideBook.INTRO)
 elif old=='witness':
  change('play')
  sync(0.016)
 elif old=='writ':dialogue('read','The fortress of debts',FortBook.arrival(w))
 elif old=='settlement':
  w.keep.erase('closing')
  w.keep.passed=true
  abbey_road()
  dialogue('read','Beyond the gate',FortBook.OUTRO)
 elif old=='laststand':
  w.inv=maxf(1.0,w.inv)
  change('play')
 elif old in ['seaking','creditor']:
  w.inv=maxf(0.7,w.inv)
  music.scene(1,true)
  change('play')
 elif old=='pearlend':
  w.tides.erase('closing')
  w.tides.escaped=true
  w.travel(2,0)
  build()
  save_game()
  dialogue('read','The last shore',TideBook.EPILOGUE[final_tide()]+TideBook.OUTRO)
 elif old=="night":
  w.begin_exile()
  change("play")
  build()
  save_game()
  dialogue('awakening','The city without bells',[''])
 elif old=='awakening':dialogue('read','The city without bells',ExileBook.INTRO)
 elif old=='dawn':
  w.travel(0,0)
  build()
  save_game()
  dialogue('read','The road out',ExileBook.OUTRO)
 elif old=='intro' and w.procession:continue_column()
 elif old=='march':dialogue('orders',Company.TITLES[w.march_id],Company.BEFORE[w.march_id])
 elif old=='triumph':dialogue('night','The fourth winter',Feast.NIGHT+Story.INTRO)
 elif old=="end":change("credits")
 elif old=="lastfilm":dialogue("farewell","The Hollow Crown",mirrors.Tale.FINAL[w.hollow.outcome])
 elif old=="voyage":dialogue("read","The Long Winter",cityview.BOOK.INTRO)
 elif old=="winterend":dialogue("read","The Last Law",cityview.last_law(w))
 else:
  if old=="intro":save_game()
  if old in ["duel","winterking"]:w.inv=maxf(0.6,w.inv)
  change("play")
func film_tick(dt):
 if not suspended:playhead+=minf(dt,0.12)
 if playhead>=runtime:
  film_end()
  return
 if not muted and not suspended:score.cue(playhead)
 movie.shot(self,playhead)
 caption=""
 for cue in subtitles:
  if playhead>=cue[0] and playhead<cue[1]:caption=cue[2];break
func begin_revolt():
 if not w.enlist():return
 build()
 var id=w.raid.id
 var text=Array(Revolt.BEFORE[id]).duplicate()
 if id>0:text.push_front(Revolt.FALLOUT[id-1][w.decisions.back()])
 dialogue("orders",Revolt.TITLES[id],text)
 save_game()
func decide(i):
 var chapter=w.raid.id
 w.resolve(i)
 build()
 var text=Array(Revolt.AFTER[chapter]).duplicate()
 text.append(Revolt.FALLOUT[chapter][i])
 if chapter==7:
  text.append_array(Revolt.EPILOGUES[w.rout])
  text.append("Three witnesses are waiting. Ride through the eastern arch and press N in the Dominion to find them.")
 dialogue("report",Revolt.TITLES[chapter],text)
 save_game()
func raise_banner():
 if w.zone==0 and w.decisions.size()<8 and find_prop(19)==Vector3.ZERO:marker(19,Vector3(6,0,-101),1)
const Frontier=preload("res://frontier.gd")
var frontier
var cityview
func lifted(p):
 if w.fort_active:return p+Vector3.UP*w.fort.elevate(p)
 if w.under:return p+Vector3.UP*w.hollow.height(p)
 if w.north:return p+Vector3.UP*w.city.elevation(p)
 return frontier.floor_at(p) if w.over and frontier!=null else p
const War=preload("res://war.gd")
const Story=preload("res://story.gd")
const Worlds=[preload("res://field.gd"),preload("res://abbey.gd"),preload("res://throne.gd"),preload("res://keep.gd"),preload("res://crypt.gd")]
const Drama=preload("res://drama.gd")
const BLADES=["Gravedigger","Tithe axe","Istra’s flamberge","Oathsteel","Gallows halberd","Iron penance","Widow’s hook","The Last Word"]
const Relics=preload("res://relics.gd")
var ambient
var door
func vault_prop(k,p):
 var obj=preload("res://cryptmarks.gd").new()
 obj.kind=k
 scene.add_child(obj)
 obj.position=p
 return obj
func vault_setup():
 var m=w.maze
 hidden_loot.clear()
 var hidden=m.secrets()
 for j in hidden.size():
  if w.vault*3+j in w.caches:continue
  var chest=preload('res://props.gd').new()
  chest.kind=2
  scene.add_child(chest)
  chest.position=hidden[j]
  hidden_loot[j]=chest
 vault_prop(1,Vector3(-2.65,0,2.65))
 if not m.open:
  door=vault_prop(3,m.pos(m.gate))
  vault_prop(2,m.pos(m.key)).name="VaultKey"
 if w.vault in w.slain:vault_prize()
 if w.lost>0 and w.lost_zone==-10-w.vault:prop(5,w.grave.x,w.grave.z)
func vault_prize():
 var p=w.maze.pos(w.maze.sanctum)
 vault_prop(1,p+Vector3.FORWARD*8)
 if w.vault not in w.relics:vault_prop(4,p).name="Prize"
func vault_hint():
 var m=w.maze
 if w.lost>0 and w.lost_zone==-10-w.vault and w.at.distance_to(w.grave)<3:return "Reclaim ash"
 if w.at.distance_to(Vector3(-2.65,0,2.65))<3.9 or (w.vault in w.slain and w.at.distance_to(m.pos(m.sanctum)+Vector3.FORWARD*8)<3.4):return "Climb to town"
 if not m.open and w.at.distance_to(m.pos(m.key))<3.3:return "Take the ward key"
 if w.vault in w.slain and w.vault not in w.relics and w.at.distance_to(m.pos(m.sanctum))<3.4:return "Claim the relic"
 for j in hidden_loot:
  if hidden_loot[j].position.distance_to(w.at)<3:return 'Open the hidden cache'
 return ""
func vault_use():
 match vault_hint():
  'Open the hidden cache':
   for j in hidden_loot.keys():
    if hidden_loot[j].position.distance_to(w.at)>=3 or not w.open_cache(j):continue
    hidden_loot[j].queue_free()
    hidden_loot.erase(j)
    music.play('open')
    notify(['Smith’s hoard   /   6 iron, 4 bone','Inlayer’s hoard   /   3 glass, 2 salt','Pilgrim’s hoard   /   210 ash and a flask refill'][j])
    break
  "Reclaim ash":
   if w.recover():
    for n in props:n.queue_free()
    props.clear()
  "Climb to town":w.roam(w.posted);build()
  "Take the ward key":
   w.keys.append(w.vault)
   w.maze.open=true
   door.queue_free()
   scene.get_node("VaultKey").queue_free()
   music.play("open")
   notify("The northern ward falls")
  "Claim the relic":
   w.collect_relic()
   avatar.equip(w.weapon)
   scene.get_node("Prize").queue_free()
   dialogue("read",Relics.TITLES[w.vault],[Relics.TALES[w.vault],"Equipped: "+BLADES[w.weapon]+".   +325 ash.   Press C to cycle relics."])
  _:return
 save_game()
const PLATE=["Company iron","Salt knight","Royal mail"]
var ink=preload("res://etch.gd").new()
var echo
var warning_rings=[]
var chapter_line=""
var return_mode="play"
const FILE="user://last_company.sav"
var w=War.new()
var mode="title"
var testing=false
var music=preload("res://audio.gd").new()
var hud=preload("res://hud.gd").new()
var scene:Node3D
var avatar
var camera=Camera3D.new()
var fx
var actors=[]
var props=[]
var orbs=[]
var yaw=0.0
var pitch=0.265
var clock=0.0
var shake=0.0
var hurt=0.0
var toast=""
var life=0.0
var banner=0.0
var trial_keys=false
var space_age=-1.0
var buffer=""
var ttl=0.0
var lines=[]
var page=0
var header=""
var menu=0
var muted=false
var quality=1
var mouse=0.0026
var show_fps=false
var saved=false
var foot=0.0
var closing=false
var save_path=FILE
var slots=preload('res://files.gd').new()
var folios=preload('res://folios.gd').new()
var bestiary=preload('res://bestiary.gd').new()
var drill=preload('res://drill.gd').new()
var trainer=preload('res://training.gd').new()
var slot_id=0
var slot_index=0
var slot_list=[]
var beast_index=0
var practice=-1
var practice_name=''
var drill_time=0.0
var drill_damage=0.0
var drill_hits=0
var drill_round=0
var pilgrim
func rehearse():trainer.rehearse(self)
func open_slots():
 slot_list=slots.list_slots()
 slot_index=slot_id
 change('folios')
var previous="pause"
var help=true
var confirm=false
var benchmark=false
var walk_time=0.0
var menu_time=0.0
var selected=0
func _ready():
 get_tree().auto_accept_quit=false
 var reel="--reel" in OS.get_cmdline_user_args()
 var sailing="--voyage" in OS.get_cmdline_user_args()
 var writ_preview='--writ' in OS.get_cmdline_user_args()
 benchmark=writ_preview or "--tour" in OS.get_cmdline_user_args() or '--pearl' in OS.get_cmdline_user_args() or reel or sailing
 slots.testing=testing or benchmark
 save_path=slots.path(slot_id)
 saved=not slots.testing and not slots.read_slot(slot_id).is_empty()
 add_child(music)
 add_child(regular_score)
 add_child(frost_score)
 add_child(after_score)
 add_child(vigil)
 add_child(drums)
 add_child(cityscore)
 add_child(sea_music)
 add_child(finale)
 add_child(camera)
 camera.add_child(ink)
 camera.fov=65
 camera.near=0.08
 camera.far=700
 var layer=CanvasLayer.new()
 add_child(layer)
 hud.g=self
 layer.add_child(hud)
 hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 w.fresh()
 build()
 change("title")
 if writ_preview:
  abbey_road()
  while mode=='writ':await get_tree().process_frame
  print('WRIT SCREENING COMPLETE ',mode)
  shutdown()
 elif benchmark and '--pearl' in OS.get_cmdline_user_args():
  flood()
  while mode=='pearldoor':await get_tree().process_frame
  print('PEARL SCREENING COMPLETE')
  shutdown()
 elif sailing:
  w.sail()
  build()
  dialogue("voyage","",[""])
  while mode=="voyage":await get_tree().process_frame
  print("VOYAGE CAPTURED")
  shutdown()
 elif reel:screening()
 elif benchmark:tour()
func screening():
 new_game()
 while mode=="intro":await get_tree().process_frame
 w.at=Vector3(1,0,-8.4)
 dialogue('triumph','The last victory',[''])
 while mode=='triumph':await get_tree().process_frame
 while mode=="night":await get_tree().process_frame
 print("SCREENING COMPLETE")
 shutdown()
func tour():
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 var ultra="--uhd" in OS.get_cmdline_user_args()
 DisplayServer.window_set_size(Vector2i(3840,2160) if ultra else Vector2i(1920,1080))
 if ultra:quality=2;graphics()
 for i in 40:await get_tree().process_frame
 await snap("title")
 new_game()
 for i in 3:
  playhead=[4,18,31][i]
  for j in 4:await get_tree().process_frame
  await snap("intro"+str(i))
 press(KEY_ESCAPE)
 change("play")
 for i in 20:await get_tree().process_frame
 await snap("hearth")
 change("gear")
 await get_tree().process_frame
 await snap("gear")
 change("play")
 w.at=Vector3(1.0,0,-8.4)
 dialogue('night','The fourth winter',Feast.NIGHT+Story.INTRO)
 for i in 7:
  playhead=4+9*i
  for j in 5:await get_tree().process_frame
  await snap("betrayal"+str(i))
 await snap("night")
 press(KEY_ESCAPE)
 playhead=30
 await snap('awakening')
 press(KEY_ESCAPE)
 press(KEY_ESCAPE)
 await snap('capital')
 for frame in 40:await get_tree().process_frame
 var capital_frames=[]
 for frame in 360:
  var start_time=Time.get_ticks_usec()
  yaw+=TAU/360
  await RenderingServer.frame_post_draw
  capital_frames.append(Time.get_ticks_usec()-start_time)
 capital_frames.sort()
 print('CAPITAL panorama fps ',360000000.0/capital_frames.reduce(func(a,b):return a+b),' p95 ms ',capital_frames[341]/1000.0,' worst ',capital_frames.back()/1000.0)
 w.siege()
 build()
 change('play')
 for frame in 40:await get_tree().process_frame
 await snap('fortTour')
 var castle_frames=[]
 for frame in 360:
  var started=Time.get_ticks_usec()
  yaw+=TAU/360
  await RenderingServer.frame_post_draw
  castle_frames.append(Time.get_ticks_usec()-started)
 castle_frames.sort()
 print('FORT panorama fps ',360000000.0/castle_frames.reduce(func(a,b):return a+b),' p95 ms ',castle_frames[341]/1000.0,' worst ',castle_frames.back()/1000.0)
 var sea_load=Time.get_ticks_usec()
 flood()
 press(KEY_ESCAPE)
 press(KEY_ESCAPE)
 await RenderingServer.frame_post_draw
 print('SEA entry ms ',(Time.get_ticks_usec()-sea_load)/1000.0)
 w.tide.water=1.85
 for j in 40:await get_tree().process_frame
 await snap('flood')
 var sea_frames=[]
 for frame in 360:
  var start_time=Time.get_ticks_usec()
  yaw+=TAU/360
  await RenderingServer.frame_post_draw
  sea_frames.append(Time.get_ticks_usec()-start_time)
 sea_frames.sort()
 print('SEA high water fps ',360000000.0/sea_frames.reduce(func(a,b):return a+b),' p95 ms ',sea_frames[341]/1000.0,' worst ',sea_frames.back()/1000.0)
 w.travel(0,0)
 build()
 w.pledge(0)
 for z in 5:
  w.travel(z,0)
  build()
  for i in 32:await get_tree().process_frame
  await snap("zone"+str(z))
  change("map")
  await get_tree().process_frame
  await snap("map"+str(z))
  change("play")
  banner=0
  w.at=Vector3(0,0,-91)
  w.ally=w.at+Vector3.RIGHT*2
  w.focus=w.foes.back()
  w.arena=true
  for i in 38:await get_tree().process_frame
  await snap("boss"+str(z))
  if z>=0:
   dialogue("duel",Story.BOSSES[z],Drama.CHALLENGE)
   playhead=runtime*0.54
   for j in 15:await get_tree().process_frame
   await snap("duel"+str(z))
   change("play")
  w.fury=100
  var times=[]
  for i in 360:
   var t=Time.get_ticks_usec()
   w.tick(1.0/60,Vector3.FORWARD if i<20 else Vector3.ZERO,Vector3.FORWARD,"rage" if i==0 else "light",false,false)
   consume()
   await RenderingServer.frame_post_draw
   times.append(Time.get_ticks_usec()-t)
  times.sort()
  print("RENDER ",z," ",get_viewport().get_texture().get_image().get_size()," fps ",360000000.0/times.reduce(func(a,b):return a+b)," p95 ms ",times[341]/1000.0," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
 w.roam(12)
 build()
 change("play")
 for frame in 55:await get_tree().process_frame
 await snap("dominion")
 press(KEY_TAB)
 await get_tree().process_frame
 await snap("atlas")
 press(KEY_ESCAPE)
 w.mounted=true
 banner=0
 var laps=[]
 for frame in 650:
  var t=Time.get_ticks_usec()
  w.tick(1.0/60,Vector3.FORWARD,Vector3.FORWARD,"",false,true)
  consume()
  frontier.advance(1.0/60)
  await RenderingServer.frame_post_draw
  laps.append(Time.get_ticks_usec()-t)
 laps.sort()
 print("CROSS COUNTRY ",get_viewport().get_texture().get_image().get_size()," fps ",650000000.0/laps.reduce(func(a,b):return a+b)," p95 ms ",laps[617]/1000.0," worst ",laps.back()/1000.0)
 w.at=w.site(12)+Vector3.BACK*7
 frontier.stream()
 for frame in 550:
  w.tick(1.0/60,Vector3.FORWARD,Vector3.FORWARD,"",false,true)
  consume()
  frontier.advance(1.0/60)
  await RenderingServer.frame_post_draw
  if frame in [120,380,540]:await snap("gallop"+str(frame))
 for b in 4:
  frontier.clear_foes()
  w.arena=false
  w.at=w.site(w.LAIRS[b])+Vector3.BACK*12
  frontier.stream()
  for j in 55:await get_tree().process_frame
  await snap("titan"+str(b))
 for j in 4:
  w.descend(j)
  build()
  change("play")
  var first=w.maze.grid.get_id_path(Vector2i.ZERO,w.maze.key)[1]
  yaw=-PI/2 if first.x>0 else 0
  for frame in 30:await get_tree().process_frame
  await snap("vault"+str(j))
  press(KEY_TAB)
  await get_tree().process_frame
  await snap("survey"+str(j))
  press(KEY_ESCAPE)
  w.at=w.maze.pos(w.maze.sanctum)+Vector3.BACK*8
  w.focus=w.foes.back()
  w.arena=true
  for frame in 46:await get_tree().process_frame
  await snap("keeper"+str(j))
 for finale in [1,2,3]:
  w.travel(2,0)
  build()
  w.ending=finale
  w.at=Vector3(0,0,-104)
  dialogue("end","",[""])
  for j in 3:
   playhead=10+16*j
   for frame in 5:await get_tree().process_frame
   await snap("finale%d_%d"%[finale,j])
  press(KEY_ESCAPE)
 w.ending=0
 w.cleared[0]=true
 for i in 8:
  w.decisions=[]
  for j in i:w.decisions.append(0)
  begin_revolt()
  press(KEY_ESCAPE)
  for frame in 18:await get_tree().process_frame
  await snap("revolt"+str(i))
 w.decisions=[0,1,0,0,1,0,0,1]
 w.rebellion=false
 w.roam(12)
 build()
 change("play")
 press(KEY_N)
 await get_tree().process_frame
 await snap("journal")
 for id in 3:
  story_selection=id
  if mode!="chronicle":change("chronicle")
  press(KEY_ENTER)
  w.at=frontier.story_target()+Vector3.BACK*2.6
  frontier.stream()
  press(KEY_E)
  for j in 6:await get_tree().process_frame
  await snap("witness"+str(id))
  press(KEY_ESCAPE)
  w.at=frontier.story_target()+Vector3.BACK*11
  frontier.stream()
  for j in 36:await get_tree().process_frame
  await snap("shrine"+str(id))
  w.arena=false
  w.hunting=false
  frontier.clear_foes()
 w.travel(0,0)
 build()
 change("play")
 banner=0
 for id in 8:
  w.weapon=id
  avatar.equip(id)
  w.tech_cd=0
  w.stamina=w.maxsp()
  w.length=0
  w.at=Vector3(0,0,-70)
  for frame in 95:
   w.tick(1.0/60,Vector3.ZERO,Vector3.FORWARD,"art" if frame==0 else "",false,false)
   consume()
   await RenderingServer.frame_post_draw
   if frame==int(w.length*30)+9:await snap("art"+str(id))
  for clear_frame in 6:await get_tree().process_frame
  arts.queue_free()
  arts=preload("res://arts.gd").new()
  scene.add_child(arts)
 var start_us=Time.get_ticks_usec()
 w.sail()
 build()
 change("play")
 await RenderingServer.frame_post_draw
 print("WINTER cold entry ms ",(Time.get_ticks_usec()-start_us)/1000.0)
 for index in [0,7,10,15,19,23,27,31]:
  w.sail()
  w.at=w.city.flat(index)+Vector3.BACK*16
  w.ally=w.at+Vector3.RIGHT
  build()
  w.tick(1.0/60,Vector3.ZERO,Vector3.FORWARD,"",false,false)
  consume()
  for frame in 20:await get_tree().process_frame
  await snap("winter"+str(index))
  if index==0:
   press(KEY_TAB)
   await get_tree().process_frame
   await snap("citymap")
   press(KEY_ESCAPE)
  if index%8==7:
   var samples=[]
   for frame in 240:
    var before=Time.get_ticks_usec()
    w.tick(1.0/60,Vector3.FORWARD if frame<60 else Vector3.ZERO,Vector3.FORWARD,"art" if frame==75 else "heavy",false,false)
    consume()
    await RenderingServer.frame_post_draw
    samples.append(Time.get_ticks_usec()-before)
   samples.sort()
   print("WINTER encounter ",index," ",get_viewport().get_texture().get_image().get_size()," fps ",240000000.0/samples.reduce(func(a,b):return a+b)," p95 ",samples[227]/1000.0," worst ",samples.back()/1000.0)
 for ending in [[1,1,1,1],[0,0,1,1],[0,0,0,0]]:
  w.laws=ending
  dialogue("winterend","",[""])
  for i in 4:
   playhead=4+i*12
   for n in 5:await get_tree().process_frame
   await snap("aftermath%d_%d"%[variant_id,i])
  press(KEY_ESCAPE)
  press(KEY_ESCAPE)
 w.sail()
 build()
 dialogue("voyage","",[""])
 for i in 8:
  playhead=3+i*8
  for n in 4:await get_tree().process_frame
  await snap("voyage"+str(i))
 press(KEY_ESCAPE)
 press(KEY_ESCAPE)
 w.roam(12)
 build()
 change("play")
 w.at=Vector3(7,0,2)
 frontier.stream()
 yaw=0
 for n in 15:await get_tree().process_frame
 await snap("ysabel")
 w.stock=[100,100,100,100]
 w.coins=5000
 open_smith()
 if mode=="smith_voice":press(KEY_ESCAPE)
 for n in 5:await get_tree().process_frame
 await snap("smith")
 press(KEY_6)
 await get_tree().process_frame
 await snap("guide")
 w.ending=3
 w.after()
 build()
 change("play")
 for room in 12:
  w.at=w.hollow.flat(room)+Vector3.BACK*9
  w.hollow.current=room
  w.hollow.encounter=-1
  w.hollow.active.clear()
  w.foes.clear()
  for a in actors:a.queue_free()
  actors.clear()
  w.focus=null
  w.arena=false
  w.tick(1.0/60,Vector3.ZERO,Vector3.FORWARD,"",false,false)
  consume()
  if mode=="read":press(KEY_ESCAPE)
  if mode=="mirror":
   for i in 5:
    playhead=4+i*10
    for n in 4:await get_tree().process_frame
    await snap("mirror"+str(i))
   press(KEY_ESCAPE)
  for n in 12:await get_tree().process_frame
  await snap("room"+str(room))
 for ending_id in 3:
  w.hollow.outcome=ending_id
  dialogue("lastfilm","",[""])
  for i in 5:
   playhead=5+i*15
   for n in 4:await get_tree().process_frame
   await snap("last%d_%d"%[ending_id,i])
  change("play")
 w=War.new()
 w.fresh()
 build()
 change("origins")
 for i in 6:
  order_selection=i
  for frame in 8:await get_tree().process_frame
  await snap("order"+str(i))
 change("talents")
 await get_tree().process_frame
 await snap("talents")
 change("controls")
 await get_tree().process_frame
 await snap("codex")
 for i in 6:
  w.profess(i)
  w.duel(i)
  build()
  dialogue("ritual","",[""])
  for k in 3:
   playhead=4+k*8
   for frame in 5:await get_tree().process_frame
   await snap("rite%d_%d"%[i,k])
  press(KEY_ESCAPE)
  for slot in 3:
   w.stamina=w.maxsp()
   w.fury=100
   for frame in 60:
    w.tick(1.0/60,Vector3.ZERO,Vector3.FORWARD,"sign"+str(slot) if frame==0 else "",false,false)
    consume()
    await RenderingServer.frame_post_draw
    if frame==28:await snap("spell%d_%d"%[i,slot])
 print("TOUR PASS")
 shutdown()
func snap(id):
 await RenderingServer.frame_post_draw
 var im=get_viewport().get_texture().get_image()
 if id.begins_with("winter") or id.begins_with("betrayal") or id.begins_with("revolt") or id.begins_with("titan") or id.begins_with("gallop") or id=="dominion" or id.begins_with("zone") or id.begins_with("duel") or id in ["title","night","hearth","gear"]:im.save_png(ProjectSettings.globalize_path("user://"+id+"-full.png"))
 im.resize(900,506)
 im.save_png(ProjectSettings.globalize_path("user://"+id+".png"))
 print(OS.get_user_data_dir(),"/",id,".png")
func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():shutdown()
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT and movie!=null and not testing and not benchmark:
  suspended=true
  score.stop()
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT and mode=="play" and not testing and not benchmark:
  if practice>=0:press(KEY_ESCAPE)
  else:change("pause")
func can_save():
 if practice>=0 or mode=='folios':return false
 return mode not in ["title","intro","origins"] and not (mode=="settings" and previous=="title")
func shutdown():
 if closing:return
 closing=true
 film_stop()
 if can_save():save_game()
 music.mute(true)
 music.set_process(false)
 for voice in music.get_children():
  if voice is AudioStreamPlayer:voice.stop()
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 await get_tree().create_timer(0.25).timeout
 get_tree().quit()
func save_game():
 if practice>=0 or mode=='folios':return
 if slots.write_slot(slot_id,w.pack()):saved=true
 else:notify('Save failed. Check disk space.')
func restore_game():
 var data=slots.read_slot(slot_id)
 if data.is_empty():notify('Unable to read this pilgrimage.');return
 w=War.new()
 w.restore(data)
 build()
 if w.home and w.past and w.procession:
  if w.service.is_empty():dialogue('intro','After Red Ford',Drama.PAST)
  else:continue_column()
 elif w.rebellion and w.raid!=null and w.raid.won:change('verdict')
 elif w.fort_active and w.debt>=0:change('debt')
 elif w.fort_active and w.keep.get('closing',false):
  w.fort.current=23
  w.at=w.fort.points[23]+Vector3.BACK*7
  sync(0.016)
  dialogue('settlement','',[''])
 elif w.drowned and w.tides.get('closing',false):
  w.tide.current=29
  w.at=w.tide.points[29]+Vector3.FORWARD*22
  sync(0.016)
  dialogue('pearlend','',[''])
 elif w.drowned and w.sentence>=0:change('toll')
 elif w.crossing and w.road.has('ransom'):
  w.exile.current=23
  w.at=w.exile.points[23]
  sync(0.016)
  dialogue('dawn','',[''])
 elif w.crossing and w.road.has('pending'):change('rescue')
 elif w.crossing and w.road.get('leaving',false):change('ransom')
 elif w.pending_oath:change("oath")
 elif w.under and w.hollow.outcome>=0 and not w.dismissed:dialogue("lastfilm","",[""])
 else:change("credits" if w.ending and not w.under else "play")
func new_game(plus=false,opening_battle=false):
 var old=w
 w=War.new()
 w.aid=old.aid
 w.profess(order_selection)
 if plus:
  w.hunts=old.hunts.duplicate()
  w.profess(old.order_id)
  w.points=old.points
  w.skills=old.skills.duplicate()
  w.temper=old.temper.duplicate()
  w.inlays=old.inlays.duplicate()
  w.stock=old.stock.duplicate()
  w.stats=old.stats.duplicate()
  w.cycle=old.cycle+1
  w.coins=old.coins
  w.style=old.style
  w.aid=old.aid
  w.flame=old.flame
 w.fresh()
 w.past=true
 if opening_battle:
  w.procession=true
  w.ford=0
  w.rebellion=true
  w.respawn()
  change('play')
  build()
  save_game()
  return
 w.enter_home()
 build()
 dialogue("intro","Three winters before",Drama.PAST)
func change(s):
 if movie!=null:film_stop()
 mode=s
 space_age=-1.0
 menu_time=0
 menu=0
 confirm=false
 buffer=""
 if not testing and not benchmark:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if mode=="play" else Input.MOUSE_MODE_VISIBLE
func dialogue(s,h,l):
 lines=l
 page=0
 header=h
 change(s)
 if s in Films or s in MemoryFilms or s in SeaFilms or s in CastleFilms or s in ['ritual','laststand','witness']:film_start()
func notify(s):
 toast=s
 life=3
func build():
 film_stop()
 rebel_scene=null
 captain=null
 if scene!=null:
  remove_child(scene)
  scene.queue_free()
 scene=Node3D.new()
 add_child(scene)
 var sky=preload("res://sky.gd").new()
 sky.chapter=1 if w.north else ([0,1,0,1,2,0,1,0][w.raid.id] if w.rebellion else (0 if w.over or w.home else w.scenery()))
 if w.march_id>=0:sky.chapter=[1,1,2,1,2,0][w.march_id]
 scene.add_child(sky)
 if w.ford>=8:
  for light in sky.get_children():
   if light is WorldEnvironment:
    light.environment.fog_density=0.008
    light.environment.fog_light_color=Color('806879')
    light.environment.volumetric_fog_density=0.005
   elif light is DirectionalLight3D:light.light_energy*=0.74
 ink.get_node('EtchPass').mesh.material.set_shader_parameter('woodcut',1.0 if w.ford>=0 or w.march_id>=0 else 0.0)
 party.clear()
 companion=null
 being=null
 furious=false
 frontier=null
 ambient=null
 cityview=null
 mirrors=null
 ruins=null
 court_art=null
 god_model=null
 stage_seen=-1
 battle_time=0
 surf=null
 walls=null
 if w.over or w.vault>=0 or w.north:
  ambient=preload("res://soundscape.gd").new()
  scene.add_child(ambient)
 camera.far=2400 if w.over or w.north else 700
 if w.over:
  w.obstacles.clear()
  frontier=Frontier.new()
  scene.add_child(frontier)
 else:w.configure(Lanes.obstacles(w.zone))
 if practice>=0:
  w.obstacles.clear()
  var ring=preload('res://bench.gd').new()
  scene.add_child(ring)
  ring.setup(self)
 elif w.trial>=0:
  w.obstacles.clear()
  var trial_space=preload("res://covenant.gd").new()
  trial_space.kind=w.trial
  scene.add_child(trial_space)
 elif w.fort_active:
  walls=preload('res://fortview.gd').new()
  scene.add_child(walls)
  walls.setup(self)
 elif w.drowned:
  surf=preload('res://tideview.gd').new()
  scene.add_child(surf)
  surf.setup(self)
  var shoals=preload('res://shoals.gd').new()
  scene.add_child(shoals)
  shoals.make(w.tide.points)
 elif w.crossing:
  ruins=preload('res://exileview.gd').new()
  scene.add_child(ruins)
  ruins.setup(self)
  var debris=preload('res://wreckage.gd').new()
  scene.add_child(debris)
  debris.make(w.exile.points)
 elif w.under:
  w.obstacles.clear()
  mirrors=preload("res://mirrors.gd").new()
  scene.add_child(mirrors)
  mirrors.make(self)
 elif w.north:
  w.obstacles.clear()
  cityview=preload("res://north.gd").new()
  scene.add_child(cityview)
  cityview.make(self)
 elif w.rebellion:
  rebel_scene=preload('res://companyview.gd').new() if w.march_id>=0 else preload("res://theatre.gd").new()
  if w.ford>=0:
   rebel_scene.free()
   rebel_scene=preload('res://village.gd').new() if w.ford>=8 else preload('res://redford.gd').new()
  scene.add_child(rebel_scene)
  rebel_scene.setup(self)
 elif w.vault>=0:
  w.obstacles.clear()
  var underground=preload("res://depths.gd").new()
  scene.add_child(underground)
  underground.make(w.maze.cells,w.vault%4,134+w.vault)
 elif w.over:pass
 elif w.home:
  scene.add_child(preload("res://hearth.gd").new() if w.past else preload('res://refuge.gd').new())
  if w.past:
   being=preload("res://torment.gd").new()
   being.intensity=0
   being.visible=false
   scene.add_child(being)
 else:
  scene.add_child(Worlds[w.zone].new())
  if w.zone==2:
   court_art=preload('res://blackcourt.gd').new()
   scene.add_child(court_art)
   court_art.position=Vector3(0,0,-94)
   court_art.prepare(w)
  var lanes=Lanes.new()
  lanes.zone=w.zone
  scene.add_child(lanes)
 if practice<0 and not w.fort_active and not w.drowned and not w.crossing and w.zone<3 and not w.home and not w.over and w.vault<0 and not w.rebellion and not w.north and not w.under and w.trial<0:
  var omens=preload("res://omens.gd").new()
  omens.zone=w.zone
  scene.add_child(omens)
 warning_rings.clear()
 echo=preload("res://captain.gd").new()
 scene.add_child(echo)
 echo.visible=false
 fx=preload("res://vfx.gd").new()
 scene.add_child(fx)
 arts=preload("res://arts.gd").new()
 scene.add_child(arts)
 blood=preload("res://inkblood.gd").new()
 scene.add_child(blood)
 avatar=preload("res://knight.gd").new()
 scene.add_child(avatar)
 magic=preload("res://runefx.gd").new()
 scene.add_child(magic)
 active_rune=-2
 avatar.equip(w.weapon)
 avatar.regalia(w.armor)
 signs=preload("res://signs.gd").new()
 scene.add_child(signs)
 clothing=preload("res://vestments.gd").new()
 scene.add_child(clothing)
 dressed=-1
 var fill=OmniLight3D.new()
 fill.light_color=Color("ffcfaa")
 fill.omni_range=6
 fill.light_energy=0.67
 avatar.add_child(fill)
 fill.position=Vector3(0,2.5,1.3)
 actors.clear()
 orbs.clear()
 for e in w.foes:
  if w.fort_active or w.drowned or w.crossing or w.rebellion:break
  var n
  if practice>=0:n=trainer.model(practice)
  elif w.trial>=0:
   n=preload("res://preceptor.gd").new()
   n.kind=w.trial
  elif w.vault>=0 and e.k>=3:
   n=preload("res://gaolers.gd").new()
   n.kind=w.vault%4
   n.variant=int(w.vault/4)
  elif e.has('crown'):
   god_model=preload('res://tollkeeper.gd').new()
   n=god_model
  elif e.k==6:n=preload("res://captain.gd").new()
  elif e.k==7:n=preload("res://worm.gd").new()
  elif e.k<3 and ((actors.size()+w.zone)%2==1 or w.zone==2):
   n=preload("res://hunt.gd").new()
   n.kind=e.k
  else:
   n=preload("res://monsters.gd").new()
   n.kind=e.k
  scene.add_child(n)
  actors.append(n)
 props.clear()
 if w.home:
  for i in 3:
   var pos=[Vector3(-6,0,3),Vector3(6,0,3),Vector3(-5,0,-6)][i]
   var bro=preload("res://brothers.gd").new()
   bro.kind=i
   scene.add_child(bro)
   bro.position=pos
   party.append(bro)
   marker(12+i,pos)
  if w.past:
   marker(15,Vector3(1,0,-10))
  else:
   marker(11,Vector3(1,0,-10),0)
   marker(16,Vector3(8,0,-7),2)
  marker(17,Vector3(8,0,9),1)
  finish_build()
  return
 if practice>=0:
  finish_build()
  return
 if w.fort_active or w.crossing or w.drowned:
  if w.lost>0 and w.lost_zone==w.grave_region():
   prop(5,w.grave.x,w.grave.z)
   props.back().position=lifted(w.grave)
  finish_build()
  return
 if w.token>=0 and w.march_id<0:
  companion=preload("res://brothers.gd").new()
  companion.kind=w.token
  scene.add_child(companion)
  last_ally=w.ally
 if w.rebellion:
  if w.lost>0 and w.lost_zone==w.grave_region():prop(5,w.grave.x,w.grave.z)
  rebel_scene.populate()
  finish_build()
  music.scene(2,true)
  return
 if w.trial>=0:
  if w.lost>0 and w.lost_zone==w.grave_region():prop(5,w.grave.x,w.grave.z)
  finish_build()
  music.scene(w.trial%3,true)
  return
 if w.under:
  finish_build()
  music.scene(2,false)
  return
 if w.north:
  finish_build()
  music.scene(1,false)
  return
 if w.over:
  frontier.init(self)
  finish_build()
  return
 if w.vault>=0:
  vault_setup()
  finish_build()
  if w.maze.grid.get_id_path(Vector2i.ZERO,w.maze.key)[1].x>0:yaw=-PI/2
  return
 marker(18,Vector3(8,0,5),0)
 marker(18,Vector3(-6,0,-69),0)
 marker(11,Vector3(-8,0,5),0)
 prop(0,-2,4)
 prop(0,2,-69)
 if w.zone<3:
  prop(3,3,3)
  if not w.zone*2 in w.books:prop(1,-12,-17)
  if not w.zone*2+1 in w.books:prop(1,12,-52)
  if not w.zone in w.chests:prop(2,-12,-41)
  if w.zone==0:prop(9,12,-36)
  if w.zone==1:prop(6,-12,-63)
  if w.cleared[w.zone]:prop(4,0,-104);raise_banner()
 else:
  prop(7,-6,5)
  if w.zone==4:
   if not w.pell:prop(8,-11,-35)
   if not w.axe:prop(10,10,-58)
  if w.cleared[w.zone]:prop(7,0,-104)
 if w.lost>0 and w.lost_zone==w.zone:prop(5,w.grave.x,w.grave.z)
 finish_build()
func marker(k,pos,model=-1):
 var anchor=Landmark.new()
 anchor.kind=k
 scene.add_child(anchor)
 anchor.position=pos
 props.append(anchor)
 if model>=0:
  var obj=preload("res://shrine.gd").new()
  obj.kind=model
  anchor.add_child(obj)
func finish_build():
 yaw=0
 pitch=0.245
 life=0
 banner=3.4
 shake=0
 hurt=0
 music.scene(w.scenery(),false)
 sync(0.016)
func prop(k,x,z):
 var n=preload("res://props.gd").new() if k<6 else preload("res://threshold.gd").new()
 n.kind=k
 scene.add_child(n)
 n.position=Vector3(x,0,z)
 props.append(n)
func nearest_prop():
 var best=null
 var r=3.25
 for n in props:
  var dist=n.position.distance_to(w.at)
  if dist<r and (n.kind!=5 or dist<3):
   best=n
   r=dist
 return best
func find_prop(k):
 for n in props:
  if n.kind==k:return n.position
 return Vector3.ZERO
func continue_column():
 if not w.home or not w.past:return
 if w.service.is_empty():
  w.march_out()
  change('play')
  build()
  save_game()
  music.play('bolt')
 else:
  change('play')
  join_captain()
func join_captain():
 if not w.home or not w.past or mode!='play':return
 buffer=''
 if w.service.size()<6:
  w.march_out()
  build()
  save_game()
  dialogue('march',Company.TITLES[w.march_id],[''])
 else:dialogue('triumph','The last victory',[''])
func interact():
 if w.fort_active:
  if w.recover():
   for grave in props:grave.queue_free()
   props.clear()
   notify('Recovered your ash.')
  else:
   w.events.clear()
   w.fort.use(w)
   consume()
   w.events.clear()
  save_game()
  return
 if w.drowned:
  if w.recover():
   for grave in props:grave.queue_free()
   props.clear()
   notify('Recovered your ash.')
  else:
   w.events.clear()
   var tending=w.tide.hint(w)=='Rest and bind this fire'
   if w.tide.use(w) and tending:change('camp')
   consume()
   w.events.clear()
  save_game()
  return
 if w.crossing:
  if w.recover():
   for grave in props:grave.queue_free()
   props.clear()
   notify('Recovered your ash.')
  else:
   w.events.clear()
   var resting=w.exile.hint(w)=='Rest at the fire'
   var task_count=w.road.tasks.size()
   if w.exile.use(w) and resting:change('camp')
   if w.road.tasks.size()>task_count:
    var person=w.RESCUES.find(w.road.tasks.back())
    if person>=0:
     w.road.pending=person
     dialogue('orders',Survivors.NAMES[person],Survivors.TALK[person])
   consume()
   w.events.clear()
  save_game()
  return
 if w.under:mirrors.use();return
 if w.north:cityview.use();return
 if w.rebellion:
  if w.recover():
   for n in props:n.queue_free()
   props.clear()
   save_game()
  elif w.raid.can_use(w):
   w.events.clear()
   w.raid.use(w)
   consume()
   w.events.clear()
  return
 if w.vault>=0:vault_use();return
 if w.over:frontier.use();return
 var n=nearest_prop()
 if n==null:return
 if n.kind!=5 and w.closest(5)!=null:
  notify("An enemy is too close.")
  return
 match n.kind:
  19:begin_revolt();return
  11:
   if w.home:w.travel(w.zone,w.camp)
   else:w.enter_home()
   build()
   music.play("rest")
  12,13,14:
   contact=n.kind-12
   var text=Feast.BEFORE[contact] if w.past else Feast.AFTER[contact]
   if contact in w.kept and contact not in w.paid:
    w.paid.append(contact)
    w.coins+=200
    text=[Feast.PRICE[contact],"The tally burns. You receive 200 ash."]
   if not w.past:
    text=text.duplicate()
    for index in range(contact,w.service.size(),3):text.append(Company.GHOST[index][w.service[index]])
    for index in range(contact,6,3):
     if w.road.get('answers',{}).has(index):text.append(Survivors.FATES[index][w.road.answers[index]])
   dialogue("friend",Feast.NAMES[contact],text)
  15:join_captain()
  16:change("camp")
  17:change("bonds")
  18:
   w.roam(w.posted)
   build()
   notify("B   Summon horse      /      Tab   Atlas")
  0:
   w.travel(w.zone,1 if n.position.z<0 else 0)
   build()
   music.play("rest")
   fx.emit("rest",w.at,Vector3.FORWARD)
   change("camp")
  1:
   var i=w.zone*2+int(n.position.z< -30)
   w.books.append(i)
   dialogue("read",Story.LORE[i][0],[Story.LORE[i][1]])
  2:
   w.chests.append(w.zone)
   w.oath=w.zone
   notify("Equipped:  "+w.GIFTS[w.zone])
  3:
   if w.zone not in w.talks:
    w.talks.append(w.zone)
    w.flasks+=1
    notify("Lark gave you another flask.")
   dialogue("talk","Lark   /   camp surgeon",Story.NPC[w.zone])
  4:
   if w.zone==0 and w.decisions.size()<8:change("enlist");return
   if w.zone==0:abbey_road();return
   if w.zone==1 and not w.tides.get('escaped',false) and 4 not in w.camps:flood();return
   if w.zone==2:change("choice")
   else:
    w.travel(w.zone+1,0)
    build()
    music.play("rest")
  6,9:
   w.travel(3 if n.kind==6 else 4,0)
   build()
   music.play("rest")
  7:
   if w.zone==3 and w.cleared[3] and w.verdict==0:
    change("judgment")
    return
   var destination=1 if w.zone==3 and (w.keep.get('passed',false) or 2 in w.camps) else 0
   w.travel(destination,int(destination*2+1 in w.camps))
   build()
   music.play("rest")
  8:
   w.pell=true
   var clue=["Linn sewed the buyer’s countersignature inside the double hem. Feel it? Halwen.","You can free this roll by naming the dead. To stop the next muster, the signer must turn the hem. The last witness dismisses the buyer."]
   clue.append(["Find Istra in the Palace. Spare her. Bring her to the Bell Bridge.","You spared the signer. She waits at the Bell Bridge. Say his name together.","Istra is dead. No one else can turn the hem. You can still free this company."][w.verdict])
   dialogue("talk","Pell   /   the pay clerk",clue)
  10:
   w.axe=true
   w.weapon=1
   w.armor=1
   avatar.equip(1)
   avatar.regalia(1)
   dialogue("read","Salt knight",["You take the mine guard’s axe and his blue mantle. His boot soles bear the same tally as your pay stick."])
  5:
   if not w.recover():return
   notify("Recovered your ash.")
 if n.kind in [1,2,5,8,10] and n in props:
  props.erase(n)
  n.queue_free()
  music.play("open")
 save_game()
func _input(e):
 if closing:return
 if mode=='folios' and e is InputEventMouseButton and e.pressed and e.button_index==1:
  var row=roundi((e.position.y-355)/205.0)
  if row in range(3) and absf(e.position.y-355-row*205)<91:slot_index=row;press(KEY_ENTER)
  return
 if mode!="play" and (e is InputEventMouseMotion or e is InputEventMouseButton):
  if mode=="pact":
   if e.position.x<794 or e.position.x>1706:return
   var line_id=floori((e.position.y-610)/86.0)
   if line_id<0 or line_id>1:return
   menu=line_id
   if e is InputEventMouseButton and e.pressed and e.button_index==1:press(KEY_ENTER)
   return
  var opts=choices()
  if not opts.is_empty():
   var start=516 if mode=="title" else 295
   var row=floori((e.position.y-start+45)/(64.0 if mode=="travel" else 75.0))
   if e.position.x<90 or e.position.x>930 or row<0 or row>=opts.size():return
   if row!=menu:
    menu=row
    confirm=false
 if e is InputEventMouseMotion and mode=="play" and not w.dead:
  if w.focus==null:yaw-=e.relative.x*mouse
  pitch=clampf(pitch+e.relative.y*mouse,-0.18,0.98)
 if mode=='play' and e is InputEventKey and e.keycode==KEY_F6 and e.pressed and not e.echo:
  trial_keys=not trial_keys;space_age=-1.;notify('Yard keys: Space tap / hold to run; Shift guards; E interacts' if trial_keys else 'Native controls restored');return
 if mode=='play' and trial_keys and e is InputEventKey and e.keycode==KEY_SPACE and not w.dead:
  if e.echo:return
  if e.pressed:space_age=0.
  else:
   if space_age>=0. and space_age<.22:press(KEY_SPACE)
   space_age=-1.
  return
 if e is InputEventKey and e.pressed and not e.echo:press(e.keycode)
 if e is InputEventMouseButton and e.pressed:
  if mode=="play":
   if e.button_index==1:press(KEY_J)
   if e.button_index==2:press(KEY_K)
   if e.button_index==3:press(KEY_Q)
   if e.button_index in [4,5]:press(KEY_T)
  elif e.button_index==1:press(KEY_ENTER)
 if e is InputEventJoypadButton and e.pressed:
  pad_id=e.device
  if mode=='play' and e.button_index==JOY_BUTTON_BACK and axis(JOY_AXIS_TRIGGER_LEFT)>0.45:press(KEY_I);return
  if movie!=null:
   if e.button_index==JOY_BUTTON_START:press(KEY_SPACE)
   if e.button_index==JOY_BUTTON_B:press(KEY_ESCAPE)
   return
  var action_key=pad.key(mode,e.button_index,not w.dead and axis(JOY_AXIS_TRIGGER_LEFT)>0.45)
  if action_key:
   if mode=='play' and action_key==KEY_H:guide_page=8
   press(action_key)
func choices():
 match mode:
  'debt':return FortBook.CHOICE[w.debt].slice(1)
  'toll':return TideBook.JUDGMENT[w.sentence].slice(1)
  'rescue':return Survivors.CHOICES[w.road.pending].slice(1)
  'ransom':return Survivors.EXIT.slice(1)
  "oath":return Book.VOW[w.trial].slice(1)
  "decree":return mirrors.Tale.DECISION[int(w.hollow.current/3)].slice(1)
  "artisan":return ["Temper","Cinder","Hoarfrost","Marrow","Storm","Guide","Close"]
  "law":return [cityview.BOOK.VOW[w.laws.size()][1],cityview.BOOK.VOW[w.laws.size()][2]]
  "pact":return [Choir.ARC[pact_index].choice[1],Choir.ARC[pact_index].choice[2]]
  "enlist":return ["Join the rebellion   /   "+str(w.decisions.size()+1)+" of 8","Continue to the abbey" if w.keep.get('passed',false) or 2 in w.camps else "Enter the fortress of debts","Return"]
  "verdict":return Company.VOW[w.march_id].slice(1) if w.march_id>=0 else [Revolt.DECISIONS[w.raid.id][1],Revolt.DECISIONS[w.raid.id][2]]
  "promise":return [Feast.VOW[contact],"Not now   /   No promise needed"]
  "bonds":return ["Pell   /   Restores stamina", "Linn   /   Mends wounds", "Tern   /   Covers you at range", "Walk alone", "Back"]
  "title":return (["Continue"] if saved else [])+["New pilgrimage" if not confirm else "Replace save?   Enter to confirm","Settings","Pilgrimage files   /   Slot "+str(slot_id+1),"Quit"]
  "camp":return ["Leave the fire","Vigor    %d     +18 health"%w.stats[0],"Strength    %d     +11.5%% damage"%w.stats[1],"Endurance    %d     +13 stamina"%w.stats[2],"Temper blade   +%d     /     %d ash"%[w.flame,180+120*w.flame],"Fast travel","Equipment","Company ledger"]+([] if w.fort_active or w.crossing or w.drowned else ["Dominion   /   Open country"])
  "travel":
   var rows=[]
   if w.fort_active:
    for f in w.keep.fires:rows.append(FortBook.NAMES[f])
    return rows+['Back']
   if w.drowned:
    for f in w.tides.fires:rows.append(TideBook.NAMES[f])
    return rows+['Back']
   if w.crossing:
    for f in w.road.fires:rows.append(ExileBook.NAMES[f])
    return rows+['Back']
   for c in w.camps:rows.append(Story.NAMES[int(c/2)]+("   /   Gate" if c%2==0 else "   /   Vigil"))
   return rows+["Back"]
  "pause":return ["Resume","Equipment","Company ledger","Controls","Settings",("Retry this checkpoint" if w.ford>=0 or (w.procession and w.march_id>=0) else ("Withdraw to the vigil fire" if w.rebellion else "Return to last fire")) if not confirm else "Drop carried ash?   Enter to confirm","Save and quit to title"]
  "gear":return ["Headsman   /   Full weight","Duelist   /   Faster cuts, less damage","Penitent   /   Faster wrath"]+Array(w.GIFTS)+["Weapon   /   "+BLADES[w.weapon],"Armor   /   "+PLATE[w.armor],"Back"]
  "settings":return ["Quality     "+["Performance","High","Ultra"][quality],"Display     "+("Window" if DisplayServer.window_get_mode()==0 else "Fullscreen"),"Audio     "+("Off" if muted else "On"),"Camera     %d"%roundi(mouse*10000),"Mercy     "+("35% less harm" if w.aid else "Off"),"FPS     "+("On" if show_fps else "Off"),"Ink engraving     "+("On" if ink.visible else "Off"),"Blood     "+("On" if blood_on else "Off"),"Back"]
  "credits":return ["New Game +","Title","Beyond the bell   /   The Hollow Crown" if not w.dismissed else "Replay the final vision"]
  "judgment":return ["Spare Istra","Strike off her head"]
  "choice":return ["Take the crown", "Release the company" if w.books.size()==6 else "Release the company    /    six memories required","Keep searching","Break the bargain" if w.redeemed() else "Bound   /   Pell, Istra and six memories"]
 return []
func press(k):
 if closing:return
 if mode=='title' and k==KEY_F2:open_slots();return
 if mode=='folios':
  if k==KEY_ESCAPE:change('title')
  elif k in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:slot_index=posmod(slot_index+(1 if k in [KEY_DOWN,KEY_S] else -1),3)
  elif k==KEY_ENTER:
   slot_id=slot_index
   save_path=slots.path(slot_id)
   saved=not slots.read_slot(slot_id).is_empty()
   change('title')
  return
 if mode=='bestiary':
  if k in [KEY_ESCAPE,KEY_I]:change('play')
  elif k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:beast_index=posmod(beast_index+(1 if k in [KEY_RIGHT,KEY_DOWN] else -1),32)
  elif k==KEY_ENTER:rehearse()
  return
 if practice>=0:
  if k==KEY_ESCAPE:
   practice=-1
   w=pilgrim
   pilgrim=null
   change('bestiary')
   build()
   return
  if k==KEY_E:rehearse();return
  if k in [KEY_P,KEY_U,KEY_Z,KEY_TAB,KEY_H,KEY_I,KEY_N] or w.dead or not w.arena:return
 if mode=='play' and k==KEY_I and not w.dead:change('bestiary');return
 if k==KEY_F11:
  DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if DisplayServer.window_get_mode()==0 else DisplayServer.WINDOW_MODE_WINDOWED)
  return
 if k==KEY_F3:show_fps=not show_fps;return
 if k==KEY_M:
  muted=not muted
  music.mute(muted or movie!=null)
  if movie!=null:
   if muted:score.stop()
   elif not suspended:score.start(mode,variant_id)
  return
 if movie!=null:
  if k==KEY_ESCAPE:film_end()
  elif k in [KEY_SPACE,KEY_P]:
   suspended=not suspended
   if suspended:score.stop()
   elif not muted:score.start(mode,variant_id)
  return
 if mode=='pause' and k==KEY_U:change('records');return
 if mode=='records':
  if k in [KEY_ESCAPE,KEY_U,KEY_ENTER]:change('play')
  elif k in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:record_page=posmod(record_page+(1 if k in [KEY_RIGHT,KEY_D] else -1),9)
  return
 if mode in ["origins","talents","controls"]:
  var delta=1 if k in [KEY_D,KEY_S,KEY_RIGHT,KEY_DOWN] else (-1 if k in [KEY_A,KEY_W,KEY_LEFT,KEY_UP] else 0)
  if mode=="controls":
   guide_page=posmod(guide_page+delta,booklet.BOOK.size())
   if k in [KEY_ESCAPE,KEY_H,KEY_ENTER]:change("play")
  elif mode=="origins":
   order_selection=posmod(order_selection+delta,6)
   if k==KEY_ESCAPE:change("title")
   elif k in [KEY_ENTER,KEY_E,KEY_SPACE]:new_game(false,true)
  else:
   talent_selection=posmod(talent_selection+delta,6)
   if k in [KEY_ESCAPE,KEY_Z]:change("play")
   elif k in [KEY_ENTER,KEY_E,KEY_SPACE] and w.invest(talent_selection):music.play("level");save_game()
   elif k==KEY_R and w.reset_skills():music.play("rest");save_game()
  if delta:music.play("select")
  return
 if mode=="play":
  if w.dead:
   if w.p>=1 and k in [KEY_ENTER,KEY_E,KEY_SPACE]:
    w.respawn()
    build()
   return
  match k:
   KEY_ESCAPE,KEY_P:change("pause")
   KEY_ENTER,KEY_KP_ENTER:join_captain()
   KEY_E:interact()
   KEY_Z:change("talents")
   KEY_1,KEY_2,KEY_3:buffer="sign"+str(k-KEY_1)
   KEY_H:change("controls")
   KEY_U:change('records')
   KEY_TAB:
    if w.fort_active:change('fortmap')
    elif w.drowned:change('tidemap')
    elif w.crossing:change('roadmap')
    elif w.under:change("keepmap")
    elif w.north:cityview.focus=w.city.current;change("citymap")
    elif w.rebellion:change("tactics")
    elif w.over:
     frontier.cursor=w.waypoint if w.waypoint>=0 else w.posted
     change("realm")
    else:change("bonds" if w.home else "map")
   KEY_B:
    if w.over and not w.arena and w.length<=0:
     w.mounted=not w.mounted
     w.focus=null
     music.play("rest")
   KEY_V:
    if not w.conquered.is_empty():
     w.rune=w.conquered[(w.conquered.find(w.rune)+1)%w.conquered.size()]
     notify(w.RUNES[w.rune])
   KEY_G:buffer="rage"
   KEY_X:buffer="art"
   KEY_N:
    if w.arena:notify("Survive the battle first.")
    elif not w.over:notify("Open the journal in the Dominion.")
    elif w.decisions.size()<8:notify("Finish the rebellion at the red standard.")
    else:change("chronicle")
   KEY_C:
    if w.relics.size():
     w.relic=w.relics[(w.relics.find(w.relic)+1)%w.relics.size()]
     notify(Relics.TITLES[w.relic]+"   /   "+["Might","Speed","Guard","Fury"][w.relic%4])
   KEY_Q:w.focus=w.closest(24) if w.focus==null else null
   KEY_T:
    var nearby=w.foes.filter(func(e):return e.hp>0 and w.at.distance_to(e.at)<24 and (not w.arena or e.k>=3))
    if w.focus==null:w.focus=w.closest(24)
    elif not nearby.is_empty():w.focus=nearby[(nearby.find(w.focus)+1)%nearby.size()]
   KEY_SPACE:buffer="roll"
   KEY_R:buffer="drink"
   KEY_F:buffer="cast"
   KEY_J:buffer="light"
   KEY_K:buffer="heavy"
  ttl=0.24
  return
 if mode in ['fortmap','tidemap','roadmap',"keepmap"]:change("play");return
 if mode in ["reckoning","farewell"]:
  if k in [KEY_ENTER,KEY_SPACE,KEY_E,KEY_ESCAPE]:
   page+=1
   if page>=lines.size() or k==KEY_ESCAPE:
    if mode=="farewell":
     w.dismissed=true
     w.under=false
     save_game()
     change("credits")
    elif w.hollow.outcome>=0:dialogue("lastfilm","",[""])
    else:change("play")
  return
 if mode=="citymap":cityview.map_key(k);return
 if mode=="chronicle":
  if k in [KEY_A,KEY_LEFT,KEY_D,KEY_RIGHT]:story_selection=posmod(story_selection+(1 if k in [KEY_D,KEY_RIGHT] else -1),3)
  elif k==KEY_ESCAPE:change("play")
  elif k in [KEY_ENTER,KEY_E] and w.track(story_selection):
   frontier.route_story()
   change("play")
   save_game()
  return
 if mode=="testimony":
  if k in [KEY_ENTER,KEY_E,KEY_SPACE,KEY_ESCAPE]:
   page+=1
   if page>=lines.size() or k==KEY_ESCAPE:dismiss_statement()
  return
 if mode=="tactics":change("play");return
 if mode=="realm":frontier.map_input(k);return
 if mode=="map":
  if k in [KEY_TAB,KEY_ESCAPE,KEY_ENTER]:change("play")
  return
 if mode in ["orders","report","talk","read","mercy","friend"]:
  if k in [KEY_ENTER,KEY_E,KEY_SPACE,KEY_ESCAPE]:
   page+=1
   menu_time=0

   if page>=lines.size() or k==KEY_ESCAPE:
    if mode=='read' and w.home and w.past and w.procession:continue_column();return
    if mode=='orders' and w.crossing and w.road.has('pending'):change('rescue');return
    if mode=="report" and w.decisions.size()<8:change("enlist");return
    if mode=="friend":change("promise");return
    if mode=="night":
     w.past=false
     w.travel(0,0)
     change("play")
     build()
     save_game()
     return
    if mode=="intro":save_game()
    change("credits" if mode=="end" else "play")
  return
 if mode=="camp" and k==KEY_Y:open_smith();return
 if mode=="artisan" and k==KEY_ESCAPE:change(artisan_return);return
 if mode=="craftbook" and k in [KEY_ESCAPE,KEY_ENTER,KEY_E]:change("artisan");return
 if mode=="smith_voice":
  if k in [KEY_ENTER,KEY_SPACE,KEY_E,KEY_ESCAPE]:
   page+=1
   if page>=lines.size() or k==KEY_ESCAPE:change("artisan")
  return
 if mode=="ledger":
  if k in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:selected=posmod(selected+(1 if k in [KEY_RIGHT,KEY_D] else -1),6)
  elif k in [KEY_ENTER,KEY_ESCAPE]:change(previous)
  return
 if mode=="controls":change("play");return
 if k==KEY_ESCAPE:
  if confirm:confirm=false;return
  if mode in ["pause","camp","choice","promise","bonds","enlist"]:change("play")
  elif mode=="travel":change("camp")
  elif mode in ["gear","settings"]:change(previous)
  elif mode=="credits":change("title")
  return
 var rows=choices()
 if rows.is_empty():return
 if k in [KEY_UP,KEY_W,KEY_DOWN,KEY_S]:
  menu=posmod(menu+(1 if k in [KEY_DOWN,KEY_S] else -1),rows.size())
  confirm=false
  music.play("select")
  return
 if k>=KEY_1 and k<=KEY_9 and k-KEY_1<rows.size():menu=k-KEY_1
 elif k not in [KEY_ENTER,KEY_SPACE,KEY_E]:return
 music.play("select")
 var i=menu
 match mode:
  'debt':
   var creditor=w.debt
   if w.pardon(i):
    save_game()
    dialogue('read',FortBook.LORDS[creditor],FortBook.RESULT[creditor][i])
  'toll':
   var lord=w.sentence
   if w.toll(i):
    save_game()
    dialogue('read',TideBook.LORDS[lord],TideBook.EFFECT[lord][i])
  'rescue':
   var person=w.road.pending
   if w.answer(i):
    save_game()
    dialogue('read',Survivors.NAMES[person],Survivors.RESULT[person][i])
  'ransom':
   if w.resolve_exit(i):
    save_game()
    dialogue('dawn','',[''])
  "oath":
   w.bind_order(i)
   build()
   change("play")
   save_game()
  "decree":mirrors.choose(i)
  "artisan":transact(i)
  "law":cityview.verdict(i)
  "pact":
   w.record_decision(i)
   frontier.route_story()
   change("play")
   notify("Return to "+w.PILGRIMS[speaker_id])
   save_game()
  "enlist":
   if i==0:begin_revolt()
   elif i==1:abbey_road()
   else:change("play")
  "verdict":
   if w.march_id>=0:
    var old_id=w.march_id
    w.decide_march(i)
    build()
    save_game()
    dialogue('read',Company.TITLES[old_id],Company.AFTER[old_id]+Company.RESULT[old_id][i])
   else:decide(i)
  "promise":
   if i==0:
    w.pledge(contact)
    save_game()
    notify("Bearing the token of "+Feast.NAMES[contact])
   change("play")
  "bonds":
   if i<3:
    if i in w.met:w.pledge(i)
    else:notify("Speak with "+Feast.NAMES[i]+" at the fire.")
   if i==3:w.token=-1
   change("play")
   save_game()
  "title":
   match i-int(saved):
    -1:restore_game()
    0:
     if saved and not confirm:confirm=true
     else:change("origins")
    1:previous="title";change("settings")
    2:open_slots()
    3:shutdown()
  "pause":
   match i:
    0:change("play")
    1,2,4:previous="pause";change({1:"gear",2:"ledger",4:"settings"}[i])
    3:change("controls")
    5:
     if w.trial>=0:w.trial=-1;w.roam(w.posted);build();save_game();change("play");return
     if w.ford>=0:w.respawn();build();change('play');return
     if w.march_id>=0 and w.procession:w.respawn();build();change('play');return
     if w.march_id>=0:w.march_id=-1;w.rebellion=false;w.enter_home();build();save_game();change('play');return
     if w.rebellion:w.travel(0,1);build();save_game();change("play");return
     if w.home:change("play");return
     if not confirm:confirm=true
     else:w.die();save_game();change("play")
    6:save_game();change("title")
  "camp":
   match i:
    0:change("play")
    1,2,3:
     if w.upgrade(i-1):music.play("level");save_game()
     else:notify("Not enough ash or at maximum.")
    4:
     if w.flame<5 and w.coins>=180+w.flame*120:
      w.coins-=180+w.flame*120
      w.flame+=1
      music.play("level")
      save_game()
     else:notify("Not enough ash or at maximum.")
    5:change("travel")
    6,7:previous="camp";change("gear" if i==6 else "ledger")
    8:
     w.roam(w.posted)
     build()
     change("play")
     save_game()
  "travel":
   if w.fort_active:
    if i>=w.keep.fires.size():change('camp');return
    w.keep.camp=w.keep.fires[i]
    w.respawn()
    change('play')
    build()
    save_game()
    return
   if w.drowned:
    if i==w.tides.fires.size():change('camp');return
    w.tides.camp=w.tides.fires[i]
    w.respawn()
    change('play')
    build()
    save_game()
    return
   if w.crossing:
    if i==w.road.fires.size():change('camp');return
    w.road.camp=w.road.fires[i]
    w.respawn()
    change('play')
    build()
    save_game()
    return
   if i==w.camps.size():change("camp")
   else:
    var c=w.camps[i]
    w.travel(int(c/2),c%2)
    build()
    change("play")
    save_game()
  "gear":
   if i<3:w.style=i
   elif i==8:change(previous)
   elif i in [6,7]:
    var which=w.weapon if i==6 else w.armor
    var total=8 if i==6 else 3
    for j in total:
     which=(which+1)%total
     if w.unlocked(which):break
    if i==6:w.weapon=which;avatar.equip(which)
    else:w.armor=which;avatar.regalia(which)
    if not w.axe and not w.verdict and not w.relics.size():notify("Find the mines, vaults or palace first.")
   elif i-3 in w.chests:w.oath=i-3
   else:notify("Find the blue coffer in "+Story.NAMES[i-3])
  "settings":
   match i:
    0:quality=(quality+1)%3;graphics()
    1:press(KEY_F11)
    2:press(KEY_M)
    3:mouse=0.0014 if mouse>0.004 else mouse+0.0006
    4:w.aid=not w.aid
    5:show_fps=not show_fps
    6:ink.visible=not ink.visible
    7:blood_on=not blood_on
    8:change(previous)
  "judgment":
   w.verdict=i+1
   w.armor=2
   w.weapon=2
   avatar.equip(2)
   avatar.regalia(2)
   save_game()
   dialogue("mercy","Istra    /    The Bought Crown",Drama.FORGIVE if i==0 else Drama.EXECUTE)
  "choice":
   if i==2:change("play")
   elif i==0 or (i==1 and w.books.size()==6) or (i==3 and w.redeemed()):
    w.ending=3 if i==3 else i+1
    save_game()
    music.play("victory")
    dialogue("end","The price of silence",Drama.END_C if i==3 else (Story.END_A if i==0 else Story.END_B))
  "credits":
   if i==0:new_game(true)
   elif i==2 and w.after():
    build()
    if w.dismissed:dialogue("lastfilm","",[""])
    else:dialogue("read","Beyond the bell",mirrors.Tale.INTRO[w.ending-1])
    save_game()
   else:change("title")
func graphics():
 get_viewport().scaling_3d_scale=[0.73,1.0,1.0][quality]
 get_viewport().msaa_3d=Viewport.MSAA_2X if quality==2 else Viewport.MSAA_DISABLED
func held(k):return Input.is_key_pressed(k)
func axis(i):
 var v=Input.get_joy_axis(pad_id,i)
 return v if abs(v)>0.18 else 0.0
func _physics_process(dt):
 if practice>=0 and (not w.arena or w.dead):return
 if closing or mode!="play" or testing or benchmark:return
 if w.focus==null:yaw-=axis(JOY_AXIS_RIGHT_X)*dt*3
 pitch=clampf(pitch+axis(JOY_AXIS_RIGHT_Y)*dt*2,-0.18,0.98)
 var move=Vector3(int(held(KEY_D))-int(held(KEY_A))+axis(JOY_AXIS_LEFT_X),0,int(held(KEY_S))-int(held(KEY_W))+axis(JOY_AXIS_LEFT_Y)).limit_length().rotated(Vector3.UP,yaw)
 var a=buffer if ttl>0 else ""
 var edge=a!=""
 ttl-=dt
 if not a:
  if held(KEY_K) or Input.is_mouse_button_pressed(2) or axis(JOY_AXIS_TRIGGER_RIGHT)>0.45:a="heavy"
  elif held(KEY_J) or Input.is_mouse_button_pressed(1) or Input.is_joy_button_pressed(pad_id,JOY_BUTTON_RIGHT_SHOULDER):a="light"
 var aim=move if move.length()>0 else Vector3.FORWARD.rotated(Vector3.UP,yaw)
 if w.focus!=null:aim=(w.focus.at-w.at).normalized()
 elif a in ["light","heavy","art"]:
  var near=w.closest(4.6)
  if near!=null and aim.dot((near.at-w.at).normalized())>0.1:aim=(near.at-w.at).normalized()
 if space_age>=0.:space_age+=dt
 w.tick(dt,move,aim,a,(trial_keys and held(KEY_SHIFT)) or held(KEY_L) or held(KEY_CTRL) or Input.is_joy_button_pressed(pad_id,JOY_BUTTON_LEFT_SHOULDER),(space_age>=.22 if trial_keys else held(KEY_SHIFT)) or Input.is_joy_button_pressed(pad_id,JOY_BUTTON_LEFT_STICK),edge)
 if w.used:buffer=""
 consume()
 if w.over:frontier.advance(dt)
func consume():
 for e in w.events:
  var id=e[0]
  if id=='checkpoint_ford':
   save_game()
   continue
  if id=='retreat':
   w.reclaim_closed_mission()
   w.ford=8
   w.procession=true
   w.respawn()
   build()
   save_game()
   return
  if id=='home_ford':
   w.reclaim_closed_mission()
   for friend in 3:
    if friend not in w.met:w.met.append(friend)
   w.ford=-1
   w.rebellion=false
   w.enter_home()
   build()
   save_game()
   dialogue('intro','After Red Ford',Drama.PAST)
   return
  if practice>=0:
   if id in ['victory','roar','death','laststand']:continue
   if id=='hurt':drill_hits+=1
  if w.fort_active or w.over or w.north or w.under:e[1]=lifted(e[1])
  if id=='fort_fire':
   change('camp')
   continue
  if id=='fort_read':
   dialogue('read',FortBook.NAMES[w.fort.current],FortBook.TALES[w.fort.current])
   save_game()
   continue
  if id=='fort_choice':
   change('debt')
   music.play('victory')
   save_game()
   continue
  if id=='fort_lord':
   if not w.keep.has('shown'):w.keep.shown=[]
   if w.fort.current not in w.keep.shown:
    w.keep.shown.append(w.fort.current)
    sync(0.016)
    dialogue('creditor','',[''])
    save_game()
    continue
   music.scene(1,true)
   music.play('roar')
   continue
  if id=='fort_end':
   w.keep.closing=true
   save_game()
   dialogue('settlement','',[''])
   return
  if id=="sign":
   signs.invoke(w.order_id,e[3],e[1],lifted(e[2]))
   vigil.effect(w.order_id,e[3])
   continue
  if id=='tide_choice':
   music.play('victory')
   change('toll')
   save_game()
   continue
  if id=='tide_read':
   dialogue('read',TideBook.NAMES[w.tide.current],TideBook.TALES[w.tide.current])
   save_game()
   continue
  if id=='tide_king':
   if not w.tides.has('shown'):w.tides.shown=[]
   if w.tide.current not in w.tides.shown:
    w.tides.shown.append(w.tide.current)
    sync(0.016)
    dialogue('seaking','',[''])
    save_game()
    continue
   music.play('roar')
   music.scene(1,true)
   continue
  if id=='tide_end':
   w.tides.closing=true
   save_game()
   dialogue('pearlend','',[''])
   return
  if id=='exile_end':
   w.road.leaving=true
   change('ransom')
   save_game()
   return
  if id=='exile_read':
   dialogue('read',ExileBook.NAMES[w.exile.current],ExileBook.STORIES[w.exile.current])
   save_game()
   continue
  if id=='exile_king':
   if not w.road.has('shown'):w.road.shown=[]
   if w.exile.current not in w.road.shown:
    w.road.shown.append(w.exile.current)
    sync(0.016)
    dialogue('cityking','',[''])
    save_game()
    continue
   music.scene(2,true)
   music.play('roar')
   notify(ExileBook.BOSSES[int(w.exile.current/6)])
   continue
  if id=='march_won':
   music.play('victory')
   change('verdict')
   continue
  if id=="sanction":
   music.play("victory")
   change("oath")
   save_game()
   continue
  if id=="released":
   mirrors.refresh()
   music.play("victory")
   save_game()
   continue
  if id=="judgment":
   mirrors.populate()
   sync(0.016)
   music.scene(2,true)
   if w.hollow.current not in w.after_seen:
    w.after_seen.append(w.hollow.current)
    mirrors.intro()
   continue
  if id.begins_with("rune"):
   magic.mark(int(id.right(1)),e[1],e[2])
   continue
  if id=="arc":magic.arc(e[1],lifted(e[2]));continue
  if id=="district":
   music.play("rest")
   continue
  if id=="district_clear":
   cityview.refresh()
   save_game()
   music.scene(1,false)
   music.play("victory")
   notify("District secured    /    Read the blue record")
   continue
  if id=="technique":
   arts.unleash(w.art_id,e[1],e[2])
   music.play("roar" if w.art_id==7 else "heavy")
   shake=0.14
   continue
  if id=="bell":music.play("rest");continue
  if id=="triumph":
   change("verdict")
   music.play("victory")
   continue
  if id=="frenzy":
   music.play("roar")
   fx.emit("cast",e[1],e[2])
   shake=0.28
   continue
  if id=="echo":
   music.play("bolt")
   fx.emit("bolt",e[1],e[2])
   continue
  if blood_on and not w.fort_active and not w.under and not w.over and not w.north and id in ["hit","kill","hurt"]:blood.wound(e[1],e[2],id=="kill")
  if id in ["light","heavy","roll","cast","hit","kill","parry","slam","death","heal","bolt"]:fx.emit(id,e[1],e[2])
  if id=="enemy":fx.emit("light",e[1],e[2])
  if id not in ["light","heavy"]:music.play({"enemy":"light","heal":"drink"}.get(id,id.trim_suffix("_s")))
  if id in ["hit","parry","slam","hurt","kill"]:shake=0.095 if id=="hit" else 0.19
  if id=="hurt":hurt=0.35
  if id=="rupture":
   fx.emit("kill",e[1],Vector3.UP)
   music.play("heavy")
  if id=='laststand' and w.bell_stage()==2:
   sync(0.016)
   dialogue('laststand','',[''])
   continue
  if id=="roar":
   music.scene(w.scenery(),true)
   if w.north and w.arena and w.city.current%8==7 and w.city.current not in w.winter_seen and not benchmark:
    w.winter_seen.append(w.city.current)
    cityview.populate()
    sync(0.016)
    dialogue("winterking","",[""])
   if not w.fort_active and w.bell_stage()<2 and not w.drowned and not w.crossing and w.trial<0 and not w.under and not w.north and not w.rebellion and not w.over and w.vault<0 and w.zone not in w.seen and not benchmark:
    w.seen.append(w.zone)
    if w.zone==3:dialogue("duel",Story.BOSSES[3],Drama.CHALLENGE)
    else:dialogue("duel",Story.BOSSES[w.zone],[Drama.TAUNTS[w.zone] if w.zone<3 else "The dead have teeth. The mine has learned to use them."])
  if id=="victory":
   music.scene(w.scenery(),false)
   if w.vault>=0:
    vault_prize()
    notify("Keeper slain   /   Claim the relic at the altar")
    save_game()
    continue
   if w.over:
    if w.quest_step==1 and w.chapter() in w.recovered and w.at.distance_to(w.shrine_for(w.chapter()))<28:notify("The memory is yours. Approach the altar.")
    elif w.rune>=0:notify("Great rune   /   "+w.RUNES[w.rune])
    save_game()
    continue
   notify("Oath severed   /   Enter the golden rift")
   prop(4 if w.zone<3 else 7,0,-104)
   raise_banner()
   if w.zone==3 and not w.verdict:change("judgment")
   if w.zone==4 and not w.reward:
    w.reward=true
    w.flame=mini(5,w.flame+1)
    notify("The furnace in its belly tempers your blade.")
  if id in ["victory","death","kill"]:save_game()
func _process(dt):
 if closing:return
 if practice>=0 and mode=='play':
  if w.arena and not w.dead:drill_time+=dt
  drill_damage=w.foes.back().cap-maxf(0,w.foes.back().hp)
 battle_music(dt)
 if not testing and not benchmark and get_window().has_focus():w.record_time(dt,mode,movie!=null,suspended)
 clock+=dt
 menu_time+=dt
 life-=dt
 if mode=="play":banner-=dt
 shake=move_toward(shake,0,dt*0.85)
 hurt=move_toward(hurt,0,dt)
 sync(dt)
 hud.queue_redraw()
func sync(dt):
 if movie!=null:
  film_tick(dt)
  return
 if rebel_scene!=null:rebel_scene.update_scene()
 if ruins!=null:ruins.update_scene()
 if surf!=null:surf.update_scene()
 if walls!=null:walls.update_scene()
 if court_art!=null:
  var act_id=w.bell_stage()
  court_art.pulse(3 if w.cleared[2] else act_id,clock)
  if god_model!=null and act_id>0 and act_id!=stage_seen:
   stage_seen=act_id
   god_model.ascend(act_id)
 if cityview!=null:cityview.tick()
 if mirrors!=null and w.under:mirrors.populate()
 var look_id=order_selection if mode=="origins" else w.order_id
 if dressed!=look_id:
  if dressed>=0:clothing.strip()
  clothing.dress(avatar,look_id)
  dressed=look_id
 if active_rune!=w.weapon*10+w.inlays[w.weapon]:
  active_rune=w.weapon*10+w.inlays[w.weapon]
  magic.aura(w.inlays[w.weapon],avatar.blade)
 if ambient!=null:ambient.mix(3 if w.vault>=0 else (0 if w.at.z< -170 else (2 if w.at.z>170 else 1)),w.gallop if w.mounted else 0.0,muted or mode!="play")
 avatar.position=lifted(w.at)
 avatar.visible=true
 avatar.rotation.y=lerp_angle(avatar.rotation.y,atan2(-w.face.x,-w.face.z),minf(1,dt*19))
 if furious!=(w.rage>0):
  furious=w.rage>0
  avatar.frenzy(furious)
 if w.pose=="art":avatar.technique(w.art_id,w.p,clock)
 elif w.weapon==0 and w.pose in ["light","heavy"] and w.sword_beat!="":avatar.animate(w.sword_beat,w.p,clock)
 else:avatar.animate("cast" if w.pose=="prayer" else w.pose,w.p,clock)
 if companion!=null:
  companion.visible=not w.mounted
  companion.position=lifted(w.ally)
  var delta=w.ally-last_ally
  var look=w.ally_enemy.at-w.ally if w.ally_enemy!=null else w.at-w.ally
  companion.rotation.y=atan2(-look.x,-look.z)
  var striking=w.ally_clock>2.9
  companion.animate("strike" if striking else ("run" if delta.length()>0.001 else "idle"),(3.5-w.ally_clock)/0.6 if striking else fmod(clock*1.3,1),clock)
  last_ally=w.ally
 for i in party.size():
  var friend=party[i]
  var v=w.at-friend.position
  friend.rotation.y=atan2(-v.x,-v.z)
  friend.animate("dead" if mode=="night" and page>=2 else "idle",1.0 if mode=="night" else fmod(clock,1),clock+i)
 for i in actors.size():
  var n=actors[i]
  var e=w.foes[i]
  n.visible=mode not in ["intro","title"] and (e.hp>0 or e.p<1) and w.at.distance_to(e.at)<58
  if not n.visible:continue
  n.position=lifted(e.at)+Vector3.UP*e.get("air",0.0)
  n.rotation.y=atan2(-e.face.x,-e.face.z)
  if e.at.distance_to(w.at)<30:n.animate(e.pose,e.p,clock+i*0.38)
 while orbs.size()<w.shots.size():
  var mesh=MeshInstance3D.new()
  mesh.mesh=SphereMesh.new()
  mesh.scale=Vector3.ONE*0.43
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color.ORANGE_RED
  mat.emission_enabled=true
  mat.emission=Color("ff5010")
  mat.emission_energy_multiplier=7
  mesh.material_override=mat
  scene.add_child(mesh)
  orbs.append(mesh)
 for i in orbs.size():
  orbs[i].visible=i<w.shots.size()
  if orbs[i].visible:orbs[i].position=lifted(w.shots[i].at)+Vector3.UP
 while warning_rings.size()<w.marks.size():
  var ring=MeshInstance3D.new()
  var tor=TorusMesh.new()
  tor.inner_radius=0.965
  tor.outer_radius=1.0
  ring.mesh=tor
  var glow=StandardMaterial3D.new()
  glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  glow.albedo_color=Color(4.0,0.28,0.04)
  ring.material_override=glow
  scene.add_child(ring)
  warning_rings.append(ring)
 for i in warning_rings.size():
  var ring=warning_rings[i]
  ring.visible=i<w.marks.size()
  if ring.visible:
   ring.position=lifted(w.marks[i].at)+Vector3.UP*0.09
   ring.scale=Vector3.ONE*w.marks[i].radius
 echo.visible=false
 if w.over:frontier.render()
 var center=lifted(w.at)+Vector3.UP*(2.35 if w.mounted else 1.45)
 if w.home and w.past:
  echo.visible=true
  echo.position=Vector3(1,0,-10)
  echo.rotation.y=PI
  echo.animate("idle",fmod(clock,1),clock)
  being.visible=mode=="night"
  if being.visible:being.intensity=clampf(0.57+page*0.23+menu_time*0.17,0,1)
 if mode in ["intro","duel","mercy","end","talk","friend","night"]:
  cinematic()
  return
 if mode=="origins":
  avatar.rotation.y=PI+0.24*sin(clock*0.54)
  camera.position=w.at+Vector3(-1.31,1.25,2.22)
  camera.look_at(w.at+Vector3(-1.31,1.08,0))
  return
 if mode=="title":
  avatar.rotation.y=PI-0.33
  camera.position=w.at+Vector3(-1.05+sin(clock*0.18)*0.18,1.26,2.85)
  camera.look_at(w.at+Vector3(-0.94,1.17,0))
  return
 if w.focus!=null:
  var dir=w.focus.at-w.at
  yaw=lerp_angle(yaw,atan2(-dir.x,-dir.z),minf(1,dt*8))
  if w.focus.k>=3:center.y=lifted(w.at).y+(2.55 if w.over else 1.95)
 var offset=Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)
 var distance=(8.35 if w.arena or w.mounted else 5.85) if w.over else (6.15 if w.arena else 5.28)
 for i in range(5,32):
  var probe=center+offset*i*0.2
  if w.home or w.trial>=0 or practice>=0:continue
  if w.fort_active:
   var level=Vector3(probe.x,0,probe.z)
   if w.fort.bound(level).distance_to(level)>0.08:distance=minf(distance,maxf(0.8,i*0.2-1.15));break
   continue
  if w.drowned:
   var deck=Vector3(probe.x,0,probe.z)
   if w.tide.bound(deck).distance_to(deck)>0.08:distance=minf(distance,maxf(0.8,i*0.2-0.5));break
   continue
  if w.crossing:
   var ground=Vector3(probe.x,0,probe.z)
   if w.exile.bound(ground).distance_to(ground)>0.08:distance=minf(distance,maxf(0.8,i*0.2-0.5));break
   continue
  if w.under:
   var flat_probe=Vector3(probe.x,0,probe.z)
   if w.hollow.bound(w,flat_probe,false).distance_to(flat_probe)>0.08:distance=minf(distance,maxf(0.76,i*0.2-0.55));break
   continue
  if w.vault>=0:
   if not w.maze.passable(probe):distance=minf(distance,maxf(0.68,i*0.2-1.63));break
   continue
  if not w.north and not w.over and not w.rebellion and (abs(probe.x)>15.98 or probe.z>9.85 or probe.z< -109.9):
   distance=minf(distance,i*0.2);break
  for col in w.obstacles:
   if Vector3(probe.x,0,probe.z).distance_to(Vector3(col.x,0,col.z))<col.y+0.24:distance=minf(distance,maxf(0.82,i*0.2-0.24))
 camera.position=center+offset*distance+Vector3(sin(clock*230),cos(clock*320),0)*shake
 if w.over:camera.position.y=maxf(camera.position.y,frontier.Land.height(camera.position.x,camera.position.z)+0.5)
 if w.drowned:camera.position.y=maxf(camera.position.y,w.tide.water+0.48)
 camera.look_at(center)
 if w.ford>=0:rebel_scene.establish(camera,center)
 if w.drowned:
  var eye=Vector3(camera.position.x,0,camera.position.z)
  for prop_node in surf.props.values():
   if prop_node.kind==4:continue
   var foot=prop_node.position
   var along=(foot-w.at).dot((eye-w.at).normalized())
   prop_node.visible=along<0 or Geometry3D.get_closest_point_to_segment(foot,w.at,eye).distance_to(foot)>1.4
 avatar.visible=distance>1.17
func cinematic():
 var drift=1.0-exp(-menu_time*0.52)
 var pivot=w.at+Vector3.UP*1.36
 var angle=Vector3(1,0.25,3)
 if mode=="night":
  pivot=Vector3(0,11,-24)
  angle=Vector3(1.4,-8,32-5*drift)
  if page in [1,5]:pivot=echo.position+Vector3.UP*1.62;angle=Vector3(-1.45,-0.43,2.32)
  if page==2:pivot=party[0].position+Vector3.UP*0.67;angle=Vector3(2,1.1,2)
  if page>=6:pivot=w.at+Vector3.UP;angle=Vector3(-2,0.22,2);avatar.animate("hurt",0.4,clock)
 elif mode=="friend":
  avatar.visible=false
  var person=party[contact]
  pivot=person.position+Vector3.UP*1.37
  angle=(w.at-person.position).normalized()*2.3+Vector3.UP*0.26
  if angle.length()<1:angle=Vector3(0.4,0.28,2.4)
 elif mode=="intro":
  echo.visible=page<5
  echo.position=Vector3(-1.65,0,5.7)
  echo.rotation.y=PI+0.34
  echo.animate("idle",fmod(clock,1.0),clock)
  avatar.rotation.y=0.35
  match page:
   0:pivot=Vector3(-1.02,1.24,6.9);angle=Vector3(4.8,0.54,1)
   1:pivot=echo.position+Vector3.UP*1.88;angle=Vector3(0.82,0.04,1.52)
   2:pivot=w.at+Vector3.UP*1.53;angle=Vector3(-1.1,0.26,-1.85)
   3:pivot=Vector3(0,2,-17);angle=Vector3(6,7,12)
   4:pivot=echo.position+Vector3.UP*1.53;angle=Vector3(-0.48,-0.68,2.42)
   5:pivot=w.at+Vector3.UP*0.67;angle=Vector3(-1.9,-0.23,-2.21);avatar.animate("hurt",0.5,clock)
 elif mode=="duel":
  var boss=w.foes.back()
  var height=[3.8,4.0,5.0,2.3,4.2][w.zone]
  pivot=boss.at+Vector3.UP*height*0.62
  angle=Vector3(1.1 if page!=1 else -1.6,-height*0.28,height*(1.08 if page==0 else 0.85))
  actors.back().rotation.y=PI
  actors.back().animate("wind",minf(drift,0.76),clock)
 elif mode=="talk":
  var pos=find_prop(3 if w.zone<3 else 8)
  avatar.visible=false
  pivot=pos+Vector3.UP*1.36
  angle=Vector3(0.86 if page!=1 else -0.85,0.22,2.27)
 elif mode=="mercy":
  echo.visible=w.verdict==1
  echo.position=w.foes.back().at
  echo.rotation.y=PI
  echo.animate("hurt",0.49,clock)
  actors.back().visible=w.verdict==2
  pivot=echo.position+Vector3.UP*1.15
  angle=Vector3(2.7,0.52,2.9)
 else:
  echo.visible=w.ending==3 and page<2
  echo.position=w.at+Vector3(-1.95,0,0)
  echo.animate("idle",0.0,clock)
  pivot=w.at+Vector3(-0.8,1.46,0)
  angle=Vector3(2.8,0.14+page*0.9,4.5+page*1.4)
 camera.position=pivot+angle*(1.0-0.17*drift)+Vector3.RIGHT*(drift-0.5)*0.41
 camera.look_at(pivot)
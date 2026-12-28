extends Node3D
# Keep save IDs stable. Cinematic casting is independent of playable styles.
const CAST=['asmongold','tectone','esfand','xqc','emiru','extraemily']
const STYLES=[0,3,2]
const NAMES={0:'Asmongold',3:'xQc',2:'Esfand'}
const KITS={0:'Greatsword · Wardbreak',3:'Bow · ranged interruption',2:'Shield & morningstar · counter'}
const MOTOR=preload('res://hero_motor.gd')
const KEYS={'north':[KEY_W,KEY_UP],'south':[KEY_S,KEY_DOWN],'west':[KEY_A,KEY_LEFT],'east':[KEY_D,KEY_RIGHT],'light':[KEY_J],'heavy':[KEY_K],'guard':[KEY_L],'dodge':[KEY_SPACE],'special':[KEY_U],'interact':[KEY_E,KEY_F],'ward':[KEY_E],'swap':[KEY_TAB],'style_1':[KEY_1],'style_2':[KEY_2],'style_3':[KEY_3],'pause_game':[KEY_ESCAPE],'skip':[KEY_ENTER]}
var state='boot'
var p=preload('res://progress.gd').new()
var save_path='user://campaign.json'
var story
var chapters:Array
var chapter:Dictionary
var obj:Dictionary={}
var ui
var film
var sound
var room
var stage
var player
var skin
var trail:Node3D
var escape_leg:int=0
var escape_marks:Array[Vector3]=[]
var pet
var camera=Camera3D.new()
var beacon:Node3D
var enemies:Array=[]
var foes_started=false
var escort_started=false
var closing=false
var message=''
var message_time=0.0
var walking_time=0.0
var cinema_actor
var cinema_partner
var film_extras:Array=[]
var clock=0.0
const DISC=preload('res://discipline.gd')
const FIELD_OPS=['exp_rescue','exp_rescue','exp_belfry','exp_belfry','exp_mirror','exp_mirror','exp_crown','exp_crown']
var expedition
var tableau
var spectacle
var perks:Dictionary={}
var last_wall_tick:int=0
var mouse_attacks=preload('res://mouse_attacks.gd').new()
var cross=preload('res://crossover.gd').new()
var buffered_style=-1
func _input(event:InputEvent):
	mouse_attacks.capture(event,state=='play');cross.capture(event,state=='play' and p.hero==0)
func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and cross!=null:cross.clear_input()
func module(s): return load('res://'+s+'.gd').new()
func _ready():
	for act in KEYS:
		if not InputMap.has_action(act): InputMap.add_action(act)
		for k in KEYS[act]:
			var ev=InputEventKey.new(); ev.physical_keycode=k; InputMap.action_add_event(act,ev)
	story=load('res://story.gd'); chapters=story.chapters(); ui=module('interface'); add_child(ui); ui.chosen.connect(choose); film=module('film'); add_child(film); sound=module('sound'); add_child(sound); sound.setup(); add_child(camera); camera.fov=55; camera.current=true
	build_room(0); title()
func title():
	state='title'; ui.show_title(FileAccess.file_exists(save_path)); camera.position=Vector3(4,2.5,9); camera.look_at(Vector3(0,1,-4))
func build_room(n:int):
	if is_instance_valid(room): remove_child(room); room.queue_free()
	enemies.clear(); film_extras.clear(); pet=null; trail=null; escape_marks.clear(); chapter=story.resolve_chapter(n,p.flags); room=Node3D.new(); add_child(room)
	expedition=null; spectacle=null; perks=DISC.effects(p.flags); make_stage(n)
	cross.cooldown=0;buffered_style=-1;var pair=cross.equip(room,null,CAST[p.hero]);player=pair[0];skin=pair[1];player.position=Vector3(0,0,6)
	beacon=Node3D.new(); room.add_child(beacon); var ring=MeshInstance3D.new(); var m=TorusMesh.new(); m.inner_radius=.58; m.outer_radius=.77; m.rings=24; m.ring_segments=8; ring.mesh=m; var mat=StandardMaterial3D.new(); mat.albedo_color=Color('#f7ce81'); mat.emission_enabled=true; mat.emission=Color('#db8b31'); ring.material_override=mat; beacon.add_child(ring); beacon.hide(); sound.region(n)
func model(id:String,parent:Node):
	var m=module('heroes' if id in CAST else 'rivals'); parent.add_child(m); m.setup(id); m.set_meta('speaker',id); return m
func make_stage(n:int):
	stage=module('world'); room.add_child(stage); stage.setup(n)
	tableau=module('tableaux'); room.add_child(tableau); tableau.setup(n,chapter,p.flags)
func erase_node(node):
	if is_instance_valid(node): node.get_parent().remove_child(node); node.free()
func enter_operation():
	beacon.hide(); erase_node(tableau); tableau=null; erase_node(stage); stage=null
	if is_instance_valid(pet): erase_node(pet); pet=null
	expedition=module(FIELD_OPS[p.chapter]); room.add_child(expedition); expedition.setup(p.chapter,p.flags); player.position=expedition.spawn(); follow_camera(1)
func finish_operation():
	p.flags['expedition.%d'%p.chapter]=true; p.saved_hp=player.hp; remember_hp(); save_checkpoint(); erase_node(expedition); expedition=null; make_stage(p.chapter)
	for j in chapter.objectives.size(): tableau.cleared(j)
	player.position=chapter.objectives[-1].at; follow_camera(1); begin_film(true)
func remember_hp():
	p.flags['checkpoint.max_hp']=player.max_hp
	if p.get('saved_max_hp')!=null: p.set('saved_max_hp',player.max_hp)
func save_checkpoint():
	if not p.save_to(save_path): say('Checkpoint could not be written to this device.',6)
func begin(resume:bool):
	if not resume: p.fresh(); save_checkpoint()
	elif not p.restore(save_path): title(); return
	else: migrate_style()
	if p.credits: credits(); return
	load_chapter(true)
func migrate_style():
	# Old v1 files had six IDs and some had no checkpoint durability scale.
	# Capture the original denominator before remapping or a subsequent retry.
	if p.saved_hp>0 and p.saved_max_hp<=0:
		p.saved_max_hp=float(p.flags.get('checkpoint.max_hp',MOTOR.STATS[CAST[p.hero]][0]))
	if p.hero not in STYLES: p.hero=STYLES[0]
func load_chapter(with_film:bool):
	build_room(p.chapter); p.objective=clampi(p.objective,0,chapter.objectives.size())
	if p.objective>0: player.position=chapter.objectives[p.objective-1].at+Vector3(0,0,1.5)
	if p.saved_hp>0:
		var recorded_max=float(p.flags.get('checkpoint.max_hp',player.max_hp)); var ratio=p.saved_hp/maxf(1,recorded_max)
		if p.has_method('health_ratio_for'): ratio=p.call('health_ratio_for',player.max_hp,recorded_max)
		player.hp=player.max_hp*clampf(ratio,.55,1)
	for j in p.objective: tableau.cleared(j)
	follow_camera(1); prepare_objective(); if with_film and p.objective==0: begin_film(false)
func actor_id(who:String)->String:
	var k=who.to_lower().replace(' ','').replace(':',''); if k=='hasan': return 'hasanabi'
	return k if k in CAST or k in ['ludwig','kaya','mizkif','pokimane','hasanabi'] else ''
func begin_film(end:bool):
	closing=end; state='film'; beacon.hide(); var beats=chapter.closing if end else chapter.opening; cinema_actor=skin; cinema_partner=null
	var speakers:Array=[]
	for b in beats:
		var id=actor_id(str(b.who)); if id!='' and id not in speakers: speakers.append(id)
	for i in mini(2,speakers.size()):
		var extra=model(speakers[i],room); film_extras.append(extra); extra.position=player.position+Vector3(-.85 if i==0 else .85,0,0); extra.rotation.y=PI+(0.38 if i==0 else -.38)
		if i==0: cinema_actor=extra; skin.hide()
		else: cinema_partner=extra
	film.start(camera,cinema_actor,cinema_partner,beats,p.chapter); spectacle=module('spectacle'); room.add_child(spectacle); spectacle.setup(p.chapter,end,cinema_actor,cinema_partner,p.flags); ui.show_film(film.speaker,film.subtitle)
func skip_film():
	if state=='film': film.skip(); end_film()
func end_film():
	erase_node(spectacle); spectacle=null
	for a in film_extras: a.hide(); a.queue_free()
	film_extras.clear(); skin.show(); cinema_actor=null; cinema_partner=null; follow_camera(1)
	if not closing: state='play'; beacon.show(); return
	if p.chapter==chapters.size()-1: p.credits=true; save_checkpoint(); credits(); return
	state='reward'; ui.show_panel('The company regroups','Train together. Earlier skills stay with the company.', [DISC.describe(p.flags,0),DISC.describe(p.flags,1),DISC.describe(p.flags,2)])
func prepare_objective():
	foes_started=false; escort_started=false; state='play'
	if p.objective>=chapter.objectives.size():
		if p.flags.get('expedition.%d'%p.chapter,false): begin_film(true)
		else: enter_operation()
		return
	tableau.focus(p.objective)
	obj=chapter.objectives[p.objective].duplicate(true)
	if obj.type=='escort': obj.label={0:'Secure Kaya’s route to the dry landing',2:'Secure Kaya’s route to the bell stair',6:'Secure Kaya’s route to the waiting bench'}[p.chapter]
	beacon.position=obj.at+Vector3.UP*.14; beacon.show(); say(str(chapter.brief) if p.objective==0 else str(obj.label),4.0)
func say(text:String,seconds=3.4): message=text; message_time=seconds
func pause_game():
	cross.clear_input();state='pause'; ui.show_panel('By the last light','Progress is saved at each completed objective.',['Resume','Fighting styles · switch','Return to title'])
func choose(i:int):
	match state:
		'title':
			if i==2:
				var err=get_tree().change_scene_to_file('res://defenses.tscn')
				if err!=OK: state='mode_error'; ui.show_panel('The Two Defenses','The defense scene could not be opened. Your campaign save is unchanged.',['Back'])
			elif i==0 and FileAccess.file_exists(save_path): state='confirm_new'; ui.show_panel('Begin again?','This replaces the saved journey.',['Begin new journey','Back'])
			elif i==0 or i==1: begin(i==1)
		'mode_error': title()
		'confirm_new':
			if i==0: begin(false)
			else: title()
		'pause':
			if i==1: roster()
			elif i==2: title()
			else: state='play'
		'roster':
			if i>=0 and i<STYLES.size(): switch_hero(STYLES[i])
			state='play'
		'choice':
			if i<0 or i>=obj.options.size(): return
			p.flags[obj.flag]=i; sound.play_cue('choice'); advance_objective()
		'reward':
			DISC.grants(p.flags,p.chapter,i); p.training=['iron','mercy','wind'][clampi(i,0,2)]; p.chapter+=1; p.objective=0; p.saved_hp=-1; save_checkpoint(); load_chapter(true)
		'dead': load_chapter(false)
		'credits': title()
func credits():
	state='credits'; sound.play_cue('victory'); ui.show_credits(str(story.ending(p.flags))+'\n\nAFTERSIGNAL  /  The Double Knock\nA fictional fantasy ensemble.\nActive campaign time: %d min %02d sec.'%[floori(p.active_seconds/60),int(p.active_seconds)%60])
func roster():
	state='roster'; var buttons:Array=[]
	for id in STYLES: buttons.append(NAMES[id]+'   /   '+KITS[id])
	ui.show_panel('Fighting styles','1 Asmongold   /   2 xQc   /   3 Esfand. Tab cycles. Finish your move before switching. Health and stamina carry over.',buttons)
func switch_hero(i:int):
	if i not in STYLES:return
	if i==p.hero:buffered_style=-1;return
	if player.action not in ['idle','run','guard']:
		buffered_style=i;say('Switch after recovery.',1.2); return
	p.hero=i;buffered_style=-1;var pair=cross.equip(room,player,CAST[i]);player=pair[0];skin=pair[1]; say(NAMES[i]+' · '+KITS[i])
func advance_objective():
	var line=str(obj.get('line','')); var who=str(obj.get('speaker','')); tableau.cleared(p.objective); p.objective+=1; if obj.type=='fight': player.hp=minf(player.max_hp,player.hp+player.max_hp*perks.heal_on_clear)
	p.saved_hp=player.hp; remember_hp(); save_checkpoint(); prepare_objective(); if line!='': say(who+' — '+line,5)
func blocked(pos:Vector3)->bool: return not expedition.passable(pos) if is_instance_valid(expedition) else not stage.passable(pos)
func player_blocked(pos:Vector3)->bool:
	if blocked(pos): return true
	for e in enemies:
		if e.id=='mizkif' and e.motor.wall_blocks(pos): return true
	return false
func clear_strike(from:Vector3,to:Vector3)->bool:
	var n=maxi(1,ceili(from.distance_to(to)/.2))
	for i in range(1,n):
		if player_blocked(from.lerp(to,float(i)/n)): return false
	return true
func spawn_wave():
	foes_started=true; var ids:Array=obj.foes.duplicate(); if ids.is_empty(): ids=['husk']
	for i in ids.size():
		var id=str(ids[i]); var f=module('foes'); room.add_child(f); var pos=Vector3(clampf(obj.at.x+((i%3)-1)*1.8,-7,7),0,obj.at.z-2.2-floorf(i/3.0)*1.6); if blocked(pos): pos.x=0
		f.position=pos; f.setup(id,p.chapter); var visual=model(id,f); enemies.append({'motor':f,'visual':visual,'id':id})
func nearest():
	var best=null; var gap=INF
	for e in enemies:
		var dist=player.position.distance_squared_to(e.motor.position); if dist<gap: best=e; gap=dist
	return best
func strike(event:Dictionary):
	if float(event.get('damage',0))<=0: return
	var kind=str(event.get('kind','light')); var dmg=float(event.damage)*float(perks.damage_mult); sound.play_cue('arrow' if p.hero==3 else ('heavy' if player.action in ['heavy','overhead','rise','slam'] else 'light'))
	for e in enemies:
		var d:Vector3=e.motor.position-player.position; var forward:Vector3=-player.transform.basis.z
		if e.get('air',0)>1.9:continue
		if d.length()>float(event.reach) or (d.length()>(.35 if event.has('beat') else .01) and forward.angle_to(d)>float(event.arc)) or not clear_strike(player.position,e.motor.position): continue
		var before=e.motor.hp; var result=e.motor.struck(dmg,kind,player.position); if float(result.get('reflect',0))>0: player.hurt(result.reflect)
		if event.has('beat') and before>e.motor.hp:
			cross.contact(event)
			if e.motor.hp>0:
				e.motor.position=cross.impact(e,event,e.motor.position,player.position,player_blocked);e.motor._clear_fx();e.motor._reset_state('idle')
		if before>0 and e.motor.hp<=0: player.hp=minf(player.max_hp,player.hp+player.max_hp*perks.finisher_heal)
		sound.play_cue('hit')
func follow_camera(dt:float):
	var dest:Vector3=player.position+Vector3(0,4.1,6.8); camera.position=camera.position.lerp(dest,clampf(dt*9,0,1)); camera.look_at(player.position+Vector3(0,1.0,-2.8))
func _physics_process(dt):
	var now=Time.get_ticks_usec(); if state=='play' and last_wall_tick>0 and get_window().has_focus(): p.active_seconds+=minf(.2,(now-last_wall_tick)*.000001)
	last_wall_tick=now
	clock+=dt
	if state=='boot': return
	if state=='film':
		if Input.is_action_just_pressed('skip') or Input.is_action_just_pressed('pause_game'): skip_film(); return
		if not film.advance(dt): end_film(); return
		spectacle.step(dt,film.subtitle); ui.show_film(film.speaker,film.subtitle); return
	if state!='play': return
	if Input.is_action_just_pressed('pause_game'): pause_game(); return
	for j in STYLES.size():
		if Input.is_action_just_pressed('style_%d'%(j+1)): switch_hero(STYLES[j]); break
	if Input.is_action_just_pressed('swap'): switch_hero(STYLES[(STYLES.find(p.hero)+1)%STYLES.size()])
	var mv=Vector3(Input.get_axis('west','east'),0,Input.get_axis('north','south')).limit_length(); var cmd={}; for k in ['light','heavy','special','dodge']: cmd[k]=Input.is_action_just_pressed(k)
	var press=mouse_attacks.take(); if press!=&"": cmd[press]=true
	cmd.guard=Input.is_action_pressed('guard');var use=Input.is_action_just_pressed('interact')
	if p.hero==0:
		cross.controls(cmd)
		var context=is_instance_valid(expedition) or (not obj.is_empty() and obj.type!='fight' and player.position.distance_to(beacon.position)<(3.4 if obj.type=='escort' else 3.3) and not escort_started)
		if Input.is_action_just_pressed('ward') and not context:cmd.special=true;use=Input.is_physical_key_pressed(KEY_F)
	simulate(dt,mv,cmd,use)
func simulate(dt:float,mv:Vector3,cmd:Dictionary,interact:bool):
	if state!='play': return
	if buffered_style>=0 and player.action in ['idle','run','guard']:switch_hero(buffered_style)
	var mission_cmd=cmd.duplicate();var previous=player.action
	if p.hero==0 and cross.stopped(dt,cmd):return
	message_time-=dt; var enemy=nearest(); var aim:Vector3=enemy.motor.position if enemy!=null else player.position-player.transform.basis.z*4; var prev=player.position
	var evt=player.step(dt,mv,cmd,aim,player_blocked); if perks.walk_mult>1.0 and player.action=='run':
		var q=player.position+(player.position-prev)*(perks.walk_mult-1); if not player_blocked(q): player.position=q
	if p.hero==0:cross.release(player,previous,evt,sound)
	skin.pose(player.action,player.phase); strike(evt)
	if mv.length_squared()>.05: walking_time+=dt; if walking_time>.43: sound.play_cue('step'); walking_time=0
	for e in enemies.duplicate():
		var f=e.motor
		if f.hp<=0: enemies.erase(e); f.hide(); f.queue_free(); continue
		var reaction=cross.react(e,dt);e.visual.position.y=e.get('air',0);e.visual.rotation.x=-.72*sin(PI*clampf(e.get('crumple',0)/.95,0,1))
		if reaction!='':e.visual.pose('hurt',1.-clampf(e.stun/.95,0,1));continue
		var ret=f.step(dt,player.position,blocked); e.visual.pose(f.action,f.phase)
		if float(ret.get('damage',0))>0:
			var s_before=player.stamina; var lost=player.hurt(ret.damage); player.stamina=minf(player.max_stamina,player.stamina+maxf(0,s_before-player.stamina)*perks.guard_refund); sound.play_cue('hit' if lost>0 else 'guard')
	if player.hp<=0: state='dead'; ui.show_panel('The signal goes dark','Return to the last objective checkpoint with your current style.',['Retry checkpoint']); return
	var in_operation=is_instance_valid(expedition); var op_result:Dictionary={}
	if in_operation:
		mission_cmd.interact=interact; op_result=expedition.step(dt,player,mission_cmd)
		if op_result.done: sound.play_cue('rescue'); finish_operation(); return
	follow_camera(dt)
	if in_operation:
		ui.show_hud({'hero':NAMES[p.hero],'chapter':chapter.title,'objective':op_result.objective,'hint':op_result.hint,'distance':roundi(op_result.distance),'hp':player.hp,'max_hp':player.max_hp,'stamina':player.stamina,'max_stamina':player.max_stamina,'foe':'','kit':KITS[p.hero]}); return
	tableau.step(dt,player.position)
	var distance:float=player.position.distance_to(beacon.position); var prompt=''; var typ=str(obj.type)
	if typ=='fight':
		if not foes_started and distance<9: spawn_wave()
		elif foes_started and enemies.is_empty(): advance_objective(); return
	elif typ=='escort':
		if not escort_started and distance<3.4:
			prompt='E · Open Kaya’s escape route'
			if interact: start_escape()
		elif escort_started:
			prompt='Clear the husk from the marked trail' if not enemies.is_empty() else 'Kaya is running for the landing'
			if tick_escape(dt): advance_objective(); return
	else:
		if distance<3.3:
			prompt='E · '+str(obj.label); if interact:
				if typ=='choice': state='choice'; ui.show_panel(str(obj.label),str(obj.line),obj.options)
				else: sound.play_cue('bell'); advance_objective()
				return
	var nearest_now=nearest(); if nearest_now!=null and str(nearest_now.motor.cue)!='': prompt=str(nearest_now.motor.cue)
	ui.show_hud({'hero':NAMES[p.hero],'chapter':str(chapter.title),'objective':str(obj.label),'hp':player.hp,'max_hp':player.max_hp,'stamina':player.stamina,'max_stamina':player.max_stamina,'foe':str(nearest_now.id).capitalize() if nearest_now!=null else '', 'foe_hp':nearest_now.motor.hp if nearest_now!=null else 0,'foe_max':nearest_now.motor.max_hp if nearest_now!=null else 1,'hint':prompt if prompt!='' else (message if message_time>0 else 'Follow the amber seal'),'distance':roundi(distance),'kit':KITS[p.hero]})

# Kaya runs to cover, then to safety once the player clears the crossing.
# The marked route is in world space; player movement never steers the dog.
func start_escape():
	escort_started=true; escape_leg=0; sound.play_cue('rescue')
	var at:Vector3=obj.at
	escape_marks.assign([at+Vector3(-at.x*.5,0,-3.5),Vector3(0,0,at.z-8)])
	pet=model('kaya',room); pet.position=at; trail=Node3D.new(); room.add_child(trail)
	var origin=at
	for mark in escape_marks:
		for j in range(1,4):
			var light=MeshInstance3D.new(); light.mesh=beacon.get_child(0).mesh; light.material_override=beacon.get_child(0).material_override
			trail.add_child(light); light.position=origin.lerp(mark,j/3.0)+Vector3.UP*.08; light.scale=Vector3(.31,.4,.31)
		origin=mark
	beacon.position=escape_marks.back()+Vector3.UP*.14; spawn_wave(); say('Kaya knows the way. Clear the husk at the crossing.',4)
func tick_escape(dt:float)->bool:
	if escape_leg==1 and not enemies.is_empty(): pet.pose('idle',fmod(clock*.6,1)); return false
	var target=escape_marks[escape_leg]; pet.look_at(target); pet.position=pet.position.move_toward(target,dt*3.4); pet.pose('run',fmod(clock*1.8,1))
	if not pet.position.is_equal_approx(target): return false
	escape_leg+=1
	if escape_leg<escape_marks.size(): return false
	erase_node(pet); pet=null; erase_node(trail); trail=null; return true

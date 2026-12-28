extends Node3D
## Two connected defenses. All movement and contacts use world coordinates.
## A warband is the opponent; the only friendly combatant is the controlled body.
const IDS=['asmongold','xqc','esfand']
const DISPLAY=['Asmongold','xQc','Esfand']
const KIT=['Greatsword  /  wide cleave','Longbow  /  ranged interruption','Morningstar  /  shield counter']
const PELT=Color('#ede4ca')
const GOLD=Color('#ecc385')
const TEAL=Color('#94d4bb')
const DIM=Color('#b7b9ac')
const KEYSET={'n':KEY_W,'s':KEY_S,'w':KEY_A,'e':KEY_D,'light':KEY_J,'heavy':KEY_K,'guard':KEY_L,'roll':KEY_SPACE,'special':KEY_U,'cycle':KEY_TAB,'one':KEY_1,'two':KEY_2,'three':KEY_3,'ward':KEY_E,'pause':KEY_ESCAPE}
const EXTRA={'n':KEY_UP,'s':KEY_DOWN,'w':KEY_LEFT,'e':KEY_RIGHT}
const DOG_PATH=[Vector2(2.6,2.0),Vector2(5.1,1.8),Vector2(7.4,-.5),Vector2(10.1,-4.1),Vector2(11.8,-6.5),Vector2(14.4,-8.3),Vector2(15.7,-11.5),Vector2(18.1,-14.2),Vector2(20.2,-17.3),Vector2(22.2,-21.2)]
var state='boot'
var mode=''
var role=0
var room:Node3D
var land
var host
var player
var skin
var dog
var camera=Camera3D.new()
var sound
var ui=CanvasLayer.new()
var hud=Control.new()
var overlay=Control.new()
var column:VBoxContainer
var title_label:Label
var name_label:Label
var goal_label:Label
var wave_label:Label
var controls_label:Label
var prompt_label:Label
var hp:ProgressBar
var stamina:ProgressBar
var progress_bar:ProgressBar
var prompt_time=0.0
var prompt_msg=''
var elapsed=0.0
var seal=12
var leaks=0
var dog_segment=1
var escape_frac=0.0
var trail_lengths:Array[float]=[]
var trail_total=0.0
var trail_distance=0.0
var previous_wave=0
var record=0
var record_path='user://keep_watch_record.cfg'
var cooldown=0.0
var step_timer=0.0
var last_hit=0.0
var banner_timer=0.0
var was_paused=false
var switch_pending=-1
var mouse_attacks=preload('res://mouse_attacks.gd').new()
var cross=preload('res://crossover.gd').new()
func _input(event:InputEvent):
	mouse_attacks.capture(event,state=='live');cross.capture(event,state=='live' and role==0)
func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and cross!=null:cross.clear_input()
var dog_tag:Label
var curtain:ColorRect
var closing_clock=0.0
var closing_origin:Transform3D
class CampaignMap extends Control:
	func _draw():
		var extent=size
		var gold=Color(.79,.65,.41,.52);var green=Color(.44,.65,.55,.42)
		for side in [0,1]:
			var cx=extent.x*(.13 if side==0 else .88);var cy=extent.y*.50
			for n in range(16):
				var path=PackedVector2Array();var r=20+n*14
				for j in range(81):
					var a=TAU*j/80;var radial=r*(1+.15*sin(3*a+.16*n)+.07*cos(5*a+.5));path.append(Vector2(cx+radial*cos(a),cy+radial*.72*sin(a)))
				draw_polyline(path,Color(.39,.46,.41,.22),1,true)
			if side==0:
				for j in range(7):
					var x=cx-65+j*20;var y=cy+15+sin(j*1.4)*13;draw_line(Vector2(x,y),Vector2(x,y-29),green,2,true);draw_polyline(PackedVector2Array([Vector2(x-7,y-9),Vector2(x,y-22),Vector2(x+7,y-9)]),green,2,true)
				draw_polyline(PackedVector2Array([Vector2(cx-40,cy-30),Vector2(cx-40,cy-52),Vector2(cx-32,cy-52),Vector2(cx-32,cy-45),Vector2(cx-22,cy-45),Vector2(cx-22,cy-54),Vector2(cx-13,cy-54),Vector2(cx-13,cy-30)]),gold,2,true)
			else:
				for xdir in [-1,1]:
					var pts=PackedVector2Array();for k in 19:pts.append(Vector2(cx+xdir*(12+k*4),cy-19-(8 if k%4 in [0,1] else 0)))
					draw_polyline(pts,gold,2,true);draw_line(pts[0],Vector2(cx+xdir*14,cy+26),gold,2,true)
func component(s:String):return load('res://'+s+'.gd').new()
func _ready():
	for k in KEYSET:
		var key='watch_'+str(k)
		if InputMap.has_action(key):continue
		InputMap.add_action(key)
		for keycode in [KEYSET[k],EXTRA.get(k,0)]:
			if keycode==0:continue
			var ev=InputEventKey.new();ev.physical_keycode=keycode;InputMap.action_add_event(key,ev)
	add_child(camera);camera.current=true;camera.fov=62
	sound=component('sound');add_child(sound);sound.setup();sound.region(2)
	add_child(ui);ui.add_child(hud);ui.add_child(overlay);hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	build_hud();var cfg=ConfigFile.new();if cfg.load(record_path)==OK:record=int(cfg.get_value('stand','wave',0))
	for i in range(1,DOG_PATH.size()):var l=DOG_PATH[i-1].distance_to(DOG_PATH[i]);trail_lengths.append(l);trail_total+=l
	select_operations()
func box(parent:Control,x:float,y:float,w:float,h:float,c:Color)->ColorRect:
	var b=ColorRect.new();parent.add_child(b);b.position=Vector2(x,y);b.size=Vector2(w,h);b.color=c;b.mouse_filter=Control.MOUSE_FILTER_IGNORE;return b
func text(parent:Control,x:float,y:float,w:float,h:float,sz:int,c:Color,words='')->Label:
	var l=Label.new();parent.add_child(l);l.position=Vector2(x,y);l.size=Vector2(w,h);l.add_theme_font_size_override('font_size',sz);l.add_theme_color_override('font_color',c);l.text=words;l.mouse_filter=Control.MOUSE_FILTER_IGNORE;return l
func bar(parent:Control,x:float,y:float,w:float,h:float,c:Color)->ProgressBar:
	var b=ProgressBar.new();parent.add_child(b);b.position=Vector2(x,y);b.size=Vector2(w,h);b.show_percentage=false;b.step=.01;b.mouse_filter=Control.MOUSE_FILTER_IGNORE;var bg=StyleBoxFlat.new();bg.bg_color=Color('#485153');var fill=StyleBoxFlat.new();fill.bg_color=c;b.add_theme_stylebox_override('background',bg);b.add_theme_stylebox_override('fill',fill);b.size=Vector2(w,h);return b
func build_hud():
	var left=box(hud,24,20,304,99,Color('#111b20e6'));box(left,0,0,3,99,GOLD);name_label=text(left,15,8,282,26,21,PELT);hp=bar(left,16,50,271,9,Color('#de9c77'));stamina=bar(left,16,65,271,5,TEAL);text(left,16,73,280,20,12,DIM,'1   Sword      2   Bow      3   Shield')
	var right=box(hud,0,20,372,99,Color('#111b20e6'));right.anchor_left=1;right.anchor_right=1;right.offset_left=-396;right.offset_right=-24;title_label=text(right,14,5,346,21,14,GOLD);goal_label=text(right,14,26,346,26,19,PELT);progress_bar=bar(right,14,59,343,6,TEAL);wave_label=text(right,14,69,346,22,14,DIM)
	var foot=box(hud,0,0,0,58,Color('#111a20df'));foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE);foot.offset_top=-62;prompt_label=text(foot,24,1,1220,29,18,PELT);controls_label=text(foot,24,32,1220,24,14,DIM,'WASD / Arrows   Move     Left click / J   Light     Right click / K   Heavy     Sword: Shift block · Space tap roll / hold sprint · E Wardbreak     Other kits: L guard · U skill · Space evade     1/2/3 or Tab   Switch     Esc   Pause')
	dog_tag=text(hud,0,0,140,26,14,TEAL,'KAYA');dog_tag.add_theme_constant_override('outline_size',4);dog_tag.add_theme_color_override('font_outline_color',Color('#122026'));dog_tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;dog_tag.hide()
	curtain=ColorRect.new();ui.add_child(curtain);curtain.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE);curtain.offset_top=-72;curtain.color=Color(.04,.07,.08,.91);curtain.mouse_filter=Control.MOUSE_FILTER_IGNORE;text(curtain,30,12,1100,45,23,PELT,'Beyond the ford, a bark answers from the trees.');curtain.hide()
func clear_panel():
	for child in overlay.get_children():overlay.remove_child(child);child.queue_free()
func panel(kicker:String,headline:String,copy:String,options:Array,callback:Callable):
	clear_panel();hud.hide();overlay.show();var shade=ColorRect.new();overlay.add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);shade.color=Color(.035,.065,.075,.78)
	if state=='select':var art=CampaignMap.new();overlay.add_child(art);art.mouse_filter=Control.MOUSE_FILTER_IGNORE;art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card=PanelContainer.new();overlay.add_child(card);card.anchor_left=.5;card.anchor_right=.5;card.anchor_top=.5;card.anchor_bottom=.5;card.offset_left=-342;card.offset_right=342;card.offset_top=-221;card.offset_bottom=221
	var style=StyleBoxFlat.new();style.bg_color=Color('#142229f5');style.border_color=Color('#b89157');style.border_width_top=3;style.content_margin_left=34;style.content_margin_right=34;style.content_margin_top=22;style.content_margin_bottom=22;card.add_theme_stylebox_override('panel',style);column=VBoxContainer.new();column.add_theme_constant_override('separation',9);card.add_child(column)
	for row in [[kicker,14,GOLD],[headline,39,PELT],[copy,19,DIM]]:
		var l=Label.new();column.add_child(l);l.add_theme_font_size_override('font_size',row[1]);l.add_theme_color_override('font_color',row[2]);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.text=row[0]
	for i in options.size():
		var b=Button.new();b.text=options[i];b.alignment=HORIZONTAL_ALIGNMENT_LEFT;b.custom_minimum_size.y=42;b.add_theme_font_size_override('font_size',18);column.add_child(b);b.pressed.connect(callback.bind(i));if i==0:b.grab_focus()
func select_operations():
	state='select';panel('AFTERSIGNAL    /    FIELD OPERATIONS','The Two Defenses','One defender at a time. Press 1 for Asmongold’s greatsword, 2 for xQc’s bow, or 3 for Esfand’s shield and morningstar. Your wounds carry across every switch.', ['I.  Alder Watch  —  buy Kaya time to escape','II.  The Hollow Keep  —  endless breach defense','Back to campaign'],menu_choice)
func menu_choice(i):
	if i==2:get_tree().change_scene_to_file('res://main.tscn');return
	start_mode('hill' if i==0 else 'breach')
func start_mode(which:String):
	curtain.hide();dog_tag.hide()
	if is_instance_valid(room):remove_child(room);room.free()
	dog=null;role=0;switch_pending=-1;cooldown=0;elapsed=0;step_timer=0;leaks=0;seal=12;previous_wave=0;last_hit=0;trail_distance=0;escape_frac=0;dog_segment=1;mode=which;room=Node3D.new();add_child(room)
	land=component('hill_watch' if mode=='hill' else 'breach_keep');room.add_child(land);land.setup();host=component('warband');room.add_child(host);host.setup(mode,land)
	cross.cooldown=0;var pair=cross.equip(room,null,IDS[role]);player=pair[0];skin=pair[1];player.position=on_land(0,5)
	if mode=='hill':dog=component('rivals');room.add_child(dog);dog.setup('kaya');dog.position=on_land(DOG_PATH[0].x,DOG_PATH[0].y)
	sound.region(2 if mode=='hill' else 6);resume();notice('Hold the uphill path. Kaya knows her way to the stream.' if mode=='hill' else 'Stand inside the broken wall. Do not let raiders reach the inner seal.',7);camera_update(1);update_hud()
func on_land(x:float,z:float)->Vector3:return Vector3(x,land.height_at(x,z),z)
func blocked(pos:Vector3)->bool:return not land.passable(pos)
func switch(index:int):
	if state!='live' or index<0 or index>=IDS.size() or index==role:return
	if cooldown>0 or player.action not in ['idle','run','guard']:switch_pending=index;return
	role=index;switch_pending=-1;cooldown=.2;var pair=cross.equip(room,player,IDS[role]);player=pair[0];skin=pair[1];notice(DISPLAY[role]+'  ·  '+KIT[role],1.5)
func notice(words:String,t:float):prompt_msg=words;prompt_time=t
func resume():state='live';overlay.hide();hud.show()
func pause_run():
	cross.clear_input();state='pause';panel('WATCH JOURNAL','Hold here','The battle is paused. Returning to the map ends this attempt.', ['Resume the defense','Restart this defense','Return to operations'],pause_choice)
func pause_choice(i):
	if i==0:resume()
	elif i==1:start_mode(mode)
	else:select_operations()
func _physics_process(dt):
	if state=='crossing':
		closing_clock+=dt;var goal=dog.position+Vector3(-4.5,2.4,5);camera.position=closing_origin.origin.lerp(goal,smoothstep(0,1.6,closing_clock));camera.look_at(dog.position+Vector3.UP*.55);dog.pose('idle',fmod(closing_clock*.6,1));land.animate(dt)
		if closing_clock>2.75 or Input.is_action_just_pressed('watch_pause') or Input.is_action_just_pressed('watch_special'):curtain.hide();finish(true)
		return
	if state=='pause' and Input.is_action_just_pressed('watch_pause'):resume();return
	if state!='live':return
	if Input.is_action_just_pressed('watch_pause'):pause_run();return
	var slot=-1
	for i in 3:
		if Input.is_action_just_pressed(['watch_one','watch_two','watch_three'][i]):slot=i
	if Input.is_action_just_pressed('watch_cycle'):slot=(role+1)%3
	if slot!=-1:switch(slot)
	var mv=Vector3(Input.get_axis('watch_w','watch_e'),0,Input.get_axis('watch_n','watch_s')).limit_length();var cmd={}
	for k in ['light','heavy','special']:cmd[k]=Input.is_action_just_pressed('watch_'+k)
	var press=mouse_attacks.take(); if press!=&"":cmd[press]=true
	cmd.guard=Input.is_action_pressed('watch_guard');cmd.dodge=Input.is_action_just_pressed('watch_roll')
	if role==0:cross.controls(cmd);cmd.special=cmd.special or Input.is_action_just_pressed('watch_ward')
	battle_step(dt,mv,cmd)
func battle_step(dt:float,mv:Vector3,cmd:Dictionary):
	if state!='live':return
	elapsed+=dt;cooldown=maxf(0,cooldown-dt);prompt_time-=dt;last_hit-=dt;banner_timer-=dt
	if switch_pending>=0 and cooldown<=0 and player.action in ['idle','run','guard']:switch(switch_pending)
	var previous=player.action
	if role==0 and cross.stopped(dt,cmd):return
	var target=host.nearest(player.position);var att=player.step(dt,mv,cmd,target,blocked);player.position=on_land(player.position.x,player.position.z);skin.pose(player.action,player.phase)
	if role==0:cross.release(player,previous,att,sound)
	if att.has('damage'):
		var flattened=-player.global_basis.z;var count=host.strike(player.position,flattened,att);sound.play_cue('arrow' if role==1 else ('heavy' if player.action in ['heavy','special','overhead','rise','slam'] else 'light'))
		if host.contacts>0:sound.play_cue('hit');
		if role==0 and host.contacts>0:cross.contact(att)
	land.animate(dt);var result=host.step(dt,player.position)
	if result.get('damage',0)>0:
		var taken=player.hurt(result.damage);sound.play_cue('guard' if taken==0 or player.action=='guard' else 'hit');last_hit=.3
	var crossed=int(result.get('leaks',0));if crossed>0:
		leaks+=crossed;seal=maxi(0,seal-crossed);notice('Raiders reached the crest!' if mode=='hill' else 'Raiders broke through to the inner seal!',2.8)
	if previous_wave!=host.wave:
		if previous_wave>0 and mode=='breach':player.hp=minf(player.max_hp,player.hp+player.max_hp*.13)
		previous_wave=host.wave;sound.play_cue('bell');banner_timer=2.5
	if player.hp<=0 or seal<=0:finish(false);return
	if dog!=null:
		update_escape(dt)
		if escape_frac>=1:state='crossing';closing_origin=camera.transform;closing_clock=0;hud.hide();curtain.show();sound.play_cue('rescue');return
	if mv.length_squared()>.05:step_timer+=dt;if step_timer>.44:sound.play_cue('step');step_timer=0
	camera_update(dt);update_hud()
func update_escape(dt:float):
	# Kaya runs her own route; the player cannot tether, steer, or damage her.
	trail_distance=minf(trail_total,trail_distance+dt*trail_total/85.0);escape_frac=trail_distance/trail_total;var remain=trail_distance;var i=0
	while i<trail_lengths.size()-1 and remain>trail_lengths[i]:remain-=trail_lengths[i];i+=1
	var a:Vector2=DOG_PATH[i];var b:Vector2=DOG_PATH[i+1];var v=a.lerp(b,remain/trail_lengths[i]);dog.position=on_land(v.x,v.y);dog.rotation.y=atan2(-(b.x-a.x),-(b.y-a.y));dog.pose('run',fmod(elapsed*1.7,1));dog_segment=i+1
func camera_update(dt:float):
	var hill=(mode=='hill');var dest=player.position+(Vector3(.9,3.7,6.4) if hill else Vector3(0,3.9,6.5));dest.y=maxf(dest.y,land.height_at(dest.x,dest.z)+1.6);camera.position=camera.position.lerp(dest,clampf(dt*8,0,1));camera.look_at(player.position+(Vector3(4.0,.3,-10.0) if hill else Vector3(0,1.35,-4.4)));camera.fov=58 if hill else 62
func update_hud():
	if is_instance_valid(dog):
		var pos=camera.unproject_position(dog.global_position+Vector3.UP*.94);var xx=clampf(pos.x,80,1200);var yy=clampf(pos.y,132,616);dog_tag.position=Vector2(xx-70,yy-10);dog_tag.text=('KAYA  >' if pos.x>1200 else ('<  KAYA' if pos.x<80 else 'KAYA'))+'   %dm'%roundi(player.position.distance_to(dog.position));dog_tag.show()
	else:dog_tag.hide()
	controls_label.text='WASD / Arrows   Move     LMB / J   Light     RMB / K   Heavy     '+('Shift   Block     Space   Tap roll / hold run     E   Wardbreak' if role==0 else 'L   Guard     U   Skill     Space   Evade')+'     1/2/3 or Tab   Switch     Esc   Pause'
	name_label.text=DISPLAY[role]+'   /   '+str(ceili(player.hp))+' HP';hp.value=100*player.hp/player.max_hp;stamina.value=100*player.stamina/player.max_stamina
	title_label.text='ALDER WATCH    /    REARGUARD' if mode=='hill' else 'THE HOLLOW KEEP    /    ENDLESS';goal_label.text=('Kaya: %s'%('at the ruins' if escape_frac<.24 else ('on the brook path' if escape_frac<.7 else 'entering the forest'))) if mode=='hill' else ('Inner seal   %d / 12'%seal);progress_bar.value=100*escape_frac if mode=='hill' else 100.0*seal/12;wave_label.text='Wave %d    ·    %d repelled    ·    %s'%[host.wave,host.kills,('crest %d/12'%seal) if mode=='hill' else ('best wave %d'%maxi(record,host.wave))];prompt_label.text=prompt_msg if prompt_time>0 else ('Wave %d: another line is coming.'%host.wave if banner_timer>0 else ('Break the uphill charge; Kaya is making for the eastern trees.' if mode=='hill' else 'Meet the charge at the breach. The seal is behind you.'))
func finish(win:bool):
	state='result';if mode=='breach' and host.wave>record:
		record=host.wave;var cfg=ConfigFile.new();cfg.set_value('stand','wave',record);cfg.save(record_path)
	sound.play_cue('victory' if win else 'knock');var copy='Wave %d  ·  %d repelled  ·  %d through the line.'%[host.wave,host.kills,leaks]
	if win:panel('ALDER WATCH    /    SIGNAL RECEIVED','Kaya made the crossing.','A single bark comes back from beyond the trees. The forest has swallowed the trail. The next watch is inside the keep.\n'+copy,['Take the wall — endless defense','Replay the hill','Return to operations'],outcome)
	else:panel('WATCH JOURNAL    /    RETREAT','The line gave way.',copy+'\n'+('Kaya doubles back to the ruins. Rally and try the escape again.' if mode=='hill' else 'The inner ward falls back. Another stand begins with a fresh seal.'),['Rally and retry','Return to operations'],outcome)
func outcome(i:int):
	if mode=='hill' and escape_frac>=1:
		if i==0:start_mode('breach')
		elif i==1:start_mode('hill')
		else:select_operations()
	elif i==0:start_mode(mode)
	else:select_operations()

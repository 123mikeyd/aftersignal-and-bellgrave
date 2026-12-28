extends RefCounted
# Local bridge between the approved kit and campaign/defense ownership.
const Dance=preload('res://dance_motor.gd')
const Classic=preload('res://hero_motor.gd')
const DanceSkin=preload('res://dance_skin.gd')
const ClassicSkin=preload('res://heroes.gd')
var held=-1
var tap=false
var cooldown=0.0
var freeze=0.0
var edges={}
func clear_input():
	held=-1;tap=false;edges.clear()
func equip(parent,old,id):
	clear_input();freeze=0
	var actor=Dance.new() if id=='asmongold' else Classic.new()
	parent.add_child(actor)
	if is_instance_valid(old):
		actor.transform=old.transform;actor.hp=actor.max_hp*old.hp/old.max_hp;actor.stamina=actor.max_stamina*old.stamina/old.max_stamina
		parent.remove_child(old);old.queue_free()
	actor.setup(id)
	var skin=DanceSkin.new() if id=='asmongold' else ClassicSkin.new()
	actor.add_child(skin);skin.setup(id);skin.set_meta('speaker',id);return [actor,skin]
func capture(ev,enabled):
	if not enabled:clear_input();return
	if ev is InputEventKey and not ev.echo and ev.physical_keycode==KEY_SPACE:
		if ev.pressed and held<0:held=Time.get_ticks_msec()
		elif not ev.pressed and held>=0:tap=Time.get_ticks_msec()-held<180;held=-1
func controls(cmd):
	cmd.dodge=tap;tap=false;cmd.sprint=held>=0 and Time.get_ticks_msec()-held>=180;cmd.guard=cmd.get('guard',false) or Input.is_key_pressed(KEY_SHIFT)
func stopped(dt,cmd):
	cooldown=maxf(0,cooldown-dt)
	if freeze>0:
		freeze-=dt
		for k in ['light','heavy','dodge','special']:
			if cmd.get(k,false):edges[k]=true
		return true
	cmd.merge(edges,true);edges.clear();cmd.special=cmd.get('special',false) and cooldown<=0 and not cmd.get('guard',false)
	if cmd.special:cmd.erase('light');cmd.erase('heavy')
	return false
func release(actor,previous,ev,sound):
	if actor.action=='special' and previous!='special':cooldown=4.0
	if not ev.has('damage'):return
	ev.beat=actor.action
	if actor.action!='special':return
	ev.kind='wardbreak';ev.reach=4.8;ev.arc=PI;ev.damage=23;sound.play_cue('storm')
	var ring=MeshInstance3D.new();var mesh=TorusMesh.new();mesh.inner_radius=.91;mesh.outer_radius=1.;mesh.rings=64;mesh.ring_segments=8;ring.mesh=mesh
	var mat=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mat.albedo_color=Color(.3,.95,1.,1.);ring.material_override=mat
	actor.get_parent().add_child(ring);ring.position=actor.position+Vector3.UP*.25;ring.scale=Vector3(.45,1.6,.45);var tw=ring.create_tween().set_parallel(true);tw.tween_property(ring,'scale',Vector3(4.8,1.6,4.8),.38).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT);tw.tween_property(mat,'albedo_color:a',0.,.38);tw.chain().tween_callback(ring.queue_free)
func contact(ev):
	freeze=.11 if ev.kind=='ground_slam' else (.075 if ev.beat in ['overhead','rise'] else (.038 if ev.kind=='wardbreak' else .013))
# Height is relative to the local floor, never world zero.
static func impact(f,ev,pos,source,blocked):
	f.stun=.65 if ev.beat=='overhead' else .34
	if ev.kind=='launch':f.vy=6.1;f.air=maxf(.04,f.get('air',0))
	if ev.kind=='ground_slam':f.vy=-11. if f.get('air',0)>0 else 0.;f.crumple=.95;f.stun=.95;return pos
	var dir=Vector3(pos.x-source.x,0,pos.z-source.z).normalized()
	if ev.kind=='wardbreak':f.stun=.92
	for i in (9 if ev.kind=='wardbreak' else 1):
		var next=pos+dir*(.12 if ev.kind=='wardbreak' else .13)
		if not blocked.call(next):pos=next
	return pos
static func react(f,dt):
	f.stun=maxf(0,f.get('stun',0)-dt)
	if f.get('air',0)>0 or f.get('vy',0)>0:
		f.vy-=14*dt;f.air=maxf(0,f.air+f.vy*dt);return 'hurt'
	if f.get('crumple',0)>0:f.crumple=maxf(0,f.crumple-dt);return 'crumple'
	return 'hurt' if f.stun>0 else ''

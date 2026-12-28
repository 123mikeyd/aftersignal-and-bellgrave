extends Node3D

# Facade coordinates: +Z faces the square. Each ward owns its batches for culling.
const WALL = ['897360','625461','99958a','65483f','484549','89725e']
const TRIM = ['b78350','e1ad46','ccc3a9','b56843','8c7362','e5b757']
const GLASS = ['f79544','ffcf74','9ec6cf','ff5021','ff872e','fff0ab']
const ROOF = ['433537','334e4f','414956','322d31','262932','3c5852']
const BLACK = '1c191d'
const IRON = '454348'
const OAK = '553627'
const BRASS = 'b68242'
const SILK = '86243c'
var _rng := RandomNumberGenerator.new()
var _frame: Transform3D
var _bins := {}
var _meshes: Array[Mesh] = []
var _mat: ShaderMaterial
var _ward: Node3D
var _d: int
var _motions: Array = []
var _time := 0.0

func make(points: Array) -> void:
	for child in get_children():
		if child.has_meta('guild_ward'):
			remove_child(child)
			child.queue_free()
	_motions.clear()
	_rng.seed = 17427
	_resources()
	for i in mini(6,points.size()):
		_d = i
		_ward = Node3D.new()
		_ward.name = ['Mills','Goldweavers','Stonecarvers','Chainworks','CoalDepot','CountingCourt'][i]
		_ward.set_meta('guild_ward',true)
		_ward.position = points[i]
		add_child(_ward)
		_pave()
		for q in 4:
			for bay in [-1,0,1]:
				var b := Basis(Vector3.UP,deg_to_rad(q*90+45+bay*21))
				_frame = Transform3D(b,-b.z*34.0)
				_house(bay,q)
		_flush(_ward)

func _resources() -> void:
	var cone := CylinderMesh.new()
	cone.radial_segments = 8
	cone.rings = 0
	cone.top_radius = 0
	cone.height = 1
	var drum := CylinderMesh.new()
	drum.radial_segments = 12
	drum.rings = 0
	drum.height = 1
	_meshes = [BoxMesh.new(),drum,cone]
	_mat = ShaderMaterial.new()
	_mat.shader = Shader.new()
	_mat.shader.code = """
shader_type spatial;
varying vec3 p;
varying float kind;
varying vec3 tint;
float hash(vec2 v){ vec3 q=fract(v.xyx*vec3(.1031,.11369,.13787)); q+=dot(q,q.yzx+19.19); return fract((q.x+q.y)*q.z); }
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 kind=INSTANCE_CUSTOM.x;
 tint=COLOR.rgb;
 if(kind>3.5) p=VERTEX;
}
void fragment(){
 vec2 uv=vec2(p.x+p.z,p.y);
 bool floor_tile=kind>3.5;
 if(floor_tile) uv=p.xz;
 float grit=hash(floor(uv*64.));
 float stain=hash(floor(uv*4.+grit*.36));
 float wear=.76+.28*grit+.19*stain;
 vec3 col=tint;
 if(kind<.5 || floor_tile){
  vec2 cell=uv*(floor_tile?vec2(1.12,2.15):vec2(.87,1.92));
  cell.x+=.5*mod(floor(cell.y),2.);
  vec2 edge=.5-abs(fract(cell)-.5);
  float lip=min(edge.x*1.8,edge.y)+.034*(grit-.5);
  wear*=mix(.29,.76+.32*hash(floor(cell)),smoothstep(.014,.053,lip));
  wear+=.11*(1.-smoothstep(.03,.09,abs(lip-.074)));
  if(floor_tile){
   float r=length(uv); float a=atan(uv.y,uv.x+.0001);
   float band=min(abs(r-29.),min(abs(r-8.),abs(r-8.6)));
   if(band<.11 || abs(r-6.-1.5*cos(a*8.))<.09 || abs(min(abs(uv.x),abs(uv.y))-5.4)<.07) col=vec3(.36,.245,.126);
   wear*=.87+.18*sin(uv.x*.64+sin(uv.y*1.28)+stain);
  }else wear*=.46+.54*smoothstep(0.,3.5,p.y+stain*.6);
 }else if(kind<1.5){
  wear*=.82+.16*sin(uv.x*78.+2.*sin(uv.y*2.+uv.x*7.))+.18*hash(floor(uv*vec2(23.,.68)));
 }else if(kind<2.5){
  METALLIC=.53; wear*=.8+.4*stain;
 }else{ EMISSION=col*(1.35+.19*sin(TIME*3.+p.x)+.16*grit); }
 ALBEDO=col*wear;
 ROUGHNESS=(floor_tile?.39:(kind>1.5?.43:.82))+.13*stain;
}
"""

func _pave() -> void:
	var disc := CylinderMesh.new()
	disc.radial_segments = 128
	disc.top_radius = 32
	disc.bottom_radius = 32
	disc.height = .14
	# Floor uses a single instance to share the masonry shader and its custom channels.
	var save := _meshes[1]
	_meshes[1] = disc
	_frame = Transform3D.IDENTITY
	_part(Vector3(0,-.06,0),Vector3.ONE,WALL[_d],4,1)
	_flush(_ward)
	_meshes[1] = save

func _part(p:Vector3,s:Vector3,c:String,k:=1,mesh:=0,b:=Basis.IDENTITY) -> void:
	if not _bins.has(mesh): _bins[mesh] = []
	var color := Color(c).srgb_to_linear()*_rng.randf_range(.81,1.12)
	color.a = 1
	_bins[mesh].append([_frame*Transform3D(b.scaled_local(s),p),color,k])

func _flush(parent:Node3D) -> void:
	for index in _bins:
		var rows:Array = _bins[index]
		var node := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _meshes[index]
		mm.instance_count = rows.size()
		for i in rows.size():
			mm.set_instance_transform(i,rows[i][0])
			mm.set_instance_color(i,rows[i][1])
			mm.set_instance_custom_data(i,Color(rows[i][2],0,0,1))
		node.multimesh = mm
		node.material_override = _mat
		parent.add_child(node)
	_bins = {}

func _beam(a:Vector3,b:Vector3,w:float,depth:float,c:String,k:=1) -> void:
	var v := b-a
	_part((a+b)*.5,Vector3(v.length()+.025,w,depth),c,k,0,Basis(Vector3.BACK,atan2(v.y,v.x)))

func _ring(p:Vector3,rx:float,ry:float,w:float,c:String,k:=2,n:=24) -> void:
	var prev := p+Vector3(rx,0,0)
	for j in range(1,n+1):
		var t := TAU*j/n
		var next := p+Vector3(rx*cos(t),ry*sin(t),0)
		_beam(prev,next,w,w,c,k)
		prev = next

func _disc(p:Vector3,r:float,depth:float,c:String,k:=2) -> void:
	_part(p,Vector3(2*r,depth,2*r),c,k,1,Basis(Vector3.RIGHT,PI/2))

func _house(bay:int,q:int) -> void:
	var hero := bay==0
	var h:float = [13,15,14,10,9,18][_d] + (_rng.randi_range(-1,2) if hero else _rng.randi_range(-5,0))
	var stone:String = WALL[_d]
	var trim:String = TRIM[_d]
	var roof:String = ROOF[_d]
	var rib:String = OAK if _d<2 or _d==4 else IRON
	_part(Vector3(0,h*.5,-3),Vector3(11.3,h,6),stone,0)
	for y in [.42,4.75,h-.45,h]:
		_part(Vector3(0,y,-3),Vector3(11.65,.35,6.6),rib)
		_part(Vector3(0,y+.23,.31),Vector3(11.6,.095,.18),trim,2)
	for x in [-5.32,-2.68,2.68,5.32]:
		_part(Vector3(x,h*.5,.22),Vector3(.44,h,.55),rib)
		_part(Vector3(x,1.45,.48),Vector3(.84,2.9,1.1),stone,0)
		for y in [.35,2.9,4.7,h-.33]:
			_part(Vector3(x,y,.51),Vector3(.95,.25,1.23),trim,0)
		if abs(x)>5 and (_d==2 or _d==5):
			_part(Vector3(x,h+1.6,.3),Vector3(1.2,4,1.2),roof,1,2)
	for x in [-4,4]:
		_lancet(x,.95,2.95)
		if h>8: _lancet(x,5.5,h-6.2)
	if not hero or _d==2 or _d==4:
		_part(Vector3(0,2.15,.09),Vector3(4.45,4.3,.22),BLACK)
		for j in 10:
			_part(Vector3((j-4.5)*.4,1.97,.24),Vector3(.38,3.94,.12),OAK)
		for y in [.55,2.96,3.76]:
			_part(Vector3(0,y,.35),Vector3(4.15,.16,.14),IRON,2)
		for side in [-1,1]:
			_ring(Vector3(side*.4,1.78,.51),.14,.19,.055,BRASS,2,10)
	if not hero and h>8:
		for x in [-1.15,1.15]: _lancet(x,5.45,h-6.1)
	if _d in [3,4]:
		for j in 3:
			var x := (j-1)*3.65
			_beam(Vector3(x-1.82,h,-3),Vector3(x+1.82,h+2.3,-3),.31,7,roof)
			_part(Vector3(x+1.74,h+1,-3),Vector3(.18,2.3,6.7),IRON)
			for step in 6:
				_part(Vector3(x+step*.55*.5,h+.18+step*.34,.02),Vector3(3.48-step*.55,.35,.2),rib)
		for j in (3 if _d==3 else 1):
			var rise := _rng.randf_range(5,15)
			var x := -3.6+j*3.4
			_part(Vector3(x,h+rise*.5,-4),Vector3(1.95,rise,1.95),stone,0,1)
			for y in [2.5,rise-1.1,rise]:
				_part(Vector3(x,h+y,-4),Vector3(2.25,.42,2.25),IRON,2,1)
			_part(Vector3(x,h+rise+.22,-4),Vector3(1.8,.13,1.8),GLASS[_d],3,1)
	else:
		var peak := 6.6 if hero else 4.6
		for j in 14:
			_part(Vector3(0,h+peak*(j+.5)/14,-3),Vector3(11.25*(14-j)/14,peak/14,6),stone,0)
		for s in [-1,1]:
			var a := Vector3(6*s,h-.25,-3)
			var b := Vector3(0,h+peak,-3)
			_beam(a,b,.42,7.3,roof)
			_beam(a+Vector3.BACK*3.7,b+Vector3.BACK*3.7,.19,.23,trim,2)
			for j in 10:
				_part(a.lerp(b,j*.1)+Vector3.UP*.22,Vector3(.21,.13,7.25),roof)
		_disc(Vector3(0,h+1.87,.18),1.28,.3,BLACK)
		_ring(Vector3(0,h+1.87,.42),1.21,1.21,.17,trim)
		for j in 8:
			var v := Vector3(cos(j*PI/4),sin(j*PI/4),0)
			_disc(Vector3(0,h+1.87,.37)+v*.73,.24,.09,GLASS[_d],3)
		if hero or _d==5:
			_part(Vector3(0,h+4,-3),Vector3(4.3,9,4.3),stone,0,1)
			for y in [7.4,8.5]: _part(Vector3(0,h+y,-3),Vector3(5,.34,5),trim,2,1)
			_part(Vector3(0,h+12,-3),Vector3(5.6,7.1,5.6),roof,1,2)
			_part(Vector3(0,h+15.7,-3),Vector3(.13,2.9,.13),trim,2)
	for s in [-1,1]:
		_part(Vector3(s*2.7,3.8,1),Vector3(.16,.14,1.8),IRON)
		for y in [2.58,3.57]: _part(Vector3(s*2.7,y,1.74),Vector3(.64,.15,.64),IRON,2,1)
		_part(Vector3(s*2.7,3.05,1.74),Vector3(.43,.86,.43),GLASS[_d],3,1)
	if hero: _trade(q,h)
	else:
		_stock(bay)
		_frontage(bay,h,q)

func _frontage(side:int,h:float,q:int) -> void:
	var trim:String = TRIM[_d]
	match _d:
		0:
			# Projecting sack loft, with a diagonal timber truss and pulley.
			for x in [-5.25,-2.65,2.65,5.25]:
				_part(Vector3(x,4.6,1.13),Vector3(.3,.43,2.62),OAK)
			for j in 21:
				var x := (j-10)*.55
				_part(Vector3(x,4.94,1.14),Vector3(.52,.18,2.5),TRIM[0])
				_part(Vector3(x,5.51,2.24),Vector3(.14,1.19,.13),OAK)
			_part(Vector3(0,6.12,2.24),Vector3(11.36,.18,.18),OAK)
			for s in [-1,1]:
				_beam(Vector3(s*5.3,5.1,.53),Vector3(s*2.7,h,.53),.24,.28,OAK)
			_part(Vector3(0,h,1.4),Vector3(.32,.31,2.8),OAK)
			_disc(Vector3(0,h-.31,2.44),.35,.21,BRASS)
			_part(Vector3(0,h*.5+1,2.59),Vector3(.055,h-2,.06),trim)
			_part(Vector3(0,1.52,2.44),Vector3(.93,1.42,.92),'ab885e',1,1)
		1,5:
			# Gilt hems and stepped swallowtails folded around a projecting rail.
			var x := side*2.67
			var dye:String = [SILK,'364f56','69304a','893727'][q] if _d==1 else '542330'
			_part(Vector3(x,h-.4,.84),Vector3(3.15,.16,.28),trim,2)
			for j in 15:
				var u := (j-7)*.15
				var z := .89+.12*cos(u*10)
				var drop := h*.57+absf(u)*1.4
				_part(Vector3(x+u,h-.43-drop*.5,z),Vector3(.155,drop,.15),trim if j in [0,14] else dye)
				_part(Vector3(x+u,h-.61-drop,z),Vector3(.15,.33,.18),trim,2)
			for s in [-1,1]:
				for t in [-1,1]: _beam(Vector3(x,h*.68+t*1.72,1.13),Vector3(x+s*.86,h*.68,1.13),.09,.11,trim,2)
			_disc(Vector3(x,h*.68,1.16),.31,.12,trim)
		2:
			for j in 13:
				var b := Basis(Vector3.BACK,(j-6)*.236)
				_part(Vector3(0,3.5,1)+b.y*2.44,Vector3(.54,.93 if j==6 else .73,1.18),trim,0,0,b)
			for s in [-1,1]:
				_part(Vector3(2.4*s,1.8,1),Vector3(.64,3.6,1.04),trim,0)
				_part(Vector3(2.4*s,3.5,1),Vector3(.96,.34,1.43),WALL[2],0)
		3:
			for j in 27:
				var x := (j-13)*.39
				_ring(Vector3(x,h-2.6+x*x*.087,.97),.34,.21 if j%2 else .11,.117,trim,2,8)
		4:
			for x in [-2.5,2.5]:
				_part(Vector3(x,1.21,1.34),Vector3(.31,2.42,2.44),OAK)
			for j in 5: _part(Vector3(0,.2+j*.37,2.53),Vector3(5,.31,.21),OAK)
			for j in 49:
				var x := _rng.randf_range(-2.2,2.2)
				_part(Vector3(x,1.78+_rng.randf_range(.1,1.36)*(1-absf(x)*.4),_rng.randf_range(.68,2.02)),Vector3.ONE*.73,'292931',2,0,Basis(Vector3.BACK,j))

func _lancet(x:float,y:float,h:float) -> void:
	var c:String = GLASS[_d] if _rng.randf()>.32 else '362e31'
	var k := 1 if c=='362e31' else 3
	_part(Vector3(x,y+h*.5,.06),Vector3(1.69,h,.15),BLACK)
	for s in [-1,1]:
		_part(Vector3(x+.34*s,y+h*.44,.152),Vector3(.54,h*.79,.08),c,k)
		_beam(Vector3(x+.84*s,y+h,.24),Vector3(x,y+h+1,.24),.19,.3,TRIM[_d],0)
		_part(Vector3(x+.85*s,y+h*.5,.21),Vector3(.15,h,.25),TRIM[_d],0)
	_disc(Vector3(x,y+h-.04,.21),.3,.12,c,k)
	for j in range(1,ceili(h*.8)):
		_part(Vector3(x,y+j,.225),Vector3(1.5,.08,.1),IRON)
	_part(Vector3(x,y,.24),Vector3(1.99,.2,.48),WALL[_d],0)

func _stock(side:int) -> void:
	for j in 5:
		var p := Vector3(side*(3.05+j%3*1.07),.57+floori(j/3.0)*1.15,1.71)
		match _d:
			0,1:
				_part(p,Vector3(.93,1.08,.93),OAK if _d==0 else SILK,1,1)
				for y in [-.42,.42]: _part(p+Vector3.UP*y,Vector3(1,.1,1),TRIM[_d],2,1)
			2: _part(p,Vector3(1.04,1.11,1.46),WALL[_d],0)
			3: _ring(p,.52,.51,.21,IRON,2,12)
			4: _part(p,Vector3.ONE*1.05,BLACK,2,0,Basis(Vector3.BACK,.35*j))
			5:
				_part(p,Vector3(1,1.11,1),OAK)
				for x in [-.35,.35]: _part(p+Vector3.RIGHT*x,Vector3(.09,1.14,1.04),BRASS,2)

func _trade(q:int,h:float) -> void:
	var pivot := Vector3(0,7,1.63)
	var mode := _d
	match _d:
		0:
			pivot.y = 7.6+q*.62
			_disc(Vector3(0,pivot.y,.85),.78,1.68,IRON)
			for s in [-1,1]: _beam(Vector3(0,pivot.y,1),Vector3(s*3,0,1),.37,.65,OAK)
		1:
			for x in [-2.35,2.35]: _part(Vector3(x,5,.91),Vector3(.42,10,.5),OAK)
			for y in [1,9.5]: _part(Vector3(0,y,1),Vector3(5.4,.48,.63),BRASS,2)
			for j in 33:
				var x := (j-16)*.13
				_part(Vector3(x,5,1),Vector3(.058,8,.08),TRIM[1],2)
				var drop := 2.4+1.5*cos(x*3)
				_part(Vector3(x,1+drop*.5,1.22),Vector3(.13,drop,.13),SILK)
				_part(Vector3(x,1+drop,1.33),Vector3(.12,.27,.1),TRIM[1],2)
			pivot.y = 5.4
		2:
			for s in [-1,1]:
				var x:float = s*3.66
				_part(Vector3(x,4,1.8),Vector3(1.23,8,1.23),WALL[2],0,1)
				for y in [.32,1,7.4,8]: _part(Vector3(x,y,1.8),Vector3(1.83,.41,1.83),TRIM[2],0,1)
				_beam(Vector3(x,8,1.8),Vector3(0,11,1.8),.83,1.1,WALL[2],0)
			_part(Vector3(0,11,1.8),Vector3(9,.54,.66),OAK)
			pivot.y = 4.2
		3:
			_part(Vector3(0,2,.45),Vector3(4,4,.9),BLACK)
			for j in 12:
				var y := _rng.randf_range(1,3.5)
				_part(Vector3((j-5.5)*.27,y*.5,.97),Vector3(.26,y,.2),'ff621a',3)
			for x in [-4.6,4.6]:
				for j in 15: _ring(Vector3(x,1+j*.66,1.41),.29 if j%2 else .13,.47,.145,'806756',2,10)
			pivot.y = 6.9
		4:
			for x in [-4.65,4.65]:
				_part(Vector3(x,5,1.22),Vector3(.5,10,.54),IRON)
				_beam(Vector3(x,6,1.22),Vector3(x*.42,9.6,1.22),.36,.4,OAK)
			_part(Vector3(0,9.6,1.25),Vector3(10.8,.61,.72),IRON)
			for y in [.11,.42]: _part(Vector3(0,y,1.52),Vector3(11,.18,1.47),IRON,2)
			pivot.y = 1.42
		5:
			pivot.y = h*.63
			_disc(Vector3(0,pivot.y,.56),4.08,.92,BLACK)
			for r in [3.22,3.71,4.12]: _ring(Vector3(0,pivot.y,1.12),r,r,.13,TRIM[5],2,40)
			for j in 24:
				var b := Basis(Vector3.BACK,j*PI/12)
				_part(Vector3(0,pivot.y,1.19)+b.y*3.43,Vector3(.11,.53 if j%2 else .26,.17),GLASS[5],3,0,b)
			for x in [-1.72,1.72]:
				_part(Vector3(x,2.8,1),Vector3(.79,5.6,.79),TRIM[5],2,1)
				for y in [.34,5.56]: _part(Vector3(x,y,1),Vector3(1.25,.52,1.25),BRASS,2,1)
	var saved := _bins
	var facade := _frame
	_bins = {}
	_frame = Transform3D.IDENTITY
	var motor := Node3D.new()
	motor.transform = facade*Transform3D(Basis.IDENTITY,pivot)
	_ward.add_child(motor)
	_motions.append([motor,motor.transform,mode,q])
	match mode:
		0:
			for r in [2.1,4.44,4.94]: _ring(Vector3.ZERO,r,r,.23,OAK,1,32)
			for j in 16:
				var b := Basis(Vector3.BACK,TAU*j/16)
				_part(b.y*2.64,Vector3(.2,4.9,.37),OAK,1,0,b)
				_part(b.y*4.74,Vector3(.47,.36,1.4),TRIM[0],1,0,b)
				_part(b.y*2.12+Vector3.BACK*.22,Vector3.ONE*.21,BRASS,2,0,b)
			_disc(Vector3.ZERO,.8,1.6,BRASS)
		1:
			_part(Vector3.ZERO,Vector3(1.69,.32,.35),BRASS,2)
			_part(Vector3.ZERO,Vector3(.95,.45,.45),SILK)
		2:
			_part(Vector3.ZERO,Vector3(3.1,1.73,1.56),TRIM[2],0)
			for s in [-1,1]:
				_part(Vector3(s,0,0),Vector3(.19,1.83,1.68),OAK)
				_beam(Vector3(s,.85,0),Vector3(0,2.49,0),.11,.14,OAK)
			_part(Vector3(0,6,0),Vector3(.15,7.1,.15),OAK)
		3:
			_ring(Vector3.ZERO,2.34,2.34,.58,IRON)
			for j in 20:
				var b := Basis(Vector3.BACK,TAU*j/20)
				_part(b.y*2.81,Vector3(.43,.71,.72),TRIM[3],2,0,b)
				if j%4==0: _part(b.y*1.1,Vector3(.34,2.24,.43),IRON,2,0,b)
			_disc(Vector3.ZERO,.63,1.1,BRASS)
		4:
			_part(Vector3.ZERO,Vector3(3.2,1.18,1.56),OAK)
			for j in 34:
				var x := _rng.randf_range(-1.34,1.34)
				_part(Vector3(x,.65+_rng.randf_range(0,.67)*(1-absf(x)*.6),_rng.randf_range(-.49,.49)),Vector3.ONE*.65,'222229',2,0,Basis(Vector3.BACK,j))
			for s in [-1,1]:
				_disc(Vector3(s,-.53,.79),.41,.24,IRON)
				_part(Vector3(s,0,.82),Vector3(.16,1.18,.11),TRIM[4],2)
		5:
			for a in [0.,2.17]:
				var b := Basis(Vector3.BACK,a)
				_part(b.y*(1.28-a*.22),Vector3(.21,3.48-a*.4,.23),TRIM[5],2,0,b)
			_disc(Vector3.ZERO,.49,.66,BRASS)
	_flush(motor)
	_bins = saved
	_frame = facade

func _process(delta:float) -> void:
	_time += delta
	for action in _motions:
		var t:Transform3D = action[1]
		var phase:float = _time+action[3]*1.6
		match action[2]:
			0: t = t.rotated_local(Vector3.BACK,phase*.39)
			1: t = t.translated_local(Vector3(sin(phase*2.6)*1.41,0,0))
			2: t = t.translated_local(Vector3.UP*sin(phase*.72)*1.7)
			3: t = t.rotated_local(Vector3.BACK,-phase*.84)
			4: t = t.translated_local(Vector3.RIGHT*sin(phase*.53)*3.13)
			5: t = t.rotated_local(Vector3.BACK,-phase*.14)
		action[0].transform = t

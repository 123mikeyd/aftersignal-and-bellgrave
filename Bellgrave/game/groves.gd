extends Node3D
## All placements are local to the terrain origin. eye is in world space.
var eye: Vector3
const UP := Vector3.UP
const PINE := 0
const OAK := 1
const THORN := 2
const ROCK := 9
const HERB := 10
var _rng := RandomNumberGenerator.new()
var _woodland := FastNoiseLite.new()
var _near: Array[Mesh] = []
var _far: Array[Mesh] = []
var _cells: Array[Cell] = []
var _last := Vector2.INF
var _surface: SurfaceTool
var _mat := StandardMaterial3D.new()
var _bark := StandardMaterial3D.new()
var _sprays: Array[ShaderMaterial] = []
var _cards: SurfaceTool
var _wood_count := 0
var _card_count := 0

class Cell:
	var middle: Vector2
	var kinds: Array[int] = []
	var batches: Array[MultiMeshInstance3D] = []
	var level := -1

func plant(height: Callable) -> void:
	for cell in _cells:
		for batch in cell.batches:
			batch.free()
	_cells.clear()
	_last = Vector2.INF
	if _near.is_empty():
		_mat.vertex_color_use_as_albedo = true
		_mat.roughness = 0.94
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials()
		for kind in HERB + 3:
			_near.append(_model(kind, false))
			_far.append(_model(kind, true) if kind < ROCK else null)
	_rng.seed = 692015
	_woodland.seed = 8193
	_woodland.frequency = 0.014
	_woodland.fractal_octaves = 3
	for z in range(-500, 500, 50):
		for x in range(-500, 500, 50):
			_patch(Vector2(x,z), height)
	_process(0.0)

func _patch(corner: Vector2, height: Callable) -> void:
	var cell := Cell.new()
	cell.middle = corner + Vector2(25,25)
	var groups := {}
	# Jittered sapling sites avoid coincident trunks. Understory is independent.
	for i in 310:
		var tree := i < 100
		var x := corner.x + (5.0 * (i % 10) + _roll(.55,4.45) if tree else _roll(0,50))
		var z := corner.y + (5.0 * floorf(i * .1) + _roll(.55,4.45) if tree else _roll(0,50))
		var region := PINE if z < -170 else (THORN if z > 170 else OAK)
		var kind := region * 3 + _rng.randi_range(0,2) if tree else (ROCK if i < 111 else HERB + region)
		var size := _roll(.62,1.38) if tree else _roll(.45,1.52)
		if kind == ROCK:
			size *= _roll(.33,1.55)
		var margin := size * (7.0 if tree else (1.9 if kind == ROCK else 1.3))
		var dx := absf(x - snappedf(x,200))
		var dz := absf(z - snappedf(z,200))
		if minf(dx,dz) <= 6 + margin or dx*dx + dz*dz <= (31+margin)*(31+margin) or Vector2(100-dx,100-dz).length()<24+margin:
			continue
		var cover := _woodland.get_noise_2d(x,z)
		if tree and _rng.randf() > clampf(.56 + cover * 1.7, .04, .98):
			continue
		if kind >= HERB and _rng.randf() < .18 + cover * .5:
			continue
		var basis := Basis(UP, _roll(0,TAU)).scaled(Vector3(size,size*_roll(.8,1.24),size))
		var point := Vector3(x, height.call(x,z), z)
		if not groups.has(kind):
			groups[kind] = []
		groups[kind].append(Transform3D(basis,point))
	for kind: int in groups:
		var poses: Array = groups[kind]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _near[kind]
		mm.instance_count = poses.size()
		for i in poses.size():
			mm.set_instance_transform(i,poses[i])
			mm.set_instance_color(i,Color(_roll(.78,1),_roll(.69,1),_roll(.72,1)))
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = mm
		batch.visible = false
		add_child(batch)
		cell.batches.append(batch)
		cell.kinds.append(kind)
	_cells.append(cell)

func _process(_delta: float) -> void:
	var local := to_local(eye)
	var focus := Vector2(local.x,local.z)
	if _last.distance_squared_to(focus) < 9:
		return
	_last = focus
	for cell in _cells:
		var d := focus.distance_to(cell.middle)
		var level := 0 if d < 64 else (1 if d < 94 else (2 if d < 310 else 3))
		if level == cell.level:
			continue
		cell.level = level
		for i in cell.kinds.size():
			var kind := cell.kinds[i]
			var batch := cell.batches[i]
			batch.visible = level <= (2 if kind < ROCK else (1 if kind == ROCK else 0))
			if not batch.visible:
				continue
			batch.multimesh.mesh = _far[kind] if level >= 1 and kind < ROCK else _near[kind]
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if level < 2 and kind <= ROCK else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _roll(a: float, b: float) -> float:
	return _rng.randf_range(a,b)

func _dir(angle: float) -> Vector3:
	return Vector3(cos(angle),0,sin(angle))

func _tri(a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
	_surface.set_color(tint)
	_surface.set_normal((c-a).cross(b-a).normalized())
	_surface.add_vertex(a)
	_surface.add_vertex(b)
	_surface.add_vertex(c)

func _limb(a: Vector3,b: Vector3,r: float,t: float,col: Color,n: int = 5) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.RIGHT if absf(axis.x)<.9 else UP).normalized()
	var v := axis.cross(u)
	var start := _wood_count+(_card_count if _surface == _cards else 0)
	_wood_count += 2*(n+1)
	var length := a.distance_to(b)
	var distant := _surface == _cards
	_surface.set_color(col.srgb_to_linear() if distant else col)
	for i in n+1:
		var angle := TAU*i/n
		var normal := u*cos(angle)+v*sin(angle)
		_surface.set_normal((normal+axis*((r-t)/length)).normalized())
		var x := float(i)/n*ceilf(r*4.0)
		_surface.set_uv(Vector2(x,-1 if distant else 0))
		_surface.add_vertex(a+normal*r)
		_surface.set_uv(Vector2(x,-1 if distant else length*.32))
		_surface.add_vertex(b+normal*t)
		if i == n: break
		var k := start+i*2
		_surface.add_index(k)
		_surface.add_index(k+1)
		_surface.add_index(k+2)
		if t>0:
			_surface.add_index(k+2)
			_surface.add_index(k+1)
			_surface.add_index(k+3)

# Broken ridgelines and a dark skirt give each mass a hand-cut silhouette.
func _mass(p: Vector3,r: Vector3,col: Color,n: int,seed_angle: float) -> void:
	var low := p-UP*r.y*.84
	var high := p+r*(_dir(seed_angle)*.28+UP)
	var ring: Array[Vector3] = []
	for j in n:
		var a := seed_angle + TAU*j/n
		ring.append(p+r*(_dir(a)*(1.0+.14*sin(a*4.3))+UP*.21*cos(a*3)))
	for j in n:
		_tri(ring[j-1],ring[j],high,col.lightened(.034*(j%4)))
		_tri(ring[j],ring[j-1],low,col.darkened(.24+.055*(j%3)))

func _model(kind: int, coarse: bool) -> Mesh:
	_rng.seed = 317 + kind*617
	_wood_count = 0
	_card_count = 0
	_surface = SurfaceTool.new()
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface.set_material(_mat if kind >= ROCK else _bark)
	_cards = SurfaceTool.new()
	_cards.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cards.set_material(_sprays[2 if kind >= HERB else (0 if kind < 3 else 1)])
	# A single indexed surface keeps distant timber and foliage in one draw.
	if coarse: _surface = _cards
	if kind == ROCK:
		_mass(Vector3(0,.23,0),Vector3(1.12,.93,.81),Color("75717a"),8,.7)
		_mass(Vector3(.84,.06,.3),Vector3(.56,.5,.68),Color("625e64"),6,2)
	elif kind >= HERB:
		_meadow(kind-HERB)
	elif kind < 3:
		_fir(kind,coarse)
	else:
		_elder(kind%3,kind>=6,coarse)
	var mesh := ArrayMesh.new()
	if kind < HERB and not coarse: _surface.commit(mesh)
	if kind != ROCK: _cards.commit(mesh)
	return mesh

func _fir(form: int, coarse: bool) -> void:
	var h := 12.0 + form*1.8
	var width := 3.1 - form*.39
	_limb(-UP*.65,UP*h,.48,.06,Color("48353a"),4 if coarse else 8)
	var tiers := 6 if coarse else 12
	for j in tiers:
		var f := float(j)/tiers
		var p := UP*h*(.25+.74*f)
		var r := width*(1.0-.86*f)
		var sides := 4 if coarse else 8
		for k in sides:
			var d := _dir(j*2.4+TAU*k/sides+_roll(-.16,.16))
			var end := d*r*_roll(.84,1.19)-UP*r*_roll(.32,.66)
			var side := d.cross(UP)*r*(.92 if coarse else .57)
			if not coarse:
				_limb(p,p+end*.93,.035*r,0,Color("493932"),3)
			_card(p,end,side,Color.WHITE.darkened(_roll(0,.21)))
			if not coarse or k%2 == 0:
				_card(p+UP*r*.21,end*1.05-UP*r*.23,side*.42+UP*r*.37,Color.WHITE)
	for i in 3:
		_card(UP*h*.85,UP*h*.19,_dir(i*2.1)*.86,Color.WHITE)

func _elder(form: int, dead: bool, coarse: bool) -> void:
	var bark := Color("50252b") if dead else Color("50372b")
	var leaf: Color = [Color("e59d24"),Color("cc5919"),Color("dabe49")][form]
	var lean := _dir(form)*(.33+.31*form)
	var knee := UP*1.95-lean*.59
	var heart := UP*(3.6+.48*form)+lean
	var n := 4 if coarse else 9
	_limb(-UP*.76,knee+UP*.28,1.15,.57,bark,n)
	_limb(knee-UP*.25,heart,.69,.49,bark,n)
	if not coarse:
		for i in 8:
			var root := _dir(i*2.4)*_roll(1.55,2.64)
			_limb(knee*.72,root*.53+UP*.34,.39,.26,bark,6)
			_limb(root*.53+UP*.34,root-UP*.35,.28,.05,bark)
	for i in 7:
		var d := _dir(i*2.4+form)
		var side := d.cross(UP)
		var joint := heart + d*(1.25-.1*i)+UP*(.37*i+.41)
		var reach := joint+d*(1.53-.125*i)+side*sin(i*5.1)+UP*(.56+.23*i)
		var tip := reach+UP*(1.12+.22*form)+side*.65-d*.33
		var fork := reach+d*.91-side*.54+UP*.79
		var base := heart-UP*.37
		if coarse:
			_limb(base,tip,.34,0,bark,3)
		else:
			_limb(base,joint+d*.09,.34,.22,bark,6)
			_limb(joint-d*.12,reach+d*.06,.25,.13,bark)
			_limb(reach,tip,.15,.043,bark,4)
			_limb(reach,fork,.105,.04,bark,4)
			for end: Vector3 in [fork,tip]:
				_limb(end,end+UP*.84-d*.34,.07,0,bark,4)
				_limb(end-UP*.19,end+side*.68+UP*.44,.063,0,bark,4)
			_limb(joint,joint-side*.86+UP*.45,.15,.025,bark)
		if dead and (i+form)%3 != 0: continue
		var hue := Color("cc2331") if dead else leaf.darkened(.048*(i%3))
		var radius := .72 if dead else 1.85
		for j in (4 if coarse else 12):
			var out := _dir(j*2.4+i)
			var anchor := tip if coarse or j%3 != 0 else fork
			var along := (out+UP*_roll(-.69,1.64)).normalized()*radius
			var across := out.cross(UP).rotated(along.normalized(),_roll(-1.15,1.15))
			if coarse:
				_card(anchor-along*.42,along*1.88,across*1.12*radius,hue)
			else:
				var twig := anchor+along*.46+UP*_roll(-.28,.41)
				_limb(anchor,twig,.043,.013,bark,3)
				_card(twig,along*.99,across*.54*radius,hue.lightened(_roll(0,.16)))
				if j%2 == 0:
					_card(anchor,along*.97,across.rotated(along.normalized(),1.24)*radius*.62,hue.darkened(.14))

func _meadow(region: int) -> void:
	var straw: Color = [Color("b4d9ed"),Color("fff8bd"),Color("ff9174")][region]
	for i in 10:
		var d := _dir(i*2.4)
		var p := d*_roll(.03,1.1)-UP*.12
		_card(p,d*.13+UP*_roll(.46,.93),d.cross(UP)*_roll(.36,.75),straw.darkened(_roll(0,.22)))

# UV.y is distance from the fixed woody end, also used as wind weight.
func _card(base: Vector3, span: Vector3, wing: Vector3, hue: Color) -> void:
	_cards.set_color(hue.srgb_to_linear())
	_cards.set_normal((UP+span.normalized()*.52).normalized())
	for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
		_cards.set_uv(uv)
		_cards.add_vertex(base+span*uv.y+wing*(2*uv.x-1))
	for index: int in [0,1,2,2,1,3]:
		_cards.add_index(_card_count+index+(_wood_count if _surface == _cards else 0))
	_card_count += 4

func _materials() -> void:
	_rng.seed = 2807
	var noise := FastNoiseLite.new()
	noise.frequency = .091
	noise.fractal_octaves = 4
	var grain := Image.create(128,128,false,Image.FORMAT_RGB8)
	for y in 128:
		for x in 128:
			var warp := noise.get_noise_2d(x*.52,y*.24)*6
			var ridge := noise.get_noise_2d((x+warp)*2.9,y*.37)
			var tone := clampf(.83+ridge*.44+_roll(-.07,.07),.36,1)
			grain.set_pixel(x,y,Color(tone,tone,tone))
	grain.generate_mipmaps()
	_bark.vertex_color_use_as_albedo = true
	_bark.roughness = .97
	_bark.albedo_texture = ImageTexture.create_from_image(grain)
	var wind := Shader.new()
	wind.code = """
shader_type spatial;
render_mode cull_disabled, world_vertex_coords, specular_disabled;
uniform sampler2D spray : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
void vertex() {
	float wave = dot(VERTEX.xz, vec2(.48,.27)) - TIME*1.85;
	float gust = sin(wave) + .35*sin(wave*2.34 + VERTEX.y*3.1);
	float flex = max(0.0, UV.y);
	VERTEX.xz += vec2(.072,.031)*gust*flex;
	VERTEX.y += .022*flex*sin(wave*3.6+VERTEX.z*4.0);
}
void fragment() {
	vec4 leaf = UV.y < 0.0 ? vec4(.67,.67,.67,1.0) : texture(spray, UV);
	if (leaf.a < .34) discard;
	ALBEDO = leaf.rgb*COLOR.rgb;
	ROUGHNESS = .95;
	EMISSION = ALBEDO*(UV.y < 0.0 ? 0.0 : .085);
}
"""
	for kind in 3:
		var img := Image.create(384,384,false,Image.FORMAT_RGBA8)
		if kind == 2: _blossoms(img)
		else: _frond(img,kind == 0)
		img.fix_alpha_edges()
		img.generate_mipmaps()
		var mat := ShaderMaterial.new()
		mat.shader = wind
		mat.set_shader_parameter("spray",ImageTexture.create_from_image(img))
		_sprays.append(mat)

# Paint tapered strokes once, not per tree. The tooth profile and light
# midrib are baked into the cutout, so they cost no extra fragments.
func _stroke(img: Image, a: Vector2, b: Vector2, width: float, hue: Color, teeth := false) -> void:
	var axis := b-a
	var steps := ceili(axis.length()*1.38)
	var across := axis.normalized().orthogonal()
	for i in steps:
		var t := float(i)/steps
		var p := a+axis*t
		var w := width*(1.0-t*.82)
		if teeth: w = width*pow(sin(PI*t),.77)*(1.04-.26*fposmod(t*8,1))*(1.2-.51*t)
		for j in range(-int(w),int(w)+1):
			var q := Vector2i(p+across*j)
			if q.x < 0 or q.y < 0 or q.x >= 384 or q.y >= 384: continue
			var ink := hue
			if teeth: ink = hue.lightened(.2) if j==0 else hue.darkened((.15 if j<0 else .03)+.14*(1-t))
			img.set_pixelv(q,ink)

func _frond(img: Image, pine: bool) -> void:
	var wood := Color("65452e")
	_stroke(img,Vector2(192,0),Vector2(188,350),6,wood)
	for i in (24 if pine else 15):
		var side := 1 if i%2 else -1
		var a := Vector2(192-i*.2,8+i*(13 if pine else 21))
		var end := a+Vector2(side*_roll(109,164)*(1-a.y/480),_roll(49,96))
		_stroke(img,a,end,3,wood)
		var count := 33 if pine else 7
		for k in count:
			var p := a.lerp(end,float(k)/count)
			var angle := (end-a).angle()+_roll(.34,1.18)*(1 if k%2 else -1)
			var tip := p+Vector2.from_angle(angle)*_roll(29,57)
			tip = tip.clamp(Vector2(7,7),Vector2(376,376))
			if pine:
				var frost := Color("29504b").lightened(_roll(0,.21))
				_stroke(img,p,tip,3.6,frost)
				if k%2 == i%2 or k%5==0:
					_stroke(img,p,p.lerp(tip,.78),5,Color("c4d9eb").darkened(_roll(0,.21)))
			else:
				_stroke(img,p,tip,_roll(8,14),Color.WHITE.darkened(_roll(0,.24)),true)

func _blossoms(img: Image) -> void:
	for i in 84:
		var base := Vector2(_roll(35,349),0)
		var tip := base+Vector2(_roll(-83,83),_roll(93,282))
		var green := Color("a8bf59").darkened(_roll(0,.53))
		var bend := base.lerp(tip,.54)-Vector2((tip.x-base.x)*.22,0)
		_stroke(img,base,bend,6,green.darkened(.29))
		_stroke(img,bend,tip,4,green)
	for i in 4:
		var base := Vector2(68+i*73,0)
		var bud := base+Vector2(_roll(-37,37),_roll(234,355))
		_stroke(img,base,bud,3,Color("778447"))
		for j in 7:
			var petal := Vector2.from_angle(j*TAU/7)*_roll(12,19)
			_stroke(img,bud+petal,bud,5,Color("fff7df") if i%2 else Color("ffb838"))
		_stroke(img,bud-Vector2(0,4),bud+Vector2(0,6),6,Color("b95c12"))

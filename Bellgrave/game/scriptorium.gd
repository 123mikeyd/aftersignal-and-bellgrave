extends Node3D
## The sealed collections. Local +Z always points inward from the current wall.
const GOLD = Color("cf9751")
const INK = Color("201925")
const OAK = Color("613328")
const BONE = Color("efdbab")
const DYES = [Color("256868"),Color("873744"),Color("46292b"),Color("243361"),Color("3c514c"),Color("501c41")]
const LAMPS = [Color("68ffdc"),Color("ffbd67"),Color("ff5416"),Color("77caff"),Color("ffe193"),Color("ff4369")]
enum {STONE, TIMBER, LIGHT, ORB, FIRE, STACK}
var _models: Array[Mesh] = []
var _batches: Array = []
var _frame := Transform3D.IDENTITY
var _rng := RandomNumberGenerator.new()
var _id: int
var _glow: Color
var _dye: Color

func make(rooms:Array, heights:Array, links:Array) -> void:
	_rng.seed = 72353
	if _models.is_empty():
		_materials()
	_rng.seed = 98217
	for i in range(12,18):
		_id = i-12
		_glow = LAMPS[_id]
		_dye = DYES[_id]
		var rect: Rect2 = rooms[i]
		var c := rect.get_center()
		var room := Node3D.new()
		room.name = ["DeadAtlas","Copyists","Pyre","Meridian","Edicts","TheReader"][_id]
		room.position = Vector3(c.x,heights[i],c.y)
		add_child(room)
		var doors := {}
		for e: Vector2i in links:
			if e.x != i and e.y != i: continue
			var d: Vector2 = rooms[e.y if e.x == i else e.x].get_center()-c
			var direction := Vector2i(int(signf(d.x)),0) if absf(d.x)>absf(d.y) else Vector2i(0,int(signf(d.y)))
			doors[direction] = true
		_batches = [[],[],[],[],[],[]]
		_frame = Transform3D.IDENTITY
		_hall(rect.size)
		for side in 4:
			var rot := Basis(Vector3.UP,-PI*side*0.5)
			var span := rect.size[side%2]
			var depth := rect.size[1-side%2]
			_frame = Transform3D(rot,rot*Vector3(0,0,-depth*0.5))
			var door := doors.has([Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT][side])
			var half := span*0.5
			if door:
				for s in [-1,1]:
					_wall(s*(half+4)*0.5,half-4)
					_box(Vector3(s*4.24,5.5,0.29),Vector3(0.48,11,0.56),INK)
					_box(Vector3(s*4.13,5.5,0.59),Vector3(0.065,11,0.06),_glow,LIGHT)
			else:
				_wall(0,span)
			var edge := 4.55 if door else 0.0
			var count := maxi(1,roundi((half-edge-1.25)/4.7))
			var w := (half-edge-1.25)/count
			var wall := _frame
			for s in [-1,1]:
				for j in count:
					_frame = wall.translated_local(Vector3(s*(edge+(j+0.5)*w),0,0))
					_bay(w,j+side+(1 if s>0 else 0))
			_frame = wall
			if _id==2 or side%2==0:
				var light := OmniLight3D.new()
				light.position = wall*Vector3(edge+w*0.5,3.5,2)
				light.light_color = _glow
				light.omni_range = 12
				light.light_energy = 4
				room.add_child(light)
		_flush(room)
	_batches.clear()

# Shared mipmapped ashlar and leather-spine textures; no asset imports.
func _materials() -> void:
	var ash := Image.create(256,256,false,Image.FORMAT_RGB8)
	var books := Image.create(256,128,false,Image.FORMAT_RGB8)
	books.fill(INK)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.065
	var grain := noise.get_image(256,256)
	for y in 256:
		for x in 256:
			var u := (x+32*((y>>5)%2))%64
			var v := y%32
			var value := 0.66+grain.get_pixel(x,y).r*0.38+_rng.randf_range(-0.06,0.06)
			if u==0 or v==0: value *= 0.42
			elif u==1 or v==1: value = 1.0
			ash.set_pixel(x,y,Color(value,value,value))
	for row in 4:
		var x := 0
		while x<254:
			var w := mini(256-x,_rng.randi_range(5,13))
			var h := _rng.randi_range(19,29)
			var y := row*32+31-h
			var dye: Color = [OAK,Color("295859"),Color("9d4938"),Color("7b643c"),Color("433949")][_rng.randi_range(0,4)]
			books.fill_rect(Rect2i(x,y,w-1,h),dye)
			for k in [2,5,h-4]: books.fill_rect(Rect2i(x,y+k,w-1,1),GOLD)
			x += w
	ash.generate_mipmaps()
	books.generate_mipmaps()
	for k in 6:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.79
		var mesh: PrimitiveMesh = BoxMesh.new()
		if k==STONE:
			mat.albedo_texture = ImageTexture.create_from_image(ash)
			mat.uv1_triplanar = true
			mat.uv1_world_triplanar = true
			mat.uv1_scale = Vector3.ONE*0.19
		elif k==STACK:
			mat.albedo_texture = ImageTexture.create_from_image(books)
		elif k in [LIGHT,ORB,FIRE]:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			if k==ORB:
				var sphere := SphereMesh.new()
				sphere.radial_segments = 16
				sphere.rings = 8
				mesh = sphere
			elif k==FIRE:
				var cone := CylinderMesh.new()
				cone.height = 1
				cone.top_radius = 0
				cone.radial_segments = 6
				mesh = cone
		mesh.material = mat
		_models.append(mesh)

func _box(p:Vector3,size:Vector3,tint:Color,kind:=TIMBER,rot:=Basis.IDENTITY) -> void:
	_batches[kind].append([_frame*Transform3D(rot.scaled_local(size),p),tint])

func _flush(room:Node3D) -> void:
	for k in _models.size():
		var data: Array = _batches[k]
		if data.is_empty(): continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _models[k]
		mm.instance_count = data.size()
		for j in data.size():
			mm.set_instance_transform(j,data[j][0])
			mm.set_instance_color(j,data[j][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		room.add_child(node)

func _ring(p:Vector3,r:float,thick:float,color:Color,plane:=Basis.IDENTITY,kind:=TIMBER) -> void:
	for i in 48:
		var rot := plane*Basis(Vector3.UP,i*TAU/48)
		_box(p+rot.z*r,Vector3(r*0.133,thick,thick),color,kind,rot)

func _hall(size:Vector2) -> void:
	_box(Vector3(0,-0.05,0),Vector3(size.x,0.1,size.y),Color("716961").lerp(_dye,0.23),STONE)
	_box(Vector3(0,11.05,0),Vector3(size.x,0.1,size.y),_dye.darkened(0.45),STONE)
	var r := minf(size.x,size.y)*0.28
	for axis in 2:
		var rot := Basis(Vector3.UP,axis*PI/2)
		for s in [-1,1]:
			_box(rot*Vector3(s*2.3,0.006,0),Vector3(0.14,0.01,size.y if axis==0 else size.x),GOLD,TIMBER,rot)
		for i in range(-floori((size[axis]*0.5-1.6)/4),floori((size[axis]*0.5-1.6)/4)+1):
			_box(rot*Vector3(i*4,10.76+axis*0.12,0),Vector3(0.28,0.23,size[1-axis]-3),OAK,TIMBER,rot)
	for scale_r in [0.36,0.9,1.0]: _ring(Vector3(0,0.014,0),r*scale_r,0.024,GOLD)
	for i in 32:
		var rot := Basis(Vector3.UP,TAU*i/32)
		_box(rot*Vector3(0,0.018,r*0.95),Vector3(0.09,0.015,r*0.1),_glow if i%4==0 else GOLD,TIMBER,rot)
		if i%4==0:
			_box(rot*Vector3(0,0.011,r*0.43),Vector3(0.18,0.017,r*(0.85 if i%8==0 else 0.5)),_dye,TIMBER,rot)
	var hub := Vector3(0,7.8,0)
	_ring(hub,3.8,0.16,GOLD)
	_ring(hub+Vector3.UP*0.18,3.8,0.055,_glow,Basis.IDENTITY,LIGHT)
	for i in 12:
		var at := hub+Vector3(0,0,3.8).rotated(Vector3.UP,TAU*i/12)
		if i%3==0: _box(at+Vector3.UP*1.6,Vector3(0.06,3.2,0.06),GOLD)
		_box(at-Vector3.UP*0.42,Vector3(0.18,0.8,0.18),_glow,ORB)
	match _id:
		0:
			for i in 8:
				var rot := Basis(Vector3.UP,i*PI/4)
				_box(hub+rot.z*1.55,Vector3(0.25,0.18,3.1),GOLD,TIMBER,rot)
		1,2:
			for i in 60:
				var angle := i*0.34
				var p := Vector3(sin(angle)*3.2,5+i*0.08,cos(angle)*3.2)
				_box(p,Vector3(0.48,0.02,0.72),BONE if _id==1 else _glow,TIMBER if _id==1 else LIGHT,Basis.from_euler(Vector3(angle,angle,0.6)))
		3:
			_box(hub,Vector3.ONE*1.75,_glow,ORB)
			for i in 4:
				var rot := Basis.from_euler(Vector3(0.45+i*0.35,i,0))
				_ring(hub,1.4+i*0.44,0.095,GOLD,rot)
				_box(hub+rot.x*(1.4+i*0.44),Vector3.ONE*0.42,BONE,ORB)
			for i in 220:
				_box(Vector3(_rng.randf_range(-size.x*0.43,size.x*0.43),10.45,_rng.randf_range(-size.y*0.43,size.y*0.43)),Vector3.ONE*_rng.randf_range(0.035,0.14),_glow,LIGHT)
		4:
			_box(hub,Vector3(6,0.15,0.15),GOLD)
			_box(hub+Vector3.UP*1.5,Vector3(0.15,3,0.15),GOLD)
			for s in [-1,1]:
				var pan := hub+Vector3(s*2.55,-2,0)
				_ring(pan,1,0.13,GOLD)
				for j in 3:
					var rot := Basis(Vector3.UP,j*TAU/3)
					_box(pan+rot.z*0.5+Vector3.UP,Vector3(0.04,2.24,0.04),GOLD,TIMBER,rot*Basis(Vector3.RIGHT,-0.464))
		5:
			_box(hub,Vector3(3,2.5,3),BONE,ORB)
			_box(hub-Vector3.UP*0.52,Vector3(2.95,1.86,2.95),_glow,ORB)
			_box(hub-Vector3.UP*0.98,Vector3(0.84,1.28,1.95),INK,ORB)
			for i in 24:
				var rot := Basis(Vector3.UP,i*TAU/24)
				_box(hub+rot.z*2.7,Vector3(0.09,0.09,2.2),GOLD,TIMBER,rot)

func _wall(x:float,w:float) -> void:
	_box(Vector3(x,5.5,0.09),Vector3(w,11,0.18),Color("685655"),STONE)
	for y in [0.23,8.8,10.64]:
		_box(Vector3(x,y,0.33),Vector3(w,0.44,0.46),INK)
		_box(Vector3(x,y+0.15,0.58),Vector3(w,0.06,0.06),GOLD)

func _bay(w:float,index:int) -> void:
	var scroll := w*0.72
	_box(Vector3(0,4.45,0.225),Vector3(w-0.27,8.2,0.11),_dye)
	for s in [-1,1]:
		_box(Vector3(s*(w*0.5-0.14),4.6,0.39),Vector3(0.23,8.4,0.45),OAK)
		_box(Vector3(s*(w*0.5-0.14),4.6,0.64),Vector3(0.045,8.4,0.07),GOLD)
		_box(Vector3(s*w*0.22,7.75,0.54),Vector3(w*0.53,0.21,0.27),GOLD,TIMBER,Basis(Vector3.BACK,-s*0.63))
	_box(Vector3(0,7.58,0.65),Vector3(0.47,0.47,0.12),_glow,LIGHT,Basis(Vector3.BACK,PI/4))
	match _id:
		0:
			_box(Vector3(0,4,0.38),Vector3(scroll,4.8,0.07),BONE)
			for y in [1.55,6.45]: _box(Vector3(0,y,0.4),Vector3(scroll+0.36,0.16,0.23),GOLD)
			for i in 6:
				_box(Vector3((i-2.5)*scroll/6,4,0.421),Vector3(0.018,4.74,0.01),GOLD)
				_box(Vector3(0,2+i*0.79,0.421),Vector3(scroll,0.018,0.01),GOLD)
			for i in 26:
				var x := sin(index+i*0.41)*scroll*0.19
				_box(Vector3(x,2+i*0.15,0.44),Vector3(scroll*(0.28+0.15*sin(i*0.8)),0.16,0.02),_dye)
				if i%5==0: _box(Vector3(x,2+i*0.15,0.48),Vector3(0.18,0.18,0.09),Color.FIREBRICK,TIMBER,Basis(Vector3.BACK,PI/4))
		1,2:
			for row in 3:
				var y := 1.38+row*1.8
				_box(Vector3(0,y+0.9,0.37),Vector3(w-0.53,1.8,0.24),Color.WHITE if _id==1 else Color("ad8472"),STACK)
				for j in 4: _box(Vector3(0,y+j*0.45,0.51),Vector3(w-0.46,0.055,0.22),OAK)
			if _id==1:
				_box(Vector3(0,1,0.7),Vector3(scroll,0.16,1.07),OAK)
				for s in [-1,1]:
					_box(Vector3(s*scroll*0.4,0.47,0.89),Vector3(0.18,0.94,0.51),OAK)
					_box(Vector3(s*0.22,1.13,0.91),Vector3(0.44,0.08,0.55),BONE,TIMBER,Basis(Vector3.BACK,s*0.15))
					_box(Vector3(s*scroll*0.38,1.34,0.84),Vector3(0.1,0.52,0.1),BONE)
					_box(Vector3(s*scroll*0.38,1.7,0.84),Vector3(0.13,0.24,0.13),_glow,ORB)
			else:
				for j in 15:
					var x := _rng.randf_range(-scroll*0.42,scroll*0.42)
					var h := _rng.randf_range(0.65,3.8)
					var y := 0.5 if j%3 else 3.1
					_box(Vector3(x,y+h/2,0.77),Vector3(0.54,h,0.37),_glow,FIRE,Basis(Vector3.BACK,0.16*sin(j)))
					_box(Vector3(x,y+h*0.28,0.96),Vector3(0.3,h*0.56,0.25),Color("ffca55"),FIRE)
					_box(Vector3(x,y+h+1,0.87),Vector3.ONE*0.069,_glow,LIGHT)
		3:
			var center := Vector3(0,4,0.47)
			_ring(center,scroll*0.43,0.09,GOLD,Basis(Vector3.RIGHT,PI/2))
			for i in 16:
				var rot := Basis(Vector3.BACK,i*PI/8)
				_box(center+rot.y*scroll*0.36,Vector3(0.055,0.28,0.09),BONE,TIMBER,rot)
			_box(center,Vector3(0.1,scroll*0.78,0.12),_glow,LIGHT,Basis(Vector3.BACK,index*0.77))
			_box(center,Vector3.ONE*0.44,_glow,ORB)
		4:
			for j in 6:
				var y := 1.15+j*0.98
				_box(Vector3(0,y,0.39),Vector3(scroll,0.88,0.23),INK)
				for k in 4: _box(Vector3(-0.24,y+0.25-k*0.13,0.52),Vector3(scroll*_rng.randf_range(0.33,0.57),0.035,0.03),BONE)
				_box(Vector3(scroll*0.35,y,0.57),Vector3(0.45,0.45,0.14),Color.FIREBRICK,ORB)
			for s in [-1,1]: _box(Vector3(s*scroll*0.46,3.6,0.55),Vector3(0.13,6.3,0.12),GOLD)
		5:
			_box(Vector3(0,3.6,0.38),Vector3(scroll,6.15,0.15),INK)
			for s in [-1,1]:
				for j in 4:
					_box(Vector3(s*(0.38+j*0.2),3.2,0.54),Vector3(0.11,4.7-j*0.49,0.14),GOLD,TIMBER,Basis(Vector3.BACK,s*0.14))
				_box(Vector3(s*0.48,2.4,0.77),Vector3(0.97,1.02,0.16),BONE,TIMBER,Basis(Vector3.BACK,s*0.21))
			_box(Vector3(0,5.1,0.58),Vector3(1.28,2.32,0.57),BONE,ORB)
			for j in 3:
				_box(Vector3(0,4.72+j*0.39,0.86),Vector3(0.9-j*0.11,0.26,0.09),INK,ORB)
				_box(Vector3(0,4.72+j*0.39,0.92),Vector3(0.12,0.21,0.06),_glow,ORB)

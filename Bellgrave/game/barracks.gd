extends Node3D

# One static surface per hall. Wall-local X follows the wall, +Z points inside.
const HALLS = ["Armory", "RainCourt", "BrokenGate", "Rookery", "DuelPit", "CenturionCourt"]
const ROCK = Color("77756d")
const TRIM = Color("98907e")
const OAK = Color("533729")
const IRON = Color("35363a")
const BRASS = Color("bf8a46")
const ASH = Color("bbb199")
const RED = Color("812e25")
const DARK = Color("211e1c")
const GLASS = Color("9abccc")
var _batch: SurfaceTool
var _frame: Transform3D
var _rng := RandomNumberGenerator.new()

func make(rooms: Array, heights: Array, links: Array) -> void:
	var finish := _finish()
	for i in 6:
		var rect: Rect2 = rooms[i]
		var center := rect.get_center()
		var half := rect.size * 0.5
		var exits := [false, false, false, false]
		for pair: Vector2i in links:
			if pair.x != i and pair.y != i:
				continue
			var other: Rect2 = rooms[pair.x + pair.y - i]
			var d := other.get_center() - center
			if absf(d.x) > absf(d.y):
				exits[1 if d.x > 0 else 3] = true
			elif d.y != 0:
				exits[2 if d.y > 0 else 0] = true
		_rng.seed = 89171 + i
		_batch = SurfaceTool.new()
		_batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batch.set_material(finish)
		_frame = Transform3D.IDENTITY
		# UV2 carries the yard number and the radius of its worn floor markings.
		_batch.set_uv2(Vector2(i, minf(half.x, half.y) * 0.68))
		_panel(Vector3.ZERO, Vector3.RIGHT * half.x, Vector3.FORWARD * half.y, ROCK, 2)
		_panel(Vector3.UP * 11, Vector3.RIGHT * half.x, Vector3.BACK * half.y, Color("484443"), 1)
		for side in 4:
			var width := half[side % 2]
			var depth := half[1 - side % 2]
			var inward: Vector3 = [Vector3.BACK, Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT][side]
			_frame = Transform3D(Basis(Vector3.UP.cross(inward), Vector3.UP, inward), -inward * depth)
			_wall(i, width, exits[side])
		var hall := MeshInstance3D.new()
		hall.name = HALLS[i]
		hall.mesh = _batch.commit()
		hall.position = Vector3(center.x, heights[i], center.y)
		add_child(hall)
	_batch = null

func _panel(p: Vector3, u: Vector3, v: Vector3, tint: Color, kind: int) -> void:
	var n := u.cross(v).normalized()
	_batch.set_normal(_frame.basis * n)
	_batch.set_color(tint.srgb_to_linear())
	_batch.set_uv(Vector2(kind, 0))
	for point: Vector3 in [p-u-v, p-u+v, p+u+v, p-u-v, p+u+v, p+u-v]:
		_batch.add_vertex(_frame * point)

func _block(x: float, y: float, z: float, w: float, h: float, depth: float, tint: Color, angle := 0.0) -> void:
	var p := Vector3(x,y,z)
	var u := Vector3(cos(angle),sin(angle),0) * w * 0.5
	var v := Vector3(-sin(angle),cos(angle),0) * h * 0.5
	var a := Vector3.BACK * depth * 0.5
	var kind := 3 if tint == GLASS else 0
	_panel(p+a,u,v,tint,kind)
	_panel(p-a,-u,v,tint,kind)
	_panel(p+u,-a,v,tint,kind)
	_panel(p-u,a,v,tint,kind)
	_panel(p+v,u,-a,tint,kind)
	_panel(p-v,u,a,tint,kind)

func _wall(id: int, half: float, door: bool) -> void:
	# Split every course, including the cornice. Nothing bridges a connected side.
	var gap := 4.0 if door else 0.0
	var length := half - gap
	var count := maxi(1, roundi(length / 5.6))
	var pitch := length / count
	for sign_x in [-1.0, 1.0]:
		var mid: float = sign_x * (gap + length * 0.5)
		_panel(Vector3(mid,5.5,0), Vector3.RIGHT * length * 0.5, Vector3.UP * 5.5, ROCK, 1)
		_block(mid,0.25,0.14,length,0.5,0.28,ROCK)
		_block(mid,0.54,0.17,length,0.09,0.34,TRIM)
		_block(mid,5.35,0.12,length,0.27,0.24,OAK if id == 3 else TRIM)
		_block(mid,10.63,0.32,length,0.68,0.64,OAK)
		for j in count:
			var x: float = sign_x * (gap + pitch * (j + 0.5))
			var edge: float = sign_x * (gap + pitch * j + 0.44)
			_block(edge,5.42,0.22,0.62,10.84,0.44,ROCK)
			for y in [0.78,5.08,9.88]:
				_block(edge,y,0.31,0.86,0.32,0.62,TRIM)
			var radius := pitch * 0.39
			for k in 11:
				var a := PI * (k + 0.5) / 11
				_block(x+radius*cos(a),6.6+radius*sin(a),0.17,0.38 if k != 5 else 0.59,radius*0.288,0.34,TRIM.darkened(_rng.randf_range(0,0.22)),a)
			if id == 1 or id == 3 or j % 2 == 0:
				var span := 1.32 if id == 1 else 0.56
				_block(x,6.91,0.05,span+0.36,2.66,0.1,DARK)
				_block(x,6.91,0.11,span,2.41,0.03,GLASS)
				_block(x,6.91,0.16,0.09,2.49,0.08,IRON)
				_block(x,7.38,0.16,span,0.09,0.08,IRON)
				_block(x,5.65,0.2,span+0.56,0.17,0.4,TRIM)
			_furnish(id,x,j)
			for chip in 10:
				var size := _rng.randf_range(0.045,0.19)
				_block(x+_rng.randf_range(-1.5,1.5),size*0.34,_rng.randf_range(0.43,1.04),size*1.46,size*0.63,size,ASH.darkened(_rng.randf_range(0.1,0.65)))

func _furnish(id: int, x: float, bay: int) -> void:
	match id:
		0: # Missing pikes and bucklers on the old issue racks.
			for y in [0.86,2.41]:
				_block(x,y,0.16,3.1,0.2,0.32,OAK)
			for k in range(-3,4):
				if _rng.randf() < 0.33: continue
				var h := _rng.randf_range(2.4,3.4)
				_block(x+k*0.42,0.61+h/2,0.36,0.071,h,0.07,OAK)
				_block(x+k*0.42,h+0.72,0.36,0.23,0.23,0.08,TRIM,PI/4)
			_shield(x-0.64,1.48)
		1: # Oxidised rain leaders, split at the drain.
			_block(x,2.91,0.18,0.24,4.58,0.33,Color("41675c"))
			for y in [1.1,2.7,4.52]:
				_block(x,y,0.21,0.37,0.12,0.41,IRON)
			for k in 6:
				_block(x-0.5+k*0.2,0.028,0.66,0.12,0.056,0.63,IRON)
		2: # Broken grille sections retained against the flanking masonry.
			for y in [2.92,4.53]:
				_block(x,y,0.14,3.24,0.21,0.26,OAK)
			for k in range(-3,4):
				var drop := _rng.randf_range(1.1,4.0)
				_block(x+k*0.47,5.18-drop/2,0.32,0.156,drop,0.17,IRON)
				_block(x+k*0.47,5.18-drop,0.32,0.19,0.19,0.19,IRON,PI/4)
				_block(x+k*0.47,4.53,0.42,0.09,0.09,0.06,BRASS)
		3: # Empty pigeonholes, twig nests and snapped landing boards.
			for row in 3:
				var y := 1.94+row*1.04
				_block(x,y-0.4,0.29,3.12,0.13,0.58,OAK)
				for col in range(-1,2):
					var nx := x+col*0.94
					_block(nx,y,0.09,0.72,0.73,0.18,OAK)
					_block(nx,y,0.19,0.53,0.54,0.03,DARK)
					if _rng.randf()<0.39:
						for twig in 5:
							_block(nx,y-0.29,0.31+twig*0.05,0.58,0.043,0.048,TRIM,_rng.randf_range(-0.26,0.26))
		4:
			for tilt in [-0.74,0.74]:
				_block(x,2.79,0.21+tilt*0.1,0.14,3.1,0.12,TRIM,tilt)
				_block(x+sin(tilt),2.79-cos(tilt),0.22+tilt*0.1,0.78,0.12,0.14,BRASS,tilt)
			_shield(x,2.79)
		5:
			_block(x,4.92,0.23,3.1,0.13,0.16,BRASS)
			for k in range(-5,6):
				var length := 3.96-absf(k)*0.23-_rng.randf_range(0,0.46)
				_block(x+k*0.216,4.87-length/2,0.16+0.036*cos(k*2),0.22,length,0.085,BRASS if absi(k)==5 else RED.darkened(0.13+0.13*cos(k*2)))
			_block(x,3.42,0.29,1.08,1.08,0.07,BRASS,PI/4)
			_block(x,3.42,0.34,0.75,0.75,0.05,RED,PI/4)
			for k in range(-1,2):
				_block(x+k*0.2,3.42,0.39,0.072,0.5,0.06,ASH)

func _shield(x: float, y: float) -> void:
	for k in 4:
		_block(x,y,0.47+k*0.013,1.22,0.51,0.1,BRASS,k*PI/4)
		_block(x,y,0.54+k*0.013,1.1,0.46,0.1,RED,k*PI/4)
	_block(x,y,0.65,0.33,0.33,0.14,IRON,PI/4)

func _finish() -> ShaderMaterial:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.04
	noise.fractal_octaves = 5
	var img := noise.get_seamless_image(512,512)
	img.generate_mipmaps()
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 pos;
varying vec3 face;
void vertex(){pos=VERTEX; face=NORMAL;}
void fragment(){
 bool paving=UV.x>1.5 && UV.x<2.5;
 vec2 q=abs(face.y)>.75?pos.xz:vec2(dot(pos.xz,face.zx*vec2(1.,-1.)),pos.y);
 float stain=texture(grain,q*.047).r;
 float grit=texture(grain,q*.65).r;
 float ash=texture(grain,q*.15+stain*.09).r;
 float wet=smoothstep(.42,.69,stain+.14*(grit-.5));
 vec3 col=COLOR.rgb*(.44+grit*.7+ash*.45);
 float relief=grit*.012;
 if(UV.x>.5 && UV.x<2.5){
  vec2 tile=q/(paving?vec2(1.64,1.13):vec2(1.21,.57))+.033*(grit-.5);
  tile.x+=.5*mod(floor(tile.y),2.);
  vec2 dist=.5-abs(fract(tile)-.5);
  float edge=min(dist.x*1.6,dist.y);
  float stone=smoothstep(.005,.045,edge);
  float block=fract(sin(dot(floor(tile),vec2(41.3,83.1)))*3721.);
  col*=mix(.22,.72+block*.48,stone);
  relief+=stone*.024;
  if(paving){
   float r=length(q);
   float line=abs(r-UV2.y);
   if(UV2.x>3.5){
    if(UV2.x<4.5 && r<UV2.y) col=mix(col,vec3(.26,.145,.072)*grit,.79);
    if((line<.105 || abs(line-.44)<.038 || abs(r-1.15)<.068) && ash>.28) col=vec3(.52,.35,.15)*stone*grit;
   }
   if(abs(UV2.x-1.)<.2 && min(abs(q.x),abs(q.y))<.22) col*=.34;
   float pool=smoothstep(.58,.63,stain+.08*ash+(abs(UV2.x-1.)<.2?.06:0.));
   wet=max(wet,pool);
   relief*=1.-pool*.96;
   col=mix(col,vec3(.065,.085,.095),pool*.72);
   col=mix(col,vec3(.28,.26,.23),smoothstep(.64,.91,ash+grit*.12)*.58);
  }else{
   col*=.49+.51*smoothstep(0.,2.+stain,pos.y);
   col*=1.-.42*smoothstep(8.,11.,pos.y);
  }
 }
 vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
 vec3 a=cross(dy,NORMAL), b=cross(NORMAL,dx);
 float det=dot(dx,a);
 NORMAL=normalize(max(abs(det),.0000001)*NORMAL-sign(det)*(a*dFdx(relief)+b*dFdy(relief)));
 ALBEDO=col*(1.-.36*wet);
 ROUGHNESS=mix(.86,.15,wet);
 if(UV.x>2.5) EMISSION=vec3(.42,.58,.69)*(.7+grit*.5);
}
"""
	mat.set_shader_parameter("grain",ImageTexture.create_from_image(img))
	return mat

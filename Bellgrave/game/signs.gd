extends Node3D
## World-space, cosmetic only. A cast owns one triangle batch and at most one light.
const FLIGHT := 0.32
const RADIUS := 8.0
const ARC := [.75,.42,1.24,1.83,.9,1.45]
const PIGMENT := [Color("ff681c"), Color("fc1047"), Color("21bfff"), Color("83e126"), Color("6552ff"), Color("2fe0bd")]
const EDGE := [Color("ffe794"), Color("ff9f93"), Color("caffff"), Color("fff687"), Color("89ebff"), Color("ffd588")]
const INK := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float age;
float hash(vec2 p){return fract(52.982*fract(dot(p,vec2(.06711,.00584))));}
float noise(vec2 p){
 vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
 vec2 p=UV*2.-1.;
 float mask=1.;
 if(UV2.x>1.5){
  vec2 q=vec2(p.x*2.+UV2.y,UV.y*3.-age*6.);
  float n=noise(q)*.68+noise(q*2.7)*.32;
  float w=1.-abs(p.x+.48*(n-.5)+.15*sin(q.y*3.));
  mask=smoothstep(.0,.18,UV.y)*smoothstep(.12,.65,w-UV.y+n*.73-.25)*(1.-UV.y);
 }else if(UV2.x>.5){
  mask=pow(max(0.,1.-length(p)),2.7);
 }else if(UV2.x>0.1){
  mask=pow(max(0.,1.-abs(p.y)),1.6);
 }
 ALBEDO=COLOR.rgb*1.65;
 ALPHA=COLOR.a*mask;
}
"""
class Cast:
	var body: MeshInstance3D
	var mesh := ImmediateMesh.new()
	var mat := ShaderMaterial.new()
	var lamp: OmniLight3D
	var kit: int
	var mode: int
	var end: Vector3
	var age := 0.0
	var life: float

var _shader: Shader
var _active: Array[Cast] = []
# Current batch state. No per-particle nodes, timers or physics processing.
var _m: ImmediateMesh
var _right: Vector3
var _up: Vector3
var _eye: Vector3
var _base: Color
var _edge: Color
var _fade: float
var _t: float
var _id: int

func invoke(id: int, spell: int, origin: Vector3, target: Vector3) -> void:
	if id < 0 or id > 5 or spell < 0 or spell > 2:
		return
	if not _shader:
		_shader = Shader.new()
		_shader.code = INK
	var c := Cast.new()
	c.kit = id
	c.mode = spell
	c.end = target - origin
	c.life = [0.81, 1.85, 1.14][spell]
	c.mat.shader = _shader
	c.body = MeshInstance3D.new()
	c.body.mesh = c.mesh
	c.body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.body.top_level = true
	add_child(c.body)
	c.body.global_position = origin
	if _active.size() < 6:
		c.lamp = OmniLight3D.new()
		c.lamp.light_color = PIGMENT[id]
		c.lamp.omni_range = [3.5, 4.0, 10.0][spell]
		c.body.add_child(c.lamp)
	_active.append(c)
	set_process(true)
	_draw_cast(c)

func _process(delta: float) -> void:
	for i in range(_active.size()-1, -1, -1):
		var c := _active[i]
		c.age += delta
		if c.age >= c.life or not is_instance_valid(c.body):
			if is_instance_valid(c.body):
				c.body.queue_free()
			_active.remove_at(i)
		else:
			_draw_cast(c)
	if _active.is_empty():
		_m = null
		set_process(false)

func _draw_cast(c: Cast) -> void:
	var cam := get_viewport().get_camera_3d()
	var axes := cam.global_basis if cam else Basis.IDENTITY
	_right = axes.x
	_up = axes.y
	_eye = axes.z
	_id = c.kit
	_base = PIGMENT[_id]
	_edge = EDGE[_id]
	_t = c.age
	_fade = 1.0 - smoothstep(c.life * 0.59, c.life, _t)
	_m = c.mesh
	_m.clear_surfaces()
	c.mat.set_shader_parameter("age", _t)
	_m.surface_begin(Mesh.PRIMITIVE_TRIANGLES, c.mat)
	var light_at := Vector3.UP
	var power := 1.4
	match c.mode:
		0:
			light_at = _missile(c.end)
			power += 4.0 * exp(-absf(_t-FLIGHT)*19.0)
		1: _ward()
		2:
			_nova()
			light_at *= 2.0
			power = 6.0 * exp(-_t*3.0)
	_m.surface_end()
	if c.lamp:
		c.lamp.position = light_at
		c.lamp.light_energy = power * _fade

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, alpha: float, style := 0.0, seed_x := 0.0) -> void:
	_m.surface_set_color(Color(color, clampf(alpha*_fade,0,1)))
	_m.surface_set_uv2(Vector2(style,seed_x))
	_m.surface_set_uv(Vector2.ZERO)
	_m.surface_add_vertex(a)
	_m.surface_set_uv(Vector2.RIGHT)
	_m.surface_add_vertex(b)
	_m.surface_set_uv(Vector2.ONE)
	_m.surface_add_vertex(c)
	_m.surface_set_uv(Vector2.ZERO)
	_m.surface_add_vertex(a)
	_m.surface_set_uv(Vector2.ONE)
	_m.surface_add_vertex(c)
	_m.surface_set_uv(Vector2.DOWN)
	_m.surface_add_vertex(d)

func _glow(p: Vector3, size: float, color: Color, strength: float) -> void:
	var x := _right*size
	var y := _up*size
	_quad(p-x-y,p+x-y,p+x+y,p-x+y,color,strength,1.0)

func _line(a: Vector3,b: Vector3,w: float,color: Color,alpha := 1.0) -> void:
	var v := (b-a).cross(_eye).normalized()*w
	_quad(a-v,b-v,b+v,a+v,color,alpha,0.25)

func _dir(a: float) -> Vector3:
	return Vector3(cos(a),0,sin(a))

func _ring(p: Vector3,r: float,w: float,color: Color,alpha: float, sides := 48, spin := 0.0, tilt := 0.0) -> void:
	var a := _dir(spin).rotated(Vector3.RIGHT,tilt)
	for i in sides:
		var b := _dir(spin+TAU*(i+1)/sides).rotated(Vector3.RIGHT,tilt)
		_quad(p+a*(r-w),p+b*(r-w),p+b*(r+w),p+a*(r+w),color,alpha,0.25)
		a = b

func _flame(p: Vector3,w: float,h: float,offset: float) -> void:
	var x := _right*w
	var top := p + Vector3.UP*h
	_quad(p-x,p+x,top+x,top-x,_base,0.94,2.0,offset)
	_glow(p+Vector3.UP*h*.2,w*.92,_edge,.62)

# Split facets pick up different colours even with no scene lights.
func _fang(p: Vector3, axis: Vector3, w: float, alpha := 1.0) -> void:
	var x := axis.cross(_eye).normalized()*w
	var mid := p+axis*.28
	var tip := p+axis
	_quad(p,mid-x,tip,mid+x*.19,_base,alpha*.76)
	_quad(p,mid+x*.19,tip,mid+x,_edge,alpha*.87)

func _sparks(p: Vector3,u: float,r: float,n: int) -> void:
	for i in n:
		var k := fmod(i*.61803+.15,1.0)
		var d := _dir(i*2.4+u*.32)
		var v := d*(.25+.75*k)+Vector3.UP*(.12+.56*absf(sin(i*7.1)))
		var q := p + r*u*(v-Vector3.UP*.47*u)
		_line(q,q+v*(.05+r*.042)*(1.0-u),.018+.036*k,_edge if i%3 else _base,1.0-u*.6)
		if i%4 == 0:
			_glow(q,.14+.21*k,_base,.85)

func _path(end: Vector3,u: float) -> Vector3:
	var s := sin(PI*u)
	var p: Vector3 = end*u + Vector3.UP*(s*ARC[_id])
	var side := end.cross(Vector3.UP).normalized()
	match _id:
		1: p += side*s*.8
		4: p += (side*sin(u*41.0)+Vector3.UP*cos(u*53.0))*s*.24
		5: p += side*sin(TAU*u)*.55
	return p

func _missile(end: Vector3) -> Vector3:
	var u := minf(_t/FLIGHT,1.0)
	var head := _path(end,u)
	var tail := clampf((_t-.22)/FLIGHT,0,1)
	if tail < u:
		var prev := _path(end,tail)
		for i in range(1,25):
			var k := i/24.0
			var q := _path(end,lerpf(tail,u,k))
			var a := k*(1.0-smoothstep(FLIGHT,FLIGHT+.22,_t))
			_line(prev,q,.34*k,_base,a)
			_line(prev,q,.075*k,_edge,a)
			var wing := _up*sin(k*11.-_t*26.)*.22
			if _id == 0 and i%3 == 0: _flame(q,.19*a,a*.9,i)
			if _id == 1: _line(prev+wing,q+wing+_up*.07,.1,_base,a)
			if _id == 2 and i%4 == 0: _fang(q,wing*1.7,.055,a)
			if _id == 3: _glow(q+wing,.36*k,_base,a*.44)
			if _id == 4: _line(prev+wing,q-wing,.045,_edge,a)
			if _id == 5 and i%5 == 0: _ring(q,.24*k,.035,_edge,a,12,k,1.2)
			prev = q
	if _t < FLIGHT:
		var dir := (head-_path(end,u-.02)).normalized()
		_glow(head,1.0,_base,1.)
		_glow(head,.42,_edge,1.)
		_fang(head-dir*.62,dir*.72,.18 if _id!=2 else .1)
	else:
		var hit := (_t-FLIGHT)/.49
		var blast := sqrt(hit)
		_glow(end,2.4-blast,_base,1.-hit)
		_glow(end,.94,_edge,1.-hit)
		_ring(end+Vector3.UP*.075,1.95*blast,.19*(1.-hit),_edge,.95)
		_sparks(end,blast,2.25,35)
		for i in 7:
			var d := _dir(i*TAU/7.)
			_fang(end+d*.12,(d+Vector3.UP)*1.24*(1.-hit),.11)
	return head+Vector3.UP*.32

func _ward() -> void:
	var r := .12+1.23*(1.-exp(-_t*15.))
	var p := Vector3.UP*1.11
	var spin := _t*1.8
	_ring(Vector3.UP*.07,r,.14,_base,.9)
	_ring(Vector3.UP*.08,r*.91,.035,_edge,.96,12,-spin)
	# Fresnel-like limb and translucent meridians leave the actor visible.
	for i in 48:
		var a := TAU*i/48.
		var b := a+TAU/48.
		var x := _right*cos(a)+_up*sin(a)
		var y := _right*cos(b)+_up*sin(b)
		_quad(p+x*r*.75,p+y*r*.75,p+y*r,p+x*r,_base,.17,0.25)
		_line(p+x*r,p+y*r,.038,_edge,.68)
	for i in 12:
		var a := TAU*i/12.+spin
		var d := _dir(a)
		var side := _dir(a+PI*.5)
		var q := p+d*r
		var lift := Vector3.UP*(.51+.16*sin(a*3.+spin))
		match _id:
			0:
				var x := side*.29
				_quad(q-x+lift,q+x+lift,q+x*.66-lift,q-x*.66-lift,_base,.27)
				_line(q-x+lift,q+x+lift,.066,_edge)
				_fang(q-lift,lift*1.72,.083)
			1:
				var tip := p+_dir(a+.94)*r+lift
				_quad(q-lift,q+side*.43-lift*.78,tip,q+side*.2,_base,.74)
				_line(q-lift,tip,.045,_edge)
			2: _fang(q-lift,lift*2.55+side*.3,.19)
			3:
				var bulb := q+lift*sin(a*4.)
				_glow(bulb,.56,_base,.69)
				_ring(bulb,.22,.05,_edge,.79,14,a,1.26)
			4:
				var joint := q+lift*sin(i*5.+_t*35.)
				_line(q-lift,joint+side*.26,.086,_edge)
				_line(joint+side*.26,p+_dir(a+.524)*r-lift,.074,_base)
			5:
				var bead := q+lift*sin(a*2.)
				_glow(bead,.42,_base,.8)
				_fang(bead-Vector3.UP*.16,Vector3.UP*.32,.1)
		_glow(q+lift,.28,_base,.84)
	for i in 2:
		_ring(p,r,.038,_edge,.78,36,spin,sin(spin+i*PI)*(.55+.12*_id))

func _nova() -> void:
	var u := clampf(_t/.49,0.,1.)
	var r := RADIUS*(1.-pow(1.-u,2.3))
	var p := Vector3.UP*.09
	var spin := _t*1.24
	_ring(p,r,.69,_base,.76,72)
	_ring(p,r,.097,_edge,1.,72)
	_ring(p,r*.87,.066,_base,.89,64)
	_ring(p,r*.74,.069,_edge,.65,6+_id,spin)
	_ring(p,r*.74,.049,_base,.93,6+_id,-spin)
	_glow(p,4.2,_base,.73)
	_sparks(p,sqrt(_t/1.14),9.,92)
	for i in 36:
		var a := TAU*i/36.
		var d := _dir(a)
		var side := _dir(a+PI*.5)
		var q := p+d*r
		var k := .55+.45*sin(i*13.6+spin*4.)
		var h := Vector3.UP*(.6+2.3*k)
		_line(q-d*.44,q+d*.13,.064,_edge)
		if i%3 == 0:
			_fang(q-d*1.28,d*1.1,.17,.91)
		match _id:
			0: # Foundry: venting fire and broken iron teeth.
				_flame(q-d*.54,.85,h.y*1.54,i)
				_fang(q-d*.32,h*.64+d*.58,.31)
				_line(p+d*r*.29,q-d*k,.14,_base,.68)
			1: # Sanguine scythes peel out of the seal.
				if i%3: continue
				for j in 12:
					var f := j/12.
					var b := p+_dir(a+f+spin)*(r*(.34+.66*f))+Vector3.UP*f*f*1.8
					var c := p+_dir(a+f+.084+spin)*(r*(.395+.66*f))+Vector3.UP*(f+.084)*(f+.084)*1.8
					var w := Vector3.UP*sin(f*PI)*.87
					_quad(b,c,c+w,b+w,_base,.68)
					_line(b,c,.078,_edge)
			2: # Glacier: six snowflake ribs, splintered ice crown.
				_fang(q-d*.8,h+d*.84,.26+k*.21)
				if i%6: continue
				_line(p,q,.14,_edge)
				for j in range(2,5):
					var branch := p+d*r*j/6.
					for sign_x in [-1,1]:
						_line(branch,branch+(d+side*sign_x)*1.21,.085,_base)
			3: # Miasma: boils rise out of bubbling pools.
				var pool := p+d*r*(.49+k*.44)
				_ring(pool,.35+k,.16,_base,.83,12)
				_glow(pool+h*.51,1.85,_base,.45)
				_glow(pool+h*.72,.38,_edge,.89)
				_flame(pool,.71,1.3+k,i)
			4: # Forked sky strikes; keep the central sight line open.
				if i%4: continue
				var start := q
				for j in range(1,12):
					var off := sin(15.*j+i+floor(_t*24.))
					var stop := q + Vector3.UP*j*.65+side*off*.54-d*j*.21
					_line(start,stop,.38,_base,.77)
					_line(start,stop,.093,_edge)
					if j%4 == 0: _line(stop,stop+side*off*1.6-Vector3.UP,.052,_edge)
					start = stop
				_glow(q,2.2,_edge,.92)
			5: # Procession of lamp spirits and a gilded lotus.
				if i%2: continue
				var soul := q-d*.92+h*(.59+_t)
				_glow(soul,.99,_base,.87)
				_flame(soul,.46,1.36,i)
				_ring(soul+Vector3.UP*.83,.38,.056,_edge,.91,18)
				var mid := p+d*r*.54
				for sign_x in [-1,1]:
					var bend: Vector3 = mid+side*.99*sign_x+Vector3.UP*.54
					_line(p,bend,.061,_base)
					_line(bend,q,.068,_edge)

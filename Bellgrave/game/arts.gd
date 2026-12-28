extends Node3D
## Call from the weapon's release key. All distances are metres, local -Z forward.
const INK := Color("100919")
const HOT := Color("fff7df")
const TINT := [Color("ff2448"), Color("f00530"), Color("ffb823"), Color("58daff"), Color("8a91ff"), Color("ff5809"), Color("26ffbd"), Color("ff9938")]
const U := Vector3.UP
const F := Vector3.FORWARD
const R := Vector3.RIGHT
const STILL := 0
const SPIN := 1
const FLY := 2
const WAVE := 3
const DEBRIS := 4
const RISE := 5
const DROP := 6

# One immutable surface per recipe. UV = birth/lifetime, UV2 = motion/amount.
# A per-instance clock keeps overlapping casts independent, including during slow motion.
const FX := """
shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
instance uniform float age = 0.0;
varying float opacity;
void vertex(){
    float t = clamp((age-UV.x)/UV.y,0.,1.);
    float ease = 1.-(1.-t)*(1.-t);
    float p = UV2.y;
    int mode = int(UV2.x+0.5);
    opacity = smoothstep(0.,0.055,t)*(1.-smoothstep(0.48,1.,t));
    if(mode==1 || mode==5){
        float a = p*t*(1.45-0.45*t);
        VERTEX.xz = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*VERTEX.xz;
        if(mode==5){VERTEX.y+=t*t*2.3; VERTEX.xz*=1.-0.86*t*t;}
    }else if(mode==2){
        VERTEX.z-=p*min(1.,t*1.38);
    }else if(mode==3){
        VERTEX.xz*=mix(p,1.,ease);
    }else if(mode==4){
        VERTEX.y+=4.*p*t*(1.-t);
        VERTEX.xz*=0.82+0.18*ease;
    }else if(mode==6){
        float a = p*(1.-smoothstep(0.,0.32,t));
        VERTEX.y-=1.;
        VERTEX.yz=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*VERTEX.yz;
        VERTEX.y+=1.;
    }
}
void fragment(){
    vec3 c=COLOR.rgb;
    if(!OUTPUT_IS_SRGB){ c=pow(c,vec3(2.2)); }
    ALBEDO=c*(1.+2.6*smoothstep(0.55,1.,max(c.r,max(c.g,c.b))));
    ALPHA=COLOR.a*opacity;
}
"""
var _cache: Dictionary = {}
var _material: ShaderMaterial
var _mesh: ImmediateMesh
var _rng := RandomNumberGenerator.new()
var _c: Color

func unleash(id: int, pos: Vector3, dir: Vector3) -> void:
	if id < 0 or id >= TINT.size():
		return
	var forward := Vector3(dir.x, 0, dir.z).normalized()
	if forward.is_zero_approx():
		forward = F
	if not _cache.has(id):
		_cache[id] = _build(id)
	var fx := MeshInstance3D.new()
	fx.mesh = _cache[id]
	# Include shader displacement in the culling bounds.
	fx.custom_aabb = AABB(Vector3(-9,-2,-16),Vector3(18,10,25))
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.top_level = true
	add_child(fx)
	fx.global_transform = Transform3D(Basis.looking_at(forward, U), pos + U * 0.045)
	var flash := OmniLight3D.new()
	flash.light_color = TINT[id]
	flash.omni_range = 4.5
	flash.light_energy = 0.0
	flash.position = U + F * (1.8 if id in [0,2,3,4] else 0.0)
	fx.add_child(flash)
	var pulse := flash.create_tween()
	pulse.tween_property(flash, "light_energy", 3.0, 0.06)
	pulse.tween_property(flash, "light_energy", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pulse.tween_callback(flash.queue_free)
	var timeline := fx.create_tween()
	timeline.tween_method(_clock.bind(fx), 0.0, 1.3, 1.3)
	timeline.tween_callback(fx.queue_free)

func _clock(seconds: float, fx: MeshInstance3D) -> void:
	fx.set_instance_shader_parameter("age", seconds)

func _build(id: int) -> ImmediateMesh:
	if not _material:
		_material = ShaderMaterial.new()
		_material.shader = Shader.new()
		_material.shader.code = FX
	_rng.seed = 683 + id
	_c = TINT[id]
	_mesh = ImmediateMesh.new()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _material)
	match id:
		0: _cleaver()
		1, 6: _reap(id == 6)
		2: _lance()
		3: _frost()
		4: _charge()
		5: _flail()
		7: _quake()
	# Flecks travel in short parabolas, staggered with the advancing front.
	var reach: float = [8,5,15,4.5,9,6,5,8][id]
	for i in 64:
		var d := _rng.randf_range(0.1, 1.0)
		var point := _rad(i*2.4) * reach*d
		if id in [0,2,3,4]:
			point = F*reach*d + R*_rng.randf_range(-1.25,1.25)
		_stamp(0.06 + d*0.32, _rng.randf_range(0.35,0.81), DEBRIS, _rng.randf_range(0.25,2.1))
		_shard(point, U*_rng.randf_range(0.09,0.43) + _rad(i)*0.13, 0.038, _c if i%3 else HOT)
	_mesh.surface_end()
	return _mesh

func _stamp(start: float, life: float, motion := STILL, amount := 0.0) -> void:
	_mesh.surface_set_uv(Vector2(start,life))
	_mesh.surface_set_uv2(Vector2(motion,amount))

func _rad(a: float) -> Vector3:
	return Vector3(cos(a),0,sin(a))

func _v(point: Vector3, color: Color) -> void:
	_mesh.surface_set_color(color)
	_mesh.surface_add_vertex(point)

func _strip(a: Vector3, b: Vector3, c: Vector3, d: Vector3, inner: Color, outer: Color) -> void:
	_v(a,inner); _v(b,outer); _v(c,inner)
	_v(c,inner); _v(b,outer); _v(d,outer)

func _line(a: Vector3, b: Vector3, w: Vector3, col: Color) -> void:
	_strip(a-w,a+w,b-w,b+w,col,col)

func _shard(base: Vector3, axis: Vector3, width: float, col: Color) -> void:
	var mid := base + axis*0.35
	var side := axis.cross(R).normalized()*width
	if side.is_zero_approx(): side = U*width
	var edge := axis.normalized().cross(side)*width
	var rim := [mid+side,mid+edge,mid-side,mid-edge]
	for j in 4:
		var shade := col.darkened(0.17*j)
		_v(base,INK); _v(rim[j],shade); _v(rim[(j+1)%4],shade)
		_v(base+axis,HOT); _v(rim[j],shade); _v(rim[(j+1)%4],shade)

func _ring(radius: float, width: float, col: Color, center := Vector3.ZERO, vertical := false) -> void:
	for i in 60:
		var a := _rad(TAU*i/60.0)
		var b := _rad(TAU*(i+1)/60.0)
		if vertical:
			a = Vector3(a.x,a.z,0); b = Vector3(b.x,b.z,0)
		_strip(center+a*(radius-width),center+a*radius,center+b*(radius-width),center+b*radius,Color(col,0),col)

func _crack(axis: Vector3, length: float, delay: float) -> void:
	var side := axis.cross(U)
	var a := Vector3.ZERO
	for j in 12:
		var b := axis*length*((j+1)/12.0)+side*_rng.randf_range(-0.24,0.24)
		_stamp(delay+j*0.025,0.78)
		_line(a,b,side*0.17,INK)
		_line(a,b,side*0.064,_c)
		if j%2:
			var tip := b+axis*0.28+side*_rng.randf_range(-1.2,1.2)
			_v(a,_c); _v(b,_c); _v(tip,INK)
			_shard(b, U*_rng.randf_range(0.45,1.4)+side*0.32,0.23,Color("48283b"))
		a=b

func _cleaver() -> void:
	_stamp(0,0.55,DROP,1.6)
	for i in 36:
		var a := i*0.064-0.24
		var b := a+0.064
		var x := F*cos(a)+U*sin(a)
		var y := F*cos(b)+U*sin(b)
		var w := 1.75*sin(PI*i/36.0)
		_strip(U+x*(4-w),U+x*4,U+y*(4-w),U+y*4,Color("49051c99"),INK)
		_line(U+x*3.68,U+y*3.68,R*0.044,_c)
		_strip(U+x*4,U+x*4.14,U+y*4,U+y*4.14,_c,HOT)
		_strip(U+x*4.14,U+x*4.55,U+y*4.14,U+y*4.55,_c,Color(_c,0))
	_shard(U,F*4.2-U,0.46,INK)
	_crack(F,8,0.12)

func _reap(soul: bool) -> void:
	for j in (5 if soul else 3):
		var a := TAU*j/(5.0 if soul else 3.0)
		var life := 1.16 if soul else 0.84
		_stamp(j*0.025,life,RISE if soul else SPIN,8.4)
		var prev := Vector3.ZERO
		var inside := Vector3.ZERO
		for i in 41:
			var t := i/40.0
			var v := _rad(a-3.7+3.7*t)
			var radius := 1.0+4*t if soul else 3.1+1.9*t
			var p := v*radius+U*(0.9+0.52*sin(a+5*t)+j*0.12)
			var q := p-(v+U*0.45)*sin(PI*t)*(0.85 if soul else 1.45)
			if i:
				_strip(inside,prev,q,p,Color(_c,0.0) if soul else Color("42001788"),_c)
				_line(prev,p,U*(0.037*t),HOT)
				_line(prev+U*0.14,p+U*0.14,U*0.016,_c)
			prev=p; inside=q
		_shard(prev,-_rad(a+PI/2)*0.82,0.19,_c)
	_stamp(0.04,0.7,WAVE,0.25)
	_ring(5,0.24,_c)

func _lance() -> void:
	_stamp(0,0.62,FLY,11.0)
	var tip := U*1.2+F*4
	_shard(tip-F*2.7,F*2.7,0.48,_c)
	for j in 3:
		var blade := R.rotated(F,TAU*j/3.0)
		_strip(tip-F*4,tip-F*1.8+blade*0.65,tip,tip,Color(_c,0.08),_c)
	for side in [R,U]:
		_line(U*1.2,tip,side*0.068,HOT)
		for signum in [-1,1]:
			_shard(tip-F*1.15,-F*1.3+side*signum*0.82,0.11,_c)
	for i in 5:
		_stamp(0.025+i*0.08,0.44)
		_ring(1.15-i*0.13,0.16,_c,U*1.2+F*(2+i*2.8),true)
	for i in 48:
		_stamp(i*0.009,0.4)
		var a := F*(i*0.3125)+U*1.2
		_line(a,a+F*0.32,U*0.043,HOT)
		for j in [0.0,PI]:
			var x := _rad(j+i*0.43); var y := _rad(j+(i+1)*0.43)
			_line(a+Vector3(x.x,x.z,0)*0.45,a+F*0.313+Vector3(y.x,y.z,0)*0.45,U*0.047,_c)

func _frost() -> void:
	for s: float in [-1.0,1.0]:
		var delay := 0.0 if s<0 else 0.095
		for i in 32:
			_stamp(delay+0.003*i,0.54,FLY,3.5)
			var x := (i-16)*0.15
			var a := Vector3(x,1.65+s*x*0.68,-1+0.11*x*x)
			var b := Vector3(x+0.15,1.65+s*(x+0.15)*0.68,-1+0.11*(x+0.15)*(x+0.15))
			var halo := Vector3(-0.68*s,1,0)*0.36*sin(i*PI/32.0)
			_strip(a,a-F*0.65,b,b-F*0.65,_c,Color(_c,0))
			_strip(a,a+halo,b,b+halo,_c,Color(_c,0))
			_strip(a,a-halo,b,b-halo,_c,Color(_c,0))
			_line(a,b,U*0.075,HOT)
	for i in 17:
		var x := (i-8)*0.28
		_stamp(0.19+absf(x)*0.065,0.72)
		_shard(F*_rng.randf_range(3.4,4.4)+R*x,U*_rng.randf_range(0.5,2.15)+R*x*0.35,0.21,_c)

func _charge() -> void:
	for s: float in [-1.0,1.0]:
		for i in 30:
			var a := F*i*0.3+R*s*0.72
			_stamp(i*0.012,0.54)
			_line(a,a+F*0.31,R*0.055,HOT)
			var wing := (R*s+U*0.35-F*1.1)*(1.0+0.34*sin(i*0.75))
			_strip(a,a+wing,a+F*0.31,a+F*0.31+wing,_c,Color(_c,0))
			_line(a+U*0.53,a+U*0.53+F*0.31,U*0.035,_c)
			if i%4==0:
				_shard(a,wing+U*0.65,0.1,_c)
		_stamp(0,0.54,FLY,6.0)
		var tip := U+F*3
		_shard(tip-F*2.3+R*s*1.7,F*2.3-R*s*1.7,0.19,_c)
		_line(U+R*s*0.62,tip,U*0.045,HOT)
		for j in 8:
			var p := R*s*(0.35+j*0.11)+U*(0.32+j*0.15)
			_line(p,tip,U*0.018,_c)

func _flail() -> void:
	_stamp(0,0.98,SPIN,11.5)
	var orb := R*5.36+U*1.15
	for i in 18:
		var center := U*1.15+R*(0.37+i*0.265)
		var normal := U if i%2 else F
		for j in 8:
			var a := _rad(j*PI/4); var b := _rad((j+1)*PI/4)
			_line(center+R*a.x*0.18+normal*a.z*0.096,center+R*b.x*0.18+normal*b.z*0.096,(U+F)*0.025,_c)
	for i in 24:
		var axis := _rad(i*2.4)*0.45+U*sin(i)*0.39
		_shard(orb+axis,F*_rng.randf_range(0.5,2.4)+U*0.55,0.25,_c)
		_shard(orb,axis*1.3,0.38,HOT)
	for i in 60:
		var a := _rad(-i*0.072); var b := _rad(-(i+1)*0.072)
		var w := U*(1.0-i/60.0)*0.76
		var p := a*5.36+U*1.15; var q := b*5.36+U*1.15
		_strip(p-w,p+w,q-w,q+w,Color("b9140000"),_c)
		_line(p,q,w*0.08,HOT)
	_stamp(0.1,0.86,WAVE,0.6)
	_ring(6,0.18,_c)

func _quake() -> void:
	for i in 10:
		_crack(_rad(TAU*i/10.0),8,0.035)
	for i in 3:
		_stamp(i*0.095,0.78,WAVE,0.05)
		_ring(8-i*0.65,0.42,_c)
		_ring(7.98-i*0.65,0.075,HOT)
	_stamp(0.08,1.1,WAVE,0.38)
	_ring(5.4,0.12,_c); _ring(4.1,0.12,_c)
	for i in 24:
		var v := _rad(i*TAU/24.0); var w := v.cross(U)
		var a := v*4.25; var b := v*5.25
		_line(a,b,w*0.042,HOT)
		_line(b,v*4.86+w*0.29,(v+w)*0.038,_c)
		_line(v*4.86+w*0.29,v*4.56,(v-w)*0.038,_c)
		if i%2: _line(v*4.7-w*0.24,v*4.7+w*0.24,v*0.044,_c)

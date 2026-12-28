extends Node3D

# One static surface per strike or blade. UV carries ribbon half-width and
# transverse coordinate; UV2 selects motion and its phase. No particle nodes.
const INK := [Color("ff5108"), Color("48cfff"), Color("ff1447"), Color("9964ff")]
const HOT := [Color("ffda65"), Color("cfFFFF"), Color("ff9482"), Color("d8eaff")]
const LIFE := [.72, .86, .62, .32]
const PROGRAM := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float age = 0.;
void vertex(){
 float t=age, m=UV2.x, p=UV2.y;
 vec3 tangent_dir=NORMAL;
 float fade=1.-smoothstep(.38,1.,t);
 if(m==0.){ // fractured seal
  VERTEX*=.32+.68*(1.-pow(1.-t,5.));
  fade*=1.-smoothstep(.18,.62,t);
 }else if(m==1.){ // fire, rising in world space
  VERTEX*=.48+.52*sin(t*3.14);
  VERTEX+=transpose(mat3(MODEL_MATRIX))*vec3(.08*sin(t*8.+p),t*(.38+.08*p),0.);
 }else if(m==2.){ // crystal growth, fracture and drift
  VERTEX*=(.13+.87*smoothstep(0.,.2,t))*(1.+.76*smoothstep(.52,1.,t));
 }else if(m==3.){ // spiral back to the wound
  float a=2.7*t;
  mat2 twist=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
  VERTEX.xy=twist*VERTEX.xy;
  tangent_dir.xy=twist*tangent_dir.xy;
  VERTEX*=1.-.94*t*t;
  VERTEX.z+=.44*t;
  fade=1.-smoothstep(.76,1.,t);
 }else if(m==4.){ // restrike without moving the endpoints
  fade*=.25+.75*abs(cos(t*8.+p));
 }else if(m==5.){
  VERTEX*=.08+1.42*(1.-pow(1.-t,3.));
 }else if(m==6.){ // enamel pulse
  fade=.64+.32*sin(TIME*4.+VERTEX.z*8.+p);
 }else if(m==7.){ // loose flecks on the weapon
  float u=fract(TIME*.83+p);
  VERTEX.z-=.29*u;
  VERTEX.xy*=.7+u;
  fade=sin(u*3.14159);
 }else if(m==8.){
  fade=.12+.88*pow(abs(sin(TIME*9.+p)),6.);
 }else{
  fade=1.-smoothstep(.0,.42,t);
 }
 if(UV.x!=0.){
  vec2 d=(MODELVIEW_MATRIX*vec4(tangent_dir,0.)).xy;
  vec2 side=vec2(-d.y,d.x)/max(.001,length(d));
  vec2 along=vec2(side.y,-side.x);
  float cap=abs(UV.y)>1.5 ? 1. : -1.;
  VERTEX+=transpose(mat3(MODELVIEW_MATRIX))*vec3(side*UV.x+along*abs(UV.x)*cap*.48,0.);
  UV=vec2(cap,sign(UV.y));
 }
 COLOR.a*=fade;
}
void fragment(){
 float k=max(0.,1.-length(vec2(smoothstep(.63,1.,abs(UV.x)),UV.y)));
 ALBEDO=pow(COLOR.rgb,vec3(2.2))*2.2;
 ALPHA=COLOR.a*(.31*k+.69*pow(k,5.));
}
"""
var _shader: Shader
var _mesh: ImmediateMesh
var _aura: MeshInstance3D
var _kind := -1
var _rng := RandomNumberGenerator.new()
var _live: Array[MeshInstance3D] = []

func _begin() -> void:
	if not _shader:
		_shader = Shader.new()
		_shader.code = PROGRAM
	_mesh = ImmediateMesh.new()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)

func _finish(parent: Node3D, pose: Transform3D, duration: float) -> MeshInstance3D:
	_mesh.surface_end()
	var node := MeshInstance3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	node.mesh = _mesh
	_mesh = null
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 1.4
	node.top_level = duration > 0
	node.transform = pose
	parent.add_child(node)
	if duration > 0:
		if _live.size() >= 24:
			var oldest: MeshInstance3D = _live.pop_front()
			if is_instance_valid(oldest): oldest.queue_free()
		_live.append(node)
		node.tree_exiting.connect(func(): _live.erase(node), CONNECT_ONE_SHOT)
		var tween := node.create_tween()
		tween.tween_method(func(t: float): mat.set_shader_parameter(&"age", t), 0.0, 1.0, duration)
		tween.tween_callback(node.queue_free)
	return node

func _stroke(a: Vector3, b: Vector3, w: float, color: Color, mode: int, phase := 0.0, taper := 1.0) -> void:
	_mesh.surface_set_normal((b-a).normalized())
	_mesh.surface_set_color(color)
	_mesh.surface_set_uv2(Vector2(mode,phase))
	for i in [0,1,2,2,1,3]:
		var side := -1.0 if i%2 == 0 else 1.0
		_mesh.surface_set_uv(Vector2(side*w*(taper if i>=2 else 1.0),side*(2 if i>=2 else 1)))
		_mesh.surface_add_vertex(b if i>=2 else a)

func _rad(angle: float) -> Vector3:
	return Vector3(cos(angle),sin(angle),0)

func _crystal(tip: Vector3, r: float) -> void:
	var axis := tip.normalized()
	var x := axis.cross(Vector3.UP).normalized()*r
	var y := axis.cross(x)
	_mesh.surface_set_uv(Vector2.ZERO)
	_mesh.surface_set_uv2(Vector2(2,0))
	_mesh.surface_set_normal(axis)
	for i in 5:
		var a := TAU*i/5
		var b := TAU*(i+1)/5
		var l := tip*.61+x*cos(a)+y*sin(a)
		var h := tip*.61+x*cos(b)+y*sin(b)
		for point in [Vector3.ZERO,tip]:
			_mesh.surface_set_color(Color(INK[1],.08+.07*(i%3)))
			_mesh.surface_add_vertex(l)
			_mesh.surface_add_vertex(h)
			_mesh.surface_set_color(Color(HOT[1],.68 if point==tip else .02))
			_mesh.surface_add_vertex(point)
		_stroke(l,h,.012,HOT[1],2)
		_stroke(h,tip,.013,HOT[1],2)

func mark(kind: int, position_world: Vector3, normal: Vector3) -> void:
	if kind < 0 or kind >= INK.size(): return
	var z := normal.normalized() if not normal.is_zero_approx() else Vector3.UP
	var x := (Vector3.UP if absf(z.y)<.98 else Vector3.RIGHT).cross(z).normalized()
	_begin()
	var ink: Color = INK[kind]
	var hot: Color = HOT[kind]
	for i in 36:
		var a := TAU*i/36
		if i%6 != 5: _stroke(_rad(a)*.51,_rad(a+TAU/36)*.51,.026,ink,0)
		if i%6 == 0: _stroke(_rad(a)*.39,_rad(a)*.62,.045,hot,0,0,.06)
	for i in 24:
		var a := TAU*i/24+_rng.randf_range(-.08,.08)
		var d := _rad(a)
		var end := (d+Vector3.BACK*_rng.randf_range(.1,1.0))*_rng.randf_range(.32,.74)
		_stroke(end*.82,end,.023,hot,5,0,.09)
		match kind:
			0:
				var p := end*.09
				for j in 5:
					var u := (j+1)*.2
					var q := end*u+_rad(a+PI/2)*sin(u*6.+a)*.076
					_stroke(p,q,.125*(1.2-u),hot.lerp(ink,u),1,a,.74)
					p = q
			1:
				if i%3==0: _crystal(end,.045+end.length()*.049)
			2:
				if i%3: continue
				var p := end
				for j in 14:
					var u := (j+1)/14.0
					var q := _rad(a+u*1.9)*end.length()*(1.-u*.94)+Vector3.BACK*end.z*(1.-u)
					_stroke(p,q,.013+.055*u,ink.lerp(hot,pow(u,9)),3)
					p = q
			3:
				if i%4==0: _bolt(Vector3.ZERO,end,6,.048,a)
	for i in 3:
		var d := _rad(i*PI/3)*.26
		_stroke(-d,d,.17,ink,9)
	_finish(self,Transform3D(Basis(x,z.cross(x),z),position_world),LIFE[kind])

func _bolt(a: Vector3, b: Vector3, steps: int, width: float, phase: float) -> void:
	var axis := (b-a).normalized()
	var side := axis.cross(Vector3.UP if absf(axis.y)<.95 else Vector3.RIGHT).normalized()
	var spread := minf(.19,a.distance_to(b)*.105)
	var p := a
	for i in range(1,steps+1):
		var q := a.lerp(b,float(i)/steps)
		if i<steps: q += side.rotated(axis,_rng.randf()*TAU)*spread*_rng.randf_range(.28,1.)
		_stroke(p,q,width*1.35,Color(INK[3],.48),4,phase)
		_stroke(p,q,width*.48,HOT[3],4,phase)
		if i%5==3:
			var fork := q+(axis+side*1.6)*spread
			_stroke(q,fork,width*.55,INK[3],4,phase,.6)
			_stroke(fork,fork+(axis*1.7+side*.53)*spread,width*.34,HOT[3],4,phase,.02)
		p = q

func arc(a: Vector3, b: Vector3) -> void:
	if a.distance_squared_to(b)<.000001: return
	_begin()
	var count := clampi(ceili(a.distance_to(b)*6),6,48)
	_bolt(Vector3.ZERO,b-a,count,.062,0.)
	_bolt(Vector3.ZERO,b-a,count,.024,1.35)
	_finish(self,Transform3D(Basis.IDENTITY,a),.34)

func aura(kind: int, blade: Node3D) -> void:
	if is_instance_valid(_aura):
		if kind==_kind and _aura.get_parent()==blade and not _aura.is_queued_for_deletion(): return
		_aura.hide()
		_aura.queue_free()
		_aura = null
	if kind<0 or kind>=INK.size() or not is_instance_valid(blade): return
	_kind = kind
	_begin()
	# Cleaver pivot: guard at -.158, fuller along -Z, broad faces at +/-X.
	for s in [-1.,1.]:
		var root := Vector3(.043*s,0,-.24)
		var tip := root+Vector3.FORWARD*1.13
		_stroke(root,tip,.089,Color(INK[kind],.56),6,0,.48)
		_stroke(root,tip,.012,HOT[kind],6,0,.38)
		for i in 7:
			var p := root+Vector3.FORWARD*(.08+i*.145)
			for j in [-1.,1.]:
				var q := p+Vector3(0,.035*j,-.048)
				_stroke(p,q,.015,INK[kind],6,i*.32)
				_stroke(q,p+Vector3.FORWARD*.072,.013,HOT[kind],6,i*.32,.13)
		for i in 14:
			var p := root+Vector3.FORWARD*(i*.064)+Vector3.UP*.135*sin(i*4.)
			var d := Vector3(.033*s,.046*cos(i*4.),-.082)
			if kind==3:
				_stroke(p,p+d,.02,HOT[kind],8,i*.83)
				_stroke(p+d,p+Vector3.FORWARD*.14,.022,INK[kind],8,i*.83)
			else:
				if kind==2: d = -d
				_stroke(p,p+d,.031,INK[kind],7,i*.382,.04)
				if kind==1: _stroke(p+d*.5-Vector3.UP*.035,p+d*.5+Vector3.UP*.035,.014,HOT[kind],7,i*.382)
	_aura = _finish(blade,Transform3D.IDENTITY,0.)

func _exit_tree() -> void:
	aura(-1,null)

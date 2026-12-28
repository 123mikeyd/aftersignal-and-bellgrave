extends Node3D
## The Split Bell: the camera and company belong to the caller. +Z is home.
## All solid footing is level; the court, throat and incoming field share one datum.
const FRONT := -5.0
const HALF_BREACH := 3.5
const MASONRY := Color('#616c77')
const TRIM := Color('#8d9694')
const BASALT := Color('#333e51')
const IRON := Color('#333747')
const GOLD := Color('#b18a51')
const FIELD := Color('#63594f')
var rng := RandomNumberGenerator.new()
var solid: SurfaceTool
var glow: SurfaceTool
var cloth: SurfaceTool
var rain: MultiMeshInstance3D
var lamps: Array[OmniLight3D] = []
var clock := 0.0
var built := false

func height_at(_x: float, _z: float) -> float:
	return 0.0

func passable(p: Vector3) -> bool:
	if p.z < -54.0 or p.z > 15.7: return false
	if absf(p.z - FRONT) <= 1.63: return absf(p.x) <= HALF_BREACH - 0.32
	if p.z < FRONT:
		if Vector2(absf(p.x)-11.35,p.z-(FRONT-0.8)).length_squared() < 3.14*3.14: return false
		return absf(p.x) <= 21.0
	return absf(p.x) <= 8.45

func setup() -> void:
	if built: return
	built = true
	rng.seed = 7311602
	solid = SurfaceTool.new(); solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	glow = SurfaceTool.new(); glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	cloth = SurfaceTool.new(); cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ground()
	for sign_x in [-1.0, 1.0]:
		_front(float(sign_x)); _gallery(float(sign_x)); _tower(float(sign_x)*11.35, FRONT-0.8, 2.85, 10.7 if sign_x<0 else 12.3)
		_tower(float(sign_x)*10.6, 15.7, 2.9, 10.1)
	_rear(); _field(); _seal()
	var stone := _shader(STONE_SHADER)
	_finish(solid,stone,"DressedStoneAndIron")
	var coals := StandardMaterial3D.new(); coals.vertex_color_use_as_albedo=true; coals.vertex_color_is_srgb=true; coals.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	_finish(glow,coals,"EmberAndEnamel")
	_finish(cloth,_shader(CLOTH_SHADER),"StandardsOfTheSplitBell")
	solid=null; glow=null; cloth=null
	_weather()

func animate(dt: float) -> void:
	clock += dt
	for i in lamps.size():
		lamps[i].light_energy=2.4+0.16*sin(clock*8.1+i)+0.09*cos(clock*13.0+i*2.0)

func _shader(code: String) -> ShaderMaterial:
	var source := Shader.new(); source.code=code
	var mat := ShaderMaterial.new(); mat.shader=source; return mat

func _finish(st: SurfaceTool, mat: Material, label: String) -> void:
	var mi := MeshInstance3D.new(); mi.name=label; mi.mesh=st.commit(); mi.material_override=mat; add_child(mi)

func _tri(st: SurfaceTool,a:Vector3,b:Vector3,c:Vector3,col:Color,ua:=Vector2.ZERO,ub:=Vector2.ZERO,uc:=Vector2.ZERO) -> void:
	var n := (b-a).cross(c-a).normalized()
	st.set_color(col); st.set_normal(n); st.set_uv(ua); st.add_vertex(a)
	st.set_color(col); st.set_normal(n); st.set_uv(uc); st.add_vertex(c)
	st.set_color(col); st.set_normal(n); st.set_uv(ub); st.add_vertex(b)

func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color) -> void:
	_tri(st,a,b,c,col); _tri(st,a,c,d,col)

func _shade(c:Color, v:float) -> Color:
	return Color(c.r*v,c.g*v,c.b*v,1)

# Every block is a small tapered prism. The chipped shoulder catches one thin rim of light.
func _rock(p:Vector3, size:Vector3, col:Color, yaw:=0.0, chip:=0.065, lean:=Vector2.ZERO) -> void:
	var bx:=Vector3(cos(yaw),0,-sin(yaw))*size.x*0.5
	var bz:=Vector3(sin(yaw),0,cos(yaw))*size.z*0.5
	var edges: Array[Vector3]=[-bx-bz,-bx+bz,bx+bz,bx-bz]
	var h:=size.y; var corner:=minf(h*0.18,chip)
	var offset:=Vector3(lean.x,h,lean.y)
	var k:=1.0-minf(0.21,chip/maxf(0.1,minf(size.x,size.z)*0.5))
	for j in 4:
		var a:=edges[j]; var b:=edges[(j+1)%4]; var c:=p+b+Vector3.UP*(h-corner); var d:=p+a+Vector3.UP*(h-corner)
		_quad(solid,p+a,p+b,c,d,col); _quad(solid,d,c,p+b*k+offset,p+a*k+offset,_shade(col,1.055))
	_quad(solid,p+edges[0]*k+offset,p+edges[1]*k+offset,p+edges[2]*k+offset,p+edges[3]*k+offset,col)

func _spindle(p:Vector3,r0:float,r1:float,h:float,sides:int,col:Color,st:SurfaceTool,skew:=Vector2.ZERO) -> void:
	var top:=p+Vector3(skew.x,h,skew.y)
	for j in sides:
		var a:=Vector3(cos(TAU*j/sides),0,sin(TAU*j/sides)); var b:=Vector3(cos(TAU*(j+1)/sides),0,sin(TAU*(j+1)/sides))
		_quad(st,p+a*r0,top+a*r1,top+b*r1,p+b*r0,col)
		if r1>0.001: _tri(st,top,top+b*r1,top+a*r1,col)

func _ground() -> void:
	var mi:=MeshInstance3D.new(); var plane:=PlaneMesh.new(); plane.size=Vector2(310,280); mi.mesh=plane; mi.position.z=-53; mi.material_override=_shader(GROUND_SHADER); mi.name="RainwashedCourtAndField"; add_child(mi)

func _front(side:float) -> void:
	# No rectangular gate frame or lintel: the inner edge steps back differently on either bank.
	for row in 10:
		for bay in 7:
			var sx:=12.4+bay*2.0+float(row%2)*0.62
			_rock(Vector3(side*sx,row*.71,FRONT),Vector3(1.99,.707,2.1),_shade(MASONRY,rng.randf_range(.85,1.06)))
	for bay in 11: _rock(Vector3(side*(12.6+bay*1.24),7.10,FRONT),Vector3(.75,.72,1.68),MASONRY)
	var left := PackedFloat32Array([3.50,3.76,4.21,4.94,4.60,5.69,5.46,5.80,6.31,6.06,6.67,8.19])
	var right := PackedFloat32Array([3.50,3.76,4.46,4.12,4.74,5.22,5.12,6.16,6.56,7.51,7.20,7.73])
	var ends:=left if side<0 else right
	for course in ends.size():
		var x:=float(ends[course]); var h:=0.66; var y:=course*h
		while x < 11.6:
			var w:=minf(rng.randf_range(1.10,1.97),11.8-x)
			if 11.8-x-w < 0.55: w=11.8-x
			var dep:=rng.randf_range(2.05,2.38)
			var s:=MASONRY.lerp(BASALT,rng.randf_range(0.0,0.35)); if course==8: s=s.lerp(TRIM,0.42)
			var col:=_shade(s,rng.randf_range(0.88,1.10))
			if is_equal_approx(x,ends[course]): _fracture(side,x,w,y,h,dep,col,course)
			else: _rock(Vector3(side*(x+w*0.5),y,FRONT),Vector3(w-0.008,h-0.008,dep),col,0,0.07)
			x+=w
	for j in 3:
		_rock(Vector3(side*(9.15+j*0.95),7.92,FRONT),Vector3(0.60,0.75,1.86),TRIM,0,0.11)
	for j in 38:
		var x:=side*rng.randf_range(3.92,8.55); var z:=FRONT+rng.randf_range(-1.82,2.65);var a:=rng.randf_range(0.16,0.66)
		_rock(Vector3(x,0,z),Vector3(a,rng.randf_range(0.09,0.34),a*0.61),_shade(MASONRY,rng.randf_range(0.65,1.1)),rng.randf_range(-2,2),a*0.18)
	_banner(Vector3(side*7.7,5.47,FRONT+1.30),1.34,2.85,false)
	_torch(Vector3(side*6.24,2.55,FRONT+1.33),true)

# Inner end of each interrupted course is a sheared rock, not a square stair.
func _fracture(side:float,x:float,w:float,y:float,h:float,dep:float,col:Color,row:int) -> void:
	var near_z:=FRONT+dep*.5;var far_z:=FRONT-dep*.5
	var bl:=Vector3(x,y,near_z);var br:=Vector3(x+w-.008,y,near_z)
	var tl:=Vector3(x+(.36 if row%3!=1 else .08),y+h-.008,near_z-.10);var tr:=br+Vector3(0,h-.008,-.025)
	var ba:=Vector3(x+.27,y,far_z);var bb:=Vector3(br.x,y,far_z)
	var ta:=Vector3(x+.09,y+h-.008,far_z+.07);var tb:=Vector3(br.x,y+h-.008,far_z+.025)
	var kn:=Vector3(x-.04 if row>0 else x,y+h*.41,FRONT+.15)
	var faces: Array=[[bl,br,tr,tl],[bb,ba,ta,tb],[tl,tr,tb,ta],[br,bb,tb,tr],[ba,bb,br,bl],[bl,tl,kn],[tl,ta,kn],[ta,ba,kn],[ba,bl,kn]]
	for j in faces.size():
		var pts: Array=faces[j].duplicate()
		for k in pts.size(): pts[k]=Vector3(side*pts[k].x,pts[k].y,pts[k].z)
		if side<0: pts.reverse()
		var tint:=col if j<5 else col.lerp(Color('#a39077'),0.34+0.05*(j%3))
		_tri(solid,pts[0],pts[1],pts[2],tint)
		if pts.size()==4: _tri(solid,pts[0],pts[2],pts[3],tint)

func _gallery(side:float) -> void:
	# Inner face is an arcade: open shaded bays crowned by a continuous wall walk.
	var x:=side*10.85
	_rock(Vector3(x+side*0.82,0,5.7),Vector3(1.5,6.1,20.3),BASALT)
	_rock(Vector3(x,4.78,5.7),Vector3(2.4,0.68,20.6),MASONRY)
	_rock(Vector3(x,5.43,5.7),Vector3(2.65,0.19,20.6),TRIM)
	_rock(Vector3(x+side*0.62,5.62,5.7),Vector3(1.08,0.51,20.6),MASONRY)
	for j in 5:
		var z:=-3.85+j*4.82
		for n in 6: _rock(Vector3(x-side*0.20,n*0.53,z),Vector3(2.3-0.12*n,0.53,1.08 if n not in [0,5] else 1.40),_shade(MASONRY,0.93+n*0.017))
		if j==4: break
		var mid:=z+2.41
		for wedge in 11:
			var a:=PI*wedge/11.0; var b:=PI*(wedge+1)/11.0; var ch:=TRIM if wedge==5 else _shade(MASONRY,rng.randf_range(0.93,1.08))
			var outline: Array[Vector3]=[]
			for v:Vector2 in [Vector2(2.05,a),Vector2(2.56,a),Vector2(2.56,b),Vector2(2.05,b)]: outline.append(Vector3(x-side*1.02,2.83+v.x*sin(v.y),mid+v.x*cos(v.y)))
			var deep:=Vector3(side*1.65,0,0)
			for k in 4:
				var o:=outline[k]; var q:=outline[(k+1)%4]
				if side<0: _quad(solid,o,o+deep,q+deep,q,ch)
				else: _quad(solid,q,q+deep,o+deep,o,ch)
			if side<0: _quad(solid,outline[3],outline[2],outline[1],outline[0],ch)
			else: _quad(solid,outline[0],outline[1],outline[2],outline[3],ch)
	for i in 15: _rock(Vector3(x+side*0.62,6.13,-3.75+i*1.36),Vector3(0.99,0.76,0.81),MASONRY)

func _tower(x:float,z:float,r:float,h:float) -> void:
	var center:=Vector3(x,0,z)
	_spindle(center,r*0.99,r*0.84,h,12,MASONRY,solid)
	for row in 4:
		var y:=h*(0.16+row*0.22); var rad:=lerpf(r,r*0.84,y/h)
		_spindle(center+Vector3.UP*y,rad+0.14,rad+0.10,0.17,12,TRIM,solid)
	_spindle(center+Vector3.UP*(h-0.65),r*0.88,r*1.06,0.7,12,TRIM,solid)
	_spindle(center+Vector3.UP*h,r*1.06,r*1.06,0.56,12,MASONRY,solid)
	for j in 12:
		var a:=TAU*j/12.0
		_rock(center+Vector3(cos(a)*r*0.94,h+0.53,sin(a)*r*0.94),Vector3(0.58,0.9,0.84),MASONRY,-a,0.08)
	for row in 2:
		for j in 8:
			var a:=TAU*j/8+0.12; var y:=h*(0.37+row*0.35);var rr:=lerpf(r*0.99,r*0.84,y/h)*0.99
			_rock(center+Vector3(cos(a)*rr,y,sin(a)*rr),Vector3(0.11,1.05,0.24),BASALT.darkened(0.51),-a,0.015)
	_spindle(center+Vector3.UP*(h+0.5),0.065,0.045,3.82,7,GOLD,solid)
	_banner(center+Vector3(0.88,h+4.05,0.08),1.78,1.14,false)

func _rear() -> void:
	_rock(Vector3(0,0,18.25),Vector3(24,8.2,3),BASALT)
	for x in [-7,-4,4,7]: _rock(Vector3(x,0,16.83),Vector3(1,8.6,1),MASONRY)
	for j in 16: _rock(Vector3(-11.25+j*1.5,8.2,18),Vector3(0.79,0.92,2.4),MASONRY)
	_banner(Vector3(0,7.64,16.65),2.35,5.1,false)
	for x in [-4.1,4.1]: _torch(Vector3(x,2.7,16.1),true)

func _banner(p:Vector3,w:float,h:float,enemy:bool) -> void:
	var c:=Color('#914139') if enemy else Color('#196675')
	_rock(p+Vector3(0,0,-0.01),Vector3(w+0.20,0.085,0.10),GOLD,0,0.015)
	for i in 6:
		var u:=float(i)/6; var v:=float(i+1)/6
		var a:=p+Vector3((u-0.5)*w,0,0.08); var b:=p+Vector3((v-0.5)*w,0,0.08)
		var d:=a+Vector3(0,-h*(0.77+0.23*(1.0-absf(2*u-1))),0.04+0.11*sin(i*1.71));var e:=b+Vector3(0,-h*(0.77+0.23*(1.0-absf(2*v-1))),0.04+0.11*sin((i+1)*1.71))
		_tri(cloth,d,e,b,c,Vector2(u,1),Vector2(v,1),Vector2(v,0)); _tri(cloth,d,b,a,c,Vector2(u,1),Vector2(v,0),Vector2(u,0))

func _torch(p:Vector3,lit:bool) -> void:
	_spindle(p-Vector3.UP*0.62,0.09,0.13,0.67,6,IRON,solid); _spindle(p,0.13,0.39,0.24,8,IRON,solid)
	_spindle(p+Vector3.UP*0.22,0.30,0.037,0.69,7,Color('#ff721c'),glow,Vector2(0.15,0.02)); _spindle(p+Vector3(0,0.24,0.11),0.20,0.015,0.37,7,Color('#ffdf8b'),glow,Vector2(-0.09,0.05))
	if lit:
		var light:=OmniLight3D.new();light.position=p+Vector3(0,0.55,0.55);light.light_color=Color('#ffa259');light.omni_range=5.4;light.light_energy=2.4;light.omni_attenuation=1.1; add_child(light); lamps.append(light)

func _field() -> void:
	# The army module owns all bodies. Wagon fires, standards and a tent line establish its scale.
	for i in 29:
		var x:=rng.randf_range(-39,39);var z:=rng.randf_range(-73,-56);var rad:=rng.randf_range(0.9,2.2)
		_spindle(Vector3(x,0,z),rad,0.06,rad*1.49,6,_shade(Color('#5e433e'),rng.randf_range(0.7,1.2)),solid)
	for i in 28:
		var x:=rng.randf_range(-20.0,20.0);var z:=rng.randf_range(-67,-54)
		if i<8: x=(-1 if i%2==0 else 1)*rng.randf_range(22.0,25.0);z=rng.randf_range(-52,-23)
		var h:=rng.randf_range(3.7,6.0);var p:=Vector3(x,0,z)
		_spindle(p,0.065,0.045,h+0.22,5,IRON,solid);_banner(p+Vector3(0,h,0),rng.randf_range(0.66,1.21),rng.randf_range(1.1,2.0),true)
	for i in 60:
		var x:=rng.randf_range(-25,25); var z:=rng.randf_range(-70,-55)
		_spindle(Vector3(x,0.12,z),0.13,0.012,rng.randf_range(0.3,0.85),5,Color('#ffac56'),glow,Vector2(0.15,0))
	# Long, folded ridgelines, not repeated isolated peaks. A low saddle opens behind the field.
	for layer in 3:
		var prev: Array[Vector3]=[]
		for i in 69:
			var x:=-168.0+i*5.0; var z:=-128.0+layer*15.3
			var ridge:=8.4+4.5*sin(x*.059+layer)+3.8*sin(x*.119-layer*.7)+2.1*cos(x*.225+layer)
			var h:=maxf(2.7,ridge+(2-layer)*3.0+rng.randf_range(-1.4,1.6)-4.6*exp(-x*x/130.0))
			var pts: Array[Vector3]=[Vector3(x,h,z+rng.randf_range(-2,2)),Vector3(x+rng.randf_range(-2,2),h*.51,z+4.5+rng.randf_range(-1.4,1.4)),Vector3(x,-1.8,z+13.0+rng.randf_range(-3,3))]
			if not prev.is_empty():
				var c:=Color('#515c6a').lerp(Color('#373e47'),layer*.29)
				for j in 2:
					_tri(solid,prev[j+1],pts[j+1],prev[j],_shade(c,rng.randf_range(.95,1.03))); _tri(solid,pts[j+1],pts[j],prev[j],_shade(c,rng.randf_range(.90,1.05)))
			prev=pts

func _seal() -> void:
	var p:=Vector3(0,0.015,10)
	_spindle(p,2.25,2.22,0.028,40,IRON,solid)
	for radius in [2.06,1.73]:
		for i in 48:
			var a:=TAU*i/48.0;var b:=TAU*(i+0.91)/48.0;var r:=float(radius);var u:=Vector3(cos(a),0,sin(a));var v:=Vector3(cos(b),0,sin(b));var mid:=p+Vector3.UP*0.038
			_quad(glow,mid+v*r,mid+u*r,mid+u*(r-0.043),mid+v*(r-0.043),Color('#deb96c'))
	for i in 8:
		var t:=TAU*i/8.0;var v:=Vector3(sin(t),0,cos(t));var n:=Vector3(v.z,0,-v.x);var m:=p+Vector3.UP*0.044
		_tri(glow,m+v*1.54,m+v*0.66+n*0.17,m+v*0.76-n*0.073,Color('#8bd6cc'))

func _weather() -> void:
	var world:=WorldEnvironment.new(); var env:=Environment.new(); var sky:=Sky.new(); sky.sky_material=_shader(SKY_SHADER); env.sky=sky; env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color('#b8c6d6');env.ambient_light_energy=0.73;env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled=true;env.fog_sky_affect=0.12;env.fog_light_color=Color('#9c8c8b');env.fog_density=0.0065;world.environment=env;add_child(world)
	var sun:=DirectionalLight3D.new();sun.name="Afterstorm";sun.rotation_degrees=Vector3(-42,-36,0);sun.light_color=Color('#ffe1b5');sun.light_energy=0.79;sun.shadow_enabled=true;sun.directional_shadow_max_distance=48;add_child(sun)
	var mesh:=QuadMesh.new();mesh.size=Vector2(0.014,0.32);var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=580
	for i in mm.instance_count:
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(rng.randf_range(-18,18),rng.randf_range(0,18),rng.randf_range(-37,16))))
	rain=MultiMeshInstance3D.new();rain.name="WindDrivenRain";rain.multimesh=mm;rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;rain.material_override=_shader(RAIN_SHADER);rain.custom_aabb=AABB(Vector3(-25,-1,-40),Vector3(55,22,62));add_child(rain)

# Wet limestone weeps below exposed courses; shared world-space grain avoids UV seams.
const STONE_SHADER := """shader_type spatial;
varying vec3 wp;
float hs(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
float ng(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(hs(i),hs(i+vec3(1,0,0)),f.x),mix(hs(i+vec3(0,1,0)),hs(i+vec3(1,1,0)),f.x),f.y),mix(mix(hs(i+vec3(0,0,1)),hs(i+vec3(1,0,1)),f.x),mix(hs(i+vec3(0,1,1)),hs(i+vec3(1)),f.x),f.y),f.z);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){float vein=ng(wp*vec3(2.2,.25,2.2));float grain=ng(wp*4.1);float wet=smoothstep(.47,.79,vein)*.32+smoothstep(.69,.84,grain)*.105;vec3 stone=COLOR.rgb*(.79+.21*grain)*(1.-wet);ALBEDO=mix(stone,COLOR.rgb*.87,smoothstep(50.,85.,-wp.z));ROUGHNESS=mix(.84,.46,wet);SPECULAR=.21;}
"""
const GROUND_SHADER := """shader_type spatial;
varying vec2 w;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);}
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){float n=noise2(w*.27)*.65+noise2(w*1.3)*.35;vec3 c;
 if(w.y>-5.6){float row=floor(w.y/0.87);vec2 tile=vec2(w.x/1.57+mod(row,2.)*.5,w.y/.87);vec2 e=(.5-abs(fract(tile)-.5))*vec2(1.57,.87);float joint=smoothstep(.009,.043,min(e.x,e.y));float tone=hash(floor(tile)); c=mix(vec3(.13,.15,.164),vec3(.25,.286,.305)*(.73+.23*tone+.33*n+.10*noise2(w*vec2(4.3,7.1))),joint);float curb=1.-smoothstep(.045,.075,abs(abs(w.x)-3.25));c=mix(c,vec3(.42,.411,.34),curb*.66);}
 else{float s=clamp((-w.y-6.)/30.,0.,1.);float lane=min(abs(w.x),min(abs(w.x-13.*s),abs(w.x+13.*s)));float road=1.-smoothstep(.7,3.0,lane+(.5-n)*2.1);c=mix(vec3(.198,.221,.194),vec3(.35,.30,.26),road)*(.71+.48*n);}
 float wet=smoothstep(.55,.68,n);ALBEDO=c*mix(1.,.84,wet);ROUGHNESS=mix(.84,.32,wet);SPECULAR=.27;}
"""
const CLOTH_SHADER := """shader_type spatial;render_mode cull_disabled;
void vertex(){float t=TIME*2.+VERTEX.x*1.68+VERTEX.z;VERTEX.z+=UV.y*(sin(t)*.15+sin(t*1.72+UV.y*3.)*.06);VERTEX.x+=.075*UV.y*sin(t*.81);}
void fragment(){vec2 p=UV-vec2(.5,.40);float loz=abs(p.x)+abs(p.y)*1.19;float mark=1.-smoothstep(.018,.033,abs(loz-.217));if(COLOR.r>COLOR.g){mark=1.-smoothstep(.022,.041,abs(p.y-abs(p.x)*.82));}float split=(1.-smoothstep(.014,.035,abs(p.x)))*step(-.24,p.y)*step(p.y,.34);float band=max(1.-smoothstep(.022,.040,abs(UV.x-.072)),1.-smoothstep(.022,.040,abs(UV.x-.928)));ALBEDO=mix(COLOR.rgb,vec3(.89,.72,.43),max(mark,max(split,band))*.93);ROUGHNESS=1.;}
"""
const SKY_SHADER := """shader_type sky;
float hsh(vec2 p){return fract(sin(dot(p,vec2(123.4,278.1)))*43758.54);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hsh(i),hsh(i+vec2(1,0)),f.x),mix(hsh(i+vec2(0,1)),hsh(i+vec2(1)),f.x),f.y);}
void sky(){vec3 d=EYEDIR;float y=max(0.,d.y);vec2 q=d.xz/(.16+y)*2.4;float n=n2(q)*.52+n2(q*2.1)*.28+n2(q*4.5)*.14+n2(q*9.)*.06;vec3 base=mix(vec3(.77,.59,.53),vec3(.23,.34,.48),smoothstep(.0,.56,y));float storm=smoothstep(.28,.70,n)*smoothstep(.008,.15,y);COLOR=mix(base,vec3(.25,.29,.37)+.12*y,storm*.85);}
"""
const RAIN_SHADER := """shader_type spatial;render_mode unshaded,cull_disabled,shadows_disabled;
void vertex(){float s=MODEL_MATRIX[3].y;float f=mod(s-TIME*11.,18.);VERTEX.x+=.12*(s-f)-.12*VERTEX.y;VERTEX.y+=f-s;}
void fragment(){ALBEDO=vec3(.57,.67,.71);ALPHA=.28*(1.-abs(UV.y*2.-1.));}
"""

extends Node3D
## Old Lantern Watch. XZ in metres; feet and camera use local map coordinates.
## Sample height_at for feet, then passable for clearance (not a physics world).
## Both breaches are intentional: north is the approach, northeast the bank trail.

var _built := false
var _clock := 0.0
var _rng := RandomNumberGenerator.new()
var _discs: Array[Vector3] = [] # x, z, radius including clearance
var _walls: Array[PackedFloat32Array] = [] # cos, sin, x, z, half-extents
var _groups := {}
var _meshes := {}
var _water: ShaderMaterial
var _grass: ShaderMaterial
var _canopy_materials: Array[ShaderMaterial] = []

const NOISE = """
float hash(vec2 p){vec3 a=fract(vec3(p.xyx)*vec3(0.1031,0.1030,0.0973));a+=dot(a,a.yzx+33.33);return fract((a.x+a.y)*a.z);}
float n(vec2 p){vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);}
"""

func _stream_x(z: float) -> float:
	return 11.5 + 2.8*sin((z+17.0)*0.123) + 1.25*sin(z*0.27+1.0)

func _lane_x(z: float) -> float:
	return 1.95*sin((z-4.0)*0.107) + 0.55*sin(z*0.22)

const TRAIL := [Vector2(0,5),Vector2(2.6,2),Vector2(5.1,1.8),Vector2(7.4,-.5),Vector2(10.1,-4.1),Vector2(11.8,-6.5),Vector2(14.4,-8.3),Vector2(15.7,-11.5),Vector2(18.1,-14.2),Vector2(20.2,-17.3),Vector2(22.2,-21.2),Vector2(25.0,-25.0)]

func _trail_distance(x:float,z:float)->float:
	var p:=Vector2(x,z);var best:=INF
	for i in range(TRAIL.size()-1):
		var a:Vector2=TRAIL[i];var b:Vector2=TRAIL[i+1];var dir:=b-a
		best=minf(best,p.distance_squared_to(a+dir*clampf((p-a).dot(dir)/dir.length_squared(),0,1)))
	return sqrt(best)

func _ford(x:float,z:float)->float:
	# Low gravel shelf at the crossing: at centre the water is only six centimetres deep.
	var p:=Vector2(x-13.05,z+7.36);return 1.0-smoothstep(.85,2.9,absf(p.dot(Vector2(.57,.82))))

func _base(x: float, z: float) -> float:
	var ramp := smoothstep(-55.0,8.0,z)
	var crest := 1.0-smoothstep(3.8,15.0,Vector2(x,(z-5.0)*0.82).length())
	return -6.4+10.0*ramp-1.65*smoothstep(1.5,20.0,x)+(1.0-crest)*(0.32*sin(x*0.19+z*0.061)+0.28*sin(z*0.17-x*0.091))

const GRID_STEP := 0.54
const GRID_X := -48.0
const GRID_Z := -87.0

func height_at(x: float, z: float) -> float:
	# Same two triangles as the rendered grid, including the shallow ford.
	var gx:=(x-GRID_X)/GRID_STEP;var gz:=(z-GRID_Z)/GRID_STEP
	var dx:=gx-floorf(gx);var dz:=gz-floorf(gz);var x0:=GRID_X+floorf(gx)*GRID_STEP;var z0:=GRID_Z+floorf(gz)*GRID_STEP
	var b:=_bed(x0+GRID_STEP,z0);var c:=_bed(x0,z0+GRID_STEP)
	if dx+dz<=1.: return _bed(x0,z0)*(1.-dx-dz)+b*dx+c*dz
	return _bed(x0+GRID_STEP,z0+GRID_STEP)*(dx+dz-1.)+c*(1.-dx)+b*(1.-dz)

func _bed(x:float,z:float)->float:
	var d := absf(x-_stream_x(z))
	return _base(x,z)-(.41-.16*_ford(x,z))*(1.0-smoothstep(0.6,2.1,d))

func passable(p: Vector3) -> bool:
	if p.x<=-14.0 or p.x>=24.0 or p.z<=-46.0 or p.z>=12.0: return false
	for w in _walls:
		var x := p.x-w[2]; var z := p.z-w[3]
		if absf(w[0]*x+w[1]*z)<w[4] and absf(-w[1]*x+w[0]*z)<w[5]: return false
	for d in _discs:
		if (p.x-d.x)*(p.x-d.x)+(p.z-d.y)*(p.z-d.y)<d.z*d.z: return false
	return true

func animate(dt: float) -> void:
	if not _built: return
	_clock = fmod(_clock+maxf(dt,0.0),4096.0)
	_water.set_shader_parameter("phase",_clock)
	_grass.set_shader_parameter("phase",_clock)
	for m in _canopy_materials: m.set_shader_parameter("phase",_clock)

func setup() -> void:
	if _built: return
	_built=true
	_rng.seed=194731
	_light()
	_terrain()
	_river()
	_stonework()
	_woodland()
	_meadow()
	_horizon()
	_flush()
	animate(0.0)

func _shader(code: String) -> ShaderMaterial:
	var sh := Shader.new(); sh.code=code
	var m := ShaderMaterial.new(); m.shader=sh
	return m

func _surface(title: String, pts: PackedVector3Array, faces: PackedInt32Array, cols: PackedColorArray, mat: Material, exact_normals:=false) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in pts.size():
		var v := pts[k]
		if exact_normals: st.set_normal(Vector3(_bed(v.x-0.06,v.z)-_bed(v.x+0.06,v.z),0.12,_bed(v.x,v.z-0.06)-_bed(v.x,v.z+0.06)).normalized())
		if not cols.is_empty(): st.set_color(cols[k])
		st.add_vertex(v)
	for i in faces: st.add_index(i)
	if not exact_normals: st.generate_normals()
	var inst := MeshInstance3D.new(); inst.name=title; inst.mesh=st.commit(); inst.material_override=mat; add_child(inst)

func _light() -> void:
	var sky := Sky.new()
	sky.sky_material=_shader("shader_type sky;"+NOISE+"""
void sky(){vec3 d=EYEDIR; float h=max(d.y,0.0);vec3 base=mix(vec3(.78,.75,.61),vec3(.135,.34,.48),smoothstep(-.035,.57,h));vec2 p=d.xz/max(.08,h+.14)*1.4;float clouds=.6*n(p)+.28*n(2.71*p)+.12*n(6.31*p);base=mix(base,vec3(1.0,.92,.79),smoothstep(.5,.72,clouds)*smoothstep(.0,.12,h)*.75);vec3 sun=normalize(vec3(-.68,.53,-.48));float q=max(0.0,dot(sun,d));COLOR=base+vec3(.36,.24,.1)*pow(q,20.0)+vec3(1.2,.88,.42)*smoothstep(.9994,.99985,q);}
""")
	var env:=Environment.new(); env.background_mode=Environment.BG_SKY; env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color=Color("c1d4dc"); env.ambient_light_energy=0.57
	env.fog_enabled=true; env.fog_light_color=Color("b6c7c4"); env.fog_density=0.0045; env.fog_sky_affect=0.05
	var world:=WorldEnvironment.new(); world.environment=env; add_child(world)
	var sun:=DirectionalLight3D.new(); sun.name="Late morning across the pass"; sun.rotation_degrees=Vector3(-36,-125,0); sun.light_color=Color("fff0cd"); sun.light_energy=1.12; sun.shadow_enabled=true; sun.directional_shadow_max_distance=72; add_child(sun)

func _terrain() -> void:
	var pts:=PackedVector3Array(); var ix:=PackedInt32Array(); var col:=PackedColorArray()
	var nx:=182; var nz:=220
	for j in nz:
		var z:=GRID_Z+j*GRID_STEP
		for i in nx:
			var x:=GRID_X+i*GRID_STEP; var h:=_bed(x,z); pts.append(Vector3(x,h,z))
			var road:=absf(x-_lane_x(z))-2.0; var escape:=_trail_distance(x,z)-0.74
			var floor_dist:=Vector2(x,(z-5.0)).length()-4.15
			var path:=minf(road,minf(escape,floor_dist)); var bank:=absf(x-_stream_x(z))
			col.append(Color(clampf((path+3.0)/7.0,0,1),clampf(bank/4.0,0,1),0.0,1.0))
			if i+1<nx and j+1<nz:
				var a:=j*nx+i; ix.append_array(PackedInt32Array([a,a+1,a+nx,a+1,a+nx+1,a+nx]))
	var m:=_shader("shader_type spatial; varying vec3 wp; void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}"+NOISE+"""
void fragment(){vec2 p=wp.xz;float macro=n(p*.25)*.46+n(.68*p)*.34+n(2.2*p)*.20;float grit=n(p*12.);float grass=smoothstep(.385,.54,COLOR.r+(macro-.5)*.56);vec3 turf=mix(vec3(.12,.155,.065),vec3(.40,.42,.18),macro);vec3 road=mix(vec3(.29,.227,.148),vec3(.55,.455,.312),macro);vec3 bank=mix(vec3(.20,.216,.176),vec3(.4,.4,.31),macro);ALBEDO=mix(bank,mix(road,turf,grass),smoothstep(.25,.68,COLOR.g));ALBEDO*=.86+.23*grit+.12*n(p*4.7);ROUGHNESS=.94;}
""")
	_surface("Crest and old drovers road",pts,ix,col,m,true)

func _river() -> void:
	var p:=PackedVector3Array();var c:=PackedColorArray();var ix:=PackedInt32Array()
	for j in 324:
		var z:=-85.0+j*0.35; var cx:=_stream_x(z)
		for i in 9:
			var u:=(i-4)/4.0;var x:=cx+u*(1.34+0.12*sin(z*.9));p.append(Vector3(x,_base(x,z)-.193,z));c.append(Color(absf(u),0,0,1))
			if i<8 and j<323:
				var a:=j*9+i;ix.append_array(PackedInt32Array([a,a+1,a+9,a+1,a+10,a+9]))
	_water=_shader("shader_type spatial;render_mode cull_disabled;uniform float phase;varying vec3 wp;void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}"+NOISE+"""
void fragment(){vec2 p=wp.xz;float bend=n(p*.65);float a=n(vec2(p.x*2.8+bend,p.y*1.05+phase*.8));float rip=sin(p.y*18.+phase*4.2+7.*a+2.*sin(p.x*3.));float foam=smoothstep(.82,.986,rip)*smoothstep(.38,.73,a);float shore=smoothstep(.55,.99,COLOR.r);ALBEDO=mix(vec3(.055,.24,.25),vec3(.30,.54,.48),a*.75+shore*.25)+vec3(.38,.43,.37)*foam;float ford=(1.-smoothstep(.85,2.9,abs(dot(p-vec2(13.05,-7.36),vec2(.57,.82)))));float gravel=n(p*13.);ALBEDO=mix(ALBEDO,vec3(.29,.34,.23)*(.64+.6*gravel)+vec3(.2)*foam,.57*ford);ROUGHNESS=.25;SPECULAR=.65;NORMAL=normalize(NORMAL+vec3(.08*(a-.5),.055*rip,0.));}
""")
	_surface("Millwater run",p,ix,c,_water)

func _r(a:float,b:float)->float: return _rng.randf_range(a,b)

func _solid()->StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.vertex_color_use_as_albedo=true;m.roughness=.94;return m

func _put(key:String, mesh:Mesh, basis:Basis, pos:Vector3, color:Color)->void:
	if not _groups.has(key): _groups[key]=[];_meshes[key]=mesh
	_groups[key].append([Transform3D(basis,pos),color])

func _pose(size:Vector3,yaw:=0.0)->Basis:
	return Basis(Vector3.UP,yaw)*Basis.from_scale(size)

func _flush()->void:
	for key in _groups:
		var rows:Array=_groups[key];var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true;mm.mesh=_meshes[key];mm.instance_count=rows.size()
		for i in rows.size(): mm.set_instance_transform(i,rows[i][0]);mm.set_instance_color(i,rows[i][1])
		var node:=MultiMeshInstance3D.new();node.name=key;node.multimesh=mm
		if key=="Wind combed grass" or key=="Yarrow heads" or key=="Road gravel": node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	_groups.clear();_meshes.clear()

# Chamfered masonry with individually cut planes rather than rectangles sharing perfectly sharp edges.
func _masonry()->Mesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring:=[Vector2(-.43,-.5),Vector2(.44,-.5),Vector2(.5,-.41),Vector2(.5,.42),Vector2(.42,.5),Vector2(-.45,.5),Vector2(-.5,.42),Vector2(-.5,-.43)]
	for layer in 3:
		var ys:=[-.5,-.41,.41,.5];var widths:=[.89,1.,1.,.90]
		for i in 8:
			var nxt:=(i+1)%8; var a:Vector2=ring[i];var b:Vector2=ring[nxt];var v:=[Vector3(a.x*widths[layer],ys[layer],a.y*widths[layer]),Vector3(b.x*widths[layer],ys[layer],b.y*widths[layer]),Vector3(b.x*widths[layer+1],ys[layer+1],b.y*widths[layer+1]),Vector3(a.x*widths[layer+1],ys[layer+1],a.y*widths[layer+1])]
			for k in [0,1,2,0,2,3]: st.set_smooth_group(-1);st.add_vertex(v[k])
	for i in range(1,7):
		for k in [0,i,i+1]: var a:Vector2=ring[k];st.set_smooth_group(-1);st.add_vertex(Vector3(a.x*.90,.5,a.y*.9))
	st.generate_normals();var result:=st.commit();result.surface_set_material(0,_shader("shader_type spatial;varying vec3 wp;void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}"+NOISE+"""
void fragment(){vec2 p=wp.xz+wp.y*vec2(.32,1.21);float g=.5*n(p*2.)+.3*n(p*7.)+.2*n(p*28.);float grain=n(vec2(p.x*5.+p.y*3.,wp.y*28.));ALBEDO=COLOR.rgb*(.65+.55*g+.18*grain);ROUGHNESS=.94;}
"""));return result

func _stonework()->void:
	var stone:=_masonry();var palette:=[Color("9a9177"),Color("a89e85"),Color("8f8d7b"),Color("887e6d"),Color("b4aa91")]
	# Only the western window pier and east-back sill survive. Stagger the joints by course.
	for side in 2:
		var count:=9 if side==0 else 6
		for level in (10 if side==0 else 4):
			for i in count:
				var angle:=deg_to_rad((143.0 if side==0 else 16.0)+(i+.45*(level%2))*7.3)
				var ht: Array=[4,5,8,9,8,8,7,6,4] if side==0 else [3,3,2,3,2,1]
				if level>=ht[i] or (side==0 and i in [4,5] and level in [4,5,6]):continue
				var x:=cos(angle)*5.4;var z:=5.0+sin(angle)*5.4;var width:=.685 if level!=3 else .715;var depth:=.98 if level==0 else .80
				var p:=Vector3(x,height_at(x,z)+.14+level*.405,z)
				_put("Ring keep ashlar",stone,_pose(Vector3(width,.435,depth),-angle-PI/2+_r(-.012,.012)),p,palette[_rng.randi_range(0,4)])
				if level==0: _discs.append(Vector3(x,z,.75))
	# West-facing carved arched window: freestanding portal fragment with visible voussoirs.
	var cx:=-4.15;var cz:=1.55;var base:=height_at(cx,cz);var spring:=2.10;var rad:=.87
	for side in [-1,1]:
		var x:float=cx+side*rad
		_walls.append(PackedFloat32Array([1,0,x,cz,.55,.70]))
		for i in 5:
			_put("Ring keep ashlar",stone,_pose(Vector3(.53 if i!=4 else .71,.44,.82)),Vector3(x,base+i*.42+.19,cz),palette[(i+2)%5])
	for i in 11:
		var ang:=(i+.5)*PI/11.0;var v:=Vector3(cx+rad*cos(ang),base+spring+rad*sin(ang),cz)
		_put("Ring keep ashlar",stone,Basis(Vector3.BACK,ang-PI*.5)*_pose(Vector3(.32,.54 if i!=5 else .66,.84)),v,palette[(i+1)%5])
	# Flush worn radial flags mark the interior and leave both exits open.
	for ring in 8:
		var rr:=.38+ring*.59;var count:=maxi(3,roundi(rr*TAU/.90));var off:=_r(0,1)
		for i in count:
			var a:=(i+off)*TAU/count;var x:=cos(a)*rr;var z:=5.0+sin(a)*rr
			if sin(a*2.2+ring*.28)+.55*sin(a*5.2-ring*.21)+_r(-.7,.7)>.6: continue
			var tilt:=Basis(Vector3.BACK,(height_at(x+.1,z)-height_at(x-.1,z))*5.)*Basis(Vector3.RIGHT,(height_at(x,z-.1)-height_at(x,z+.1))*5.)
			_put("Foundation flags",stone,tilt*_pose(Vector3(TAU*rr/count*_r(.84,.98),_r(.06,.09),_r(.49,.56)),-a-PI*.5+_r(-.035,.035)),Vector3(x,height_at(x,z)-.009,z),palette[_rng.randi_range(0,4)].darkened(.17))

func _trunk()->CylinderMesh:
	var m:=CylinderMesh.new();m.radial_segments=7;m.rings=0;m.top_radius=.33;m.bottom_radius=.5;m.height=1.;m.material=_solid();return m

func _limb(mesh:Mesh,a:Vector3,b:Vector3,girth:float,tint:Color)->void:
	var span:=b-a;var basis:=Basis(Quaternion(Vector3.UP,span.normalized()))*Basis.from_scale(Vector3(girth,span.length(),girth));_put("Boughs and boles",mesh,basis,(a+b)*.5,tint)

# Asymmetric, scalloped crowns with a different perimeter on each tier.
func _crown(conifer:bool, canopy:=true)->Mesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var verts:=PackedVector3Array();var segments:=17;var levels:=5
	var radii:=[.04,.71,1.,.70,.03] if not conifer else [.10,1.,.67,.36,.015]
	var levels_y:=[-.65,-.43,-.03,.48,.76] if not conifer else [-.41,-.43,-.19,.20,.76]
	for j in levels:
		for i in segments:
			var a:=(i+.27*(j%2))*TAU/segments;var r:float=radii[j]*_r(.77,1.12);verts.append(Vector3(cos(a)*r,levels_y[j]+_r(-.11,.10),sin(a)*r))
	for j in levels-1:
		for i in segments:
			var a:=j*segments+i;var b:=j*segments+(i+1)%segments
			for k in [a,b,b+segments,a,b+segments,a+segments]: st.add_vertex(verts[k])
	st.generate_normals();var m:=st.commit();var crown_mat:=_shader("shader_type spatial;uniform float phase;uniform float wind=0.;varying vec3 wp;void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;VERTEX.x+=wind*(.61+VERTEX.y)*sin(phase*1.3+wp.x*.72+wp.z*.36);}"+NOISE+"""
void fragment(){vec2 p=wp.xz+wp.y*vec2(.42,.81);float branch=n(p*2.9);float leaf=n(p*10.7);ALBEDO=COLOR.rgb*(.70+.29*branch+.13*leaf);ROUGHNESS=.97;}
""");m.surface_set_material(0,crown_mat)
	if canopy: crown_mat.set_shader_parameter("wind",.021);_canopy_materials.append(crown_mat)
	return m

func _woodland()->void:
	var trunk:=_trunk();var broad:=_crown(false);var needles:=_crown(true)
	for i in 335:
		var z:=_r(-78.,20.);var x:=_r(10.,47.)
		if x<maxf(10.0,_stream_x(z)+2.8): continue
		if _trail_distance(x,z)<2.2 and z> -28.:continue
		if z> -10. and x<16.0:continue
		var p:=Vector3(x,height_at(x,z)-.08,z);var h:=_r(3.0,8.2);var r:=_r(.75,1.36);var pine:=_rng.randf()<.57
		if x<24.5 and z> -46.: _discs.append(Vector3(x,z,.34+.038*h))
		var bark:=Color("554c3c") if pine else Color("958974");var end:=p+Vector3(_r(-.37,.37),h*.84,_r(-.35,.35));_limb(trunk,p,end,h*.052,bark)
		if pine:
			var tint:=Color("294c43").lerp(Color("4b6550"),_rng.randf());var width:=h*.23*r
			for l in 4:
				var f:=l/4.;var w:=width*(1.-.76*f);var pos:=p.lerp(end,.46+.64*f);_put("Silver fir whorls",needles,_pose(Vector3(w,h*(.39-.13*f),w),_r(0,TAU)),pos,tint.lightened(f*.12))
		else:
			var tint:=Color("475e3e").lerp(Color("8b8245"),_rng.randf());var phase:=_r(0,TAU)
			for l in 5:
				var a:=l*2.4+phase;var w:=h*.23*r;var target:=p+Vector3(cos(a)*w*.74,h*(.62+.085*l),sin(a)*w*.74);_limb(trunk,p.lerp(end,.37+.08*l),target,h*.028,bark);_put("Hazel and ash crowns",broad,_pose(Vector3(w,h*.29,w)*_r(.83,1.14),a),target,tint.darkened(_r(.0,.19)))

	# Twin leaning ashes meet above Kaya's far-bank exit; heels stay on bare earth.
	for loc in [Vector2(23.8,-19.4),Vector2(20.0,-23.3)]:
		var foot:=Vector3(loc.x,height_at(loc.x,loc.y)-.07,loc.y);var crown:=Vector3(22.2,foot.y+5.4,-21.2);var fork:=foot.lerp(crown,.54)
		_discs.append(Vector3(loc.x,loc.y,.46));_limb(trunk,foot,fork,.42,Color("837a63"))
		for j in 4:
			var angle:=j*2.4;var p:=crown+Vector3(cos(angle)*1.05,.47*j,sin(angle)*1.05);_limb(trunk,fork,p,.19,Color("81765f"));_put("Hazel and ash crowns",broad,_pose(Vector3(2.1,1.67,2.06),angle),p,Color("707a46"))

	# The distant fir belt caps the ground mesh beyond the downhill staging area.
	for i in 440:
		var x:=_r(-72,48);var z:=_r(-84,-59);var ground:=height_at(x,z);var h:=_r(1.6,4.1)+1.6*sin(x*.13+z*.19);h=maxf(.7,h)
		var c:=Color("45615a").lerp(Color("69745f"),_rng.randf())
		for j in 2:
			var w:=h*(.25-.07*j);_put("Far fir belt",needles,_pose(Vector3(w,h*(.96-.25*j),w),_r(0,TAU)),Vector3(x,ground+h*(.28+.25*j),z),c)

func _meadow()->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var a:=_r(0,TAU);var foot:=Vector3(_r(-.16,.16),0,_r(-.16,.16));var side:=Vector3(cos(a),0,sin(a))*.018;var tip:=foot+Vector3(sin(a)*.15,_r(.14,.33),-cos(a)*.15)
		for p in [foot-side,tip,foot+side]:st.add_vertex(p)
	var tuft:=st.commit();_grass=_shader("""shader_type spatial; render_mode cull_disabled;uniform float phase;varying float tip;void vertex(){tip=clamp(VERTEX.y*3.5,0.,1.);vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;VERTEX.x+=VERTEX.y*VERTEX.y*.48*sin(phase*1.45+p.z*.24+p.x*.55);NORMAL=vec3(.05,.99,0.); }void fragment(){ALBEDO=COLOR.rgb*mix(.54,.87,tip);NORMAL=(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz;ROUGHNESS=1.;}""");tuft.surface_set_material(0,_grass)
	var blossom:=SphereMesh.new();blossom.radial_segments=5;blossom.rings=2;blossom.material=_solid();var rock:=_crown(false,false)
	for i in 11900:
		var x:=_r(-29,37);var z:=_r(-63,19);var bank:=absf(x-_stream_x(z));var road:=absf(x-_lane_x(z));var path:=_trail_distance(x,z);var dv:=Vector2(x,z-5.).length()
		var p:=Vector3(x,height_at(x,z),z)
		if bank<1.36:
			if _ford(x,z)>.35 and path>.7:
				_put("Ford shingle",rock,_pose(Vector3(_r(.16,.42),_r(.09,.20),_r(.16,.32)),_r(0,TAU)),p+Vector3.UP*.04,Color("9ca18a"))
			continue
		if dv<4.9 or path<.94 or road<2.15:
			if i%9==0 and dv>5.:_put("Road gravel",rock,_pose(Vector3(_r(.035,.16),.042,_r(.045,.14)),_r(0,PI)),p,Color("989179"))
			continue
		var color:=Color("59613c").lerp(Color("a69d5d"),_rng.randf());var scale:=_r(.7,1.55);var a:=_r(0,TAU);_put("Wind combed grass",tuft,_pose(Vector3.ONE*scale,a),p,color)
		if i%12==0 and z> -38.:
			for j in 3:
				_put("Yarrow heads",blossom,_pose(Vector3(.06,.021,.058)*scale),p+Vector3(.055*cos(j*2.1+a),.22*scale,.055*sin(j*2.1+a)),Color("efe3bc"))
		if bank<2.15 and i%4==0:
			_put("Water worn cobbles",rock,_pose(Vector3(_r(.14,.42),_r(.11,.24),_r(.11,.35)),a),p,Color("8c9585"))

func _horizon()->void:
	# Continuous folded escarpments enclose the playable promontory without a skybox seam.
	for layer in 3:
		var pts:=PackedVector3Array();var ix:=PackedInt32Array();var col:=PackedColorArray();var nn:=205;var rad:=99.+layer*51.;var ph:=_r(0,PI)
		var main:=Color("697d72").lerp(Color("8d9c9a"),layer*.35)
		for j in 5:
			for i in nn:
				var a:=i*TAU/(nn-1);var summ:=5.0+layer*5.1+5.5*sin(5*a+ph)+3.6*sin(11*a+.7*ph)+2.2*sin(21*a+ph)+1.1*sin(44*a+ph);var f:=j/4.;var rr:=rad+(f-.5)*22.+3.*sin(a*23.+ph)*f;var h:=lerpf(-10.,summ,f)+sin(a*38.+ph)*sin(PI*f)*2.6+sin(a*83.+ph)*f*.91;pts.append(Vector3(cos(a)*rr,h,sin(a)*rr));col.append(main.lightened(f*.09).darkened((.5+.5*sin(a*46.+ph+f))*.13))
				if i<nn-1 and j<4:var n:=j*nn+i;ix.append_array(PackedInt32Array([n,n+nn,n+1,n+1,n+nn,n+nn+1]))
		var m:=_shader("shader_type spatial;render_mode unshaded,cull_disabled;varying vec3 wp;void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}"+NOISE+"""
void fragment(){vec2 p=wp.xz*.11+vec2(wp.y*.06,wp.y*.17);float strata=n(p)+.45*n(p*3.7);float face=dot(normalize(cross(dFdx(wp),dFdy(wp))),normalize(vec3(-.7,.4,-.3)));ALBEDO=COLOR.rgb*(.72+.11*strata+.17*face);}
""");_surface("Escarpment %d"%layer,pts,ix,col,m)

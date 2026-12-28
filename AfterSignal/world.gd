extends Node3D
## AfterSignal field sets. Geometry and movement share a world-space, feet-at-zero layout.
## setup() may be called before entering the tree or again for a chapter transition.
const TITLES = ["Gatehouse", "Floodworks", "Salt Causeway", "Mime Belfry", "Mirror Opera", "Thunder Archive", "The Double Knock", "Last Transmission"]
# Zenith, mist, masonry, cast metal, floor, signal enamel, signal lamp.
const COLORS = [
 ["334862","ecc3a1","86766c","3d535a","666463","c67b48","ffe09a"],
 ["18394b","9cc7c1","496e6e","355159","496364","b56d42","99f5dc"],
 ["4e86a2","f2ddc2","b5a999","82726a","938b80","79594e","fff0b0"],
 ["352f51","c7a3ad","7d697a","453f55","685965","b09067","ffe5af"],
 ["4b344f","d9a9a9","a58b91","4c4459","715c68","9c4f62","bce9ef"],
 ["1d334d","b4bac7","636b79","34475a","505867","aa8054","b9edff"],
 ["4d342e","dfb292","876859","433b39","715c50","ae7556","ffd99e"],
 ["172c44","99b6bc","758d90","364a57","58676d","c67a58","b7fff2"]]
# x,z,rotation in degrees: pockets, parallel lanes and switchbacks, not random scattering.
const ROUTES = [
 [[-5,-7,0],[5,-19,90],[-4,-33,0],[-7,-41,90],[4,-52,0],[6,-66,90],[-4,-77,0]],
 [[-5,-10,90],[-5,-20,90],[5,-31,0],[6,-44,0],[-4,-55,90],[-4,-65,90],[5,-78,0]],
 [[5,-9,15],[-6.5,-23,-25],[-6,-35,22],[4,-47,-15],[6,-58,20],[-4,-71,-25]],
 [[-4,-13,0],[4,-13,0],[-6,-30,90],[4,-41,90],[-4,-55,0],[4,-55,0],[6,-73,90]],
 [[-5,-8,25],[5,-17,-25],[-4,-31,25],[4,-40,-25],[-5,-54,25],[5,-62,-25],[-5,-78,25]],
 [[-6,-8,90],[-6.8,-20,90],[5,-33,90],[5,-43,90],[-5,-57,0],[-5,-68,0],[5,-77,90]],
 [[-5,-12,0],[5,-12,0],[-6,-27,90],[5,-39,90],[-5,-55,0],[5,-55,0],[4,-76,90]],
 [[5,-9,15],[-4,-24,-18],[6,-36,90],[-7,-49,90],[4,-65,0],[-5,-78,0]]]
var _root: Node3D
var _parts: Dictionary = {}
var _blocks: Array[Transform2D] = []
var _extent: Array[Vector2] = []
var _c: Array[Color] = []
var _id: int
var _rng := RandomNumberGenerator.new()

func setup(chapter: int) -> void:
 if is_instance_valid(_root):
  remove_child(_root); _root.free()
 _blocks.clear(); _extent.clear(); _parts.clear(); _c.clear()
 _id = clampi(chapter,0,7); _rng.seed = 5381 + _id*97
 for h in COLORS[_id]: _c.append(Color(h))
 _root = Node3D.new(); _root.name = TITLES[_id].replace(" ", ""); add_child(_root)
 _lighting(); _deck(); _horizon()
 match _id:
  0: _gatehouse()
  1: _floodworks()
  2: _causeway()
  3: _belfry()
  4: _opera()
  5: _archive()
  6: _knocks()
  7: _transmission()
 for spot in ROUTES[_id]: _cover(float(spot[0]),float(spot[1]),deg_to_rad(float(spot[2])))
 _field_stations(); _flush()

# Capsule-center approximation on the flat deck; rounded corners and 0.36 m clearance.
func passable(p: Vector3) -> bool:
 if not p.is_finite() or absf(p.x)>9.0 or p.z < -95.0 or p.z > 9.0: return false
 var point := Vector2(p.x,p.z)
 for i in _blocks.size():
  var q := ((_blocks[i]*point).abs()-_extent[i]).max(Vector2.ZERO)
  if q.length_squared()<0.1296: return false
 return true

func _part(kind: String, at: Vector3, size: Vector3, color: Color, basis := Basis.IDENTITY) -> void:
 if not _parts.has(kind): _parts[kind]=[]
 _parts[kind].append([Transform3D(basis.scaled_local(size),at),color])

func _box(x:float,y:float,z:float,w:float,h:float,d:float,col:Color,angle:=0.0) -> void:
 _part("box",Vector3(x,y,z),Vector3(w,h,d),col,Basis(Vector3.UP,angle))

func _drum(x:float,y:float,z:float,w:float,h:float,d:float,col:Color,kind:="drum",basis:=Basis.IDENTITY) -> void:
 _part(kind,Vector3(x,y,z),Vector3(w,h,d),col,basis)

func _bar(a:Vector3,b:Vector3,w:float,d:float,col:Color) -> void:
 var delta:=b-a
 _part("box",(a+b)*0.5,Vector3(w,delta.length(),d),col,Basis(Quaternion(Vector3.UP,delta.normalized())))

# Vertical ring in XY, looking up the street. Optional spokes leave open negative space.
func _wheel(x:float,y:float,z:float,r:float,thick:float,col:Color,spokes:=0,depth:=0.4) -> void:
 var n:=32
 for i in n:
  var a:=TAU*i/n; var b:=TAU*(i+1)/n
  var p:=Vector3(x+r*cos(a),y+r*sin(a),z)
  _bar(p,Vector3(x+r*cos(b),y+r*sin(b),z),thick,depth,col)
 for i in spokes:
  var t:=TAU*i/spokes
  _bar(Vector3(x,y,z),Vector3(x+r*cos(t),y+r*sin(t),z),thick*0.65,depth*0.7,col)

func _flush() -> void:
 var mat:=StandardMaterial3D.new(); mat.vertex_color_use_as_albedo=true; mat.vertex_color_is_srgb=true; mat.roughness=0.86
 for kind in _parts:
  var mesh: PrimitiveMesh
  if kind in ["box","glass"]: mesh=BoxMesh.new()
  else:
   var pipe:=CylinderMesh.new(); pipe.height=1.0; pipe.radial_segments=16 if kind=="drum" else 8; pipe.rings=0
   pipe.top_radius=0.0 if kind=="spire" else (0.24 if kind=="bell" else 0.5); pipe.bottom_radius=0.5; mesh=pipe
  mesh.material=mat
  if kind=="glass":
   # Painted stage mirrors: cool sky, hazy ridge and angled silver streaks, no reflection viewport.
   var sh:=Shader.new(); sh.code="""shader_type spatial; render_mode unshaded;
   varying vec3 world; void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
   void fragment(){vec3 dir=normalize(world-CAMERA_POSITION_WORLD);float u=dot(dir.xz,vec2(.82,.57));float ridge=.06*sin(u*16.)+.035*sin(u*37.)-.1;
    float sky=smoothstep(ridge-.035,ridge+.035,dir.y);vec3 silver=mix(vec3(.12,.22,.27),vec3(.47,.68,.71),sky);silver+=.075*smoothstep(.68,.98,sin(19.*u+dir.y*4.)); ALBEDO=silver;}
   """; var mirror:=ShaderMaterial.new(); mirror.shader=sh; mesh.material=mirror
  var batch:=MultiMesh.new(); batch.transform_format=MultiMesh.TRANSFORM_3D; batch.use_colors=true; batch.mesh=mesh
  var rows:Array=_parts[kind]; batch.instance_count=rows.size()
  for i in rows.size():
   batch.set_instance_transform(i,rows[i][0]); batch.set_instance_color(i,rows[i][1])
  var show:=MultiMeshInstance3D.new(); show.multimesh=batch; _root.add_child(show)
 _parts.clear()

func _lighting() -> void:
 var env:=Environment.new(); env.background_mode=Environment.BG_SKY
 var air:=ProceduralSkyMaterial.new(); air.sky_top_color=_c[0]; air.sky_horizon_color=_c[1]; air.ground_horizon_color=_c[1]; air.ground_bottom_color=_c[2]; air.sky_curve=0.23
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC; env.tonemap_white=4.0; env.tonemap_exposure=0.82
 env.sky=Sky.new(); env.sky.sky_material=air; env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color=_c[1].lerp(Color.WHITE,0.59); env.ambient_light_energy=0.62
 env.fog_enabled=true; env.fog_light_color=_c[1]; env.fog_density=0.0065; env.fog_sky_affect=0.10
 var we:=WorldEnvironment.new(); we.environment=env; _root.add_child(we)
 var key:=DirectionalLight3D.new(); key.rotation_degrees=Vector3(-43,-31,0); key.light_color=_c[1].lerp(Color.WHITE,0.65); key.light_energy=0.84
 key.shadow_enabled=true; key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL; key.directional_shadow_max_distance=42.0; _root.add_child(key)

func _deck() -> void:
 # All markings are part of the flat surface shader, including joints; no raised steps.
 var floor_mesh:=BoxMesh.new(); floor_mesh.size=Vector3(19.2,0.48,111)
 var shader:=Shader.new(); shader.code="""shader_type spatial;
 render_mode cull_back;
 uniform vec4 base : source_color; uniform vec4 line : source_color; uniform int kind;
 varying vec2 p;
 void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;}
 float hash(vec2 u){return fract(sin(dot(mod(u,vec2(211.,191.)),vec2(23.41,75.73)))*4375.17);}
 float noise2(vec2 q){vec2 i=floor(q),f=fract(q);f=f*f*(3.-2.*f); return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);}
 float seam(float x,float width){float a=max(fwidth(x),0.001);return 1.-smoothstep(width,width+a,abs(x));}
 void fragment(){vec2 v=p; if(kind==4){v=vec2(v.x+v.y,v.y-v.x)*0.7;}
 float row=floor(v.y/3.4); vec2 cell=vec2(v.x/2.2+mod(row,2.)*.5,v.y/3.4); vec2 g=(fract(cell+.5)-.5)*vec2(2.2,3.4);
 float joints=max(seam(g.x,.013),seam(g.y,.014));float stain=noise2(p*.65)*.14+noise2(p*3.)*.055;
 if(kind==2){vec2 salt=p*vec2(.84,.53)+vec2(noise2(p*.55),noise2(p*.41+6.))*.65;vec2 crust=abs(fract(salt)-.5);joints=1.-smoothstep(.01,.06,min(crust.x,crust.y)); stain+=.14*noise2(salt*.38)-.14*seam(abs(p.x)-2.55,.1);}
 if(kind==6){float grate=seam(abs(p.x)-2.7,.11)*step(.25,fract(p.y*2.2));stain-=.22*grate;}
 vec3 c=base.rgb*(.86+stain+.08*hash(floor(cell+.5))-.23*joints);
 float edge=seam(abs(p.x)-8.6,.06);float center=seam(abs(p.x)-1.35,.035)*step(.38,fract(p.y/3.5));
 if(kind==2){center=0.; c+=vec3(.055)*smoothstep(.55,.86,noise2(p*.33));}
 if(kind==4 || kind==3){center=seam(abs(p.x)-2.75,.055);}
 if(kind==1 || kind==5){float grate=step(6.85,abs(p.x))*step(abs(p.x),7.45)*seam((fract(p.y*3.)-.5)/3.,.025);c*=1.-grate*.45;}
 ALBEDO=mix(c,line.rgb,clamp(max(edge,center)*(.66+.25*stain),0.,1.)); ROUGHNESS=.88;}
 """
 var mat:=ShaderMaterial.new(); mat.shader=shader; mat.set_shader_parameter("base",_c[4]); mat.set_shader_parameter("line",_c[5].lerp(_c[6],0.38)); mat.set_shader_parameter("kind",_id); floor_mesh.material=mat
 var deck:=MeshInstance3D.new(); deck.mesh=floor_mesh; deck.position=Vector3(0,-0.24,-43); _root.add_child(deck)
 for s in [-1,1]:
  _box(s*9.64,0.19,-43,0.45,0.44,111,_c[2]); _box(s*9.64,0.43,-43,0.5,0.055,111,_c[3])
  for i in 17:
   var z:=7.5-i*6.25
   _box(s*9.66,0.54,z,.58,.21,.86,_c[3]); _box(s*9.66,.66,z,.38,.04,.61,_c[6])
 # Flush brass tread marks at the receiver, not an obstacle or an interactable.
 for i in 3: _box(0,.008+i*.0005,-87.4-i*1.2,5.8+i,.012,.12,_c[5])

func _horizon() -> void:
 # Layered distant landforms; all random generation uses a chapter-local deterministic seed.
 # Non-repeating escarpments, with a low saddle behind the navigational landmark.
 var cliff:=SurfaceTool.new(); cliff.begin(Mesh.PRIMITIVE_TRIANGLES)
 var cliff_mat:=StandardMaterial3D.new(); cliff_mat.vertex_color_use_as_albedo=true; cliff_mat.vertex_color_is_srgb=true; cliff_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 cliff.set_material(cliff_mat)
 for layer in 2:
  var points:Array[Vector3]=[]; var ledges:Array[Vector3]=[]
  for i in 45:
   var x:float=(i-22)*8.0
   var h:float=6+minf(absf(x)*.11,12.0)+7*sin(i*.38+_id)+4*sin(i*1.13+layer)+5*layer
   var top:=Vector3(x,h,-134-layer*32+_rng.randf_range(-5,5)); points.append(top)
   ledges.append(top+Vector3(_rng.randf_range(-3,3),-h*.53,5+_rng.randf_range(1,7)))
  for i in 44:
   var a:=points[i]; var b:=points[i+1]; var c:=ledges[i]; var d:=ledges[i+1]; var e:=Vector3(c.x,-7,c.z+5); var f:=Vector3(d.x,-7,d.z+5)
   for tri in [[a,b,c],[c,b,d],[c,d,e],[e,d,f]]:
    var n:Vector3=(tri[2]-tri[0]).cross(tri[1]-tri[0]).normalized(); if n.z<0: n=-n
    var tint:=_c[3].lerp(_c[1],.22+layer*.13+_rng.randf_range(-.04,.04))
    for v in tri: cliff.set_normal(n); cliff.set_color(tint); cliff.add_vertex(v)
 var cliffs:=MeshInstance3D.new(); cliffs.mesh=cliff.commit(); cliffs.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _root.add_child(cliffs)
 for side in [-1,1]:
  for i in 17:
   var x:float=side*_rng.randf_range(37,81); var z:=_rng.randf_range(-125,25); var h:=_rng.randf_range(6,23)
   if _id in [2,7]: _drum(x,h*.5-5,z,19,h,26,_c[2].darkened(.26),"spire")
   else: _box(x,h*.5-3,z,_rng.randf_range(5,13),h,_rng.randf_range(5,13),_c[3].lerp(_c[2],.33))

func _cover(x:float,z:float,angle:float) -> void:
 var w:float=[3.0,2.8,3.45,2.35,3.45,2.7,2.95,2.8][_id]; var d:float=[1.38,1.6,1.68,1.55,1.1,1.6,1.8,1.48][_id]
 var h:float=[1.25,1.12,.99,1.48,1.58,1.65,1.4,1.1][_id]
 _blocks.append(Transform2D(-angle,Vector2(x,z)).affine_inverse()); _extent.append(Vector2(w,d)*.5)
 _box(x,.12,z,w,.24,d,_c[3],angle); _box(x,h*.5+.08,z,w*.93,h-.16,d*.9,_c[2],angle)
 _box(x,h-.06,z,w,.12,d,_c[5],angle)
 var basis:=Basis(Vector3.UP,angle)
 for i in 5:
  var pos:=Vector3(x,h*.55,z)+basis*Vector3((i-2)*w*.16,0,d*.46)
  _part("box",pos,Vector3(w*.08,h*.38,.045),_c[3] if i<4 else _c[6],basis)
 match _id:
  1: _drum(x,h+.12,z,d*.78,.24,d*.78,_c[3])
  2: _drum(x,h+.39,z,w*.68,.78,d*.8,_c[2].lightened(.18),"spire",basis)
  3: _drum(x,h+.24,z,d*.82,.48,d*.82,_c[5],"bell")
  4: _box(x,h*.55,z,w*.78,h*.55,d*.94,_c[6].darkened(.25),angle)
  5: _box(x,h*.55,z,w*.81,.12,d*.97,_c[5],angle)
  6: _drum(x,h+.10,z,d*.85,.2,d*.85,_c[3])
  7: _drum(x,h+.18,z,d*.85,.36,d*.85,_c[5],"bell")

func _gatehouse() -> void:
 for z in [-7,-38,-72,-99]:
  for s in [-1,1]:
   _box(s*12,3.5,z,4.6,7,5.2,_c[2]); _box(s*12,7.25,z,5.2,.5,5.8,_c[3]); _box(s*12,8.7,z,3.6,2.6,4.2,_c[2]); _box(s*12,10.25,z,4.7,.5,5,_c[5]); _box(s*12,8.75,z+2.16,2.8,.68,.18,_c[3]); _box(s*12,8.8,z+2.29,.66,.3,.1,_c[6])
   for j in 5: _box(s*12+(j-2)*.7,5.8,z+2.64,.31,.21,.13,_c[3])
  if z != -38:
   _box(0,8.1,z,21,.7,1.2,_c[3]); _box(0,9.45,z,21,.25,1.15,_c[5]);
   for j in 10: _bar(Vector3(-10+j*2,8.36,z),Vector3(-8+j*2,9.38,z),.17,.24,_c[3])
 for s in [-1,1]: _box(s*17,2.5,-44,3.5,5,108,_c[2]); _box(s*17,5.1,-44,4,.3,108,_c[3])
 _wheel(0,13,-103,4.15,.65,_c[5],8); _wheel(0,13,-103.4,5,.19,_c[3]); _box(0,6.7,-105,2.2,13.4,3.2,_c[3])

func _floodworks() -> void:
 var water:=PlaneMesh.new(); water.size=Vector2(86,158)
 var sh:=Shader.new(); sh.code="""shader_type spatial; render_mode unshaded; varying vec2 p;
 void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
 void fragment(){float a=sin(p.y*3.1+p.x*.65+TIME*.8+1.45*sin(p.x*.63));float b=sin(p.x*.84-p.y*.7+TIME*.23); float glint=smoothstep(.78,.96,a)*smoothstep(.28,.9,b); vec3 col=mix(vec3(.045,.19,.22),vec3(.19,.41,.40),.44+.21*b+.23*a); ALBEDO=col+vec3(.16,.21,.18)*glint;}
 """; var surface:=ShaderMaterial.new(); surface.shader=sh; water.material=surface
 var canal:=MeshInstance3D.new(); canal.mesh=water; canal.position=Vector3(0,-.96,-49); canal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _root.add_child(canal)
 for s in [-1,1]:
  _box(s*24,.8,-49,3.8,4.5,124,_c[2]); _box(s*12,1.05,-44,1.3,1.3,107,_c[5]); _box(s*13.4,.8,-44,.75,.75,107,_c[3])
  for j in 14:
   var z:=5-j*7.5; _box(s*12,1.08,z,1.5,1.55,.27,_c[3]); _box(s*12,-.1,z,2.2,1.2,1.1,_c[2]); _box(s*18,-.945,z+1,2.8,.02,.08,_c[6])
 for j in 5:
  var s:=1 if j%2==0 else -1; var z:=-9-j*19
  _drum(s*19,3.2,z,9,7.6,9,_c[2]); _drum(s*19,7.15,z,9.6,.38,9.6,_c[3]); _drum(s*19,7.95,z,9.1,1.25,9.1,_c[5],"bell")
  _wheel(s*17,4.9,z+4.65,1.65,.23,_c[5],6)
 for s in [-1,1]: _box(s*9,6.1,-101,3.6,14,5,_c[2]); _wheel(s*9,13,-100,3,.54,_c[5],6)
 _box(0,11.9,-102,23,1.25,4,_c[3]); _box(0,3.8,-105,17,8.1,1.6,_c[2]);
 for i in 11: _box(-8+i*1.6,4,-104,0.23,8.6,.35,_c[3])

func _causeway() -> void:
 _box(0,-1.05,-60,290,.5,310,_c[2].lightened(.18))
 for i in 98:
  var s:=1 if i%2==0 else -1; var x:float=s*_rng.randf_range(13,66); var z:=_rng.randf_range(-117,19); var h:=_rng.randf_range(1.6,8.6)
  _drum(x,h*.38-.5,z,h*.72,h,h*.82,_c[2].lightened(_rng.randf_range(0,.3)),"spire",Basis(Vector3.FORWARD,_rng.randf_range(-.32,.32)))
 for i in 8:
  var z:=3-i*13; var s:=1 if i%2 else -1; _box(s*10.1,2.2,z,.35,4.4,.4,_c[3]); _box(s*10.9,3.77,z,1.7,.64,.14,_c[5]); _box(s*11,3.57,z+.09,.68,.07,.05,_c[6])
 # Stranded survey instrument: an enormous broken meridian with a suspended datum.
 for s in [-1,1]: _bar(Vector3(s*7,0,-104),Vector3(s*2.4,12,-104),1.35,2.4,_c[3])
 _wheel(0,14,-104,8,.85,_c[5]); _wheel(0,14,-104.8,6.9,.25,_c[3]); _bar(Vector3(-6.9,10,-104),Vector3(6.9,18,-104),.28,.45,_c[3]); _drum(0,14,-104,2,3.6,2,_c[6],"bell")

func _bell(x:float,y:float,z:float,r:float) -> void:
 _drum(x,y,z,r*2,r*1.55,r*2,_c[5],"bell"); _drum(x,y-r*.76,z,r*2.13,r*.19,r*2.13,_c[3]); _drum(x,y-r*.98,z,r*.4,r*.45,r*.4,_c[5]); _box(x,y+r*1.15,z,.15,r,.16,_c[3])

func _belfry() -> void:
 for j in 6:
  var z:=-6-j*15; var s:=1 if j%2==0 else -1; var x:=s*13.2; var h:=8+j*.9
  for k in [-1,1]: _box(x+k*2.1,h*.5,z,1,h,1.5,_c[2]); _box(x+k*2.1,h*.28,z+1,.5,h*.56,.45,_c[3]);
  _box(x,h,z,6.1,.72,2.2,_c[3]); _drum(x,h+1.9,z,7,3.3,4.8,_c[3],"spire"); _bell(x,h-2.3,z,1.32)
 # A layered clockless tower; four slit openings frame its exposed swinging mass.
 for s in [-1,1]: _box(s*4.4,10,-101,2.4,20,5,_c[2]); _box(s*5.7,6,-101,1.3,12,6,_c[3]); _drum(s*5.4,16,-101,2.8,7,3,_c[5],"spire")
 for y in [4,12,20]: _box(0,y,-101,11.8,.65,5.7,_c[3]);
 _bell(0,16,-101,2.8); _drum(0,24,-101,13,8,9,_c[3],"spire"); _box(0,29,-101,.23,3.4,.3,_c[6]); _wheel(0,8,-98.9,2.5,.32,_c[5],4)

func _opera() -> void:
 for s in [-1,1]:
  for j in 9:
   var z:=5-j*12; var x:float=s*(12.7+sin(j*.9)*.65)
   _box(x,3.3,z,1.05,6.6,7.4,_c[3]); _part("glass",Vector3(x-s*.6,3.25,z),Vector3(.3,5.65,6.7),Color.WHITE);
   for k in [-1,1]: _box(x-s*.82,3.3,z+k*3.38,.3,6.1,.23,_c[5]);
   _box(x-s*.7,6.36,z,.5,.3,7.1,_c[5]); _box(x-s*.7,.38,z,.9,.7,7.4,_c[3]);
 for j in 3:
  var z:=-18-j*36
  for s in [-1,1]:
   for k in 3: _drum(s*(10.9+k*.69),4.4+k*.45,z,1.25,8.8+k*.9,2.0,_c[5].darkened(k*.09),"bell")
   _bar(Vector3(s*12,10,z),Vector3(s*4.5,11.6,z),1.4,1.15,_c[5]);
  _box(0,11.82,z,10,.58,1.55,_c[3]); _drum(0,10.45,z,1.45,2.3,1.45,_c[6],"bell")
 _box(0,8,-103,19,16,2.4,_c[3]);
 for k in 9:
  var x:=(k-4)*1.82; var h:=13.0-absf(x)*.69
  _box(x,h*.5+.4,-101.65,1.44,h,.5,_c[2].lerp(_c[6],.48)); _box(x,h+.49,-101.65,1.62,.18,.7,_c[5]);
 _wheel(0,14.4,-100.9,3.25,.34,_c[5],12)

func _archive() -> void:
 for s in [-1,1]:
  for j in 7:
   var z:=3-j*15; var x:float=s*13; var h:=6+(j%3)*1.6
   _box(x,h*.5,z,3.2,h,9,_c[3]);
   for row in 4:
    for bay in 5:
     _box(x-s*1.67,.8+row*(h-1.1)/4,z+(bay-2)*1.57,.23,.77,1.19,_c[2]); _box(x-s*1.81,1.03+row*(h-1.1)/4,z+(bay-2)*1.57,.06,.1,.52,_c[6] if (row+bay+j)%4==0 else _c[5])
   _box(x,h+.12,z,4,.3,9.8,_c[5]); _drum(x,h+1.6,z,.48,3,.48,_c[3]);
   for n in 5: _drum(x,h+.67+n*.47,z,1.4-n*.13,.22,1.4-n*.13,_c[2]);
 for s in [-1,1]:
  _box(s*6.3,7,-102,3.4,14,5,_c[2]); _drum(s*6.3,16,-102,1.3,7,1.3,_c[5]);
  for j in 8: _drum(s*6.3,13+j*.87,-102,4.1-j*.24,.36,4.1-j*.24,_c[3]);
 _bar(Vector3(-6,19,-102),Vector3(2,17,-102),.33,.34,_c[6]); _bar(Vector3(2,17,-102),Vector3(-.8,15.8,-102),.33,.34,_c[6]); _bar(Vector3(-.8,15.8,-102),Vector3(6,14.4,-102),.33,.34,_c[6]);

func _knocks() -> void:
 for s in [-1,1]:
  for j in 5:
   var z:=0-j*20; var h:=4.1+float(j%2)*2.4
   _box(s*13,h*.5,z,5.4,h,11.5,_c[2]); _box(s*13,h+.2,z,6,.4,12.2,_c[3]); _box(s*10.22,h*.5,z,.3,h*.66,4.3,_c[3]);
   for k in [-1,1]: _box(s*10.02,h*.5,z+k*1.64,.18,h*.6,.3,_c[5]);
 for j in 2:
  var z:=-32-j*31
  for s in [-1,1]: _box(s*10.8,4.6,z,2.6,9.2,3.1,_c[3]); _box(s*10.8,9.55,z,3.3,.8,4,_c[5]);
  _bar(Vector3(-11,9.5,z),Vector3(0,12.7,z),.65,2.1,_c[2]); _bar(Vector3(0,12.7,z),Vector3(11,9.5,z),.65,2.1,_c[2]);
 # Door-leaf pair leans toward a light seam; twin suspended knockers have real holes.
 for s in [-1,1]:
  _box(s*5.2,8.2,-101,9.85,16.4,2.0,_c[3]); _box(s*5.2,8.3,-99.94,8.9,14.7,.22,_c[2]); _box(s*5.2,8.2,-99.76,6.8,12.8,.25,_c[5].darkened(.27)); _wheel(s*4.5,8.9,-99.07,2.65,.67,_c[5],0,.62); _box(s*4.5,11.55,-99.16,1.62,1.35,.8,_c[3]);
 _box(0,8.05,-100.5,.4,16.1,.37,_c[6]); _box(0,17,-101,22.7,1.2,4.0,_c[3]);

# Small narrative stations sit beside, never on, the interaction and resume points.
func _station_base(x:float,z:float,w:float,d:float) -> void:
 _blocks.append(Transform2D(0,Vector2(-x,-z))); _extent.append(Vector2(w,d)*.5)
 _box(x,.10,z,w,.2,d,_c[3])

func _field_stations() -> void:
 match _id:
  0: # The buckled ticket wheel; only its left pedestal has fallen.
   _station_base(-5,-13,2.45,1.15); _box(-5,.76,-13,.66,1.3,.75,_c[2]); _wheel(-5,1.43,-12.83,.85,.095,_c[5],3,.14)
   _station_base(5.8,-34,1.65,1.22); _box(5.8,.85,-34,1.32,1.5,.93,_c[2]); _wheel(5.8,1.86,-33.67,.68,.14,_c[5],5,.16)
  1: # Twin throw switch: brass pivots and opposed handles, not decorative crates.
   _station_base(3.5,-76,2.05,1.36); _box(3.5,.61,-76,1.81,1.05,1.16,_c[3]);
   for s in [-1,1]:
    _drum(3.5+s*.49,1.17,-76,.45,.23,.45,_c[5]); _bar(Vector3(3.5+s*.49,1.25,-76),Vector3(3.5+s*.65,1.82,-76+s*.26),.09,.12,_c[5]); _box(3.5+s*.65,1.84,-76+s*.26,.37,.16,.22,_c[6]);
  2: # Horn cart with spoked iron wheels, a slatted luggage basket and post-horn.
   _station_base(-6.8,-27.8,2.65,1.75); _box(-6.8,.75,-27.8,2.36,.23,1.34,_c[5]);
   for s in [-1,1]:
    for j in [-1,1]: _wheel(-6.8+j*.80,.53,-27.8+s*.78,.41,.105,_c[3],5,.1)
    _box(-6.8+s*1.06,1.28,-27.8,.15,.98,1.16,_c[3]);
   for row in 3: _box(-6.8,.99+row*.21,-27.2,2.12,.1,.09,_c[5]);
   _drum(-6.8,1.62,-27.8,.84,1,.84,_c[5],"bell",Basis(Vector3.FORWARD,-1.18));
  3: # The destination bell has no clapper; an empty yoke sits on its chalked plinth.
   _station_base(-6.8,-20,1.7,1.25); _box(-6.8,1.0,-20,.22,1.7,.25,_c[3]); _box(-6.8,1.65,-20,1.6,.34,.12,_c[5]);
   _drum(0,3.4,-102,4.4,3.6,4.4,_c[5],"bell"); _drum(0,1.65,-102,4.75,.25,4.75,_c[3]);
  4: # A three-glass call desk, with practical footlights in the makeup mirror frame.
   _station_base(6.6,-22,2.25,1.25); _box(6.6,.63,-22,1.55,1.02,1.1,_c[3]); _box(6.6,1.2,-22,2.2,.16,1.22,_c[5]);
   for i in 3:
    var x:=6.6+(i-1)*.6; var h:=1.05 if i==1 else .78
    _box(x,1.35+h*.5,-22.39,.58,h,.13,_c[5]); _part("glass",Vector3(x,1.35+h*.5,-22.31),Vector3(.48,h*.85,.06),Color.WHITE); _drum(x,1.4+h,-22.39,.16,.16,.16,_c[6]);
  5: # The rain index is a rolling stack of copper-bound paper drums and a reading stand.
   _station_base(-5.8,-45,2.1,1.36); _box(-5.8,.85,-45,.84,1.38,.69,_c[2]); _part("box",Vector3(-5.8,1.51,-45),Vector3(1.95,.15,1.1),_c[5],Basis(Vector3.RIGHT,.2));
   _part("box",Vector3(-5.8,1.62,-45),Vector3(1.24,.06,.76),_c[6],Basis(Vector3.RIGHT,.2));
   for i in 6: _drum(0,1.2+i*.88,-99,3.7-.26*i,.35,3.7-.26*i,_c[5] if i%2==0 else _c[3]);
   _drum(0,3.0,-99,1.1,5.9,1.1,_c[3]);
  6: # Waiting bench opposite the meter. Its two copper feet expose the circuit below.
   _station_base(-5.2,-24,3.1,1.12);
   for s in [-1,1]: _box(-5.2+s*1.1,.46,-24,.24,.67,.84,_c[5]); _box(-5.2+s*1.1,1,-24.4,.12,1.2,.18,_c[3]);
   for i in 3: _box(-5.2,.75,-24.3+i*.29,3.03,.15,.24,_c[5]);
   _box(-5.2,1.39,-24.4,3.05,.32,.12,_c[2]);
  7: # A card reader with a narrow paper throat and a spool visible above the cover.
   _station_base(-6.7,-52.3,1.9,1.35); _box(-6.7,.93,-52.3,1.65,1.58,1.02,_c[3]); _box(-6.7,1.45,-51.74,1.44,.49,.14,_c[5]); _box(-6.7,1.48,-51.65,.91,.1,.06,_c[3]); _wheel(-6.7,1.99,-52.3,.54,.11,_c[2],3,.24);

func _mast(x:float,z:float,h:float,w:float) -> void:
 for s in [-1,1]: _bar(Vector3(x+s*w*.5,0,z),Vector3(x+s*w*.13,h,z),.38,.45,_c[3]);
 for j in 7:
  var t:=j/7.0; var v:=(j+1)/7.0; var a:=w*lerpf(.5,.13,t); var b:=w*lerpf(.5,.13,v)
  _bar(Vector3(x-a,h*t,z),Vector3(x+b,h*v,z),.16,.24,_c[5]); _bar(Vector3(x+a,h*t,z),Vector3(x-b,h*v,z),.16,.24,_c[5]);
 _box(x,h+1.65,z,.17,3.3,.18,_c[3]); _drum(x,h+3.33,z,.42,.38,.42,_c[6]);

func _transmission() -> void:
 for j in 6:
  var z:=-4-j*16; var s:=1 if j%2 else -1; var x:=s*(14+j%2*2); var h:=7.4+j*.9
  _mast(x,z,h,4.2); _wheel(x,h*.67,z+.6,2.3,.26,_c[2],6); _bar(Vector3(x-2,h*.76,z+.8),Vector3(x,h*.65,z+2.6),.12,.14,_c[3]);
  _box(-s*13,1.3,z-3,4.8,2.6,5.6,_c[2]); _box(-s*13,2.7,z-3,5.2,.22,6.1,_c[3]);
 # Receiver iris: segmented parabolic rim, ribs bending back to a central hub and feed.
 _mast(0,-108,15.2,10); var y:=15.2; var z:=-104.0
 for r in [4.5,7.4,10.2]: _wheel(0,y,z+float(r)*float(r)*.032,float(r),.29 if r<9 else .62,_c[2] if r<9 else _c[5]);
 for i in 24:
  var t:=TAU*i/24; var last:=Vector3(0,y,z)
  for r in [4.5,7.4,10.2]:
   var next:=Vector3(cos(t)*r,y+sin(t)*r,z+r*r*.032); _bar(last,next,.17,.25,_c[2]); last=next
  if i%8==0: _bar(last,Vector3(0,y,z+7),.26,.3,_c[3])
 _drum(0,y,z+7,.95,1.8,.95,_c[6],"drum",Basis(Vector3.RIGHT,PI*.5)); _wheel(0,y,z+6.6,1.45,.19,_c[6]);

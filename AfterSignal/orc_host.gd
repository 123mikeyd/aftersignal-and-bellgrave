extends Node3D
## Visuals only. All geometry is authored here, in feet-local space facing -Z.
## One opaque instanced surface per equipment set; UV.x is a rigid joint ID.
var active_count := 0
var scenic_count := 0
var _active: Array[MultiMesh] = []
var _reserve: Array[MultiMesh] = []
var _near_mat: ShaderMaterial
var _far_mat: ShaderMaterial
var _land_id := -1
var _start := 0.0
var _counts := PackedInt32Array([0, 0, 0, 0, 0])
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
const HIDE := Color('#473a34')
const BOOT := Color('#352f30')
const IRON := Color('#48505a')
const EDGE := Color('#a4aab0')
const RUST := Color('#a46142')
const BRASS := Color('#d1a052')
const BLOOD := Color('#a33931')
const WOOD := Color('#654331')
const IVORY := Color('#eed7a6')
const SKINS := [Color('#788c60'),Color('#88965c'),Color('#737c62'),Color('#8c7763'),Color('#828c6d')]
const ARMY_SHADER := """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform float clock = 0.;
uniform bool distant = false;
uniform sampler2D ground_strip : filter_nearest, repeat_disable;
varying float arrival;
varying float metal;
varying float wound;
void pitch(inout vec3 p,inout vec3 n,vec3 pivot,float a){
 float c=cos(a),s=sin(a);mat2 r=mat2(vec2(c,s),vec2(-s,c));p.yz=pivot.yz+r*(p.yz-pivot.yz);n.yz=r*n.yz;
}
void twist(inout vec3 p,inout vec3 n,vec3 pivot,float a){
 float c=cos(a),s=sin(a);mat2 r=mat2(vec2(c,s),vec2(-s,c));p.xz=pivot.xz+r*(p.xz-pivot.xz);n.xz=r*n.xz;
}
void vertex(){
 vec3 p=VERTEX,n=NORMAL;metal=UV.y;wound=0.;arrival=1.;float joint=round(UV.x);
 if(distant){
  // Nine staggered ranks continually feed the approach. Only the outgoing rank
  // dissolves into the front line; the others keep marching without reversing.
  float along=fract(INSTANCE_CUSTOM.r+clock*.009);float inv_size=INSTANCE_CUSTOM.b;
  float step=sin(clock*3.7+INSTANCE_CUSTOM.a*19.);
  if(joint==4. || joint==5.){p.z+=step*(joint==4.?-.13:.13)*max(0.,1.-p.y);}
  p.y+=abs(step)*.034;
  p.z-=24.0*along*inv_size;
  float texpos=along*32.;float lo=floor(texpos);float lane=INSTANCE_CUSTOM.g;
  float low=textureLod(ground_strip,vec2((lo+.5)/33.,lane),0.).r;
  float high=textureLod(ground_strip,vec2((min(32.,lo+1.)+.5)/33.,lane),0.).r;
  p.y+=mix(low,high,fract(texpos))*inv_size;
  arrival=smoothstep(0.,.027,along)*(1.-smoothstep(.973,1.,along));
 }else{
  float state=round(INSTANCE_CUSTOM.r*10.),ph=clamp(INSTANCE_CUSTOM.g,0.,1.);
  float seed=INSTANCE_CUSTOM.b*6.283185, hp=INSTANCE_CUSTOM.a;
  float stride=state==1.?1.:(state==7.?1.35:0.);
  float wave=sin(clock*(state==7.?8.7:6.3)+seed);
  float pull=0.,hit=0.,hurt=0.;
  if(state==2.){pull=smoothstep(0.,.73,ph)*(1.-smoothstep(.82,1.,ph));hit=smoothstep(.82,1.,ph); }
  if(state==3.){pull=1.-smoothstep(0.,.31,ph);hit=smoothstep(0.,.31,ph);}
  if(state==4.) hit=1.-smoothstep(0.,1.,ph);
  if(state==8.){pull=smoothstep(0.,.43,ph)*(1.-smoothstep(.44,.58,ph));hit=smoothstep(.44,.58,ph)*(1.-smoothstep(.68,1.,ph));}
  if(state==5.)hurt=1.-smoothstep(.04,1.,ph);
  if(joint==4. || joint==5. || joint==6. || joint==7.){
   float side=joint==4.||joint==6.?1.:-1.;float swing=wave*side*stride;
   if(joint>=6.) pitch(p,n,vec3(side*.23,.48,-.065),-.54*max(swing,0.));
   pitch(p,n,vec3(side*.23,.91,.04),.55*swing+side*(.15*pull-.22*hit));
  }else{
   if(joint==1. || joint==2. || joint==3.){
    bool weapon=joint!=2.;float side=weapon?1.:-1.;
    if(joint==3.) pitch(p,n,vec3(.69,1.07,-.28),-.38*pull-2.03*hit);
    pitch(p,n,vec3(side*.49,1.61,.01), -side*wave*stride*.32+(weapon?(2.59*pull+1.18*hit):(.66*pull+.32*hit))+(state==6.&&!weapon?.91:0.)-.31*hurt);
   }
   twist(p,n,vec3(0.,.96,0.),-.51*pull+.73*hit+.32*hurt);
   pitch(p,n,vec3(0.,.91,.04),.12*pull-.30*hit+.37*hurt-(1.-hp)*.11);
   p.y+=.018*sin(clock*2.7+seed)-.085*pull-.08*hurt;
  }
  p.y+=abs(wave)*stride*.045;p.z+=.13*pull-.29*hit;
  if(state==9.){float fall=(.28+.72*smoothstep(0.,.19,ph))*(1.-smoothstep(.48,1.,ph));if(joint<4.){pitch(p,n,vec3(0.,.9,0.),-.78*fall);p.y-=.32*fall;}else{p.y*=1.-.32*fall;}hurt=.65*fall;}
  wound=hurt*.62+(1.-hp)*.14;
  COLOR.rgb*=.9+.17*INSTANCE_CUSTOM.b;
 }
 VERTEX=p;NORMAL=n;
}
void fragment(){
 if(distant && arrival<1.){
  float noise=fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));if(noise>arrival) discard;
 }
 ALBEDO=mix(COLOR.rgb,vec3(.62,.12,.075),wound);METALLIC=metal*.56;ROUGHNESS=.84-metal*.43;}
"""

func draw_host(fighters: Array, _mode: String, land: Node3D, clock: float) -> void:
 if _active.is_empty(): _build()
 var id := land.get_instance_id() if is_instance_valid(land) else 0
 if id != _land_id:
  _land_id = id
  _start = clock
  _seat_reserve(land)
 if clock < _start: _start = clock
 _near_mat.set_shader_parameter('clock',clock)
 _far_mat.set_shader_parameter('clock',maxf(0.0,clock-_start))
 _counts.fill(0); active_count=0
 # Grow only the buckets which need it. Resizing a MultiMesh discards its data.
 for f in fighters:
  if f is Dictionary and f.get('pos') is Vector3: _counts[_kit(f)]+=1
 for k in _active.size():
  var m := _active[k]
  if _counts[k]>m.instance_count:
   m.instance_count=maxi(_counts[k],maxi(8,m.instance_count*2))
   # Compatibility multiplies vertex paint by the instance color.
   for index in m.instance_count: m.set_instance_color(index,Color.WHITE)
  m.visible_instance_count=_counts[k]
  active_count+=_counts[k]
 _counts.fill(0)
 var inv := global_transform.affine_inverse()
 for i in fighters.size():
  var f = fighters[i]
  if not f is Dictionary or not f.get('pos') is Vector3: continue
  var k := _kit(f); var m := _active[k]; var slot := _counts[k]; _counts[k]+=1
  var seed_value := fposmod(float(f.slot)*2.031+.31,1.) if f.has('slot') else fposmod(float(hash(f.get('id',i))%8191)*.618034+.31,1.)
  var shape := Vector3(1,1,1) * (.94+seed_value*.11)
  if k==1: shape*=Vector3(.9,1.04,.92)
  elif k==2: shape*=Vector3(1.09,.98,1.04)
  elif k==3: shape*=Vector3(1.27,1.14,1.21)
  elif k==4: shape*=Vector3(1.1,1.11,1.06)
  var tr := Transform3D(Basis(Vector3.UP,float(f.get('yaw',0.))).scaled_local(shape),f.pos)
  m.set_instance_transform(slot,inv*tr)
  m.set_instance_custom_data(slot,Color(_state(str(f.get('action','idle')))*.1,clampf(float(f.get('phase',0.)),0.,1.),seed_value,clampf(float(f.get('hp_ratio',1.)),0.,1.)))

func _kit(f:Dictionary) -> int:
 var role:=str(f.get('role',''))
 # Simulation keeps its raider lanes/slots on death and reorder; shields must not hop owners.
 if role=='raider' and f.has('slot') and roundi(float(f.slot)/.19)%3==0: return 2
 return _kind(role)

func _kind(role: String) -> int:
 var s:=role.to_lower()
 if 'chief' in s or 'captain' in s or 'lord' in s or 'boss' in s or 'general' in s: return 4
 if s=='runner' or 'pike' in s or 'spear' in s or 'lance' in s or 'archer' in s: return 1
 if 'shield' in s or 'guard' in s or 'warden' in s or 'bulwark' in s: return 2
 if 'brute' in s or 'troll' in s or 'heavy' in s or 'crusher' in s: return 3
 return 0

func _state(s: String) -> int:
 match s.to_lower():
  'crumple': return 9
  'advance','march','move','walk','chase','approach','flank','moving','marching','walking','charging_slow': return 1
  'windup','wind_up','wind','aim','tell','prepare','raise','telegraph': return 2
  'impact','strike','swing','thrust','active','release','slam': return 3
  'recover','recovery','cooldown': return 4
  'hurt','hit','stagger','stunned','damage','recoil','damaged': return 5
  'guard','block','brace','defend': return 6
  'run','rush','charge','sprint': return 7
  'attack','attacking','breach': return 8
 return 0

func _build() -> void:
 var sh:=Shader.new(); sh.code=ARMY_SHADER
 _near_mat=ShaderMaterial.new();_near_mat.shader=sh
 _far_mat=ShaderMaterial.new();_far_mat.shader=sh;_far_mat.set_shader_parameter('distant',true)
 for k in 5:
  _active.append(_batch(_model(k,false),'Host_'+str(k),false))
 for k in 3:
  _reserve.append(_batch(_model(k,true),'Scenic_'+str(k),true))

func _batch(mesh: ArrayMesh,label: String,far_lod: bool) -> MultiMesh:
 var m:=MultiMesh.new();m.transform_format=MultiMesh.TRANSFORM_3D;m.use_colors=true;m.use_custom_data=true;m.mesh=mesh
 var n:=MultiMeshInstance3D.new();n.name=label;n.multimesh=m
 n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if far_lod else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 n.extra_cull_margin=32.0 if far_lod else 2.0
 add_child(n);return m

func _seat_reserve(land: Node3D) -> void:
 scenic_count=0
 if not is_instance_valid(land) or not land.has_method('height_at'):
  for m in _reserve: m.visible_instance_count=0
  return
 # Five files per company, seven separated companies, nine staggered ranks.
 # Narrow aisles and scattered command pennons stay legible at horizon scale.
 var seats:Array=[[],[],[]];var inv:=global_transform.affine_inverse()
 var heights:=Image.create_empty(33,35,false,Image.FORMAT_RF)
 for company in 7:
  for file in 5:
   var lane:=company*5+file
   var x:=(company-3)*8.45+(file-2)*1.26+sin(lane*7.31)*.30
   # 75 cm ground samples along each marching file; no terrain or actor work per frame.
   for sample in 33:
    var height:=float(land.call('height_at',x,-64.65+sample*.75))
    heights.set_pixel(sample,lane,Color(height,0,0,1))
   for row in 9:
    var index:=row*35+lane;var r:=fposmod(index*.7548777+.19,1.)
    var phase:=fposmod((row+.5+(r-.5)*.14+sin(company*1.9)*.27)/9.,1.)
    var size:=.85+r*.16;var k:=2 if file==2 and row in [1,6] else (1 if (company+row)%3!=0 else 0)
    var xf:=inv*Transform3D(Basis(Vector3.UP,PI).scaled_local(Vector3.ONE*size),Vector3(x,0,-64.65))
    seats[k].append([xf,Color(phase,(lane+.5)/35.,1./size,r)])
 _far_mat.set_shader_parameter('ground_strip',ImageTexture.create_from_image(heights))
 for k in _reserve.size():
  var m:=_reserve[k];var group:Array=seats[k];m.instance_count=group.size();m.visible_instance_count=group.size()
  for i in group.size():
   m.set_instance_color(i,Color.WHITE);m.set_instance_transform(i,group[i][0]);m.set_instance_custom_data(i,group[i][1])
  scenic_count+=group.size()

# Offline-at-first-draw geometry builder. For each facet, emit clockwise vertices
# with its own outward normal: crisp planes under any of the game's lighting rigs.
func _tri(a:Vector3,b:Vector3,c:Vector3,out:Vector3,col:Color,j:int,m:float) -> void:
 var n:=(b-a).cross(c-a)
 if n.length_squared()<0.0000000001:return
 if n.dot(out)<0: n=-n; _v.append_array(PackedVector3Array([a,b,c]))
 else: _v.append_array(PackedVector3Array([a,c,b]))
 n=n.normalized()
 for i in 3: _n.append(n);_c.append(col);_uv.append(Vector2(j,m))

func _ring(center:Vector3,r:Vector2,i:int,sides:int)->Vector3:
 var a:=TAU*(i+.5)/sides;return center+Vector3(r.x*sin(a),0,r.y*cos(a))

func _tube(a:Vector3,b:Vector3,ra:Vector2,rb:Vector2,col:Color,j:int=0,m:float=0.,s:int=6)->void:
 for i in s:
  var x:=_ring(a,ra,i,s);var y:=_ring(a,ra,i+1,s);var u:=_ring(b,rb,i,s);var v:=_ring(b,rb,i+1,s)
  var out:=(x+y+u+v)*.25-(a+b)*.5
  _tri(x,y,v,out,col,j,m);_tri(x,v,u,out,col,j,m)
  _tri(a,y,x,Vector3.DOWN,col,j,m);_tri(b,u,v,Vector3.UP,col,j,m)

func _rod(a:Vector3,b:Vector3,ra:float,rb:float,col:Color,j:int=0,m:float=0.,s:int=5)->void:
 var axis:=(b-a).normalized();var ref:=Vector3.UP if absf(axis.y)<.89 else Vector3.RIGHT
 var e:=axis.cross(ref).normalized();var f:=e.cross(axis);var prev:=e
 for i in s:
  var angle:=TAU*(i+1)/s;var next:=e*cos(angle)+f*sin(angle)
  var u:=a+prev*ra;var v:=a+next*ra;var w:=b+next*rb;var x:=b+prev*rb
  _tri(u,v,w,prev+next,col,j,m);_tri(u,w,x,prev+next,col,j,m)
  _tri(a,v,u,-axis,col,j,m);_tri(b,x,w,axis,col,j,m);prev=next

func _plate(poly:PackedVector2Array,z:float,depth:float,col:Color,j:int=0,m:float=0.)->void:
 var indices:=Geometry2D.triangulate_polygon(poly)
 for i in range(0,indices.size(),3):
  var a:=poly[indices[i]];var b:=poly[indices[i+1]];var c:=poly[indices[i+2]]
  _tri(Vector3(a.x,a.y,z),Vector3(b.x,b.y,z),Vector3(c.x,c.y,z),Vector3.FORWARD,col,j,m)
  _tri(Vector3(a.x,a.y,z+depth),Vector3(b.x,b.y,z+depth),Vector3(c.x,c.y,z+depth),Vector3.BACK,col,j,m)
 var cw:=Geometry2D.is_polygon_clockwise(poly)
 for i in poly.size():
  var a:=poly[i];var b:=poly[(i+1)%poly.size()];var out:=Vector3(b.y-a.y,a.x-b.x,0)*(-1. if cw else 1.)
  var x:=Vector3(a.x,a.y,z);var y:=Vector3(b.x,b.y,z);var d:=Vector3.BACK*depth
  _tri(x,y,y+d,out,col,j,m);_tri(x,y+d,x+d,out,col,j,m)

func _model(k:int,scenic:bool)->ArrayMesh:
 _v.clear();_n.clear();_uv.clear();_c.clear()
 if scenic: _distant(k)
 else: _fighter(k)
 var arrays:=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=_v;arrays[Mesh.ARRAY_NORMAL]=_n;arrays[Mesh.ARRAY_COLOR]=_c;arrays[Mesh.ARRAY_TEX_UV]=_uv
 var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);mesh.surface_set_material(0,_far_mat if scenic else _near_mat);return mesh

func _fighter(k:int)->void:
 var skin:Color=SKINS[k];var dark:=skin.darkened(.31);var accent:=BRASS if k==4 else RUST
 var chest:=Color('#454443') if k==3 else IRON
 # Forward-set jaw, long forearms and massive yoke contrast the short shins.
 _tube(Vector3(0,.78,.07),Vector3(0,1.1,.06),Vector2(.38,.28),Vector2(.32,.22),HIDE)
 _tube(Vector3(0,1.01,.07),Vector3(0,1.55,.02),Vector2(.31,.24),Vector2(.61,.34),chest,0,.67,8)
 _tube(Vector3(0,1.55,.02),Vector3(0,1.77,.09),Vector2(.61,.34),Vector2(.32,.27),chest.lightened(.06),0,.66,8)
 _tube(Vector3(0,1.0,.05),Vector3(0,1.12,.05),Vector2(.375,.29),Vector2(.38,.29),BOOT,0,0.,8)
 _plate(PackedVector2Array([Vector2(-.17,1.03),Vector2(.17,1.03),Vector2(.13,.68),Vector2(.035,.74),Vector2(-.12,.59)]),-.235,.045,BLOOD)
 _plate(PackedVector2Array([Vector2(-.34,1.64),Vector2(-.19,1.67),Vector2(.31,1.18),Vector2(.21,1.14)]),-.27,.06,accent,0,.45)
 for side in [-1.,1.]:
  var x:float=side*.23;var leg:=4 if side>0 else 5;var shin:=leg+2
  _rod(Vector3(x,.88,.05),Vector3(x*1.16,.47,-.065),.211,.158,HIDE,leg)
  _rod(Vector3(x*1.16,.49,-.065),Vector3(x*1.23,.18,.075),.164,.125,BOOT,shin)
  _tube(Vector3(x*1.23,.02,-.055),Vector3(x*1.23,.20,.012),Vector2(.177,.272),Vector2(.141,.172),BOOT,shin,0.,6)
  _rod(Vector3(x*1.18,.35,-.015),Vector3(x*1.16,.48,-.07),.164,.17,IRON,shin,.7)
  var j:=1 if side>0 else 2
  _rod(Vector3(side*.47,1.61,.025),Vector3(side*.69,1.30,.06),.235,.15,skin,j,0.,7)
  _rod(Vector3(side*.69,1.30,.06),Vector3(side*.69,1.08,-.28),.17,.13,dark,j,0.,6)
  _rod(Vector3(side*.69,1.2,-.1),Vector3(side*.69,1.12,-.22),.179,.146,IRON,j,.7)
  _tube(Vector3(side*.69,.987,-.27),Vector3(side*.69,1.145,-.28),Vector2(.133,.13),Vector2(.145,.125),skin,j)
  if side<0 or k in [2,3,4]:
   _tube(Vector3(side*.53,1.52,.02),Vector3(side*.52,1.72,.04),Vector2(.283,.31),Vector2(.195,.23),IRON,j,.85)
   _tube(Vector3(side*.53,1.51,.02),Vector3(side*.53,1.57,.02),Vector2(.289,.314),Vector2(.277,.307),accent,j,.65)
   if k in [0,3,4]: _rod(Vector3(side*.63,1.7,.05),Vector3(side*.78,1.96,.11),.075,0,IVORY,j)
 # Mandible, jutting muzzle, brow shadow, paired tusks and tapered pointed ears.
 _tube(Vector3(0,1.72,-.16),Vector3(0,2.02,-.18),Vector2(.236,.218),Vector2(.274,.25),skin,0,0.,8)
 _tube(Vector3(0,1.724,-.307),Vector3(0,1.84,-.326),Vector2(.20,.15),Vector2(.221,.144),dark,0,0.,8)
 _rod(Vector3(-.145,1.833,-.449),Vector3(.145,1.833,-.449),.018,.018,BOOT)
 _tube(Vector3(0,1.874,-.433),Vector3(0,1.99,-.377),Vector2(.095,.065),Vector2(.066,.055),skin)
 for side in [-1.,1.]:
  _rod(Vector3(.196*side,1.944,-.16),Vector3(.398*side,2.043,-.07),.087,0,skin)
  _rod(Vector3(.149*side,1.797,-.437),Vector3(.17*side,1.887,-.47),.05,.029,IVORY)
  _rod(Vector3(.17*side,1.887,-.47),Vector3(.147*side,1.937,-.478),.03,0,IVORY)
  _rod(Vector3(.063*side,1.96,-.402),Vector3(.175*side,1.988,-.365),.029,.022,Color('#f5aa46'))
  _rod(Vector3(.055*side,1.982,-.411),Vector3(.19*side,2.019,-.35),.039,.043,IRON,0,.65)
 _tube(Vector3(0,1.995,-.155),Vector3(0,2.105,-.135),Vector2(.291,.287),Vector2(.26,.225),IRON,0,.7,8)
 _tube(Vector3(0,2.104,-.135),Vector3(0,2.185,-.105),Vector2(.26,.225),Vector2(.116,.106),accent if k==4 else IRON,0,.65,8)
 if k in [3,4]:
  for side in [-1.,1.]:
   _rod(Vector3(side*.191,2.09,-.098),Vector3(side*.365,2.17,-.03),.080,.06,IVORY)
   _rod(Vector3(side*.365,2.17,-.03),Vector3(side*.414,2.35,.04),.06,0,IVORY)
 elif k==1: _rod(Vector3(0,2.17,-.09),Vector3(0,2.36,.04),.076,0,EDGE,0,.75)
 if k in [2,4]: _shield(k)
 _weapon(k)

func _weapon(k:int)->void:
 var hand:=Vector3(.69,1.07,-.28);var blade:=Vector3(.79,1.90,-.35)
 if k==1:
  var tip:=Vector3(.83,2.94,-.61);_rod(hand-(tip-hand)*.45,tip,.038,.034,WOOD,3)
  _rod(tip-Vector3.UP*.12,tip+Vector3.UP*.055,.062,.055,BRASS,3,.65)
  _rod(tip,tip+Vector3(.045,.51,-.09),.113,0.,EDGE,3,.9,4)
  _plate(PackedVector2Array([Vector2(.83,2.83),Vector2(1.21,2.65),Vector2(1.06,2.65),Vector2(1.12,2.49),Vector2(.83,2.65)]),-.57,.017,BLOOD,3)
  return
 _rod(hand-(blade-hand)*.34,blade,.047,.051,WOOD,3)
 var extra:=.19 if k==3 else 0.
 var profile:=PackedVector2Array([Vector2(.72,1.83),Vector2(.72,1.98),Vector2(.91,1.97),Vector2(1.105+extra,2.13),Vector2(1.18+extra,1.94),Vector2(1.13+extra,1.72),Vector2(.995,1.52),Vector2(.986,1.72),Vector2(.887,1.82)])
 _plate(profile,-.395,.095,IRON,3,.85)
 _plate(PackedVector2Array([profile[3],profile[4],profile[5],profile[6],Vector2(1.055+extra,1.79),Vector2(1.084+extra,1.94)]),-.405,.112,EDGE,3,.83)
 if k in [3,4]: _rod(blade,blade+Vector3(-.25,.09,.015),.084,0.,EDGE,3,.8)

func _shield(k:int)->void:
 var top:=1.71 if k==2 else 1.48;var bottom:=.44 if k==2 else .66
 var poly:=PackedVector2Array([Vector2(-.98,top-.16),Vector2(-.79,top),Vector2(-.51,top-.065),Vector2(-.36,top-.25),Vector2(-.43,bottom+.24),Vector2(-.64,bottom),Vector2(-.91,bottom+.22)])
 _plate(poly,-.446,.118,RUST,2,.61)
 var inner:=PackedVector2Array();var pivot:=Vector2(-.68,(top+bottom)*.5)
 for pt in poly: inner.append(pivot+(pt-pivot)*.86)
 _plate(inner,-.457,.03,IRON,2,.69)
 var y:=(top+bottom)*.5
 _plate(PackedVector2Array([Vector2(-.85,y+.18),Vector2(-.68,y+.06),Vector2(-.49,y+.18),Vector2(-.65,y-.1),Vector2(-.69,y-.22)]),-.467,.017,BRASS,2,.47)

func _distant(k:int)->void:
 # At forty metres a readable helmet, wedges of shoulders and a spear line
 # buy more silhouette than individual tusks. No shadows or per-frame CPU loops.
 var soot:=Color('#494549');var steel:=Color('#626568');var leaf:=Color('#888774')
 for side in [-1.,1.]:
  _rod(Vector3(side*.18,.91,0),Vector3(side*.24,.017,-.02),.176,.11,soot,4 if side>0 else 5,0.,3)
 _tube(Vector3(0,.73,.06),Vector3(0,1.54,.025),Vector2(.29,.21),Vector2(.52,.27),steel,0,0.,5)
 _tube(Vector3(0,1.54,.025),Vector3(0,1.74,.06),Vector2(.52,.27),Vector2(.25,.19),soot,0,0.,5)
 _tube(Vector3(0,1.62,-.12),Vector3(0,1.95,-.15),Vector2(.188,.15),Vector2(.23,.21),leaf,0,0.,5)
 _tube(Vector3(0,1.92,-.13),Vector3(0,2.12,-.1),Vector2(.26,.22),Vector2(.092,.085),steel,0,0.,5)
 _rod(Vector3(-.39,1.52,-.04),Vector3(-.45,.81,-.12),.20,.09,soot,0,0.,4)
 _rod(Vector3(.42,1.52,0),Vector3(.56,1.09,-.22),.18,.09,soot,0,0.,4)
 var high:=2.2 if k==0 else (3.01 if k==1 else 3.9)
 _rod(Vector3(.51,.46,-.12),Vector3(.67,high,-.38),.036,.036,soot,0,0.,3)
 _rod(Vector3(.67,high,-.38),Vector3(.70,high+.31,-.40),.105,0.,leaf,0,0.,4)
 if k==0:
  _plate(PackedVector2Array([Vector2(.6,2.22),Vector2(1.,2.33),Vector2(.95,1.9),Vector2(.82,2.02),Vector2(.64,2.06)]),-.4,.06,leaf)
 elif k==2:
  _plate(PackedVector2Array([Vector2(.67,3.86),Vector2(1.76,3.61),Vector2(1.46,3.46),Vector2(1.57,3.23),Vector2(1.13,3.36),Vector2(.67,3.25)]),-.38,.028,Color('#864746'))
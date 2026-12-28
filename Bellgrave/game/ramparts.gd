extends Node3D

# Static room-local batches. The city is painted on the inner face of the
# lancets, never projected into another room or across a passage.
const NAMES = ["Veil of Rain", "Choir of Brass", "Widows' Gallery", "Sidereal Court", "Vigil of Ash", "The Broken Seat"]
const SILK = [Color('245978'), Color('876335'), Color('673566'), Color('21685e'), Color('773930'), Color('831933')]
const HAZE = [Color('84b9d9'), Color('d69973'), Color('b691d6'), Color('6fc2bc'), Color('d17d60'), Color('ec6976')]
const GOLD = Color('d6a663')
const BRONZE = Color('805739')
const ROCK = Color('434251')
const IRON = Color('1b1924')
const BONE = Color('aea399')
const UP = Vector3.UP
var _s: SurfaceTool
var _frame := Transform3D.IDENTITY
var _rng := RandomNumberGenerator.new()
var _district: int
var _batches: Array[MeshInstance3D] = []

const PAINT = """
shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 p;
varying vec3 n;
float hash(vec2 v){return fract(52.982*fract(dot(v,vec2(.06711056,.00583715))));}
float noise2(vec2 v){
 vec2 i=floor(v), f=fract(v); f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
uniform vec2 extent;
uniform vec2 shrine;
uniform bool court;
float band(float x,float w){float aa=max(.002,fwidth(x)*.55);return 1.-smoothstep(w-aa,w+aa,abs(x));}
// A weathered opus sectile pavement. Keep the tesserae in room coordinates.
vec3 pavement(vec2 v,float wear){
 float r=length(v), t=atan(v.y,v.x), u=r/(min(extent.x,extent.y)*.56);
 vec2 a=abs(v), margin=extent-a;
 float edge=min(margin.x,margin.y);
 vec2 tile=v/vec2(1.17,.87);
 tile.x+=.5*mod(floor(tile.y),2.);
 vec2 seam=abs(fract(tile)-.5);
 float joint=.5-max(seam.x,seam.y);
 vec3 rock=mix(vec3(.041,.044,.055),vec3(.123,.119,.108),hash(floor(tile)));
 rock*=.32+.68*smoothstep(.0,.022,joint)+.23*band(joint-.028,.006);
 float grain=noise2(v*7.+noise2(v*2.)*3.);
 float cleft=band(noise2(v*.89+grain*.14+wear*.24)-.51,.009)*smoothstep(.4,.62,noise2(v*.57));
 float petal=abs(cos(t*8.));
 float iris=length(vec2(u-.47,petal*.29));
 float vine=sin(t*32.)*.055;
 float border=min(abs(u-.84+vine),abs(u-.84-vine));
 float ring=min(min(abs(u-.97),abs(u-.71)),min(abs(u-.23),abs(u-.18)));
 float line=max(band(iris-.204,.006),max(band(border,.005),band(ring,.006)));
 float sun=abs(u-.38-.26*pow(abs(sin(t*8.)),5.));
 line=max(line,max(band(sun,.004),band(abs(edge-1.7)-.22,.034)));
 vec2 tess=v*9.+.11*vec2(grain,wear);
 vec2 g=abs(fract(tess)-.5);
 float grout=smoothstep(.0,.12,.5-max(g.x,g.y));
 float chip=hash(floor(tess));
 if(u<.98 || abs(edge-1.7)<.23){
  vec3 enamel=mix(vec3(.022,.045,.052),vec3(.125,.044,.022),step(.204,iris));
  if(u>.71) enamel=mix(vec3(.022,.03,.036),vec3(.19,.148,.095),step(abs(u-.84),abs(vine)));
  if(u<.21 || abs(edge-1.7)<.23) enamel=mix(vec3(.035,.028,.024),vec3(.2,.148,.08),step(.0,cos(v.x*9.)*cos(v.y*9.)));
  rock=mix(rock,enamel*(.48+chip*.94)*(.43+.57*grout),smoothstep(.22,.47,wear+chip*.16));
 }
 rock=mix(rock,vec3(.42,.252,.088)*(.35+.8*chip),line*smoothstep(.21,.46,wear));
 vec2 q=margin.x<margin.y?v.yx:v;
 float beam=.5+.5*cos(q.x*1.13+edge*.55+grain*.28);
 float pool=exp(-abs(edge-4.)*.26)*beam*beam;
 vec3 light=vec3(.55,.66,.85)+vec3(.85,1.92,3.1)*pool;
 light+=vec3(2.7,1.34,.32)*exp(-.49*length(v-shrine));
 light+=vec3(2.8,1.15,.34)*exp(-1.5*abs(edge-.93))*pow(1.-beam,4.);
 return rock*light*(.21+wear*.96+grain*.43)*(1.-.86*cleft)*smoothstep(.1,1.36,edge);
}
void vertex(){p=VERTEX;n=NORMAL;}
void fragment(){
 vec3 tint=pow(COLOR.rgb,vec3(1.88));
 if(court && UV.y>1.){
  vec2 q=UV-vec2(0.,2.);
  vec2 glass=vec2(q.x+q.y*.76,q.x-q.y*.76)*1.64;
  float seed=hash(floor(glass));
  vec2 lead=abs(fract(glass)-.5);
  vec3 pane=mix(vec3(.012,.036,.121),vec3(.066,.32,.48),seed);
  if(seed>.93) pane=vec3(.57,.266,.056);
  float cloud=noise2(q*2.)*.68+noise2(q*12.)*.27+noise2(q*41.)*.15;
  ALBEDO=pane*(.29+cloud)*smoothstep(.65,4.,p.y)*(.05+.95*smoothstep(0.,.059,.5-max(lead.x,lead.y)));
 }else if(court && UV.x<-.5){
  vec2 q=vec2(p.x+p.z,p.y);
  ALBEDO=tint*(.4+.76*noise2(q*9.)+.37*noise2(q*51.))*(UV.x< -1.5?3.5:1.);
 }else if(court && p.y<.001 && n.y>.9){
  ALBEDO=pavement(p.xz,.67*noise2(p.xz*.73)+.33*noise2(p.xz*3.));
 }else if(UV.y>1.0){
  vec2 q=UV-vec2(0.,2.);
  float mist=noise2(q*vec2(1.3,6.))*.29+noise2(q*vec2(4.,19.))*.12;
  vec3 sky=tint*(.08+mist+.72*exp(-abs(q.y-3.1)*.63));
  for(int layer=0;layer<3;layer++){
   float l=float(layer), x=q.x*(2.3-.74*l)+l*43.;
   float id=floor(x), seed=hash(vec2(id,l));
   float w=abs(fract(x)-.5), y=q.y-1.-seed*(3.3+.53*l)+l*.44;
   float width=.18+.23*hash(vec2(l,id));
   float crown=seed>.52 ? (1.-w/width)*2.2 : .4*hash(vec2(id,floor(x*8.)));
   if(w<width && y<crown){
    sky=tint*(.22-.098*l+.035*mist+.03*step(.28,fract(x)));
    if(y<-.16 && w<.22 && abs(fract(x*6.)-.5)<.105 && fract(y*3.)<.43 && hash(floor(vec2(x*6.,y*3.)))>.81) sky+=vec3(.62,.22,.055);
   }
  }
  ALBEDO=sky+tint*.05*mist;
 }else{
  vec2 a=abs(n.y)>.7?p.xz:vec2(p.x+p.z,p.y);
  float stain=noise2(a*.85)*.34+noise2(a*5.)*.15+noise2(a*43.)*.1;
  float light=.48+.23*n.y+.13*n.x+.09*n.z+stain;
  if(p.y<.001 || p.y>10.999 || UV.x==1.){
   vec2 grid=a/(p.y<.001?vec2(1.65,1.25):vec2(1.23,.57));
   grid.x+=mod(floor(grid.y),2.)*.5;
   vec2 seam=abs(fract(grid)-.5);
   light*=mix(.39,.73+hash(floor(grid))*.37,smoothstep(.003,.032,max(0.,.5-max(seam.x,seam.y))));
  }
  vec3 wash=vec3(1.);
  if(court){
   float wick=exp(-.73*abs(p.y-1.58));
   float near_seat=exp(-.38*length(p.xz-shrine));
   wash=vec3(.36,.47,.64)*(.37+stain*1.76)+vec3(1.82,.76,.19)*(wick+near_seat*.67);
   wash*=.32+.53*smoothstep(.0,.85,p.y);
   wash*=.36+.8*noise2(a*2.3)+.24*noise2(a*26.);
   if(tint.r>tint.g*2.5)wash*=vec3(.35,.48,.29);
  }
  ALBEDO=tint*light*wash;
 }
}
"""

func make(rooms:Array, heights:Array, links:Array) -> void:
	for old in _batches:
		if is_instance_valid(old): old.free()
	_batches.clear()
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = PAINT
	for i in range(18,24):
		_district = i-18
		_rng.seed = 4371+i
		var rect: Rect2 = rooms[i]
		var center := rect.get_center()
		var doors := {}
		for edge: Vector2i in links:
			if edge.x != i and edge.y != i: continue
			var neighbor: Rect2 = rooms[edge.y if edge.x == i else edge.x]
			var delta := neighbor.get_center()-center
			if absf(delta.x)>absf(delta.y): doors[1 if delta.x>0 else 3]=true
			else: doors[2 if delta.y>0 else 0]=true
		_s = SurfaceTool.new()
		_s.begin(Mesh.PRIMITIVE_TRIANGLES)
		_frame = Transform3D.IDENTITY
		_paving(rect.size*.5)
		var focus := 0
		while focus<4 and doors.has(focus): focus+=1
		for side in 4:
			var half := rect.size.x*.5 if side%2==0 else rect.size.y*.5
			var depth := rect.size.y*.5 if side%2==0 else rect.size.x*.5
			var basis_side := Basis(UP,-side*PI*.5).orthonormalized()
			_frame = Transform3D(basis_side,basis_side*Vector3(0,0,-depth))
			if doors.has(side):
				_span(-half,-4)
				_span(4,half)
			else: _span(-half,half)
			if side==focus: _relic(0)
			elif focus==4 and side==0: _relic((half+4)*.5)
		var batch := MeshInstance3D.new()
		batch.name = NAMES[_district]
		batch.position = Vector3(center.x,heights[i],center.y)
		batch.mesh = _s.commit()
		if _district==5:
			var paint := mat.duplicate() as ShaderMaterial
			paint.set_shader_parameter("court",true)
			paint.set_shader_parameter("extent",rect.size*.5)
			paint.set_shader_parameter("shrine",_seat)
			batch.material_override = paint
		else: batch.material_override = mat
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch)
		_batches.append(batch)
	_s = null

func _face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,mode:=0.0) -> void:
	_s.set_color(col)
	_s.set_normal(_frame.basis*((b-a).cross(c-a)).normalized())
	_s.set_uv(Vector2(mode,0))
	for v:Vector3 in ([a,b,c] if d==c or d==a else [a,b,c,a,c,d]):
		if mode>1: _s.set_uv(Vector2(v.x+mode,v.y+2))
		_s.add_vertex(_frame*v)

func _block(x:float,y:float,z:float,w:float,h:float,d:float,col:Color) -> void:
	var a := Vector3(x-w*.5,y-h*.5,z+d*.5)
	var b := a+Vector3.RIGHT*w
	var t := UP*h
	var k := Vector3.FORWARD*d
	_face(a,b,b+t,a+t,col)
	_face(b,b+k,b+k+t,b+t,col.darkened(.15))
	_face(a+k,a,a+t,a+k+t,col.darkened(.28))
	_face(a+t,b+t,b+t+k,a+t+k,col.lightened(.085))
	_face(a+k,b+k,b,a,col.darkened(.35))
	_face(b+k,a+k,a+k+t,b+k+t,col)

func _stroke(a:Vector3,b:Vector3,width:float,col:Color,normal:=Vector3.BACK) -> void:
	var t := normal.cross(b-a).normalized()*width*.5
	_face(a-t,b-t,b+t,a+t,col)

func _wheel(o:Vector3,r:float,count:int,col:Color,vertical:=true,star:=false) -> void:
	var y := UP if vertical else Vector3.FORWARD
	var prev := o+Vector3.RIGHT*r
	for i in range(1,count+1):
		var a := TAU*i/count
		var next := o+(Vector3.RIGHT*cos(a)+y*sin(a))*r*(.48 if star and i%2 else 1.)
		_stroke(prev,next,.045+r*.014,col,Vector3.BACK if vertical else UP)
		prev=next

func _paving(h:Vector2) -> void:
	var a := Vector3(-h.x,0,h.y)
	var b := Vector3(h.x,0,h.y)
	var d := Vector3.FORWARD*h.y*2
	_face(a,b,b+d,a+d,ROCK.lerp(SILK[_district],.19))
	_face(a+UP*11,a+d+UP*11,b+d+UP*11,b+UP*11,Color('282536'))
	var r := minf(h.x,h.y)*.52
	if _district==5: return
	for height in [.008,10.97]:
		var o := UP*float(height)
		_wheel(o,r,64,BRONZE,false)
		_wheel(o,r*.935,64,GOLD,false)
		_wheel(o,r*.88,2*[8,12,5,16,6,9][_district],SILK[_district].lightened(.21),false,true)
		_wheel(o,r*.35,32,BRONZE,false)
		for sx in [-1,1]:
			for sz in [-1,1]:
				var corner := Vector3((h.x-1)*sx,height,(h.y-1)*sz)
				_stroke(corner,Vector3(-corner.x,height,corner.z),.09,BRONZE,UP)
				_stroke(corner,Vector3(corner.x,height,-corner.z),.09,BRONZE,UP)
				_stroke(corner,o+(corner-o).normalized()*r,.11,BRONZE,UP)

func _span(lo:float,hi:float) -> void:
	var length := hi-lo
	_face(Vector3(lo,0,0),Vector3(hi,0,0),Vector3(hi,11,0),Vector3(lo,11,0),ROCK,1)
	for y in [.24,1.08,9.93,10.67]:
		_block((hi+lo)*.5,y,.14,length,.24,.28,IRON)
		_block((hi+lo)*.5,y+.09,.29,length,.045,.045,BRONZE)
	var count := maxi(1,roundi(length/5.6))
	var pitch := length/count
	var offset := _rng.randf_range(10,200)
	for i in count:
		var x := lo+pitch*(i+.5)
		_lancet(x,pitch*.36,offset)
	for i in count+1:
		var x := clampf(lo+i*pitch,lo+.48,hi-.48)
		_block(x,5.5,.24,.65,11,.48,IRON)
		for j in [-1,0,1]:
			_block(x+j*.18,5.4,.48,.15,9.6,.26 if j else .38,ROCK.lightened(.11))
		for y in [.43,.82,7.05,9.4,10.21]:
			_block(x,y,.4,.88,.25,.8,BRONZE if y==7.05 else ROCK)
			_block(x,y+.13,.41,.91,.055,.82,GOLD)
		if _district==5:
			_drape(x,9.46,.95,.82,_rng.randf_range(3.7,6.3))
			_block(x,1.24,.71,.81,.1,.7,BRONZE)
			_vigil(x,1.3,.94,5)
		elif _district in [2,4]:
			for k in 6:
				var drop := _rng.randf_range(2.8,4.6)
				_block(x+(k-2.5)*.146,9.2-drop*.5,.88,.147,drop,.05,SILK[_district].darkened(.09*(k%2)))
			_wheel(Vector3(x,8,.94),.38,8,GOLD,true,true)
		for j in 4:
			_block(x+_rng.randf_range(-.3,.3),.044,_rng.randf_range(.86,1.42),_rng.randf_range(.07,.23),.088,.14,ROCK.lightened(_rng.randf()*.25))

func _lancet(x:float,r:float,offset:float) -> void:
	var o := Vector3(x,6.45,.045)
	var v := Vector3.RIGHT*r
	_face(o-v-UP*5.22,o+v-UP*5.22,o+v,o-v,HAZE[_district],offset)
	for sign_x in [-1,1]:
		var edge := o+v*float(sign_x)
		_block(edge.x,3.84,.17,.22,5.24,.28,IRON)
		_block(edge.x,3.84,.32,.05,5.24,.04,GOLD)
		var last := edge
		for i in range(1,9):
			var t := i/8.0
			var pt := o+v*float(sign_x)*(1-t*t)+UP*(3.05*t)
			_face(last,pt,o,o,HAZE[_district],offset)
			_stroke(last+Vector3.BACK*.12,pt+Vector3.BACK*.12,.28,IRON)
			_stroke(last+Vector3.BACK*.15,pt+Vector3.BACK*.15,.056,GOLD)
			last=pt
		_stroke(o+Vector3.BACK*.1,edge-UP*1.14+Vector3.BACK*.1,.092,IRON)
	if _district==5:
		_chronicle(x,r,posmod(roundi(x/(r/.36)),3))
	else:
		_block(x,3.84,.13,.11,5.23,.13,IRON)
		_block(x,3.03,.19,r*2,.085,.11,IRON)
	_wheel(o+UP*.84+Vector3.BACK*.16,.77,20,IRON)
	_wheel(o+UP*.84+Vector3.BACK*.17,.7,12,GOLD,true,true)
	# Fractures spreading down from the keystone.
	var crack := Vector3(x+r*.72,7.8,.26)
	for j in 7:
		var next := crack+Vector3(_rng.randf_range(-.29,.22),-_rng.randf_range(.12,.51),0)
		next.x = clampf(next.x,x-r*.95,x+r*.95)
		_stroke(crack,next,.032,IRON)
		crack=next

var _seat:Vector2

func _relic(x:float) -> void:
	var foot := _frame*Vector3(x,0,1.7)
	_seat=Vector2(foot.x,foot.z)
	var o := Vector3(x,5,1.05)
	match _district:
		0: # A frozen waterfall of votive glass.
			for j in range(-6,7):
				var end := o+Vector3(j*.37,-2.6+abs(j)*.6,0)
				_stroke(end,Vector3(end.x,10.5,end.z),.035,GOLD)
				_wheel(end,.23,4,Color('aeecff'))
		1: # Broken organ rank.
			for j in range(-7,8):
				var h := 8.6-absf(j)*.65-_rng.randf_range(0,.6)
				_block(x+j*.33,1+h*.5,1.06,.31,h,.33,BRONZE)
				_block(x+j*.33,1+h*.5,1.24,.08,h,.04,GOLD)
				_block(x+j*.33,h+.7,1.28,.26,.34,.04,IRON)
		2: # Empty memorial triptych.
			for j in range(-1,2):
				var p := o+Vector3(j*1.57,-abs(j),0)
				_block(p.x,p.y,1.04,1.52,4.2,.18,GOLD)
				_block(p.x,p.y,1.16,1.32,4,.11,IRON)
				_wheel(p+Vector3.BACK*.22,.57,24,BONE)
				_stroke(p-UP*1.6+Vector3.BACK*.2,p+UP*1.6+Vector3.BACK*.2,.065,GOLD)
		3: # Armillary clock.
			for radius in [2.46,2.18,1.54,.7]: _wheel(o,radius,48,GOLD)
			_wheel(o,2.1,16,BRONZE,true,true)
			_stroke(o-Vector3(1.2,2,0),o+Vector3(1.2,2,0),.14,BONE)
		4: # Funeral swords.
			for j in [-1,1]:
				var dir := Vector3(j*.48,.87,0)
				var t := Vector3(dir.y,-dir.x,0)
				_stroke(o-dir*3.9,o+dir*2.2,.36,BONE)
				_stroke(o+dir*2.2-t,o+dir*2.2+t,.21,GOLD)
				_stroke(o+dir*2.2,o+dir*3.7,.24,BRONZE)
		5: # Split throne: jagged ribs, torn velvet, snapped right arm.
			var halo := o+UP*1.64-Vector3.BACK*.22
			for k in 64:
				var a := TAU*k/64
				var b := TAU*(k+1)/64
				var v := Vector3(cos(a),sin(a),0)
				var w := Vector3(cos(b),sin(b),0)
				_face(halo,halo+v*2.37,halo+w*2.37,halo,IRON if k%2 else Color('382b28'))
				_stroke(halo+v*1.15+Vector3.BACK*.02,halo+v*2.31+Vector3.BACK*.02,.026,BRONZE)
			_wheel(halo+Vector3.BACK*.03,2.38,64,GOLD)
			_wheel(halo+Vector3.BACK*.04,2.27,30,BRONZE,true,true)
			_wheel(halo+Vector3.BACK*.05,1.84,64,BRONZE)
			_block(x,.28,1.34,4.6,.56,2.52,IRON)
			_block(x,.61,1.34,3.98,.12,2.26,BRONZE)
			_block(x,1,1.48,3.12,.68,1.86,ROCK)
			_block(x,1.46,1.59,2.7,.24,1.6,Color('561e19'))
			_drape(x-.36,1.57,2.47,1.34,1.31)
			for side in [-1,1]:
				_vigil(x+side*1.94,.56,2.16,4)
				for k in 4:
					_wheel(Vector3(x+side*(.8+k*.19),.98,2.42),.115,4,BRONZE)
			for j in range(-4,5):
				var h:float = [6.1,4.6,5.2,6.2,2.6,3.3,4.3,3.9,2.1][j+4]
				var px := x+j*.364
				_block(px,1+h*.5,1.22,.35,h,.38,IRON if abs(j)>1 else Color('501e1c'))
				_block(px-.14,1+h*.5,1.43,.04,h,.055,BRONZE)
				_block(px,h+.94,1.24,.38,.13,.52,BRONZE)
				var tip := Vector3(px,1.85+h,1.42)
				for side in [-1,1]:
					var base := Vector3(px+side*.17,1+h,1.42)
					_face(base,Vector3(px,1+h,1.55),tip,tip,BRONZE if side<0 else IRON)
					_stroke(base,tip,.033,GOLD)
				for k in int(h-1):
					_wheel(Vector3(px,2+k,1.48),.137,4,BRONZE)
					_block(px,2.49+k,1.46,.025,.67,.05,BRONZE)
			for j in [-1,1]:
				_block(x+j*1.45,1.47,1.98,.52,1.52,.64,IRON)
				_block(x+j*1.45,2.25,1.8,.58,.2,1.48 if j<0 else .6,BRONZE)
				_wheel(Vector3(x+j*1.45,1.85,2.32),.204,12,GOLD)
				_wheel(Vector3(x+j*1.45,1.85,2.33),.18,10,BRONZE,true,true)

func _vigil(x:float,y:float,z:float,count:int) -> void:
	for k in count:
		var h := _rng.randf_range(.13,.57)
		var p := Vector3(x+(k-(count-1)*.5)*.13,y+h,z-_rng.randf_range(0,.18))
		_block(p.x,y+h*.5,p.z,.085,h,.085,BONE)
		var t := Vector3.RIGHT*.05
		_face(p-t,p-UP*.028,p+t,p+UP*.19,Color('ffb148'),-2.)

func _drape(x:float,y:float,z:float,w:float,h:float) -> void:
	var a := Vector3(x-w*.5,y,z)
	var b := a-UP*h
	for k in range(1,19):
		var u := k/18.
		var c := Vector3(x+w*(u-.5),y,z+.061*sin(u*23.))
		var d := c-UP*h*(.79+.22*sin(u*PI)-_rng.randf_range(0,.19))
		var velvet := Color('8a291d').darkened(.29+.24*cos(u*23.))
		_face(a,b,d,c,BRONZE if k in [2,17] else velvet)
		_stroke(b+UP*.12+Vector3.BACK*.012,d+UP*.12+Vector3.BACK*.012,.038,BRONZE)
		a=c
		b=d
	_wheel(Vector3(x,y-h*.32,z+.07),w*.24,12,BRONZE,true,true)

# Leaded triptych: the investiture, the burning keep, the last vigil.
# Each cut of glass sits just ahead of the last, inside the window reveal.
func _cut(o:Vector3,points:Array,col:Color) -> void:
	var vertices := PackedVector2Array()
	for k in range(0,points.size(),2): vertices.append(Vector2(points[k],points[k+1]))
	var indices := Geometry2D.triangulate_polygon(vertices)
	for i in range(0,indices.size(),3):
		var a := vertices[indices[i]]
		var b := vertices[indices[i+1]]
		var c := vertices[indices[i+2]]
		var end := o+Vector3(c.x,c.y,0)
		_face(o+Vector3(a.x,a.y,0),o+Vector3(b.x,b.y,0),end,end,col,-1.)
	for i in vertices.size():
		var a := vertices[i-1]
		var b := vertices[i]
		_stroke(o+Vector3(a.x,a.y,.003),o+Vector3(b.x,b.y,.003),.036,IRON)

func _chronicle(x:float,r:float,scene:int) -> void:
	var saved := _frame
	_frame = _frame*Transform3D(Basis.IDENTITY.scaled(Vector3(minf(r*.53,1.),1,1)),Vector3(x,1.34,.064))
	var o := Vector3.ZERO
	var layer := Vector3.BACK*.008
	var amber := Color('efb551')
	var ruby := Color('9c3224')
	var slate := Color('19304a')
	var ivory := Color('ffe2aa')
	for j in 24:
		var a := TAU*j/24
		var b := TAU*(j+1)/24
		var sun := o+UP*3.93
		var v := Vector3(cos(a),sin(a),0)
		var w := Vector3(cos(b),sin(b),0)
		_face(sun,sun+v*.81,sun+w*.81,sun,amber if j%2 else ruby,-1.)
		_stroke(sun+v*.83,sun+v*1.13,.046,GOLD)
	_wheel(o+UP*3.93+layer,.81,32,IRON)
	for j in [-1,0,1]:
		var tower := o+Vector3(j*.98,0,.017)
		var h := 2.77-absf(j)*.67 if scene==1 else 1.08
		if scene==1:
			_cut(tower+UP*h,[-.4,0,-.58,1.32,-.28,.82,.07,2.3,.19,1.04,.44,1.65,.38,0],ruby)
			_cut(tower+UP*h+layer,[-.27,0,-.21,.95,.03,.52,.24,1.21,.26,0],amber)
		_cut(tower+layer*2,[-.47,0,-.47,h,-.22,h,-.22,h-.23,.22,h-.23,.22,h,.47,h,.47,0],slate)
		for k in [-1,1]:
			_cut(tower+layer*3+Vector3(k*.2,h-.82,0),[-.055,0,0,.34,.055,0],amber)
	if scene!=1:
		o+=layer*5
		var mantle := ruby if scene==0 else Color('308578')
		_cut(o,[-1.13,.15,-.81,1.7,-.98,2.62,-.51,3.41,0,3.6,.53,3.38,.91,2.5,.66,1.9,1.18,.15],mantle)
		_cut(o+layer,[-.83,.23,-.33,2.61,.05,3.23,.41,2.24,.74,.23],slate)
		_cut(o+layer*2,[-.21,.24,0,2.88,.23,.24],amber)
		_cut(o+layer*3,[-.56,3.15,-.4,4.16,-.12,4.47,.22,4.38,.44,4.1,.54,3.06,0,2.74],slate)
		_cut(o+layer*4,[-.24,4.06,.16,4.16,.31,3.87,.23,3.61,0,3.39,-.19,3.62],ivory)
		_cut(o+layer*5,[-.17,3.87,.23,3.84,.06,3.78],IRON)
		if scene==0:
			_cut(o+layer*6,[-.37,4.01,-.54,4.48,-.19,4.27,0,4.66,.17,4.29,.52,4.5,.37,4.01],amber)
			_cut(o+layer*7,[.96,.56,1.03,4.12,1.17,4.59,1.21,.56],ivory)
		else:
			_cut(o+layer*6,[.62,2.1,.78,3.02,.95,2.76,1.12,3.65,1.3,2.26],amber)
			_cut(o+layer*7,[.48,2.39,1.39,2.39,1.1,2.04,.84,2.04],slate)
		_cut(o+layer*8,[-.73,2.88,-.91,2.45,-.45,2.19,.87,2.04,1.12,2.3,.81,2.46,-.21,2.48],mantle.lightened(.18))
	_frame=saved

extends "res://battlefields.gd"

# Inherit kind, solids(k), the metre-space patina, fire and primitive batching.
# +Z is the inward face of each landmark. Local footprint radius is four.
const SLATE = Color("343742")
const IVORY = Color("c7b798")
const BRASS = Color("bc8039")
const MAROON = Color("801a30")
const LIT = Color("ffbc52")
const BLUE = Color("255676")

func _ready():
	set_process(false)
	rng.seed=19731+kind
	var sites:=solids(kind)
	_ground(sites)
	for i in sites.size():
		var v:Vector3=sites[i]
		_place(Vector3(v.x,0,v.z),v.y/4.0)
		_round(Y*.11,3.93,.22,SLATE,"base")
		match kind:
			0:
				if i%3==0 or i%4==1: _press()
				else: _kiln(2 if v.z < -23 and v.x>0 else 5+i%4)
			1:
				if i%3==0 or i%4==2: _sanctuary(i)
				else: _belfry(9+i%4,1)
			2:
				if i%3==0: _standard(7,RED)
				else: _engine(0.31)
				for j in 7:
					_fallen(Vector3(cos(j*.9),0,sin(j*.9))*2.85,.23,j*.9)
	match kind:
		0: _quarry()
		1: _close()
		2: _coronation()
	# The base renderer uses unweathered stone for its flooded prison only.
	var chapter:int=kind
	kind=0
	_flush(self)
	kind=chapter

func _ground(sites:Array):
	var noise:=FastNoiseLite.new()
	noise.frequency=.065
	noise.fractal_octaves=5
	var image:=noise.get_seamless_image(512,512)
	image.generate_mipmaps()
	grain=ImageTexture.create_from_image(image)
	var m:=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""shader_type spatial;
	uniform int chapter;
	uniform vec3 sites[12];
	uniform sampler2D tex: repeat_enable,filter_linear_mipmap_anisotropic;
	varying vec2 p;
	void vertex(){p=VERTEX.xz;}
	float n(vec2 q){return texture(tex,q).r;}
	float line(float d,float w){return 1.-smoothstep(w,w+max(.012,fwidth(d)),abs(d));}
	void fragment(){
	 float a=n(.016*p), b=n(.089*p), f=n(.61*p), g=n(2.4*p);
	 float r=length(p), t=atan(p.y,p.x), road=min(abs(p.x),abs(p.y));
	 float muck=.52*a+.32*b+.16*f;
	 vec2 q=(p+.034*(f-.5)+.08*(b-.5))*vec2(.71,1.23);
	 q.x+=.5*mod(floor(q.y),2.);
	 vec2 e=abs(fract(q)-.5);
	 float seam=smoothstep(.447,.49,max(e.x,e.y));
	 float wet=1.-smoothstep(.32,.385,muck);
	 vec3 c=mix(vec3(.104,.139,.17),vec3(.265,.219,.183),float(chapter));
	 c*=.46+.92*n(floor(q)*.117);
	 float inlay=0.;
	 if(chapter==2){
	  float rut=line(abs(road+.25*sin(r*.52)+.15*b)-1.12,.108);
	  c=mix(vec3(.065,.029,.022),vec3(.32,.23,.067),smoothstep(.37,.64,muck-.11*rut));
	  c=mix(c,vec3(.085,.005,.007),smoothstep(.62,.73,b*.6+a*.4));
	  wet=max(wet,rut*.65); seam=rut*.68;
	 }else{
	  float rays=abs(sin(t*(chapter==0?12.:8.)));
	  inlay=max(line(r-6.8,.06),line(r-7.3,.03));
	  inlay=max(inlay,line(r-3.-2.8*(1.-rays)*(1.-rays),.048));
	  inlay=max(inlay,line(r-6.0,.23)*line(rays-.5,.12));
	  inlay=max(inlay,line(road-2.15,.037)*step(7.3,r));
	  c=mix(c,vec3(.66,.36,.105),inlay*smoothstep(.22,.48,b));
	  if(chapter==0)c=mix(c,vec3(.65,.78,.9),smoothstep(.54,.64,muck-.11*line(road,2.)));
	 }
	 float shade=1.;
	 for(int i=0;i<12;i++)shade=min(shade,smoothstep(.66,1.39,distance(p,sites[i].xz)/sites[i].y));
	 c*=mix(.26,1.,shade)*(.25+.76*b+.49*f+.28*g)*(1.-.68*seam)*(1.-.43*wet);
	 ALBEDO=c*(1.-.49*line(r-43.,.34)); METALLIC=.62*inlay;
	 ROUGHNESS=mix(.88,.23,max(wet,inlay));
	 NORMAL_MAP=vec3(.5+vec2(f-.5,g-.5)*.38*(1.-wet)+.13*seam*sign(fract(q)-.5),1.);
	}"""
	m.set_shader_parameter("chapter",kind)
	m.set_shader_parameter("tex",grain)
	m.set_shader_parameter("sites",PackedVector3Array(sites))
	var plane:=PlaneMesh.new()
	plane.size=Vector2(300,300)
	plane.material=m
	var ground:=MeshInstance3D.new()
	ground.mesh=plane
	ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)

func _wheel(p:Vector3,r:float,metal:Color,teeth:bool=false):
	_round(p,r*.22,r*.43,metal,"drum",Basis(X,PI/2))
	for i in 24:
		var a:=i*TAU/24
		var d:=X.rotated(Z,a)
		_box(p+d*r,Vector3(.115,.275,.2)*r,metal,Basis(Z,a))
		if i%3==0: _beam(p,p+d*r,.08*r,metal)
		if teeth: _box(p+d*r*1.106,Vector3(.15,.115,.155)*r,BRASS,Basis(Z,a))

func _press():
	_round(Y*.53,3.52,.69,ROCK)
	_round(Y*.9,3.55,.12,BRASS)
	for s in [-1,1]:
		var p:Vector3=X*2.13*s
		_round(p+Y*2.88,.39,4.1,IRON)
		for h in [1.1,1.46,4.26,4.68]: _round(p+Y*h,.52,.17,BRASS)
		_beam(p+Y*3,p+Y+Z*2,.21,WOOD)
	_box(Y*4.65,Vector3(5.55,.65,1.47),WOOD)
	_round(Y*3.86,.37,3.67,IRON)
	for j in 13: _round(Y*(2.89+j*.22),.46,.1,BRASS,"drum",Basis(Z,.13))
	for h in [1.24,2.35]:
		_round(Y*h,1.32,.59,IRON)
		_round(Y*h,1.35,.14,GOLD)
	_round(Y*1.63,.81,.12,LIT,"lamp")
	_wheel(Vector3(0,5.1,1.03),1.57,BRASS,true)
	for j in 39:
		var p:=Vector3(rng.randf_range(-1.65,1.65),.97,rng.randf_range(1.53,2.69))
		_round(p,.14,rng.randf_range(.05,.55),GOLD)
	_burn(Vector3(-1.65,1,-1.36),.56)

func _kiln(h:float):
	_round(Y*1.83,3.66,3.65,ROCK,"base")
	_round(Y*(3+h*.5),1.6,h,SLATE,"base")
	for i in 10:
		var a:=i*TAU/10
		var d:=Z.rotated(Y,a)
		_box(d*3.05+Y*1.24,Vector3(1.13,2.25,.22),IRON,Basis(Y,a))
		for j in [-1,0,1]: _round(d*3.19+Y*1.14+X.rotated(Y,a)*j*.29,.091,1.66,LIT,"lamp")
		_beam(d*3.6,d*1.9+Y*4,.39,SLATE)
	for y in [3.6,4.1,h+2.51,h+3]: _round(Y*y,1.83,.28,BRASS)
	_burn(Y*(h+3),.91)

func _quarry():
	for i in 68:
		var angle:=i*TAU/68
		var d:=Z.rotated(Y,angle)
		var h:=rng.randf_range(29,72) if absf(angle-2.93)>.27 else 12.0
		_place(d*rng.randf_range(94,119))
		var tilt:=Basis(Z,rng.randf_range(-.31,.31))
		# Fractured granite faces and windward ice shelves.
		for ridge in 13:
			var x:=rng.randf_range(-12,12)
			var rise:=h*rng.randf_range(.58,1.0)*(1.0-absf(x)*.019)
			var foot:=Vector3(x,-4,rng.randf_range(-6,9))
			var slant:=tilt*Basis(Z,rng.randf_range(-.18,.18))
			var radius:=rng.randf_range(6,14)
			_round(foot+slant*Y*rise*.5,radius,rise,SLATE.lerp(ROCK,rng.randf()*.48),"spire",slant)
			var cap:=rng.randf_range(.18,.48)
			_round(foot+slant*Y*rise*(1.-cap*.5),radius*cap*1.06,rise*cap,SNOW.darkened(rng.randf()*.31),"spire",slant)
		_place(d*46)
		_box(Y*.67,Vector3(4.36,1.34,1.3),ROCK)
		_box(Y*1.39,Vector3(4.36,.18,1.48),SNOW)
		if i%8==0:
			_place(d*55,1.58)
			_kiln(7+i%5)
		elif i%8 in [1,7]:
			_place(d*53,1.45)
			_press()
		else:
			for j in 4:
				_place(d*rng.randf_range(49,76)+X*rng.randf_range(-4,4),rng.randf_range(.54,1.39))
				_round(Y*4,.25,8,WOOD)
				for n in 4:
					_round(Y*(4+1.66*n),2.4-.4*n,5,Color("19333b"),"spire")
					_round(Y*(4.51+1.66*n),2.1-.4*n,4.3,SNOW,"spire")

func _standard(h:float,c:Color):
	_round(Y*h*.5,.115,h,BRASS)
	_round(Y*h,.28,1.2,GOLD,"spire")
	_beam(Y*(h-.62)-X*1.33,Y*(h-.62)+X*1.33,.14,GOLD)
	for j in 15:
		var x:float=(j-7)*.14
		var z:=.21+.13*cos(6*x)
		var l:=h*.46-.56*absf(x)-rng.randf()*.16
		_box(Vector3(x,h-.62-l*.5,z),Vector3(.15,l,.083),GOLD if abs(j-7)==7 else c)
		_box(Vector3(x,h-1.58-absf(x)*.76,z+.06),Vector3(.15,.25,.08),GOLD)
		_box(Vector3(x,h-.61-l,z+.06),Vector3(.15,.085,.08),GOLD)

func _belfry(h:float,scale_factor:float):
	var old:=frame
	frame.basis=frame.basis.scaled(Vector3.ONE*scale_factor)
	_round(Y*h*.5,3.28,h,ROCK)
	for i in 8:
		var d:=Z.rotated(Y,i*PI/4)
		_round(d*3.36+Y*h*.51,.44,h*1.02,IVORY)
		_round(d*3.36+Y*(h+1.69),.58,3.7,SLATE,"spire")
		var u:=d.rotated(Y,PI/8)
		_round(u*3.18+Y*(h-2.42),.36,3.6,LIT,"lamp")
		_round(u*3.18+Y*(h-2.42),.12,3.62,IRON)
	for y in [.65,h-4.27,h-.62,h]: _round(Y*y,3.63,.34,IVORY)
	_round(Y*(h+4),3.68,8,SLATE,"spire")
	_round(Y*(h+8),.12,2.65,GOLD)
	_box(Y*(h+8.56),Vector3(1.38,.19,.19),GOLD)
	frame=old

func _crowd(p:Vector3,guard:bool,s:float):
	var old:=frame
	frame=frame*Transform3D(Basis(Y,rng.randf_range(-.44,.44)).scaled(Vector3.ONE*s),p)
	var coat:Color=MAROON if guard else [CLOTH,BLUE,WOOD,ROCK][rng.randi()%4]
	_round(Y*.71,.41,1.29,coat,"base")
	_round(Y*1.35,.385,.4,IRON if guard else coat,"base")
	_round(Y*1.71,.245,.46,SLATE if guard else coat,"base")
	_round(Y*1.65+Z*.12,.155,.26,IRON if guard else Color("b97b59"))
	for side in [-1,1]: _beam(Vector3(.34*side,1.34,0),Vector3(.16*side,1, .39),.18,coat)
	if guard:
		_round(Vector3(.45,1.71,.29),.044,3.42,WOOD)
		_round(Vector3(.45,3.51,.29),.125,.52,IVORY,"spire")
		_round(Vector3(-.23,1,.47),.48,.11,MAROON,"drum",Basis(X,PI/2))
		_round(Vector3(-.23,1,.55),.13,.13,GOLD,"drum",Basis(X,PI/2))
	else:
		_round(Vector3(0,1,.46),.225,.63,CLOTH,"base",Basis(Z,1.02))
	frame=old

func _sanctuary(i:int):
	for s in [-1,1]:
		_box(Vector3(s*1.19,2.32,-.49),Vector3(3.05,.13,3.95),CLOTH,Basis(Z,-s*.68))
		for z in [-2.29,1.32]: _beam(Vector3(2.38*s,.19,z),Vector3(0,3.32,z),.13,WOOD)
		_crowd(Vector3(s*2.33,.22,1.77),true,1.17)
		_box(Vector3(2.35*s,.75,-.41),Vector3(.38,1.24,3.93),WOOD)
	for j in 6: _crowd(Vector3(j%3-1,.22,-.41+floorf(j/3.0)*1.53),false,rng.randf_range(.54,1.04))
	_round(Vector3(0,.5,2.61),.63,.48,IRON)
	_burn(Vector3(0,.76,2.61),.38)
	var old:=frame
	frame.origin=frame*Vector3(0,0,-2.68)
	_standard(6,RED if i%2==0 else BLUE)
	frame=old

func _close():
	for i in 40:
		var d:=Z.rotated(Y,TAU*i/40)
		_place(d*52)
		_box(Vector3(0,6,-2),Vector3(8.45,12,4),ROCK)
		for s in [-1,1]:
			_box(Vector3(3.76*s,6,.52),Vector3(.87,13,2.3),IVORY)
			_beam(Vector3(3.76*s,6,1.37),Vector3(0,11,1.37),.61,IVORY)
			_beam(Vector3(3.76*s,0,4.7),Vector3(3.76*s,10,.76),.78,ROCK)
			for j in 3: _round(Vector3(s*(.46+j*.93),4,.01),.29,8-j*1.33,LIT,"lamp")
		if i%5==2:
			_place(d*60,2.41)
			_belfry(12+i%3,1)
		elif i%3==0: _burn(Y*12,2.24)
		_place(d*46)
		for j in 6: _crowd(Vector3(j-2.5,0,rng.randf()),i%3==1,rng.randf_range(.84,1.13))
	_place(Vector3(0,0,-56))
	_box(Y*11,Vector3(21,22,6),SLATE)
	_round(Vector3(0,15,3.1),5.68,.31,LIT,"lamp",Basis(X,PI/2))
	_wheel(Vector3(0,15,3.6),5.52,IRON)
	for j in 12:
		var a:=j*TAU/12
		_wheel(Vector3(0,15,3.87)+X.rotated(Z,a)*4.24,1.09,BRASS)
	for s in [-1,1]:
		_beam(Vector3(s*11,21,3),Vector3(0,30,3),1.06,IVORY)
		_place(Vector3(s*12,0,-55),2.38)
		_belfry(12,1)

func _fallen(p:Vector3,y:float,a:float):
	var old:=frame
	frame=frame*Transform3D(Basis(Y,a),p+Y*y)
	var c:Color=MAROON if rng.randf()<.5 else BLUE
	_round(Y*.013,.68,.022,Color("551b1d"),"drum")
	_round(Y*.21,.31,.78,SLATE,"base",Basis(X,PI/2))
	_round(Y*.2+Z*.56,.21,.39,ROCK,"base",Basis(X,PI/2))
	_box(Vector3(0,.38,.52),Vector3(.31,.064,.095),IRON)
	for s in [-1,1]:
		_beam(Vector3(s*.14,.16,-.23),Vector3(s*.24,.1,-1.09),.18,IRON)
		_beam(Vector3(s*.24,.19,.21),Vector3(s*.71,.09,rng.randf_range(-.42,.62)),.16,c)
		_round(Vector3(.27*s,.24,.22),.19,.23,ROCK,"base")
	_box(Vector3(0,.39,-.12),Vector3(.46,.12,.23),c)
	frame=old

func _engine(s:float):
	var old:=frame
	frame.basis=frame.basis.scaled(Vector3.ONE*s)
	_box(Y*4,Vector3(11,1.67,13),WOOD)
	for side in [-1,1]:
		for z in [-3.65,3.65]:
			var pre:=frame
			frame=frame*Transform3D(Basis(Y,side*PI/2),Vector3(side*5.72,3.42,z))
			_wheel(Vector3.ZERO,3.28,IRON,true)
			frame=pre
			var p:=Vector3(side*4.6,4,z*1.53)
			var top:=Vector3(side*2.9,17,0)
			_beam(p,top,.96,WOOD)
			_beam(p,Vector3(-side*2.9,17,0),.5,BRASS)
			for j in 6: _box(p.lerp(top,.14*j),Vector3(1.28,.42,1.33),IRON)
		_beam(Vector3(side*3,17,0),Vector3(side*4,4,0),.66,IRON)
		_box(Vector3(side*3.5,10,3.31),Vector3(2.2,7,.14),MAROON)
		_box(Vector3(side*3.5,10,3.43),Vector3(.26,6.88,.14),GOLD)
	_beam(-X*4+Y*17,X*4+Y*17,1.32,IRON)
	_beam(Vector3(0,12,-4),Vector3(0,28,8.8),1.21,WOOD)
	_box(Vector3(0,11,-4),Vector3(4,4,3),SLATE)
	for j in [-1,1]:
		_beam(Vector3(j*.76,28,8.8),Vector3(0,19,8),.14,IRON)
		_beam(Vector3(j*5,4,-6),Vector3(0,28,8.8),.11,WOOD)
	_round(Vector3(0,19,8),1.29,1.88,IRON,"base")
	frame=old

func _coronation():
	for i in 16:
		var d:=Z.rotated(Y,TAU*(i+.5)/16)
		_place(d*rng.randf_range(65,82),1,atan2(-d.x,-d.z)+rng.randf_range(-.81,.81))
		_engine(rng.randf_range(1.12,1.69))
		if i%3==0 and d.z>-.86: _burn(Y*6,2.85)
	for j in 525:
		var d:=Z.rotated(Y,rng.randf()*TAU)
		_place(d*rng.randf_range(45,64))
		_fallen(Vector3.ZERO,0,rng.randf()*TAU)
		if j%4==0: _beam(Vector3.ZERO,Vector3(rng.randf_range(-1,1),rng.randf_range(1,4),0),.077,WOOD)
		if j%26==0: _standard(8,RED)
	_place(Vector3(0,0,-51))
	for i in 6: _round(Y*(.26+i*.53),7-i*.52,.55,ROCK)
	for i in 12:
		var d:=Z.rotated(Y,i*TAU/12)
		_round(Y*4.26+d*3.68,.77,4 if i%2==0 else 2.86,GOLD,"spire")
		_round(Y*3.91+d*3.68,.32,.41,MAROON)
	for y in [3.32,4.38]: _round(Y*y,4.08,.35,BRASS)
	_round(Y*3.88,3.84,1.07,GOLD)
	for side in [-1,1]:
		_place(Vector3(side*7,0,-50),1.84)
		_standard(8,MAROON)
		_burn(Z*2,.64)

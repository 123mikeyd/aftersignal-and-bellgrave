extends Node3D

# The campaign supplies sky.gd (chapters 1, 1, 2) and resolves collisions.
var kind = 0

static func solids(k:int) -> Array:
	var sites := []
	for q in 4:
		for slot in 3:
			var a := deg_to_rad(q*90 + [45,24,66][slot] + ((q*7+slot*5+k*3)%9-4))
			var d := 14.0 if slot==0 else 30.5
			sites.append(Vector3(cos(a)*d,3.6 if slot==0 else 3.95,sin(a)*d))
	return sites

func _ready():
	var stage := MusterGround.new()
	stage.kind = kind
	stage.sites = solids(kind)
	add_child(stage)

# Reuse the campaign's batched primitive renderer, patina and animated plumes.
class MusterGround extends "res://battlefields.gd":
	var sites:Array
	var flash:DirectionalLight3D
	var elapsed := 0.0
	const BARK = Color("453630")
	const ASH = Color("948374")
	const MOSS = Color("777443")

	func _ready():
		rng.seed=18027+kind
		_ground()
		for i in sites.size():
			var v:Vector3=sites[i]
			_place(Vector3(v.x,0,v.z),v.y/3.6)
			match kind:
				0:
					if i in [1,6,10]: _wagon()
					else: _orchard()
				1: _fracture(i)
				2: _landing(i)
		_horizon()
		_scatter()
		# The shared renderer enables the weathered shader for biome 0/2.
		var scene_kind:int=kind
		kind=0
		_flush(self)
		kind=scene_kind
		if kind==1: _storm()
		set_process(kind==1)

	func _ground():
		var noise:=FastNoiseLite.new()
		noise.frequency=.078
		noise.fractal_octaves=5
		var img:=noise.get_seamless_image(512,512)
		img.generate_mipmaps()
		grain=ImageTexture.create_from_image(img)
		var mat:=ShaderMaterial.new()
		mat.shader=Shader.new()
		mat.shader.code="""shader_type spatial;
		uniform sampler2D grain:repeat_enable,filter_linear_mipmap_anisotropic;
		uniform int field;
		uniform vec3 sites[12];
		varying vec2 p;
		void vertex(){p=VERTEX.xz;}
		float n(vec2 a){return texture(grain,a).r;}
		void fragment(){
		 float broad=n(p*.014), soil=n(p*.074), sand=n(p*.42), dust=n(p*1.42);
		 float s=.47*broad+.32*soil+.21*sand;
		 float road=abs(p.x+.47*sin(p.y*.24)+.22*(soil-.5));
		 float track=1.-smoothstep(.043,.19,abs(road-.94+.07*(sand-.5)));
		 float verge=smoothstep(1.75,3.8,road+2.7*(soil-.5));
		 vec3 mud=mix(vec3(.042,.022,.016),vec3(.26,.164,.088),smoothstep(.32,.71,s));
		 vec3 c=mix(mud,vec3(.085,.102,.039),verge*smoothstep(.35,.57,s));
		 float wet=1.-smoothstep(.34,.38,s-.08*track);
		 c*=1.-track*.52;
		 if(field==1){
		  vec2 q=p*vec2(1.13,1.86)+.053*(sand-.5); q.x+=.5*mod(floor(q.y),2.);
		  vec2 edge=abs(fract(q)-.5);
		  float seam=smoothstep(.417,.495,max(edge.x,edge.y)+.14*(soil-.5));
		  c=mix(vec3(.19,.192,.18)*(.46+n(floor(q)*.237))*(1.-seam*.71),mud,smoothstep(.49,.64,s));
		  wet=1.-smoothstep(.435,.47,s-.022*seam);
		 }
		 if(field==2){
		  float bank=smoothstep(42.9,43.4,length(p)+.45*(soil-.5));
		  wet=max(bank,1.-smoothstep(.457,.485,s+.094*(1.-verge)));
		  c=mix(c,vec3(.33,.315,.24),.62*(1.-smoothstep(.006,.044,abs(s-.492))));
		 }
		 float ripple=n(p*vec2(.039,.59)+vec2(.0,TIME*.063));
		 vec3 pool=field==2?vec3(.028,.079,.089):vec3(.036,.044,.052);
		 c=mix(c,pool*(.53+ripple),wet);
		 float shade=1.;
		 for(int i=0;i<12;i++){shade=min(shade,smoothstep(.46,1.37,distance(p,sites[i].xz)/sites[i].y));}
		 ALBEDO=c*(.43+.57*shade)*(.32+.57*soil+.46*sand+.36*dust);
		 ROUGHNESS=mix(.89,.21,wet);
		 NORMAL_MAP=vec3(.5+mix(.31*(dust-.5),.062*(ripple-.5),wet),.5+mix(.38*(sand-.5),.13*(ripple-.5),wet),1.);
		}"""
		mat.set_shader_parameter("field",kind)
		mat.set_shader_parameter("sites",PackedVector3Array(sites))
		mat.set_shader_parameter("grain",grain)
		var plane:=PlaneMesh.new()
		plane.size=Vector2(340,340)
		plane.material=mat
		var ground:=MeshInstance3D.new()
		ground.mesh=plane
		ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ground)

	func _rand(a:float,b:float)->float:
		return rng.randf_range(a,b)

	func _ray()->Vector3:
		return X.rotated(Y,_rand(0,TAU))

	func _light(p:Vector3,r:float):
		var l:=OmniLight3D.new()
		l.position=frame*p
		l.light_color=Color("ff822e")
		l.light_energy=4.8
		l.omni_range=r
		add_child(l)

	func _lantern(p:Vector3):
		_round(p,.136,.35,GOLD,"lamp")
		for j in [-1,1]: _round(p+Y*.195*j,.19,.06,IRON)
		_round(p+Y*.3,.22,.21,IRON,"cone")
		for j in 4:
			_box(p+X.rotated(Y,j*PI*.5)*.14,Vector3(.026,.38,.026),IRON)
		_light(p+Z*.22,6.7)

	func _stones(count:int,r:float,size:float):
		for j in count:
			var p:=_ray()*_rand(.25,r)
			var w:=_rand(.16,.69)*size
			_box(p+Y*w*.13,Vector3(w,w*.72,w*.81),ROCK.lerp(ASH,rng.randf()),Basis(Y,_rand(0,PI))*Basis(X,_rand(-.56,.56)))

	func _bough(p:Vector3,q:Vector3,w:float):
		_round((p+q)*.5,w,p.distance_to(q)+w*.4,BARK,"base",Basis(Quaternion(Y,(q-p).normalized())))

	func _tree():
		var bend:=_ray()*.58+Y*1.46
		var fork:=bend+_ray()*.74+Y*1.15
		_bough(-Y*.24,bend,.66)
		_bough(bend,fork,.46)
		for j in 7:
			var d:=X.rotated(Y,j*.9+_rand(-.25,.25))
			_bough(bend*.43,d*_rand(.8,1.76)-Y*.09,.29)
			var a:=fork+d*_rand(.63,1.27)+Y*_rand(.1,1.26)
			var b:=a+d.rotated(Y,_rand(-.81,.81))*1.12+Y*_rand(.12,1.51)
			_bough(fork,a,.25)
			_bough(a,b,.164)
			for t in 3:
				var c:=b+_ray()*_rand(.45,1.16)+Y*_rand(-.37,1.14)
				_bough(b,c,.084)
				for h in 3:
					var tip:=c+_ray()*.57+Y*_rand(.21,.85)
					_bough(c,tip,.036)
					if rng.randf()<.22:
						_round(tip,.12,.13,Color("912b18"),"base")
						for leaf in 5:
							_box(tip+_ray()*.17,Vector3(.29,.021,.13),MOSS,Basis(Y,_rand(0,TAU))*Basis(Z,_rand(-1,1)))

	func _orchard():
		_tree()
		_stones(44,2.87,1.1)
		for j in 9:
			var a:=j*.46
			var p:=Z.rotated(Y,a)*2.52
			for row in 2:
				_box(p+Y*(.19+.4*row),Vector3(1.12,.37,.59),ASH.darkened(_rand(.05,.4)),Basis(Y,a))
		_beam(Vector3(1,0,1),Vector3(1.1,2.6,1),.14,WOOD)
		_beam(Vector3(.9,2.42,1),Vector3(1.8,2.42,1),.12,WOOD)
		_lantern(Vector3(1.61,2,1))

	func _wagon():
		for j in 11:
			_box(Vector3(0,.91,j*.33-1.65),Vector3(2.12,.16,.31),WOOD.lightened(_rand(0,.21)))
		for side in [-1,1]:
			for j in 4: _box(Vector3(side,1.1+.24*j,0),Vector3(.1,.213,3.68),WOOD)
			for end in [-1,1]:
				var p:=Vector3(side*1.23,.78,end*1.17)
				_round(p,.19,.5,IRON,"drum",Basis(Z,PI*.5))
				for j in 12:
					var d:=Y.rotated(X,j*PI/6)
					_beam(p,p+d*.72,.071,ASH)
					_beam(p+d*.74,p+d.rotated(X,PI/6)*.74,.128,IRON)
				_box(Vector3(side*1.07,1.41,end*1.5),Vector3(.17,1.25,.17),BARK)
			_beam(Vector3(side*.72,.94,1),Vector3(side*.72,.09,3.1),.14,WOOD)
		for j in 6: _round(Vector3(.43 if j%2 else -.43,1.54,floor(j*.5)-1),.43,1.12,WOOD.lightened(.14),"base")
		_burn(Vector3(.38,1.72,-1),.75)

	func _pennon(p:Vector3,h:float):
		_beam(p,p+Y*h,.104,BARK)
		_round(p+Y*(h+.37),.164,.89,GOLD,"cone")
		for j in 17:
			var a:=j*.184
			var q:=p+Y*(h-.31-.13*sin(a*2))+X*a+Z*(.31*sin(a*3))
			var drop:=1.64-_rand(.0,.32)-maxf(0,a-1.6)*.59
			_box(q-Y*drop*.5,Vector3(.22,drop,.058),RED,Basis(Y,-.68*cos(a*3)))
			_box(q-Y*.14,Vector3(.21,.084,.074),GOLD,Basis(Y,-.68*cos(a*3)))

	func _fracture(i:int):
		_stones(85,2.83,1.31)
		for j in 5:
			var h:=rng.randi_range(1,4)+int(abs(j-2)*.61)+(4 if i%3==2 else 0)
			for row in h:
				var p:=Vector3((j-2)*.94,.28+row*.57,.15*(row%2))
				_box(p,Vector3(.914,.554,1.67),ROCK.lightened(_rand(0,.26)),Basis(Y,_rand(-.085,.085)))
				if row==h-1: _box(p+Y*.41,Vector3(.97,.24,1.8),ASH,Basis(X,_rand(-.23,.23)))
		for j in 6:
			var p:=Vector3(_rand(-1.91,1.91),.07,1.52)
			_beam(p,p+Y*_rand(1.2,2.6)-Z*1.2+X*_rand(-.82,.82),.22,BARK)
		if i%3==2: _pennon(-X*1.7,9)
		else: _burn(Vector3(-1,.46,1.86),.76)

	func _landing(i:int):
		for j in 12: _box(Vector3(j*.376-2.07,.29,0),Vector3(.35,.23,4.04),WOOD.lightened(_rand(.0,.18)))
		for x in [-1,1]:
			for z in [-1,1]:
				var p:=Vector3(1.96*x,0,1.84*z)
				var h:=_rand(1.2,2.28)
				_round(p+Y*h*.5,.21,h,BARK)
				for j in 4: _round(p+Y*(h-.19-j*.072),.232,.063,ASH)
		for j in 8:
			var p:=Vector3((j%3-1)*1.13,1.06,floor(j/3.)*1.17-1.21)
			_round(p,.51,1.34,WOOD.lightened(_rand(0,.19)))
			for h in [-.51,0,.51]: _round(p+Y*h,.535,.108,IRON)
		if i%2==0:
			_beam(-X*1.63,Y*5-X*1.63,.22,BARK)
			_beam(Y*4.7-X*1.96,Y*4.7+X*1.8,.22,BARK)
			_beam(Y*2-X*1.63,Y*4.7+X*.6,.17,WOOD)
			_beam(Vector3(1.4,4.7,0),Vector3(1.4,3.1,0),.043,ASH)
			_lantern(Vector3(1.4,2.75,0))
		else: _burn(Y*1.7,1.28)

	func _tower(h:float,spire:bool):
		_round(Y*h*.5,4.48,h,ROCK)
		for y in [h*.44,h-1.7,h-.57,h]: _round(Y*y,4.77,.39,ASH)
		for j in 10:
			var a:=j*TAU/10
			var d:=Z.rotated(Y,a)
			_box(d*4.38+Y*(h+.77),Vector3(1.62,1.61,.93),ROCK,Basis(Y,a))
			for y in [h*.37,h*.68,h-3.8]:
				_box(d*4.32+Y*y,Vector3(.52,2.61,.21),IRON,Basis(Y,a))
				if rng.randf()<.59: _round(d*4.44+Y*y,.121,1.93,GOLD,"lamp")
		if spire:
			_round(Y*(h+6),5.09,13,IRON,"cone")
			_pennon(Y*(h+11),4)
		else: _pennon(Y*h,6)

	func _ferry():
		for j in range(-12,13):
			var curve:=pow(absf(j/12.),3.)
			var half:=3.8-curve*3.31
			var p:=X*j+Y*(1.32+curve*1.85)
			_box(p,Vector3(1.04,2.85+curve*3.8,half*2),BARK)
			for side in [-1,1]:
				for row in 4:
					_box(p+Z*side*half+Y*(1.39+curve*1.84+row*.27),Vector3(1.09,.243,.16),WOOD.lightened(.066*row))
				if j%2==0: _box(p+Z*side*(half+.09)+Y*(curve*1.9+.72),Vector3(.21,4.13,.22),IRON)
		_beam(Y*2,Y*21,.44,BARK)
		_beam(Vector3(-7,17,0),Vector3(7,16,0),.29,BARK)
		for side in [-1,1]:
			_beam(Y*20,X*side*11+Y*5,.072,ASH)
			_beam(Y*19,Z*side*3.7+Y*3,.071,ASH)
		for j in range(-22,23):
			var x:=j*.298
			var h:=_rand(6.8,10.6)-4.1*cos(x*.83)
			var p:=Vector3(x,16.45-x*.071,.32*sin(x*3))
			_box(p-Y*h*.5,Vector3(.33,h,.12),CLOTH.darkened(_rand(.16,.43)) if j%13!=0 else RED,Basis(X,-.18))
		_pennon(Y*19,3)
		for j in [-8,-5,5]:
			var p:Vector3=X*j+Y*3.55+Z*2.58
			_burn(p,1.74 if j==-8 else 1.09)
			_light(p+Y*2+Z*2,14)

	func _horizon():
		for j in 63:
			_place(_ray()*_rand(102,138))
			var crest:=_rand(3,13)
			_round(-Y*5,25,crest+12,IRON,"base",Basis(Z,_rand(-.23,.23)))
			for pine in 23:
				var p:=_ray()*_rand(2,20)
				var h:=_rand(4,11)+crest*.5
				_round(p+Y*h*.43,_rand(1.25,3.5),h,Color("20292b"),"cone")
		for j in 13:
			_place(Vector3(-54+j*6,0,-86+_rand(-6,6)),_rand(.78,1.2))
			_tower(_rand(15,38),j%3!=0)
		match kind:
			0:
				for j in 74:
					var p:=_ray()*_rand(49,78)
					if absf(p.x)<5: continue
					_place(p,_rand(1,1.94))
					_tree()
				for side in [-1,1]:
					_place(Vector3(side*6,0,-56))
					_tower(13.7,true)
			1:
				for j in 112:
					var a:=j*TAU/112
					_place(Z.rotated(Y,a)*50)
					var gap:=absi(j-56)
					var height:=minf(13.4,maxf(.45,(gap-2)*3.12+_rand(-2.2,2.2)))
					for row in ceili(height/.84):
						_box(Vector3(0,.42+row*.84,0),Vector3(2.89,.81,3.95),ROCK.lightened(_rand(0,.22)))
					if gap<7:
						_stones(73,3.8,2.5)
						if j%2: _burn(Y*height,1.47)
					else:
						_box(Y*13.45,Vector3(2.95,.67,4.51),ASH)
						_box(Y*14.42+Z*1.51,Vector3(1.56,1.65,.98),ROCK)
						if j%14==7: _tower(_rand(19,26),j%3==0)
						elif j%4==0:
							_box(Y*6.7+Z*2.1,Vector3(1.42,13.4,1.75),ROCK)
							_pennon(Y*13+Z*2,6)
			2:
				for j in 4:
					_place(Vector3(0,0,-53-j*5).rotated(Y,j*PI*.5),1,_rand(-.31,.31)+j*PI*.5)
					_ferry()
				for j in 24:
					_place(_ray()*_rand(54,93))
					if j%6==0: _tower(_rand(11,19),true)
					else:
						for t in 9: _round(X*t+Y*.47,.18,_rand(2,5),BARK)
						_beam(Y*1.2,Y*1.2+X*8,.21,BARK)

	func _scatter():
		frame=Transform3D.IDENTITY
		for j in 650:
			var p:=_ray()*sqrt(rng.randf())*43
			for t in 5:
				var q:=p+_ray()*_rand(.0,.94)
				var w:=_rand(.033,.156)
				_box(q,Vector3(w,.023,w*.58),ASH.darkened(_rand(.0,.68)),Basis(Y,_rand(0,PI))*Basis(Z,.19))
		if kind==1: return
		for j in 570:
			var p:=_ray()*_rand(43.5,49)
			if j<240:
				var v:Vector3=sites[j%12]
				p=Vector3(v.x,0,v.z)+_ray()*_rand(2.4,v.y-.32)
			if kind==0 and absf(p.x)<4: continue
			for t in 13:
				var h:=_rand(.25,1.32) if kind==2 else _rand(.14,.61)
				var q:=p+_ray()*.29
				var end:=q+Y*h+X*h*.25+_ray()*.14
				_beam(q,end,.026,MOSS.lerp(ASH,rng.randf()))
				if kind==2 and t%4==0: _round(end,.044,.29,WOOD,"base")

	func _storm():
		flash=DirectionalLight3D.new()
		flash.light_color=Color("c1d9ff")
		flash.light_energy=0
		flash.rotation_degrees=Vector3(-52,142,0)
		add_child(flash)
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=BoxMesh.new()
		mm.instance_count=13500
		for j in mm.instance_count:
			var p:=_ray()*sqrt(rng.randf())*49+Y*_rand(0,17)
			mm.set_instance_transform(j,Transform3D(Basis(Z,.23)*Basis.from_scale(Vector3(.012,_rand(.24,.65),.012)),p))
		var rain:=MultiMeshInstance3D.new()
		rain.multimesh=mm
		rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rain.extra_cull_margin=20
		var mat:=ShaderMaterial.new()
		mat.shader=Shader.new()
		mat.shader.code="""shader_type spatial;
		render_mode unshaded,depth_draw_never,world_vertex_coords;
		void vertex(){float h=mod(MODEL_MATRIX[3].y-TIME*16.,17.); VERTEX.y+=h-MODEL_MATRIX[3].y; VERTEX.x-=h*.234;}
		void fragment(){ALBEDO=vec3(.59,.72,.91); ALPHA=.21;}
		"""
		rain.material_override=mat
		add_child(rain)

	func _process(delta:float):
		elapsed+=delta
		var t:=fmod(elapsed+4.2,9.7)
		flash.light_energy=3.7*exp(-absf(t-6.1)*12)+1.53*exp(-absf(t-6.38)*7)

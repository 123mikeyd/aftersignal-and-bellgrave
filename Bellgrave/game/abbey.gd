extends Node3D
## The Tide Choir — static, chunked geometry. All motion lives in materials.
const UP = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const SLATE = Color(0.19,0.23,0.29)
const BONE = Color(0.44,0.48,0.51)
const BRASS = Color(0.63,0.39,0.16)
var rng := RandomNumberGenerator.new()
var grain: Texture2D
var batches := {}
var models := {}

func material(src:String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial;\nuniform sampler2D grit : repeat_enable, filter_linear_mipmap;\n" + src
	m.set_shader_parameter("grit",grain)
	return m

func _ready() -> void:
	rng.seed = 1137
	var n := FastNoiseLite.new()
	n.frequency = 0.019
	n.fractal_octaves = 6
	var im := n.get_image(512,512)
	im.generate_mipmaps()
	grain = ImageTexture.create_from_image(im)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(46,140)
	floor_mesh.material = material(PAVING)
	var pavement := MeshInstance3D.new()
	pavement.name = "Pavement"
	pavement.mesh = floor_mesh
	pavement.position.z = -50
	pavement.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pavement)

	var stone := material(MASONRY)
	var block := BoxMesh.new()
	block.material = stone
	models.block = block
	for kind in ["shaft","spire","wick","wax"]:
		var cyl := CylinderMesh.new()
		cyl.height = 1
		cyl.radial_segments = 12 if kind == "shaft" else 6
		cyl.rings = 0
		cyl.top_radius = .5 if kind in ["shaft","wax"] else 0.
		cyl.material = material(FIRE) if kind == "wick" else stone
		models[kind] = cyl
	for kind in ["halo","mist","glass","rose","standard"]:
		var sheet := QuadMesh.new()
		if kind == "standard":
			sheet.subdivide_width = 14
			sheet.subdivide_depth = 10
		sheet.material = material({"halo":HALO,"mist":MIST,"glass":GLASS,"rose":ROSE,"standard":STANDARD}[kind])
		models[kind] = sheet
	for s in [-1,1]:
		for z in [-22,-55]:
			pier(Vector3(s*7,0,z))
			arch(Vector3(s*12.5,7,z),X,5.5,7,.38)
		for i in range(-1,12):
			var z := 11.-11.*i
			flank(s,z,i)
			if s==1 and i not in [3,6,9,10]:
				arch(UP*9+Z*z,X,17,13,.48)
				for side in [-1,1]:
					half_rib(Vector3(side*17,9,z),Vector3(0,22,z-5.5),.26)
					half_rib(Vector3(side*17,9,z),Vector3(0,22,z+5.5),.26)
	for z in [-22,-55]:
		arch(UP*7+Z*z,X,7,9,.48)
		arch(UP*7+Z*z,X,6.45,8.25,.15,BRASS)
		for s in [-1,1]:
			half_rib(Vector3(s*7,7,z),Vector3(s*7,19,-38.5),.43)
			half_rib(Vector3(s*7,7,z),Vector3(0,16,z+8.25),.26)
			half_rib(Vector3(s*7,7,z),Vector3(0,16,z-8.25),.26)
	beam(Vector3(0,22,20),Vector3(0,22,-83),.33)
	put("block",Vector3(0,9,19),Vector3(46,19,2))
	for s in [-1,1]:
		for z in [0,-33,-66,-110]:
			var pin := Vector3(s*14,13,z)
			beam(pin-X*2.55,pin+X*2.55,.14,BRASS)
			put("standard",pin-UP*4,Vector3(3.8,8.,1.))
		for z in [-22,-55]:
			var pin := Vector3(s*7,6.66,z)+Z*1.32
			beam(pin-X*.83,pin+X*.83,.082,BRASS)
			put("standard",pin-UP*1.86,Vector3(1.38,3.72,1.))
	apse()
	flush()

func put(k:String,p:Vector3,size:Vector3,tint:=SLATE,rot:=Basis.IDENTITY) -> void:
	var key := k+str(clampi(floori((10.-p.z)/33.),0,3))
	if not batches.has(key): batches[key]=[k,[]]
	batches[key][1].append([Transform3D(rot.scaled_local(size),p),tint])

func flush() -> void:
	for key in batches:
		var data:Array = batches[key][1]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = models[batches[key][0]]
		mm.instance_count = data.size()
		for i in data.size():
			mm.set_instance_transform(i,data[i][0])
			mm.set_instance_color(i,data[i][1])
		var draw := MultiMeshInstance3D.new()
		draw.name = key
		draw.multimesh = mm
		if batches[key][0] not in ["block","shaft","spire"]: draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(draw)
	batches.clear()

func beam(a:Vector3,b:Vector3,width:float,tint:=SLATE) -> void:
	var axis := b-a
	put("block",(a+b)*.5,Vector3(width,axis.length()+width*.18,width),tint,Basis(Quaternion(UP,axis.normalized())))

func half_rib(a:Vector3,b:Vector3,width:float,tint:=SLATE) -> void:
	var prev := a
	var run := (b-a)*Vector3(1,0,1)
	for j in 10:
		var t := (j+1.)*PI/30.
		var p := a+run*(2.-2.*cos(t))+UP*((b.y-a.y)*sin(t)/.8660254)
		beam(prev,p,width,tint*rng.randf_range(.83,1.25))
		prev = p

func arch(p:Vector3,axis:Vector3,r:float,h:float,width:float,tint:=SLATE) -> void:
	for s in [-1,1]: half_rib(p+axis*r*s,p+UP*h,width,tint)

func wheel(p:Vector3,axis:Vector3,r:float,width:float,tint:Color,count:=24) -> void:
	var prev := p+axis*r
	for i in count:
		var t := TAU*(i+1)/count
		var v := p+(axis*cos(t)+UP*sin(t))*r
		beam(prev,v,width,tint)
		prev=v

func votives(p:Vector3) -> void:
	for i in 4:
		var h := rng.randf_range(.18,.58)
		var q := p+Vector3(rng.randf_range(-.19,.19),0,rng.randf_range(-.19,.19))
		put("wax",q+UP*h*.5,Vector3(.105,h,.105),Color(.78,.85,.77))
		put("wick",q+UP*(h+.096),Vector3(.102,.24,.102))
	put("halo",p+UP*.46,Vector3(2.4,2.4,1))

func pier(p:Vector3) -> void:
	put("shaft",p+UP*3.6,Vector3(2.,7.2,2.),SLATE)
	for i in 12:
		var v := X.rotated(UP,i*TAU/12.)
		put("shaft",p+v*.97+UP*3.6,Vector3(.42,6.7,.42),BONE if i%3==0 else SLATE)
		if i%2==0: votives(p+v*1.35+UP*.42)
		put("spire",p+v*1.21+UP*6.42,Vector3(.38,1.4,.38),BRASS)
	for row in [[.21,3.2,.42],[.56,2.59,.32],[.82,2.48,.14],[1.,2.42,.085],[5.84,2.42,.11],[6.1,2.55,.26],[6.7,2.78,.21],[7.,3.2,.43]]:
		put("shaft",p+UP*row[0],Vector3(row[1],row[2],row[1]),BRASS if row[2]<.22 else BONE)

func flank(s:int,z:float,i:int) -> void:
	var foot := X*17.6*s+Z*z
	var h := rng.randf_range(16,24)
	put("block",foot+UP*h*.5,Vector3(2.7,h,2.25))
	for offset in [-.88,0.,.88]:
		put("shaft",foot+UP*5.5-X*s+Z*offset,Vector3(.81,11,.81),BONE)
	for y in [.45,2.7,8.85,9.3,h]:
		put("block",foot+UP*y,Vector3(3.08,.39,2.84),BONE)
	put("spire",foot+UP*(h+3.),Vector3(2.9,6,2.9))
	var mid := foot+X*s*2.25-Z*5.5
	put("block",mid+UP*1.47,Vector3(2.,3.,11.))
	put("block",mid+UP*2.9,Vector3(2.6,.26,11.),BONE)
	var sill := mid-X*s*1.13+UP*3
	if (i+s)%5!=0:
		put("glass",sill+UP*6.5,Vector3(8,13,1),Color.WHITE,Basis(UP,-s*PI*.5))
	else:
		put("block",mid+X*6*s+UP*6,Vector3(2,12,13))
		put("mist",mid+UP*4.,Vector3(14,6,1))
	for j in [-2,-1,0,1,2]:
		var v:Vector3 = sill+Z*j*2.
		beam(v,v+UP*7.,.39 if absi(j)==2 else .16)
		if j<2: arch(v+UP*5.8+Z,Z,1,2.2,.118,BONE)
	arch(sill+UP*7,Z,4,6,.44,BONE)
	arch(sill+UP*7-X*.24*s,Z,4.45,6.59,.21)
	for j in [-1,1]: arch(sill+UP*7+Z*2*j,Z,2,3.1,.22)
	wheel(sill+UP*9.85,Z,1.57,.16,BONE)
	for j in 6:
		wheel(sill+UP*9.85+UP.rotated(X,TAU*j/6.)*.99,Z,.52,.088,SLATE,10)
	for j in 5:
		var q := foot+X*s*rng.randf_range(-.88,.31)-Z*(1.76+1.86*j)
		var height := rng.randf_range(.85,2.35)
		var axis := UP.rotated(X,rng.randf_range(-.31,.31))
		put("block",q+UP*.23,Vector3(.87,.54,.96),SLATE)
		beam(q,q+axis*height,.27,BONE)
		beam(q+axis*height*.7-Z*.49,q+axis*height*.7+Z*.49,.21,BONE)
		if j%2==0: votives(q-X*s*.59)
	for j in 23:
		var q := foot-X*s*rng.randf_range(1.,5.8)-Z*rng.randf_range(0.,11.)
		var r := rng.randf_range(.045,.33)
		put("block",q,Vector3(r,.5*r,1.4*r),SLATE*rng.randf_range(.6,1.5),Basis(UP,rng.randf()*PI)*Basis(X,.42))
	put("mist",foot-X*s*rng.randf_range(4.,13.)+UP*rng.randf_range(.25,1.2),Vector3(17,2.5,1))

func apse() -> void:
	var p := -Z*114
	put("block",p-Z*2+UP*14,Vector3(46,30,3))
	put("rose",p+UP*13,Vector3(18,18,1))
	for r in [9.,9.52,10.3]: wheel(p+UP*13,X,r,.37 if r!=9.52 else .13,BRASS if r==9.52 else BONE,64)
	for s in [-1,1]:
		for i in 4:
			var q:Vector3 = p+X*s*(11.+i*2.38)+Z*1.2
			var h := 25.-i*3.1
			put("shaft",q+UP*h*.5,Vector3(2.15,h,2.15))
			put("spire",q+UP*(h+4),Vector3(2.4,8,2.4),BONE)
			for y in [1.,4.,h-1.]: put("shaft",q+UP*y,Vector3(2.46,.4,2.46),BRASS)
	for i in 5:
		put("block",p+UP*(i*.235)+Z*(.9-.32*i),Vector3(26,.36,3.),BONE)
		for j in 8: votives(p+UP*(.22+i*.235)+Z*(2.2-.32*i)+X*rng.randf_range(-11,11))
	for i in 13:
		var q := p+X*(i-6)*1.48+UP
		var h := 2.+pow(abs(i-6)/6.,2.)*6.
		put("shaft",q+UP*h*.5,Vector3(.68,h,.68))
		put("spire",q+UP*(h+1.),Vector3(.79,2.,.79),BRASS)

const PAVING = """
varying vec3 w;
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float line(float d,float t){return 1.-smoothstep(t,t+max(fwidth(d),.002),abs(d));}
void fragment(){
 vec2 p=w.xz;
 vec2 uv=p*.065;
 float a=texture(grit,uv).r;
 float b=texture(grit,p*.48).r;
 float c=texture(grit,p*1.65).r;
 vec2 q=p/vec2(1.62,1.08)+.018*(b-.5)+.012*(c-.5);
 q.x+=.5*mod(floor(q.y),2.);
 vec2 edge=.5-abs(fract(q)-.5);
 float d=min(edge.x*1.5,edge.y);
 float slab=texture(grit,floor(q)*.176).r;
 float joint=smoothstep(.003,.039,d);
 float wet=smoothstep(.51,.60,a+.18*(b-.5)+.09*(slab-.5));
 float h=.021*joint+.018*b+.009*c+.019*slab;
 float wave=texture(grit,p*vec2(.18,1.3)+vec2(0.,TIME*.05)).r;
 h=mix(h,.002*wave,wet);
 vec3 pos=vec3(w.x,h,w.z);
 vec3 norm=normalize(cross(dFdx(pos),dFdy(pos)));
 NORMAL=normalize((VIEW_MATRIX*vec4(norm*sign(norm.y),0.)).xyz);
 float lane=abs(p.x);
 vec2 rel=p-vec2(0.,-95.);
 float r=length(rel);
 float ang=atan(rel.y,rel.x+.0001);
 float band=abs(lane-4.3);
 float inlay=(line(band-.22,.023)+line(band-.32,.015)+line(band-.18*abs(sin(p.y*3.)),.018))*smoothstep(-83.,-77.,p.y);
 inlay+=line(r-11.5,.065)+line(r-11.2,.022)+line(r-9.8,.038)+line(r-3.,.06)+line(r-8.6,.032);
 inlay+=line(r-10.5-.56*cos(ang*32.),.037)+line(r-5.7-2.85*cos(ang*12.),.043)+line(r-5.7+2.85*cos(ang*12.),.026);
 float pier=length(vec2(lane-7.,min(abs(p.y+22.),abs(p.y+55.))));
 inlay+=line(pier-2.2,.029)+line(pier-2.34,.018);
 float ao=smoothstep(1.1,3.6,pier)*(1.-smoothstep(12.,17.6,lane));
 vec3 rock=vec3(.115,.16,.19)*(.26+slab*.86+b*.38+c*.34)*(.21+.79*joint)*(1.-.64*wet);
 float gold=clamp(inlay*(b+.35)*joint,0.,1.);
 ALBEDO=mix(rock,vec3(.59,.37,.15),gold)*(.22+.78*ao);
 METALLIC=.22+gold*.46;
 ROUGHNESS=mix(.77,.15,wet);
 float glow=exp(-1.45*abs(pier-1.55))+exp(-.8*abs(lane-15.7))*pow(.5+.5*cos((p.y-10.)*.5712),5.);
 float sheen=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
 float shafts=pow(max(0.,cos((p.y+p.x*.51)*.5712+a)),3.);
 EMISSION=vec3(.08,.33,.45)*glow*(b+.3)+vec3(.105,.22,.32)*(sheen*(.3+wet)*(.32+wave)+shafts*a*(.26+wet*.4))+vec3(.23,.12,.034)*gold;
 // Broken reflection of the apse, projected onto the plane of the floodwater.
 vec3 ray=w-CAMERA_POSITION_WORLD;
 vec2 mirrored=(w.xy+ray.xy*((114.+w.z)/max(-ray.z,.01))+vec2(0.,13.))/9.;
 mirrored+=vec2(b-.5,wave-.5)*.38;
 float rad=length(mirrored);
 float spokes=cos(12.*atan(mirrored.y,mirrored.x+.00001));
 EMISSION+=mix(vec3(.06,.32,.72),vec3(.82,.155,.032),smoothstep(.14,.86,spokes))*(1.-smoothstep(.81,1.,rad))*wet*wave*.89;
}
"""

const MASONRY = """
varying vec3 w;
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=vec2(w.x+w.z+.38*w.y,w.y+w.x*.31-w.z*.32);
 float a=texture(grit,p*.135).r;
 float b=texture(grit,p*1.32).r;
 float cut=fract(w.y*1.35+.012*b);
 float ash=smoothstep(.18,.62,a*.74+b*.26);
 float moss=1.-smoothstep(.0,2.5,w.y+a-.45);
 vec3 col=COLOR.rgb*(.44+ash*.58+b*.35)*(.69+.31*smoothstep(0.,.046,cut));
 ALBEDO=mix(col,col*vec3(.35,.58,.45),moss);
 ROUGHNESS=.4+b*.45;
 EMISSION=col*vec3(.035,.075,.105)+vec3(.013,.14,.16)*pow(max(0.,1.-abs(w.y-.64)),3.)*b;
}
"""
const FIRE = """
render_mode unshaded;
void vertex(){VERTEX.x+=sin(TIME*8.+MODEL_MATRIX[3].z*13.)*.24*(VERTEX.y+.5);}
void fragment(){ALBEDO=vec3(.48,3.4,4.1);}
"""
const BILLBOARD = """
render_mode unshaded,blend_add,depth_draw_never,cull_disabled;
void vertex(){
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*length(MODEL_MATRIX[0].xyz),INV_VIEW_MATRIX[1]*length(MODEL_MATRIX[1].xyz),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
"""
const HALO = BILLBOARD + """
void fragment(){
 float d=length(UV-.5);
 ALBEDO=vec3(.055,.82,1.);
 ALPHA=pow(max(0.,1.-2.*d),4.)*(.65+.12*sin(TIME*6.+MODEL_MATRIX[3].z));
}
"""
const MIST = BILLBOARD + """
void fragment(){
 float cloud=texture(grit,UV*vec2(.58,.17)+vec2(.01*TIME,MODEL_MATRIX[3].z*.18)).r;
 ALBEDO=vec3(.27,.55,.69);
 ALPHA=max(0.,1.-2.*length(UV-.5))*cloud*cloud*.59;
}
"""
const GLASS = """
render_mode unshaded,cull_disabled;
void fragment(){
 vec2 v=(UV-.5)*vec2(8.,13.);
 if(length(vec2(abs(v.x)+4.,max(0.,-v.y-.5)*1.1547))>8.) discard;
 vec2 dia=vec2(v.x+v.y*.64,v.x-v.y*.64)*1.8;
 vec2 f=abs(fract(dia)-.5);
 float pane=texture(grit,floor(dia)*.176).r;
 float lead=1.-smoothstep(.42,.5,max(f.x,f.y));
 float cloud=texture(grit,UV*vec2(.8,.43)).r;
 vec3 hue=mix(vec3(.058,.065,.27),vec3(.17,.88,1.35),smoothstep(.19,.79,pane));
 if(pane>.71) hue=vec3(1.4,.56,.21);
 if(abs(sin(v.x*1.571))<.35) hue*=vec3(1.3,.28,.62);
 ALBEDO=hue*lead*cloud*cloud*2.1;
}
"""
const ROSE = """
render_mode unshaded;
void fragment(){
 vec2 v=(UV-.5)*2.;
 float r=length(v);
 if(r>1.) discard;
 float a=atan(v.y,v.x+.00001);
 float t=mod(a+.261799,.523599)-.261799;
 vec2 q=r*vec2(cos(t),sin(t));
 float leaf=length((q-vec2(.536,0.))*vec2(3.25,8.3));
 float gem=length(q-vec2(.909,0.));
 float line=min(abs(leaf-1.)*.12,abs(gem-.079));
 line=min(line,min(abs(r-.222),abs(r-.852)));
 line=min(line,abs(q.y)*.55);
 float petal=abs(r-.56-.30*cos(12.*a));
 vec2 cell=vec2(r*22.+sin(24.*a),a*11.459+cos(40.*r)*.38);
 float glass=texture(grit,floor(cell)*.275).r;
 vec3 col=mix(vec3(.085,.04,.35),vec3(.13,1.,1.52),glass);
 if(leaf<.76) col=mix(vec3(.53,.018,.12),vec3(1.8,.55,.13),glass);
 if(gem<.06 || petal<.023 || abs(r-.18-.038*cos(a*12.))<.016) col=vec3(2.3,1.3,.46);
 col*=smoothstep(.008,.014,line)*(.36+.64*smoothstep(.02,.16,min(fract(cell.x),fract(cell.y))));
 if(r<.148) col=vec3(1.6,2.7,3.1)*smoothstep(.075,.116,r);
 ALBEDO=col*(.39+texture(grit,UV*4.).r*1.2);
}
"""

const STANDARD = """
render_mode cull_disabled;
void vertex(){
 VERTEX.z+=.106*sin(UV.x*17.+UV.y*2.+TIME*1.35)*UV.y+.052*sin(UV.x*25.);
}
void fragment(){
 float wear=texture(grit,UV*vec2(1.22,.23)).r;
 float g=texture(grit,UV*vec2(.41,.84)).r;
 float x=abs(UV.x-.5);
 if(UV.y>.91-.38*x+.38*(wear-.5)||g<.129) discard;
 vec2 p=(UV-vec2(.5,.34))*vec2(1.,2.3);
 float r=length(p);
 float a=atan(p.y,p.x+.0001);
 float mark=min(abs(x-.438),min(abs(r-.251),abs(r-.205)));
 mark=min(mark,abs(r-.17-.073*cos(a*8.)));
 if(UV.y>.14&&UV.y<.67) mark=min(mark,x);
 float gilt=1.-smoothstep(.006,.016,mark);
 ALBEDO=mix(vec3(.19,.008,.028),vec3(.85,.53,.21),gilt)*(.27+g)*(.63+wear);
 EMISSION=ALBEDO*.23;
 ROUGHNESS=.8;
}
"""

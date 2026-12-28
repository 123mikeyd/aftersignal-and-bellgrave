extends Node3D
## The Empty Masks. The cart faces the threshold; Kit sits across the shafts.
const LENGTH = 56.0
const U = Vector3.UP
const X = Vector3.RIGHT
const F = Vector3.FORWARD
const INK = Color('1a131c')
const GOLD = Color('bb8144')
const WOOD = Color('623629')

func subs(variant:int)->Array:
	match variant:
		0: return [
			[1.4,5.4,"Kit: You've got a bit of that face in your glove."],
			[6.1,9.8,"You: Sorry. I thought it would bend."],
			[11.0,15.0,"Kit: Go through sideways. Mind the teeth."],
			[16.0,19.8,"You: I'll lift it from the other side."],
			[22.2,25.8,"Kit: Where's the handle?"],
			[27.1,30.6,"You: There isn't one."],
			[32.0,36.6,"Baker: Get back from the iron, love. He's made his choice."],
			[37.6,41.8,"Kit: I drew us in the book. I was going to show you."],
			[43.0,46.6,"You: Kit. I heard them coming and I ran."],
			[48.0,53.0,"Kit: Mam, turn me round. We'll need the flour at the ovens."]]
		1: return [
			[1.3,5.6,"Clerk: The girl goes free. The rest pay by the head."],
			[6.0,10.4,"You: Four winters at a penny a day. Look under my captain's mark."],
			[11.1,14.8,"Clerk: That buys you the people on the cart."],
			[15.5,19.8,"You: And the ones pulling it. Or you get nothing."],
			[21.0,24.6,"Clerk: Done. Your account is closed."],
			[25.4,29.1,"Kit: All that time. What were you saving for?"],
			[30.2,34.2,"You: An acre. Somewhere I could keep a horse."],
			[35.1,38.6,"Kit: I've put you down for a loaf a day."],
			[39.4,43.1,"You: How will you know me without the mask?"],
			[44.1,47.7,"Kit: See the one spitting blood?"],
			[49.0,53.7,"Kit: That's you. Come round the back before we open."]]
		_: return [
			[1.1,5.6,"Baker: Last load of the dead. Have a look if you like."],
			[6.1,10.3,"Kit: There's a man under the sacks who needs to sneeze."],
			[11.0,15.3,"You: Tell him to wait till I put the sword in."],
			[16.1,19.9,"Kit: It'll take the edge clean off."],
			[20.6,24.1,"You: One. Two."],
			[25.3,28.7,"Kit: You did it again!"],
			[29.6,33.4,"You: How many are we missing?"],
			[34.2,38.6,"Baker: Nobody. Even the lads from the pit are out."],
			[39.2,43.2,"Kit: Look. I drew us the day we met."],
			[43.8,47.6,"You: You left out the horse."],
			[48.3,53.8,"Kit: I wanted to get everybody in. I had to use both pages."]]

# Use the company's portrait modelling tools, but no company uniforms, weapons
# or shared mesh cache. All acting is sampled from the film clock, including IK.
class Citizen extends "res://companions.gd":
	var role:int
	var dye:StandardMaterial3D
	var studio
	var expression:ShaderMaterial
	var cues=[]
	var ending:int
	const Portrait=preload('res://opening.gd')

	# Keep the opening shader's eye and mouth coordinates. Shape each jaw,
	# cheek plane, temple and occiput separately around those landmarks.
	const PROFILES=[
		[[-151,2,92,90],[-144,32,118,43],[-128,56,128,0],[-101,78,130,-52],[-69,92,132,-91],[-36,106,135,-129],[-15,112,133,-144],[12,111,131,-152],[46,115,132,-151],[87,111,119,-140],[133,91,86,-115],[158,61,51,-83],[174,1,-14,-16]],
		[[-162,1,93,91],[-154,40,119,34],[-136,66,128,-17],[-103,94,129,-55],[-75,103,133,-92],[-39,112,136,-127],[-19,116,131,-142],[9,110,128,-151],[41,112,136,-156],[81,111,121,-143],[130,93,92,-117],[160,60,52,-85],[175,1,-14,-16]],
		[[-170,2,91,89],[-163,43,119,36],[-143,76,135,-13],[-116,99,134,-52],[-72,100,131,-91],[-37,108,130,-128],[-18,115,136,-146],[11,111,129,-151],[37,115,138,-153],[80,113,122,-144],[129,92,87,-114],[157,60,51,-82],[173,1,-14,-16]]]
	func sculpt(face):
		var rows=[]
		for p in PROFILES[role]:rows.append(Vector4(p[0],p[1],p[2],p[3]))
		var cols=128 if role==0 else 80
		var steps=8 if role==0 else 5
		var last=rows.size()-1
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in range(last*steps+1):
			var i=mini(j/steps,last-1)
			var r=rows[i].cubic_interpolate(rows[i+1],rows[maxi(i-1,0)],rows[mini(last,i+2)],float(j)/steps-i)
			for k in cols:
				var a=TAU*k/cols
				var z=cos(a)
				var depth=(r.z+r.w)*.5+(r.z-r.w)*.5*z*(1.+.18*maxf(0,z)*(1.-z*z))
				st.add_vertex(V(r.y*sin(a),r.x,depth)*.001)
				if j:
					var u=j*cols+k
					var v=j*cols+(k+1)%cols
					for idx in [u-cols,u,v,v,v-cols,u-cols]:st.add_index(idx)
		st.generate_normals()
		if not studio.mats.has('complexion'):
			var shader=Shader.new()
			shader.code=Portrait.COMPLEXION
			studio.mats.complexion=shader
		expression=ShaderMaterial.new()
		expression.shader=studio.mats.complexion
		studio._mesh(face,st.commit(),O,'ffffff').material_override=expression

	# Opening models look along +Z. Keep all landmark dimensions in mm inside the swivel.
	func portrait():
		_joint('head','chest',V(0,.667,-.018))
		var face=studio._group(current,O)
		face.rotation.y=PI
		face.scale=[V(.91,.88,.88),V(.95,.96,.91),V(.94,1.,.98)][role]
		sculpt(face)
		expression.set_shader_parameter('captain',[.87,.56,.12][role])
		var tone=skin.to_html(false)
		studio._rod(face,-U*.226,-U*.045,.074,tone,.066)
		for s in [-1,1]:
			studio._oval(face,V(s*.112,-.024,.001),V(.019,.039,.017),tone).rotation.z=-s*.21
			studio._oval(face,V(s*.117,-.022,.013),V(.011,.023,.007),'69352d')
		var back=Vector3.BACK
		studio._oval(face,U*.078-back*.036,V(.131,.116,.143),hair.to_html(false))
		studio._oval(face,-back*.092,V(.12,.134,.089),hair.to_html(false))
		var locks=SurfaceTool.new()
		locks.begin(Mesh.PRIMITIVE_TRIANGLES)
		var count=0
		# Centre part swept clear of the eyes, tucked behind the temples.
		for s in [-1,1]:
			var v=X*s
			for i in 25:
				var a=i*.112+.28
				var ray=v*sin(a)+back*cos(a)
				var root=V(-18,173-i*.6,55-5*i)
				var tip=ray*133-back*27-U*(62+31*sin(i*3.4))
				if i<8:tip=V(s*(99+i*4),23-i*8+17*cos(i*1.9),96-11*i)
				var bend=ray*143+U*121
				if i<5:bend+=back*(22-i*3)-U*(15-i*2)
				var curl=tip+U*79+back*(29 if i<8 else -11)
				studio._lock(locks,root,bend,curl,tip,19+5*cos(i),hair*(1.04+.27*sin(i*2.3)),v*cos(a)-back*sin(a))
				count+=1
				if i<9:
					studio._lock(locks,root,bend+back*6,curl+back*9,tip-v*13-U*28,2.4,hair*1.47,v-back)
					count+=1
		for n in count:
			for j in 14:
				for k in 10:
					var a=n*165+j*11+k
					for idx in [a,a+11,a+12,a+12,a+1,a]:locks.add_index(idx)
		locks.generate_normals()
		var strands=studio._mesh(face,locks.commit(),O,'ffffff')
		var satin=StandardMaterial3D.new()
		satin.vertex_color_use_as_albedo=true
		satin.vertex_color_is_srgb=true
		satin.cull_mode=BaseMaterial3D.CULL_DISABLED
		satin.roughness=.64
		strands.material_override=satin
		if role==1:
			studio._weave(studio._oval(face,V(0,.112,-.065),V(.158,.116,.179),'ae9472'))
			studio._weave(studio._oval(face,V(0,.103,-.009),V(.149,.033,.155),'81735e'))
		if role==0:
			_start('braid','head',V(.057,-.035,.126))
			for i in 11:
				var q=V(.014*cos(i*PI),-.031*i,.038*sin(.28*i))
				_rod(q,q+V(-.027*cos(i*PI),-.045,.006),.043-.002*i,.039-.002*i,hair.lightened(.035*(i%3)),11)
			_rod(-U*.31,-U*.34,.028,.026,HIDE)
			_rod(-U*.338,-U*.409,.024,.004,hair)
			_flush()
			batch=null

	func emote(t:float):
		var voice=0.
		for cue in cues:
			if t>=cue[0] and t<cue[1]:
				voice=smoothstep(0.,.13,t-cue[0])*smoothstep(0.,.22,cue[1]-t)
		var jaw=voice*(8.+4.3*sin(t*26.)+3.4*sin(t*17.1))
		var blink=smoothstep(.013,.098,absf(fposmod(t+role*.77,3.83)-2.45))
		var hope=smoothstep(20.,26.,t)*(1. if ending!=0 else -1.)
		var glance=3.6*sin(t*.94)+1.7*tanh(9.*sin(t*2.))
		expression.set_shader_parameter('pose',Vector4(blink*(.91+.1*voice+.05*hope),glance,voice*4.+sin(t*2.)*1.6-hope*2.,jaw))
		expression.set_shader_parameter('warmth',.12+.48*hope+.08*sin(t*2.2))
	func _start(id:String,parent:String,at:Vector3):
		_flush()
		_joint(id,parent,at)
		batch=SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	func _flush():
		if batch:
			batch.set_material(dye)
			current.mesh=batch.commit()
	func _ready():
		dye=StandardMaterial3D.new()
		dye.vertex_color_use_as_albedo=true
		dye.vertex_color_is_srgb=true
		dye.cull_mode=BaseMaterial3D.CULL_DISABLED
		dye.diffuse_mode=BaseMaterial3D.DIFFUSE_LAMBERT
		dye.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
		dye.roughness=.93
		dye.albedo_color=Color('c7bdb2')
		dye.uv1_triplanar=true
		dye.uv1_scale=Vector3.ONE*5
		skin=[Color('b77c60'),Color('a86c50'),Color('92563d')][role]
		hair=[Color('44241d'),Color('63514b'),Color('271b19')][role]
		cloth=[Color('364a48'),Color('283238'),Color('483b31')][role]
		trim=Color('92734e')
		_start('chest','',U*.9)
		_shell(O,[[-.19,.232,.172,0],[.09,.154,.12,0],[.34,.217,.169,.01],[.46,.203,.119,0],[.51,.09,.09,0]],cloth,24,.085)
		_shell(O,[[.4,.223,.142,0],[.5,.154,.122,0],[.552,.092,.092,0]],HIDE,28,.04)
		for i in 4:
			var y=.421+i*.028
			var w=.219-i*.027
			_shell(O,[[y,w,.157-i*.013,0],[y+.013,w+.006,.16-i*.013,0],[y+.044,w-.035,.131-i*.013,0]],Color('49312b').lightened(.018*i),32,.035)
		for s in [-1,1]:
			for j in 5:
				var h=.368-j*.029
				_rod(V(s*.033,h,-.178),V(-s*.033,h-.023,-.18),.003,.002,trim)
		_shell(O,[[.024,.185,.143,0],[.106,.17,.134,0]],HIDE)
		if role!=2:
			_shell(O,[[-.22,.24,.163,.025],[.09,.146,.095,.046],[.27,.135,.091,.09]],Color('87745b'),30,.07)
			for s in [-1,1]:
				_rod(V(s*.092,.24,-.149),V(s*.148,.459,-.098),.018,.021,HIDE)
				_gem(V(s*.097,.26,-.169),V(.013,.014,.006),trim)
		for i in 7:_rod(V(-.114+i*.028,.16,-.141),V(-.106+i*.028,.169,-.144),.003,.003,HIDE)
		_flush()
		batch=null
		portrait()
		dye.albedo_texture=studio.mats.twill
		for s in [-1,1]:
			var id=str(s)
			_start('arm'+id,'chest',V(s*.2,.418,0))
			_shell(O,[[-.34,.071,.081,0],[-.28,.092,.085,0],[-.12,.1,.11,0],[.033,.087,.081,0],[.073,.036,.04,0]],cloth,16,.08)
			for j in 3:_rod(-U*(.254+j*.023),-U*(.281+j*.023),.094,.088,cloth.lightened(.036*j))
			_start('wrist'+id,'arm'+id,-U*.32)
			_rod(O,-U*.25,.065,.036,skin)
			for j in 6:
				var r=.072-.005*j
				_rod(-U*(j*.03),-U*(j*.03+.036),r,r-.005,Color('654c36').darkened(.07*(j%3)))
			_shell(O,[[-.308,.038,.02,.004],[-.288,.044,.025,0],[-.26,.037,.028,0],[-.233,.033,.034,0]],skin,14)
			for k in 4:
				var knuckle=V(.019*k-.029,-.296,0)
				var joint=knuckle+V((k-1.4)*.002,-.039+absf(k-1.4)*.006,-.006)
				_rod(knuckle,joint,.011,.009,skin,10)
				_rod(joint,joint+V(0,-.03+.007*absf(k-1.4),-.016),.009,.006,skin,9)
			_rod(V(-s*.03,-.252,0),V(-s*.065,-.303,-.014),.018,.012,skin)
			_start('leg'+id,'',V(s*.104,.9,0))
			_rod(O,-U*.42,.107,.088,INK)
			_start('shin'+id,'leg'+id,-U*.42)
			if role==0 and s==1:
				for i in 7:_rod(-U*i*.034,-U*(i*.034+.039),.092-i*.004,.089-i*.004,Color('ded2b5') if i<5 else Color('822833'))
			else:
				_rod(O,-U*.409,.082,.058,HIDE)
				_rod(-U*.105,-U*.16,.094,.088,cloth)
				_gem(-U*.42+F*.056,V(.078,.074,.158),INK)
		_flush()
	func act(t:float,bow:float,turn:float,step:float):
		rig.chest.rotation.x=-.04-bow*.23+.014*sin(t*2.4)
		rig.head.rotation=V(-bow*.33+.025*sin(3*t),turn+.022*sin(1.6*t),.042*cos(2*t))
		emote(t)
		if role==0:rig.braid.rotation=V(-.12+.07*sin(t*2),0,.1*sin(t))
		for s in [-1,1]:
			var a=step*s
			rig['leg'+str(s)].rotation.x=1.51 if role==0 else .08+.44*a
			rig['shin'+str(s)].rotation.x=-1.44 if role==0 else -.16-.32*maxf(0,a)
	func reach(s:int,goal:Vector3):
		var upper:Node3D=rig['arm'+str(s)]
		var fore:Node3D=rig['wrist'+str(s)]
		var v:Vector3=rig.chest.to_local(goal)-upper.position
		var axis=v.normalized()
		var d=clampf(v.length(),.07,.609)
		var pole=V(s*.69,-1,.36).slide(axis).normalized()
		var u=(d*d+.32*.32-.29*.29)/(2*d)
		var elbow=axis*u+pole*sqrt(maxf(0,.32*.32-u*u))
		upper.basis=Basis(Quaternion(Vector3.DOWN,elbow.normalized()))
		fore.basis=upper.basis.inverse()*Basis(Quaternion(Vector3.DOWN,(axis*d-elbow).normalized()))

var studio

func citizen(parent,id:int)->Citizen:
	var actor=Citizen.new()
	actor.role=id
	actor.studio=studio
	actor.ending=route
	for line in subs(route):
		if line[2].begins_with(['Kit:', 'Baker:', 'Clerk:'][id]):actor.cues.append(line)
	parent.add_child(actor)
	return actor

var kit:Citizen
var mam:Citizen
var son:Citizen
var cart:Node3D
var book:Node3D
var charcoal:Node3D
var grille:Node3D
var wheels=[]
var toll=[]
var marks=[]
var materials={}
var lamp:OmniLight3D
var route:int

func pivot(parent,at:Vector3)->Node3D:
	var n=Node3D.new()
	parent.add_child(n)
	n.position=at
	return n

func part(parent,at:Vector3,size:Vector3,c:Color,mesh:Mesh=null)->MeshInstance3D:
	var n=MeshInstance3D.new()
	parent.add_child(n)
	n.position=at
	n.mesh=mesh if mesh else BoxMesh.new()
	n.scale=size
	if not materials.has(c):
		var m=StandardMaterial3D.new()
		m.albedo_color=c
		m.roughness=.76
		if c.r>.95:
			m.emission_enabled=true
			m.emission=c
			m.emission_energy_multiplier=2.4
		materials[c]=m
	n.material_override=materials[c]
	return n

func stroke(p,a:Vector3,b:Vector3,r:float,c:Color):
	var v=b-a
	var n=part(p,(a+b)*.5,Vector3(r,v.length(),r),c)
	n.quaternion=Quaternion(U,v.normalized())
	return n

func ledger():
	book=pivot(kit,Vector3(0,1.095,-.343))
	book.rotation.x=-.24
	book.rotation.y=PI
	for s in [-1,1]:
		part(book,X*.128*s,Vector3(.258,.027,.33),WOOD)
		part(book,X*.127*s+U*.022,Vector3(.239,.024,.304),Color('dfc89c'))
		for i in 5:
			var a=Vector3(s*.134,.035,-.112+.012*i)
			stroke(book,a-X*.084,a+X*(.053+.023*sin(i)),.002,WOOD)
		var center=Vector3(s*.122,.036,.038)
		for i in 15:
			var a=i*TAU/15
			var b=(i+1)*TAU/15
			marks.append(stroke(book,center+Vector3(.053*cos(a),0,.062*sin(a)),center+Vector3(.053*cos(b),0,.062*sin(b)),.004,INK))
		for side in [-1,1]:
			marks.append(stroke(book,center+X*.014*side,center+X*.032*side+F*.009,.005,INK))
			marks.append(stroke(book,center+U*.001+F*.057,center+X*.031*side+F*(.109 if s==1 else .065),.005,INK))
		marks.append(stroke(book,center-X*.016-F*.027,center+X*.018-F*.024,.004,INK))
		if s==1:
			for k in 3:marks.append(stroke(book,center+X*.015-F*.025,center+X*(.042+k*.018)-F*(.084-k*.023),.005,Color('941c30')))

# One surface per rigid assembly. No per-rivet or per-spoke scene nodes.
class Freight extends 'res://companions.gd':
	const OAK=Color('503323')
	const RUST=Color('342929')
	const CORD=Color('946e43')
	func _ready():pass
	func begin():
		batch=SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	func bake(parent,studio,textile=false):
		var n=studio._mesh(parent,batch.commit(),O,'6c5843' if textile else '988378')
		var m=n.material_override
		m.vertex_color_use_as_albedo=true
		m.vertex_color_is_srgb=true
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		studio._weave(n)
		m.albedo_color=Color.WHITE if textile else Color('c2b5a4')
		m.uv1_triplanar=true
		m.uv1_scale=V(6,6,6) if textile else V(6,6,.48)
		return n
	func timber(center:Vector3,span:Vector3,col:Color):
		var h=span*.5
		for axis in [U,X,F]:
			var u=(X if axis==U else U)
			var v=axis.cross(u)*h
			u*=h
			for s in [-1,1]:
				var p=center+axis*h*s
				_quad(p-u-v*s,p-u+v*s,p+u+v*s,p+u-v*s,col)
	func frame():
		begin()
		for i in 8:timber(V(0,.59,.19*i-.665),V(1.19,.094,.183),OAK.lightened(.03*(i%3)))
		_rod(-X*.71+U*.46,X*.71+U*.46,.065,.065,RUST)
		for s in [-1,1]:
			timber(V(.42*s,.492,.33),V(.082,.116,2.37),OAK)
			for i in 3:
				var y=.687+i*.108
				timber(V(.563*s,y,.361),V(.052,.102,.84),OAK.lightened(.034*i))
				for j in 9:
					var a=V(.590*s,y+.04*sin(j*7.1+i),.02+.06*j)
					_rod(a,a-F*(.14+.06*sin(j))+U*.003,.0027,.0002,HIDE if j%2 else Color('98663e'),4)
			for z in [.042,.687]:
				timber(V(.601*s,.796,z),V(.026,.402,.067),RUST)
				for i in 3:
					var p=V(.615*s,.687+i*.108,z)
					_rod(p,p+X*.011*s,.013,.009,CORD,8)
				for i in 4:
					var p=V(.603*s,.949+i*.009,z)
					_rod(p+X*s*.015+F*.042,p+X*s*.015-F*.042,.005,.005,CORD)
	func wheel():
		begin()
		for i in 32:
			var a=U.rotated(X,i*TAU/32)
			var b=U.rotated(X,(i+1)*TAU/32)
			for row in [[.423,.043,OAK.lightened(.023*(i%4))],[.456,.016,RUST]]:
				_rod(a*row[0]+.004*a.cross(X),b*row[0]-.004*b.cross(X),row[1],row[1],row[2],8)
			if i%2==0:
				_rod(a*.068,a*.411,.025,.016,OAK,8)
				_rod(a*.359,a*.389,.021,.021,RUST,8)
				_rod(a*.423-X*.047,a*.423+X*.047,.009,.009,CORD)
		_rod(-X*.101,X*.101,.094,.094,OAK,16)
		for s in [-1,1]:
			_rod(X*s*.074,X*s*.107,.099,.095,RUST,16)
			_rod(X*s*.107,X*s*.122,.051,.044,CORD,10)
			_rod(X*s*.122,X*s*.135,.023,.02,INK)
	# Flour settles at the base; creases deepen towards the knotted throat.
	func sack(at:Vector3,id:int,height:float):
		var prev=[]
		var fabric=Color('8d7656').darkened(.09*id)
		var neck=O
		for row in [[0.,.63],[.05,.86],[.15,1.],[.49,.94],[.57,.96],[.72,.81],[.8,.61],[.91,.18],[.94,.17],[1.,.34]]:
			var t=row[0]
			var ring=[]
			var center=at+V(.064*sin(4*id+1)*t*t,t*height,.04*cos(id)*t)
			if t==.91:neck=center
			for i in 48:
				var a=TAU*i/48
				var fold=sin(11*a+2*t+id)*(.023+.12*t*t)+.038*sin(5*a+id-t*3)+.034*cos(3*a+t*4)
				var point=center+V(.254*sin(a),0,-.214*cos(a))*row[1]*(1.+fold)
				point.y+=.013*sin(a*3+id+5*t)*t+.017*cos(7*a)*pow(t,18)
				ring.append(point)
			if prev:
				for i in 48:
					var shade=fabric.darkened(.28*(1.-t)+.06*sin(i*2+id))
					if i in [5,6,9,30,31,34]:shade=Color('58352a')
					_quad(prev[i-1],prev[i],ring[i],ring[i-1],shade)
					if i%24==15:_rod(prev[i],ring[i],.004,.004,CORD)
			prev=ring
		for i in 48:_tri(prev[i-1],prev[i],neck,HIDE)
		for j in 3:_rod(neck+U*(j*.009),neck+U*(j*.009+.009),.053,.052,CORD.darkened(.16*j),16)
		for s in [-1,1]:
			var knot=neck+X*.051
			var d=knot+V(.018,-.075,.023*s)
			_rod(knot,d,.006,.005,CORD)
			_rod(d,d+V(.026,-.047,.011*s),.005,.002,CORD)

func wagon():
	cart=pivot(self,Vector3.ZERO)
	var shop=Freight.new()
	shop.frame()
	shop.bake(cart,studio)
	shop.begin()
	shop.sack(Vector3(.257,.632,.468),0,.681)
	shop.sack(Vector3(-.241,.632,.452),1,.773)
	shop.sack(Vector3(-.049,.632,.061),2,.495)
	shop.bake(cart,studio,true)
	shop.wheel()
	var rim=shop.bake(cart,studio)
	rim.position=X*.675+U*.46
	var far=rim.duplicate()
	cart.add_child(far)
	far.position=-X*.675+U*.46
	wheels=[rim,far]
	shop.free()

func build(g):
	studio=preload('res://opening.gd').new()
	add_child(studio)
	route=clampi(g.variant_id,0,2)
	global_position=g.w.exile.points[23]+F*14.5
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color('322038')
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color('a6a5d4')
	env.ambient_light_energy=.42
	env.fog_enabled=true
	env.fog_density=.044
	env.fog_light_color=Color('53415b')
	env.fog_sky_affect=.65
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.glow_enabled=false
	g.camera.environment=env
	for i in 2:
		var l=OmniLight3D.new()
		add_child(l)
		l.position=[Vector3(1,2.4,1.8),Vector3(-1.3,3,-2)][i]
		l.omni_range=8
		l.light_color=[Color('ffbb80'),Color('c688ff')][i]
		l.light_energy=[2.,4.][i]
		l.shadow_enabled=true
		if i==0:lamp=l
	wagon()
	kit=citizen(cart,0)
	kit.scale=Vector3.ONE*.79
	kit.position=Vector3(.19,-.012,-.34)
	kit.rotation.y=-1.92
	ledger()
	charcoal=part(self,Vector3.ZERO,Vector3(.009,.1,.009),INK)
	mam=citizen(cart,1)
	son=citizen(self,2)
	grille=pivot(self,Vector3.ZERO)
	for s in [-1,1]:
		part(self,Vector3(1.96*s,2.5,-2.47),Vector3(.36,5,.39),INK)
		for i in 13:part(self,Vector3(1.96*s,.4*i,-2.47),Vector3(.41,.055,.44),GOLD)
	for i in range(-5,6):
		var x=.335*i
		part(grille,Vector3(x,2.3,0),Vector3(.058,4.1,.08),INK)
		part(grille,Vector3(x,.23,0),Vector3(.146,.34,.128),GOLD).rotation.z=.785
		for s in [-1,1]:stroke(grille,Vector3(x,2.5,0),Vector3(x+s*.169,2.17,0),.032,GOLD)
	for y in [.49,2.51,3.11]:part(grille,U*y,Vector3(3.7,.115,.102),INK)
	if route!=0:
		for i in 52:
			var m=CylinderMesh.new();m.radial_segments=10
			toll.append(part(self,Vector3.ZERO,Vector3(.082,.006,.082) if route==1 else Vector3(.017,.013,.143),Color('ffae38') if route==1 else Color('ffe6c1'),m if route==1 else null))

func shot(g,t:float):
	if not cart:build(g)
	var lost=route==0
	var paid=route==1
	var slam=smoothstep(20.,20.49,t)
	var lift=smoothstep(22.,24.5,t)
	var roll=0. if lost else smoothstep(44.8,52.,t)
	var away=smoothstep(47.,53.,t) if lost else 0.
	grille.position=Vector3(0,3.25*(1.-slam if lost else lift),-2.47)
	cart.position=Vector3(-.77+.7*roll,.008*sin(roll*79),-6.9*roll+1.6*away)
	cart.rotation.y=PI*away
	for wheel in wheels:wheel.rotation.x=-15.1*roll-3.5*away
	var duck=smoothstep(19.9,20.45,t)-smoothstep(20.7,23.3,t)
	var draw=smoothstep(34.,38.,t)-smoothstep(41.,41.9,t)
	var wave=smoothstep(24.5,27.,t)-smoothstep(30.,33.,t)
	kit.act(t,-.12+1.21*draw+.92*duck-.19*wave,.22+.15*wave-.25*draw,0.)
	kit.reach(-1,book.to_global(X*.219))
	var nib=book.to_global(Vector3(-.2+.39*smoothstep(36.,41.,t),.038,.037+.044*cos(t*9)))
	kit.reach(1,book.to_global(Vector3(-.237,.044,-.106)).lerp(nib+U*.049-X*.024,draw).lerp(kit.to_global(Vector3(.355+.038*sin(t*5.),1.676,-.325)),wave))
	var grip=kit.rig.wrist1.to_global(-U*.294)
	var axis:Vector3=(grip-nib).normalized() if draw>.98 else U
	charcoal.global_position=grip+axis*.015
	charcoal.quaternion=Quaternion(U,axis)
	charcoal.visible=t>=34. and t<43.7
	for i in marks.size():marks[i].visible=t>36.+5.*i/marks.size()
	var gait=sin(roll*50+away*15)
	mam.position=Vector3(.021*gait,.03*absf(gait),1.66)
	mam.act(t,.78+.14*gait,-.3+.27*roll,gait)
	for s in [-1,1]:mam.reach(s,cart.to_global(Vector3(.42*s,.549,1.42)))
	var walk=smoothstep(25.,35.,t) if not lost else smoothstep(28.,32.,t)*.23
	son.position=Vector3(-1.82+walk*.97,.032*absf(sin(walk*57)),1.3-6.8*walk)
	son.rotation.y=-.53+.49*walk
	son.visible=walk<.89 and (route!=2 or t>=25.2)
	son.act(t,.41+.42*duck,-.16,sin(walk*57))
	for s in [-1,1]:son.reach(s,son.to_global(Vector3(.27*s,.84+.43*wave,.23*s*sin(walk*57)-.15-.32*wave)))
	var hero=g.avatar
	var cross=smoothstep(12.,19.7,t) if lost else smoothstep(48.,55.,t)
	var leave=smoothstep(48.,55.,t) if lost else 0.
	var brace=smoothstep(12.,17.,t)-smoothstep(25.,29.,t) if not lost else smoothstep(21.,24.,t)-smoothstep(31.,35.,t)
	var distance=3.18*cross+2.1*leave if lost else 5.5*cross
	hero.global_position=to_global(Vector3(1.15-.65*cross-.26*brace,0,-.13-distance-.42*brace*(1 if not lost else -1)))
	hero.rotation.y=1.47*(1.-smoothstep(10.,13.,t))+(PI*(smoothstep(18.,21.,t)-smoothstep(46.,49.,t)) if lost else 1.33*(smoothstep(26.,31.,t)-smoothstep(44.,48.,t)))
	hero.visible=distance<4.62
	hero.animate('idle',0,t)
	hero.helm.rotation.x-=.24*draw+.2*duck
	var stride=sin(distance*TAU/.98)
	for i in 2:
		var a=stride*(1.-2*i)
		hero.legs[i].rotation.x+=.33*a
		hero.knees[i].rotation.x-=.25*maxf(a,0)
	var offer=brace if route==2 else 0.
	var hand=Vector3(.25,-.006,-.19).lerp(Vector3(.14,.36,-.51),offer)
	var request=Vector3(-.32,-.045,-.13).lerp(Vector3(-.16,.41,-.56),brace)
	hero._grip(hand,Basis.from_euler(Vector3(-.42+.45*offer,-1.21*(1.-offer),.07)),offer,request)
	var edge=hero.blade
	for i in toll.size():
		var q=clampf((t-20.-i*.039)/2.4,0.,1.)
		var start=to_local(edge.to_global(Vector3(0,-.125,-.34-i*.02)))
		if paid:start=to_local(hero.hands_rig[1].global_position)
		toll[i].position=start.lerp(Vector3(.42*sin(i*3),.04,-4.48),q)+Vector3(.67*sin(12*i),.48+.073*(i%8),0)*sin(PI*q)
		toll[i].rotation=Vector3(i+q*13,q*6,i*1.31)
		toll[i].visible=q>0 and q<1
	lamp.light_energy=2.+(0. if lost else 1.8*sin(PI*smoothstep(19.9,24.,t)))
	var camera:Camera3D=g.camera
	camera.near=.027
	var head=to_local(kit.rig.head.global_position)
	var eye:Vector3
	var aim:Vector3
	var lens=36.
	if t<5.8:
		eye=Vector3(-2.5+t*.36,1.2+.17*t,6.6-t*.46);aim=Vector3(0,1.3,-.52)
	elif t<10.8:
		eye=head+Vector3(1.34-.09*(t-6),.093,.72);aim=head-U*.075;lens=26.
	elif t<15.4:
		eye=Vector3(.19,1.55,1.34);aim=to_local(hero.global_position)+U*1.5;lens=31.
	elif t<21.8:
		if lost:
			eye=Vector3(-.94,.43,-1.19);aim=Vector3(.39,1.17,-2.97);lens=52.
		elif paid:
			eye=Vector3(-.33,1.27,-2.13+.043*(t-16));aim=to_local(hero.hands_rig[1].global_position)+F*.17;lens=36.
		else:
			eye=Vector3(-.92,1.63,-1.81+.08*(t-16));aim=to_local(edge.global_position)+F*.69;lens=32.
	elif t<25.2:
		if lost:
			eye=Vector3(1.65,.71,1.6);aim=Vector3(.22,1.3,-2.66);lens=42.
		else:
			eye=Vector3(-.61,.67,-.96);aim=Vector3(.39,1.21,-2.48);lens=50.
	elif t<29.5:
		eye=head+Vector3(.97,.136,.46);aim=head-U*.09;lens=34.
	elif t<34.:
		eye=Vector3(-.32,1.4,-1.31) if lost else Vector3(1.65,1.94,2.25);aim=Vector3(.25,1.49,-2.94) if lost else Vector3(-.31,1.25,-1.47);lens=31. if lost else 39.
	elif t<38.7:
		eye=Vector3(1.37,1.5,1.18-.11*(t-34));aim=Vector3(-.49,1.15,.29);lens=32.
	elif t<43.7:
		var p=book.global_transform
		eye=to_local(p*Vector3(.04-.016*(t-39),.68,.31));aim=to_local(p.origin);lens=34.
	elif t<48.:
		eye=head+Vector3(1.1,.08,.34-.085*(t-44));aim=head-U*.04;lens=26.
	elif lost:
		eye=Vector3(3.1,1.28+.24*(t-48),4.76+.19*(t-48));aim=Vector3(-.37,1.18,-1.3+away*2.4);lens=45.
	else:
		eye=Vector3(2.7-.21*(t-48),1.4+.29*(t-48),5.2-.46*(t-48));aim=Vector3(0,1.42,-1.38-.34*(t-48));lens=45.
	camera.fov=lens
	camera.global_position=to_global(eye)
	camera.look_at(to_global(aim))

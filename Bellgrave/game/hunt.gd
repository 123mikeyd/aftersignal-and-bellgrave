extends Node3D

# The hunt. Author in a common two-unit space, then scale the rig,
# never the gameplay node. Each pivot owns a single vertex-painted surface.
var kind := 0
const HEIGHT = [1.9, 1.3, 2.0]
const IRON = Color("484750bc")
const EDGE = Color("999797cb")
const GOLD = Color("ba8849cf")
const BRASS = Color("795236bf")
const BLACK = Color("17131c33")
const WOOL = Color("30253222")
const RED = Color("74202a20")
const GORE = Color("ac382f30")
const IVORY = Color("dcc39a32")
const BONE = Color("a58c7032")
const EYE = Color("ff2f0cff")
const ZERO = Vector3.ZERO
const UP = Vector3.UP
const F = Vector3.FORWARD
const X = Vector3.RIGHT
static var library := {}
static var finish: ShaderMaterial
var rig := {}
var origin := {}
var base: Node3D
var part: MeshInstance3D
var surface: SurfaceTool
var recipe: Array

func _ready() -> void:
    base = Node3D.new()
    add_child(base)
    base.scale = Vector3.ONE * HEIGHT[kind] / 2.0
    if library.has(kind):
        for r in library[kind]:
            _pivot(r[0],r[1],r[2])
            part.mesh = r[3]
    else:
        if not finish:
            finish = ShaderMaterial.new()
            finish.shader = Shader.new()
            finish.shader.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 point;
void vertex(){point=VERTEX;}
void fragment(){
 vec3 n=normalize(NORMAL);
 if(!FRONT_FACING) n=-n;
 NORMAL=n;
 float metal=step(.57,COLOR.a)*(1.-step(.95,COLOR.a));
 float grain=fract(sin(dot(floor(point*310.),vec3(13.51,57.73,41.23)))*4189.);
 float rim=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
 vec3 pigment=pow(COLOR.rgb,vec3(1.85));
 float streak=sin((point.x+point.z*.63+point.y*.41)*390.+grain*.78);
 float hatch=1.-.27*step(.65,streak)*(1.-smoothstep(.1,.62,n.y));
 ALBEDO=pigment*(.85+.31*grain)*hatch;
 METALLIC=.57*metal;
 ROUGHNESS=.81-.42*metal+.14*grain;
 EMISSION=pigment*(.16+rim*(.27+.27*metal)+step(.95,COLOR.a)*3.);
}
"""
        match kind:
            0: _penitent()
            1: _raven()
            2: _seer()
        _flush()
        library[kind] = recipe
    animate("idle",0,0)

func _pivot(id:String, parent:String, at:Vector3) -> void:
    part = MeshInstance3D.new()
    part.name = id
    rig[id] = part
    origin[id] = at
    if parent.is_empty(): base.add_child(part)
    else: rig[parent].add_child(part)
    part.position = at - origin.get(parent,ZERO)

func _flush() -> void:
    if surface:
        part.mesh = surface.commit()
        recipe.back().append(part.mesh)
        surface = null

func _begin(id:String, parent:String, at:Vector3) -> void:
    _flush()
    _pivot(id,parent,at)
    recipe.append([id,parent,at])
    surface = SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    surface.set_material(finish)

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color) -> void:
    var normal := (c-a).cross(b-a).normalized()
    if normal == ZERO: return
    var off:Vector3 = origin[part.name]
    var shade := .88 + .11*normal.y + .06*sin(a.x*92+a.y*34+a.z*67)
    surface.set_color(Color(col.r*shade,col.g*shade,col.b*shade,col.a))
    surface.set_normal(normal)
    surface.add_vertex(a-off)
    surface.add_vertex(b-off)
    surface.add_vertex(c-off)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color) -> void:
    _tri(a,b,c,col)
    _tri(a,c,d,col)

# Rows: height, lateral/depth radii, optional forward displacement.
func _lathe(center:Vector3,rows:Array,col:Color,n:=12,fold:=0.0) -> void:
    var last := PackedVector3Array()
    for row in rows:
        var ring := PackedVector3Array()
        for j in n:
            var u := TAU*j/n
            var r := 1.0-fold*(j%2)
            ring.append(center+Vector3(sin(u)*row[1]*r,row[0],-cos(u)*row[2]*r-(row[3] if row.size()>3 else 0.0)))
        if last.size():
            for j in n: _quad(last[j-1],last[j],ring[j],ring[j-1],col)
        last=ring

func _oval(c:Vector3,w:float,h:float,d:float,col:Color,n:=9) -> void:
    _lathe(c,[[-h,0,0],[-h*.62,w*.78,d*.78],[0,w,d],[h*.68,w*.74,d*.74],[h,0,0]],col,n)

func _rod(a:Vector3,b:Vector3,w:float,v:float,col:Color,n:=7) -> void:
    var axis := (b-a).normalized()
    var u := axis.cross(UP if absf(axis.y)<.9 else X).normalized()
    var side := axis.cross(u)
    var last := u
    for j in range(1,n+1):
        var angle := TAU*j/n
        var k := u*cos(angle)+side*sin(angle)
        _quad(a+last*w,b+last*v,b+k*v,a+k*w,col)
        last=k

func _line(points:Array,width:float,col:Color,tip:=false,n:=6) -> void:
    for j in range(1,points.size()):
        var k := float(j)/(points.size()-1)
        _rod(points[j-1],points[j],width*(1.-(k-1./(points.size()-1)) if tip else 1.),width*(1.-k if tip else 1.),col,n)

func _loop(c:Vector3,u:Vector3,v:Vector3,w:float,col:Color,n:=16) -> void:
    var a := c+u
    for j in range(1,n+1):
        var b := c+u*cos(TAU*j/n)+v*sin(TAU*j/n)
        _rod(a,b,w,w,col,5)
        a=b

func _chain(a:Vector3,b:Vector3,sag:float,count:int) -> void:
    for j in count:
        var f := (j+.5)/count
        var axis := (b-a)-UP*4*sag*(1-2*f)
        var side := axis.normalized().cross(F).rotated(axis.normalized(),1.15*(j%2))
        _loop(a.lerp(b,f)-UP*4*sag*f*(1-f),axis*.73/count,side*.026,.009,EDGE if j%3 else BRASS,8)

# Ridged, double edged planes: feathers, lances and sabre.
func _blade(a:Vector3,b:Vector3,span:Vector3,col:Color) -> void:
    var m := a.lerp(b,.32)
    var keel := span.cross(b-a).normalized()*span.length()*.33
    for side:int in [-1,1]:
        var ridge := m+keel*side
        for s:int in [-1,1]:
            var edge := m+span*s
            _tri(a,edge,ridge,col)
            _tri(ridge,edge,b,col if s==1 else col.darkened(.27))

func _leg(s:int) -> void:
    var w := .074
    var hip := Vector3(.113*s,.93,0)
    var knee := Vector3((.156)*s,.495,-.084+s*.043)
    var ankle := Vector3((.186)*s,.105,s*.068)
    _begin("leg"+str(s),"body",hip)
    _rod(hip,knee,w*1.32,w*.72,BONE if kind==0 else BLACK)
    _begin("shin"+str(s),"leg"+str(s),knee)
    _rod(knee,ankle,w,w*.57,IRON)
    _oval(knee,w*1.18,w*1.34,w*1.18,IRON)
    _blade(knee+UP*.088+F*w,knee-UP*.255+F*w,X*w*.74,EDGE)
    for f in [.18,.8,.91]:
        var c := knee.lerp(ankle,f)
        _rod(c,c+UP*.027,w*(1.08-.43*f),w*(1.09-.43*f),BRASS)
    _lathe(ankle,[[-.105,0,0],[-.105,w*1.15,.15,.052],[-.058,w*1.16,.164,.06],[.033,w*.74,.092],[.048,0,0]],IRON)
    for i in 3: _oval(ankle+F*(.073+i*.041)-UP*(.018+i*.013),w*1.1,.047,.059,IRON if i!=2 else BRASS)

const HIDE = Color("b9796130")
const WINE = Color("4d13242e")
const ASH = Color("73607139")
const INK = Color("100e1830")
const PLUME = Color("30344b30")
const FLAME = Color("ff650eff")

# Bladed cartwheel lashed across the scapulae.
func _penitent() -> void:
    _begin("body","",UP*.96)
    _lathe(ZERO,[[.84,.14,.13],[1,.161,.14],[1.16,.163,.133],[1.38,.31,.2],[1.51,.319,.174],[1.62,.123,.123],[1.69,0,0]],RED)
    for s:int in [-1,1]:
        var x := X*s
        _oval(x*.14+UP*1.444+F*.112,.161,.108,.112,HIDE)
        _line([x*.278+UP*1.514,x*.13+UP*1.638,UP*1.641+F*.113],.104,HIDE,true)
        for i in 5:
            var a := UP*(1.38-.046*i)
            var w := .293-.025*i
            _line([a-F*.122,a+x*w,a+x*w*.73+F*.151-UP*.056,a+x*.034+F*(.2-.012*i)-UP*.095],.026,BONE,true)
        for i in 4:
            var a := UP*(1.518-.041*i)+x*(.231-.047*i)+F*.218
            _blade(a+x*.04,a-x*.09-UP*.103,x*.018,GORE)
        _line([x*.31+UP*1.54,x*.168+UP*1.391+F*.226,UP*1.277+F*.201,-x*.176+UP*1.05],.028,BLACK)
        _chain(x*.39+UP*1.59-F*.214,x*.091+UP*1.282+F*.217,.092,13)
    _loop(UP*1.277+F*.219,X*.062,UP*.067,.014,GOLD)
    _lathe(ZERO,[[.931,.207,.188],[1.018,.194,.174],[1.073,.171,.161]],IRON)
    for i in 20:
        var u := F.rotated(UP,TAU*i/20)
        var v := u.rotated(UP,.34)
        var a := UP*.966+u*.198
        var b := UP*(.572+.139*sin(i*5.3))+u*.278
        _quad(a,UP*.966+v*.2,b+(v-u)*.272,b,WINE if i%2 else RED)
        _tri(b,b+(v-u)*.272,b-UP*(.069+.084*cos(i*3.)),RED)
        _oval(a+UP*.04,.016,.019,.019,GOLD,5)
    _begin("wheel","body",UP*1.318-F*.259)
    var c:Vector3 = origin.wheel
    _loop(c,X*.579,UP*.579,.064,BRASS,32)
    for r in [.531,.627]: _loop(c,X*r,UP*r,.027,IRON,32)
    _rod(c+F*.19,c-F*.185,.125,.103,IRON)
    _oval(c-F*.179,.09,.09,.067,GOLD)
    for i in 16:
        var u := UP.rotated(F,i*TAU/16)
        _rod(c+u*.065,c+u*.56,.032,.024,BRASS)
        _oval(c+u*.58+F*.06,.023,.023,.015,GOLD,6)
        _blade(c+u*.599,c+u*(.78 if i%2 else .722)+u.cross(F)*.066,u.cross(F)*.05,EDGE)
    _begin("head","body",UP*1.565+F*.094)
    c=UP*1.715+F*.177
    _lathe(c,[[-.187,.123,.101],[-.09,.152,.128],[.069,.158,.154],[.185,.09,.1,-.026],[.321,0,0,-.129]],WINE,18,.095)
    _lathe(c,[[-.16,.041,.04,.113],[-.066,.113,.09,.087],[.093,.129,.104,.065],[.129,0,0,.072]],IRON)
    for s:int in [-1,1]:
        var x := X*s
        var a := c+F*.171+x*.006
        _blade(a,a+x*.133+UP*.06-F*.045,UP*.027,INK)
        _blade(a+F*.009,a+x*.093+UP*.033-F*.016,UP*.009,EYE)
        for j in 3:
            var b := c+x*(.013+.023*j)+F*(.183-.009*j)
            _blade(b-UP*.023,b-UP*(.14-.016*j)-F*.015,x*.009,INK)
    _loop(c+UP*.105,X*.154,F*.162,.015,BRASS)
    for i in 13:
        var u := F.rotated(UP,i*TAU/13)
        _rod(c+UP*.102+u*.145,c+UP*(.19+.041*sin(i*5))+u*.207,.021,0,BONE)
    for s:int in [-1,1]:
        _leg(s)
        var x := X*s
        var a := x*.309+UP*1.468
        var b := a+x*.124-UP*.351
        var h := b+F*.199-UP*.285
        _begin("arm"+str(s),"body",a)
        _oval(a,.152,.137,.159,HIDE)
        _rod(a,b,.121,.068,RED)
        for i in 5:
            var u := F.rotated(UP,i*TAU/5)
            _line([a+u*.07,a.lerp(b,.51)+u*.107,b+u*.056],.041,HIDE,true)
        for i in 3:
            var v := a+x*.114-UP*.052*i
            _rod(v,v+x*(.154-i*.021)+UP*(.144-i*.052),.039,0,BONE)
        _begin("hand"+str(s),"arm"+str(s),b)
        _oval(b,.083,.085,.082,BONE)
        _rod(b,h,.106,.056,HIDE)
        for i in 5:
            var v := b.lerp(h,.31+i*.13)
            _rod(v,v+(h-b)*.11,.101-.007*i,.098-.007*i,IRON if i%2 else BRASS)
        _oval(h,.091,.091,.099,RED)
        for i in 4: _oval(h+F*(.036*i-.052)+x*.058,.042,.062,.024,HIDE,6)
        if s==1:
            _cleaver(h)
        else:
            _begin("lash","hand-1",h)
            for i in 3:
                var v := h+x*(.088+.109*i)-UP*(.673-.083*i)+F*(.14+.05*i)
                _chain(h,v,.018,10)
                _blade(v+UP*.06,v-UP*.144,X*.043,EDGE)

func _cleaver(h:Vector3) -> void:
    var u := (F+X*.34-UP*.34).normalized()
    var v := (-UP-X*.55).slide(u).normalized()
    var n := v.cross(u)
    var a := h+u*.221
    _rod(h-u*.222,a,.03,.03,BRASS)
    _loop(h-u*.227,u*.051,v*.05,.016,GOLD)
    _rod(a-v*.144,a+v*.182,.034,.032,BRASS)
    # Broad spine, chipped bevel and clipped butcher's toe.
    var profile := [[0,.123],[.14,.204],[.31,.226],[.337,.181],[.35,.228],[.61,.262],[.64,.233],[.651,.267],[.78,.276],[.883,.174],[.916,-.105]]
    for i in range(1,profile.size()):
        var l:Vector3 = a+u*profile[i-1][0]
        var r:Vector3 = a+u*profile[i][0]
        var e:Vector3 = l+v*profile[i-1][1]
        var f:Vector3 = r+v*profile[i][1]
        for s:int in [-1,1]:
            var z := n*s*.026
            var m := l.lerp(e,.76)+z
            var o := r.lerp(f,.76)+z
            _quad(l-v*.105+z,r-v*.105+z,o,m,IRON)
            _quad(m,o,f,e,EDGE if i!=8 else GORE)
        _quad(l-v*.105-n*.026,r-v*.105-n*.026,r-v*.105+n*.026,l-v*.105+n*.026,BRASS)
    for i in 7:
        var b := a+u*(.072+.115*i)-v*.055
        for s:int in [-1,1]:
            var face := b+n*.028*s
            _oval(face,.018,.018,.018,GOLD,6)
            _blade(face+v*.034,face+v*(.144+.046*sin(i*3.4)),u*.016,BLACK)
            _rod(face-u*.057-v*.026,face+u*.058-v*.026,.006,.006,BRASS,4)

func _raven() -> void:
    _begin("body","",UP*1.16)
    var meat := Color("a2364030")
    _oval(Vector3(0,1.266,-.372),.384,.502,.669,meat,14)
    _oval(Vector3(0,1.249,.252),.26,.293,.604,RED)
    _oval(Vector3(0,1.239,.697),.338,.34,.411,meat)

    for i in 15:
        var c := Vector3(0,1.726-.21*smoothstep(4,11,i),-.676+i*.111)
        _oval(c,.088,.086,.091,BONE)
        _rod(c,c+Vector3(0,.174-i*.009,.175),.071,0,IVORY)
    for s:int in [-1,1]:
        var side := X*s
        for k in 6:
            var a := Vector3(.216*s,1.46-.057*k,.72)
            _line([a,a+side*.121+F*.153-UP*.061,Vector3(.279*s,1.43-.061*k,.307),Vector3(.246*s,1.395-.051*k,.065)],.023,GORE if k%2 else BONE,true)
        for i in 8:
            var c := Vector3(0,1.67-i*.019,-.65+.104*i)
            var w := .409-.006*(i-3)*(i-3)
            _line([c,c+side*w*.73-UP*.105,c+side*w-UP*.387,c+side*w*.78-UP*.636+F*.099,c+side*.094-UP*.856+F*.14],.041,IVORY,true)
    for s:int in [-1,1]:
        var side := X*s
        for j in 2:
            var a := side*.309+UP*1.32+F*(.647-j*1.328)
            var b := a-UP*.548+F*(-.154+j*.447)
            var c := b-UP*.416+F*(.153-j*.53)
            var paw := c-UP*.247+F*(.171+s*.043)
            var id := str(s)+str(j)
            _begin("leg"+id,"body",a)
            _oval(a,.211,.335,.301,meat)
            _rod(a,b,.196,.093,RED)
            for k in 4:
                _line([a+UP*.17+side*.165+F*(k-2)*.068,a+side*.221-UP*.104+F*(k-2)*.061,b+side*.092],.028,GORE if k%2 else BONE,true)
            _begin("shin"+id,"leg"+id,b)
            _oval(b,.109,.117,.118,BONE)
            _rod(b,c,.105,.058,meat)
            _rod(c,paw,.069,.104,BONE)
            _oval(paw,.135,.105,.175,RED)
            for i in 3:
                var v := paw+X*(i-1)*.079+F*.103
                _rod(v,v+F*.157-UP*.089,.054,0,IVORY)
    var tail := Vector3(0,1.389,.89)
    _begin("tail","body",tail)
    _line([tail,tail-F*.41-UP*.106,tail-F*.83-UP*.446,tail-F*1.23-UP*.327],.105,RED,true)
    for i in 9:
        var a := tail-F*(.05*i)
        _blade(a,a-F*(.907-.023*i)+X*(i-4)*.073-UP*(.166+.035*i),X*.119,PLUME if i%2 else INK)
    for s:int in [-1,1]:
        var x := X*s
        var a := UP*1.537+x*.258+F*.641
        _begin("wing"+str(s),"body",a)
        for row in 3:
            for i in 10:
                var b := a+UP*(.146-.033*i)+x*(.017*i+.061*row)-F*.032*i
                var end := b-F*(1.22-.332*row-.052*i)+UP*(.31-.073*i)+x*(.304-.009*i)
                _blade(b,end,UP*.117+x*.043,PLUME if (i+row)%2 else INK)
                _rod(b+x*.031,end,.013,0,ASH)
    var c := UP*1.342+F*1.104
    _begin("head","body",c-F*.259)
    _oval(c-F*.185,.319,.362,.438,INK)
    _oval(c,.262,.268,.312,PLUME,14)
    for i in 9:
        var u := UP.rotated(F,(i-4)*.41)
        _blade(c+u*.131,c+u*(.535-.037*absf(i-4))-F*.575,u.cross(F)*.115,INK if i%2 else PLUME)
    for s:int in [-1,1]:
        var x := X*s
        _blade(c+x*.107,c+x*.361+UP*.493-F*.244,x*.114,INK)
        _blade(c+x*.129+F*.029,c+x*.34+UP*.455-F*.205,x*.058,RED)
        var eye := c+x*.193+F*.186+UP*.021
        _oval(eye,.098,.103,.101,INK)
        _oval(eye+F*.079+x*.039,.054,.033,.041,FLAME)
        _blade(eye-x*.134+F*.153,eye+x*.178+UP*.188-F*.102,UP*.063,IVORY)
        for i in 6:
            var a := c+x*.209+F*.138-UP*(.043+.043*i)
            _blade(a,a+x*.172-F*(.46-i*.035)-UP*(.039+i*.045),UP*.074,PLUME if i%2 else INK)
        for i in 8:
            var a := c+x*(.174-i*.014)+F*(.177+i*.049)-UP*(.101+.011*i)
            _rod(a,a-UP*(.123 if i!=2 else .211)-F*.02,.032,0,IVORY)
    # Hooked upper bill with a pale dorsal carina.
    var last := []
    for row in [[.106,.217,.154,-.116],[.355,.163,.133,-.14],[.59,.094,.027,-.19],[.704,.039,-.11,-.224],[.695,0,-.356,-.356]]:
        var a:Vector3 = c+F*row[0]
        var ring := [a+UP*row[2],a+X*row[1]+UP*row[3],a-X*row[1]+UP*row[3]]
        if last:
            for j in 3: _quad(last[j-1],last[j],ring[j],ring[j-1],BONE if j!=2 else RED)
            _rod(last[0],ring[0],.022,.009,IVORY)
        last=ring
    _begin("jaw","head",c-UP*.142)
    var tip := c+F*.63-UP*.242
    _rod(c-UP*.19,tip,.141,.036,RED)
    for s:int in [-1,1]:
        var a := c+X*.174*s-UP*.151
        _rod(a,tip,.069,.029,INK)
        for i in 8:
            var v := a.lerp(tip,.26+.091*i)
            _rod(v,v+UP*.091,.027,0,IVORY)

# Cinder widow: scalloped mantle and a votive suspended between split palms.
func _seer() -> void:
    _begin("body","",UP*.96)
    _lathe(ZERO,[[.184,.27,.24],[.84,.167,.16],[1.16,.136,.122],[1.46,.236,.163],[1.63,.124,.103]],BLACK,24,.14)
    for i in 32:
        var u := F.rotated(UP,TAU*i/32)
        var v := u.rotated(UP,.218)
        var a := UP*1.55+u*.177
        var b := UP*1.11+u*(.166+.027*(i%2))
        var h := UP*(.18+.14*sin(i*2.81)+.183*maxf(0,-u.z))+u*(.37+.04*(i%2))-F*.114
        var w := v-u
        var col := WINE if i<3 or i>29 else (PLUME if i%2 else INK)
        _quad(a,a+w*.193,b+w*.199,b,col)
        _quad(b,b+w*.199,h+w*.41,h,col)
        _tri(h,h+w*.41,h-UP*.174-F*.127,col)
        if i%4==0: _line([a,b,h],.009,BRASS,true)
        var m := UP*(1.25+.115*cos(i*4.13))+u*.321
        _quad(a+UP*.078,a+w*.23+UP*.078,m+w*.42,m,ASH if i%2 else WOOL)
        _blade(m+UP*.166,m-UP*.196,w*.27,WOOL)
        _rod(m,m+w*.41,.011,.009,GOLD)
    for s:int in [-1,1]:
        var x := X*s
        _chain(x*.25+UP*1.514+F*.133,UP*1.3+F*.32,.046,8)
        for i in 5:
            var a := UP*(1.134-.134*i)+F*(.208+.019*i)
            _line([a,x*(.096+.015*i)+a+UP*.093,a-UP*.068],.008,GOLD,true)
    _loop(UP*1.309+F*.319,X*.066,UP*.076,.012,GOLD)
    _blade(UP*1.37+F*.334,UP*1.237+F*.334,X*.024,FLAME)
    var c := UP*1.708+F*.084
    _begin("head","body",c-UP*.181)
    _lathe(c,[[-.236,.267,.19,-.035],[-.066,.189,.167],[.105,.171,.164],[.206,.096,.118,-.063],[.256,0,0,-.205]],ASH,24,.117)
    _oval(c+F*.111,.141,.187,.101,INK,16)
    for s:int in [-1,1]:
        var x := X*s
        _line([c+UP*.154+F*.112,c+x*.132+UP*.069+F*.164,c+x*.157-UP*.136+F*.166,c+x*.222-UP*.358+F*.211],.028,IVORY,true)
        _blade(c+F*.216,c+x*.119+UP*.053+F*.175,UP*.016,FLAME)
        for i in 3:
            var a := c+x*(.028+i*.035)+F*(.218-.012*i)
            _blade(a,a-UP*(.242-.046*i)+F*.017,x*.019,BONE)
        var a := c+x*.125+UP*.081
        var b := a+x*.176+UP*.047-F*.057
        var e := b+x*.127+UP*.136-F*.04
        _line([a,b,e,e+x*.065+UP*.143,e+x*.034+UP*.243+F*.095],.056,BONE,true,9)
        _line([b,b-x*.021+UP*.131,b-x*.087+UP*.224+F*.055],.032,IVORY,true)
        _line([e,e+x*.128+UP*.059,e+x*.197+UP*.178],.026,IVORY,true)
        _line([a,a+x*.091+UP*.169+F*.082,a+x*.069+UP*.261+F*.132],.034,BONE,true)
        _rod(e,e-UP*.196,.005,.005,GOLD)
        _blade(e-UP*.177,e-UP*.298,x*.029,FLAME)
    _blade(c+UP*.139+F*.195,c-UP*.016+F*.222,X*.025,GOLD)
    _oval(c+UP*.075+F*.213,.015,.032,.014,FLAME)
    for s:int in [-1,1]:
        _leg(s)
        var x := X*s
        var a := UP*1.463+x*.233
        var b := a+x*.127-UP*.321
        var h := b+F*.338+UP*.028-x*.084
        _begin("arm"+str(s),"body",a)
        _rod(a,b,.093,.135,WOOL)
        for i in 9:
            var u := F.rotated(UP,TAU*i/9)
            _blade(a+u*.073,b+u*.164-UP*(.297+.164*sin(i*5)),u.cross(UP)*.098,PLUME if i%2 else BLACK)
        _begin("hand"+str(s),"arm"+str(s),b)
        _rod(b,h,.064,.031,BONE)
        for i in 5:
            var v := b.lerp(h,.22+.121*i)
            _rod(v,v+F*.032,.074-.007*i,.073-.007*i,BRASS if i%2 else IRON)
        _oval(h,.053,.038,.085,IVORY)
        for i in 5:
            var v := h+X*(i-2)*.021+F*.042
            _line([v,v+F*.082+X*(i-2)*.019,v+F*.124+UP*.08-X*.023*s],.017,IVORY,true)
        c=h+UP*.175+F*.041
        _begin("coal"+str(s),"hand"+str(s),c)
        _loop(c,X*.09,UP*.104,.008,GOLD)
        _loop(c,F*.095,UP*.111,.007,BRASS)
        _oval(c,.047,.069,.047,FLAME)
        for j in 7:
            var u := F.rotated(UP,TAU*j/7)
            _blade(c+u*.041-UP*.035,c+u*.071+UP*(.138+.072*sin(j*4)),u.cross(UP)*.019,EYE)

# Seekable animation: no time-integrated state or changes to the owner's transform.
func animate(pose:String,p:float,t:float) -> void:
    if not base: return
    p=clampf(p,0,1)
    var run := float(pose=="run")
    var wind := smoothstep(0,1,p) if pose=="wind" else 0.
    var hit := 0.
    if pose=="strike":
        wind=1.-smoothstep(0,.32,p)
        hit=smoothstep(0,.33,p)*(1.-smoothstep(.41,1,p))
    var hurt := sin(PI*pow(p,.61)) if pose=="hurt" else 0.
    var dead := smoothstep(0,1,p) if pose=="dead" else 0.
    var breath := sin(t*(4.6 if kind==1 else 2.55))*(1.-dead)
    var phase := t*(13. if kind==1 else 10.)
    var step := sin(phase)*run
    var dog := kind==1
    var lift := .011*breath+.067*absf(step)-.042*wind-.024*hit
    var twist := (.49*wind-.46*hit) if kind==0 else .08*step
    var pitch := .019*breath-.099*run+.18*wind-.325*hit+.36*hurt
    if kind==2:
        pitch=.016*breath-.089*run+.05*hit+.26*hurt
        lift*=.5
    if dog: pitch*=.42
    var body:Node3D=rig.body
    body.position=origin.body+UP*(lift-dead*(.8 if dog else .746))+F*(.217*hit-.131*wind-.16*hurt)
    body.rotation=Vector3(pitch+dead*(0. if dog else 1.49),twist,.085*hurt+dead*(1.43 if dog else .14))
    rig.head.rotation=Vector3(-pitch*.73-.16*wind+.18*hurt+.25*dead,-twist*.74+.07*sin(t*1.31)*(1-dead),.064*breath)
    if dog: rig.jaw.rotation.x=-.18-.063*breath-.62*wind+.16*hit
    for s:int in [-1,1]:
        var key := str(s)
        for j in (2 if dog else 1):
            var id := key+str(j) if dog else key
            var stride := step*s*(1.-j*2.)
            var bend := maxf(0.,-cos(phase)*s*(1.-j*2.))*run
            rig["leg"+id].rotation=Vector3(.54*stride+.21*bend-pitch+.28*wind+.17*hit,-twist,.1*s*dead)
            rig["shin"+id].rotation.x=-.72*bend-.54*wind-.34*hit
        if dog:
            rig["wing"+key].rotation=Vector3(.083*breath-.13*run-.21*wind+.21*hit,s*(.052*breath+.28*wind+.17*hit),s*(.092*step+.44*wind-.18*hit))
            continue
        var arm := Vector3(-.34*step*s+.045*breath+.38*hurt,0,s*(.073+.09*hurt))
        var hand := Vector3(.054*breath,0,0)
        if kind==2:
            arm=Vector3(.06*breath+.36*wind+.91*hit-.49*dead,s*(-.53*wind+.12*hit),s*(.125+.51*wind-.13*hit))
            hand.x=.11*breath+.54*wind-.66*hit
            var coal:Node3D=rig["coal"+key]
            coal.position=origin["coal"+key]-origin["hand"+key]+UP*.026*breath+F*.18*hit
            coal.rotation.y=s*t*2.2
            coal.scale=Vector3.ONE*maxf(.001,(1.+.6*wind-.91*hit)*(1.-dead))
        elif s==1:
            arm.x+=1.69*wind+.85*hit+.24*run
            arm.y=-.11-.42*wind+.75*hit
            hand.x+=.41*wind-.23*hit
        else:
            arm.x+=.48*wind-.32*hit
            rig.lash.rotation=Vector3(-arm.x+.26*step+.12*breath,0,.07*breath)
        rig["arm"+key].rotation=arm
        rig["hand"+key].rotation=hand
    if dog: rig.tail.rotation=Vector3(.11*breath+.14*step-.42*wind,.34*sin(t*4.)*(1.-dead),0)
    if kind==0: rig.wheel.rotation.z=.04*breath+.13*step-.39*wind+.27*hit

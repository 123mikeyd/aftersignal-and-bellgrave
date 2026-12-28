extends Node3D
## AfterSignal character presenter. Local feet origin, forward -Z. No gameplay or clock ownership.
## Each rigid island is baked to one vertex-colored mesh and shared by later actors of that ID.

const INK = "192037"
const BONE = "efe4c9"
const GOLD = "f6c35b"
const MINT = "85ffdd"
const INDIGO = "393160"
const ROSE = "ff769e"
const STEEL = "586782"
const PETROL = "1f4c56"
const RUST = "b75a42"
const LIGHTNING = "a8efff"
const BOOT = "222637"
const PALETTES = {
    "hasanabi":["314964","323547","b97455","c65343",1.12],
    "ludwig":["784bc4","512b80","e2a8ac","ffd977",1.0],
    "pokimane":["653761","322b4c","c2827d","e77dae",1.0],
    "mizkif":["243947","2a3747","eee2ce","65caac",1.02],
    "warden":["485966","303848","b3bdbe","dc9855",1.27],
    "husk":["655344","464039","cfad83","d78043",1.0],
    "sentinel":["527f80","293b49","85e9cd","d0b56b",1.19],
    "choir":["43304d","2a2639","f6e1bb","c79362",1.17]}
static var _mesh_bank: Dictionary = {}
static var _paint: StandardMaterial3D
var who := ""
var rig: Node3D
var bones := {}
var _surfaces := {}
var height_scale := 1.0
var _rest := {}

func setup(id: String) -> void:
    if is_instance_valid(rig):
        remove_child(rig)
        rig.free()
    who = id if id == "kaya" or PALETTES.has(id) else "husk"
    bones.clear(); _surfaces.clear(); _rest.clear()
    rig = Node3D.new(); rig.name = "CastVisual"; add_child(rig)
    if _paint == null:
        _paint = StandardMaterial3D.new()
        _paint.vertex_color_use_as_albedo = true
        _paint.vertex_color_is_srgb = true
        _paint.roughness = 0.76
        _paint.cull_mode = BaseMaterial3D.CULL_DISABLED
    height_scale = 1.0 if who == "kaya" else float(PALETTES[who][4])
    rig.scale = Vector3.ONE * height_scale
    if who == "kaya": _build_dog()
    else: _build_cast()
    for n: Node3D in _surfaces:
        var key := who + "/" + String(n.name)
        if not _mesh_bank.has(key):
            var st: SurfaceTool = _surfaces[n]
            _mesh_bank[key] = st.commit()
        var inst := MeshInstance3D.new()
        inst.mesh = _mesh_bank[key]; inst.material_override = _paint
        n.add_child(inst)
    _surfaces.clear()
    pose("idle",0.0)

func joint(label: String, parent: Node3D, at: Vector3) -> Node3D:
    var n := Node3D.new(); n.name = label; n.position = at; parent.add_child(n)
    bones[label] = n; _rest[label] = at
    return n

func tri(n: Node3D, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
    if not _surfaces.has(n):
        if _mesh_bank.has(who + "/" + String(n.name)): _surfaces[n] = null
        else:
            var tool := SurfaceTool.new(); tool.begin(Mesh.PRIMITIVE_TRIANGLES); _surfaces[n] = tool
    var st: SurfaceTool = _surfaces[n]
    if st == null: return
    var norm := (b-a).cross(c-a).normalized()
    if norm.length_squared() < 0.1: return
    for p: Vector3 in [a,c,b]:
        st.set_color(col); st.set_normal(norm); st.add_vertex(p)

# Low-poly lathe with eased crown and tucked base. Size arguments are radii.
func jewel(n: Node3D, pos: Vector3, rad: Vector3, color: String, sides: int = 8) -> void:
    var c := Color(color)
    var profile := [Vector2(-1,.28),Vector2(-.62,.82),Vector2(.12,1),Vector2(.70,.82),Vector2(1,.34)]
    for i in sides:
        var a := TAU*(i+.5)/sides
        var b := a + TAU/sides
        var ea := Vector3(cos(a)*rad.x,0,sin(a)*rad.z)
        var eb := Vector3(cos(b)*rad.x,0,sin(b)*rad.z)
        for j in 4:
            var lo: Vector2 = profile[j]; var hi: Vector2 = profile[j+1]
            var p := pos+Vector3.UP*lo.x*rad.y; var q := pos+Vector3.UP*hi.x*rad.y
            tri(n,p+ea*lo.y,q+ea*hi.y,q+eb*hi.y,c); tri(n,p+ea*lo.y,q+eb*hi.y,p+eb*lo.y,c)
        tri(n,pos-Vector3.UP*rad.y,pos-Vector3.UP*rad.y+ea*.28,pos-Vector3.UP*rad.y+eb*.28,c)
        tri(n,pos+Vector3.UP*rad.y,pos+Vector3.UP*rad.y+eb*.34,pos+Vector3.UP*rad.y+ea*.34,c)

# Tapered tube, cut perpendicular to its own axis; used for armor seams, horns, fingers and limbs.
func rod(n: Node3D, a: Vector3, b: Vector3, ra: float, rb: float, color: String, sides: int = 7) -> void:
    var axis := (b-a).normalized()
    var u := axis.cross(Vector3.UP if absf(axis.y)<.85 else Vector3.FORWARD).normalized()
    var v := axis.cross(u); var col := Color(color)
    for i in sides:
        var p := u*cos(TAU*i/sides)+v*sin(TAU*i/sides)
        var q := u*cos(TAU*(i+1)/sides)+v*sin(TAU*(i+1)/sides)
        tri(n,a+p*ra,a+q*ra,b+q*rb,col); tri(n,a+p*ra,b+q*rb,b+p*rb,col)
        tri(n,a,a+q*ra,a+p*ra,col); tri(n,b,b+p*rb,b+q*rb,col)

# Sculpted kite/fabric plate: the central ridge gives the silhouette depth under side light.
func leaf(n: Node3D, points: Array, ridge: Vector3, color: String) -> void:
    for i in points.size(): tri(n,points[i],points[(i+1)%points.size()],ridge,Color(color))

func ring(n: Node3D, pos: Vector3, rx: float, ry: float, thick: float, color: String) -> void:
    for i in 12:
        var a := TAU*i/12; var b := TAU*(i+1)/12
        rod(n,pos+Vector3(cos(a)*rx,sin(a)*ry,0),pos+Vector3(cos(b)*rx,sin(b)*ry,0),thick,thick,color,5)

func _build_cast() -> void:
    var p: Array = PALETTES[who]
    var hip := joint("Hip",rig,Vector3(0,.85,0)); var trunk := joint("Chest",hip,Vector3(0,.09,0))
    var head := joint("Head",trunk,Vector3(0,.65,-.02))
    var slim: bool = who in ["husk","choir","pokimane"]
    var broad: bool = who in ["hasanabi","warden","mizkif"]
    var wide := .255 if slim else (.355 if broad else .3)
    jewel(hip,Vector3.ZERO,Vector3(wide*.81,.16,.168),p[1])
    jewel(trunk,Vector3(0,.29,0),Vector3(wide,.32,.195),p[0])
    jewel(trunk,Vector3(0,.015,0),Vector3(wide*.83,.075,.182),p[3])
    rod(trunk,Vector3(0,.51,0),Vector3(0,.68,-.02),.115,.09,p[2])
    jewel(head,Vector3(0,.105,0),Vector3(.174,.215,.157),p[2],10)
    for sg in [-1,1]:
        var k := str(sg); var x := float(sg)
        var upper := joint("Arm"+k,trunk,Vector3(x*(wide-.014),.47,0))
        var lower := joint("Elbow"+k,upper,Vector3(0,-.30,0))
        rod(upper,Vector3.ZERO,Vector3(0,-.32,0),.108 if broad else .082,.068,p[0]); jewel(upper,Vector3.ZERO,Vector3(.143,.122,.144) if broad else Vector3(.105,.11,.11),p[0])
        rod(lower,Vector3.ZERO,Vector3(0,-.235,0),.085,.062,p[1]); rod(lower,Vector3(0,-.16,0),Vector3(0,-.21,0),.081,.077,p[3]); jewel(lower,Vector3(0,-.267,-.012),Vector3(.077,.10,.076),p[2])
        var leg := joint("Leg"+k,hip,Vector3(.148*x,0,0)); var shin := joint("Knee"+k,leg,Vector3(0,-.405,0)); var foot := joint("Foot"+k,shin,Vector3(0,-.405,0))
        rod(leg,Vector3.ZERO,Vector3(0,-.405,0),.119,.081,p[1]); jewel(shin,Vector3(0,-.035,-.018),Vector3(.093,.099,.093),p[0]); rod(shin,Vector3(0,-.06,0),Vector3(0,-.405,0),.094,.065,BOOT)
        jewel(foot,Vector3(0,-.012,-.052),Vector3(.103,.061,.169),BOOT)
    _costume(trunk,head,p)
    _finish_costume(trunk,head)

func _costume(t: Node3D, h: Node3D, p: Array) -> void:
    match who:
        "hasanabi": # Cloudbreaker: storm mantle, red sash, swept hair and copper-rimmed glasses.
            jewel(h,Vector3(0,.264,.006),Vector3(.19,.113,.172),"302933",9)
            jewel(h,Vector3(0,-.006,-.09),Vector3(.139,.111,.09),"362932")
            for x: float in [-1.,1.]:
                ring(h,Vector3(x*.074,.139,-.157),.061,.043,.009,GOLD)
                rod(h,Vector3(x*.038,.143,-.157),Vector3(x*.098,.143,-.143),.012,.009,INK)
                for i in 3:
                    var a := Vector3(x*(.15+.088*i),.49-.028*i,.025)
                    var b := a+Vector3(x*.095,-.038,.08)
                    jewel(t,a,Vector3(.15,.129,.19),"61778c" if i!=1 else "8899a2")
                    rod(t,b,b+Vector3(x*.053,.094,.13),.055,.001,LIGHTNING,4)
            rod(h,Vector3(-.018,.147,-.161),Vector3(.018,.147,-.161),.008,.008,GOLD)
            for i in 4:
                jewel(h,Vector3(-.106+i*.063,.304,.018),Vector3(.07,.090,.103),"332c36",7)
            rod(t,Vector3(-.206,.47,-.133),Vector3(.172,.049,-.173),.043,.046,p[3],4)
            var fist: Node3D = bones["Elbow1"]
            jewel(fist,Vector3(0,-.214,0),Vector3(.134,.17,.121),STEEL)
            for i in 3: rod(fist,Vector3(-.064+.06*i,-.12,-.091),Vector3(-.081+.061*i,-.30,-.083),.017,.008,LIGHTNING)
            var flash := joint("Cue",fist,Vector3(0,-.31,0))
            var path := [Vector3.ZERO,Vector3(.09,-.12,-.12),Vector3(.016,-.15,-.145),Vector3(.14,-.32,-.27)]
            for i in 3: rod(flash,path[i],path[i+1],.032,.014,LIGHTNING,4)
        "ludwig": # Bonbon regent: fluted jelly dome, cushion collar, crown and ricochet paddle.
            jewel(t,Vector3(0,.235,.004),Vector3(.415,.389,.30),"9272d7",12)
            jewel(t,Vector3(0,.5,-.005),Vector3(.383,.115,.29),"eee2f0",12)
            jewel(h,Vector3(0,.095,0),Vector3(.225,.21,.196),"dfadac",12)
            for x: float in [-1.,1.]:
                jewel(h,Vector3(x*.082,.12,-.173),Vector3(.024,.038,.021),INDIGO)
                jewel(h,Vector3(x*.129,.068,-.155),Vector3(.04,.018,.017),ROSE)
            rod(h,Vector3(0,.239,0),Vector3(0,.306,0),.158,.166,GOLD,10)
            for i in 7:
                var a := TAU*i/7
                var pt := Vector3(.144*cos(a),.286,.144*sin(a)); var tip := pt+Vector3(.034*cos(a),.13,.034*sin(a))
                rod(h,pt,tip,.055,.013,GOLD,4); jewel(h,tip,Vector3.ONE*.029,"ffefc0")
            var hand: Node3D = bones["Elbow-1"]
            var disk := joint("Disk",hand,Vector3(-.045,-.24,-.075))
            jewel(disk,Vector3.ZERO,Vector3(.232,.237,.067),"9574e1",12); ring(disk,Vector3(0,0,-.053),.209,.212,.025,GOLD)
            jewel(disk,Vector3(0,0,-.076),Vector3(.097,.113,.052),"ffb9db",6)
            for i in 3: jewel(t,Vector3(0,.335-.086*i,-.278),Vector3(.028,.031,.025),GOLD)
        "pokimane": # Fully dressed illusionist in a split brocade coat and pleated bat wings.
            jewel(h,Vector3(0,.245,.024),Vector3(.19,.102,.17),"342235",10)
            for x: float in [-1.,1.]:
                jewel(h,Vector3(x*.14,.09,.036),Vector3(.061,.179,.134),"412743")
                rod(h,Vector3(x*.12,.268,.018),Vector3(x*.219,.39,.055),.065,.042,"ab6680")
                rod(h,Vector3(x*.219,.39,.055),Vector3(x*.192,.49,.035),.043,.001,BONE)
                rod(h,Vector3(x*.039,.139,-.15),Vector3(x*.103,.151,-.126),.013,.018,"542840")
                var w := joint("Wing"+str(int(x)),t,Vector3(x*.18,.405,.118))
                var rim := [Vector3.ZERO,Vector3(x*.30,.35,.12),Vector3(x*.61,.46,.21),Vector3(x*.49,.11,.22),Vector3(x*.40,.15,.18),Vector3(x*.33,-.077,.16),Vector3(x*.21,.018,.096),Vector3(x*.12,-.15,.075)]
                leaf(w,rim,Vector3(x*.29,.212,.09),"944e80")
                for j in [2,3,5,7]: rod(w,Vector3(x*.29,.212,.09),rim[j],.022,.006,"44233f",5)
                rod(w,Vector3.ZERO,rim[1],.036,.023,"663653"); rod(w,rim[1],rim[2],.025,.004,ROSE)
                leaf(t,[Vector3(x*.08,.18,-.17),Vector3(x*.22,.16,-.11),Vector3(x*.32,-.43,.02),Vector3(x*.135,-.34,-.174)],Vector3(x*.2,-.08,-.208),p[0])
            jewel(t,Vector3(0,.423,-.166),Vector3(.065,.093,.042),GOLD,4)
            var mirror := joint("Cue",bones["Elbow1"],Vector3(0,-.42,0))
            ring(mirror,Vector3.ZERO,.18,.26,.014,ROSE); jewel(mirror,Vector3.ZERO,Vector3(.067,.115,.05),"bedbff",4)
        "mizkif": # Pantomime scarab: two gleaming elytra, mime mask, striped sleeves and white mitts.
            for x: float in [-1.,1.]:
                var w := joint("Wing"+str(int(x)),t,Vector3(x*.058,.48,.093))
                jewel(w,Vector3(x*.119,-.138,.112),Vector3(.19,.397,.179),"256a68",10)
                rod(w,Vector3(x*.078,.055,.245),Vector3(x*.121,-.332,.227),.021,.005,MINT)
                jewel(h,Vector3(x*.074,.149,-.146),Vector3(.024,.038,.018),INK)
                rod(h,Vector3(x*.085,.09,-.142),Vector3(x*.092,.048,-.122),.012,.003,INK)
                var lower: Node3D = bones["Elbow"+str(int(x))]
                for i in 3: rod(lower,Vector3(0,-.023-.057*i,0),Vector3(0,-.046-.057*i,0),.087-.005*i,.085-.005*i,BONE)
                jewel(lower,Vector3(0,-.267,0),Vector3(.098,.103,.083),BONE)
            for i in 4: jewel(t,Vector3(0,.14+.078*i,-.033),Vector3(.267+.009*i,.026,.173),BONE,10)
            jewel(h,Vector3(0,.274,.017),Vector3(.201,.079,.167),INK,10)
            rod(h,Vector3(0,.28,-.097),Vector3(0,.43,-.19),.058,.036,"31565c")
            for x: float in [-1.,1.]: rod(h,Vector3(0,.425,-.19),Vector3(x*.077,.51,-.207),.031,.003,MINT)
            rod(h,Vector3(-.037,.055,-.15),Vector3(.037,.055,-.15),.012,.012,INK)
        "warden": # Gate gaoler: barred visor, shoulder bastions, key-toothed pole mace.
            jewel(h,Vector3(0,.115,-.01),Vector3(.199,.235,.185),STEEL)
            jewel(h,Vector3(0,.126,-.17),Vector3(.143,.097,.028),INK)
            for i in 4: rod(h,Vector3((i-1.5)*.054,.194,-.188),Vector3((i-1.5)*.046,.067,-.195),.015,.012,"c39564")
            for x: float in [-1.,1.]:
                var arm: Node3D = bones["Arm"+str(int(x))]
                jewel(arm,Vector3(0,.043,0),Vector3(.208,.145,.198),STEEL)
                for i in 3: rod(arm,Vector3(x*(i-1)*.08,.134,0),Vector3(x*(i-1)*.089,.232-.018*i,.015),.043,.03,"a89a86",4)
                rod(t,Vector3(x*.26,.43,-.117),Vector3(x*.033,.263,-.211),.034,.027,"bc9879",4)
            var ward: Node3D = bones["Elbow-1"]
            leaf(ward,[Vector3(-.163,.13,-.11),Vector3(.16,.13,-.11),Vector3(.158,-.25,-.11),Vector3(0,-.4,-.085),Vector3(-.158,-.25,-.11)],Vector3(0,-.1,-.204),"677582")
            rod(ward,Vector3(0,.079,-.15),Vector3(0,-.32,-.137),.022,.013,GOLD,4)
            var hand: Node3D = bones["Elbow1"]
            rod(hand,Vector3(0,-.264,.21),Vector3(0,-.264,-.59),.037,.04,BOOT)
            jewel(hand,Vector3(0,-.264,-.585),Vector3(.11,.108,.122),STEEL)
            for i in 2: rod(hand,Vector3(0,-.264,-.48-.099*i),Vector3(0,-.108,-.48-.099*i),.051,.04,GOLD,4)
        "husk": # Slender split-log revenant with asymmetric crown and exposed ember ribs.
            for x: float in [-1.,1.]:
                rod(h,Vector3(x*.095,.19,.014),Vector3(x*.124,.393+.04*x,.064),.092,.043,"625049",5)
                rod(h,Vector3(x*.124,.39+.04*x,.064),Vector3(x*.19,.48+.093*x,.08),.047,.002,"d5b185",4)
                jewel(h,Vector3(x*.078,.137,-.138),Vector3(.04,.025,.021),"faad5f")
                for i in 4: rod(t,Vector3(x*(.199-.01*i),.43-.076*i,-.108),Vector3(x*.038,.357-.07*i,-.19),.027,.013,"d3aa79",5)
                var arm: Node3D = bones["Elbow"+str(int(x))]
                for j in 3: rod(arm,Vector3((j-1)*.042,-.268,-.038),Vector3((j-1)*.056,-.41+.021*j,-.095),.029,.002,"be9c77",4)
        "sentinel": # Survey automaton with single glass lens, tuning fork antenna and fin shield.
            jewel(h,Vector3(0,.125,0),Vector3(.22,.152,.188),PETROL,6)
            jewel(h,Vector3(0,.136,-.153),Vector3(.107,.089,.053),INK,10); jewel(h,Vector3(0,.139,-.192),Vector3(.067,.059,.031),MINT)
            for x: float in [-1.,1.]:
                rod(h,Vector3(x*.146,.19,.026),Vector3(x*.248,.427,.054),.066,.012,"a1b99e",4)
                var arm: Node3D = bones["Arm"+str(int(x))]
                leaf(arm,[Vector3(-.085,.05,-.12),Vector3(x*.16,.225,.08),Vector3(.07,-.17,.093)],Vector3(x*.15,-.013,-.113),"78aca4")
            var shield: Node3D = bones["Elbow-1"]
            leaf(shield,[Vector3(0,.2,-.097),Vector3(.19,-.06,-.09),Vector3(0,-.46,-.12),Vector3(-.19,-.06,-.09)],Vector3(0,-.068,-.218),"78aca4")
            rod(shield,Vector3(0,.145,-.13),Vector3(0,-.37,-.147),.021,.01,MINT)
        "choir": # Processional cantor; three porcelain voices orbit inside a brass nimbus.
            ring(t,Vector3(0,.75,.14),.388,.445,.021,GOLD)
            for i in 9:
                var a := i*TAU/9; var b := Vector3(cos(a)*.38,.75+sin(a)*.44,.14)
                rod(t,b,b+Vector3(cos(a)*.07,sin(a)*.07,0),.022,.002,BONE,4)
            for x: float in [-1.,0.,1.]:
                var mask := joint("Mask"+str(int(x)),h,Vector3(x*.21,.105-.062*absf(x),.055*absf(x)-.04))
                jewel(mask,Vector3.ZERO,Vector3(.113,.174,.134),BONE,8)
                jewel(mask,Vector3(0,-.044,-.119),Vector3(.032,.056,.02),INDIGO,8)
                for side: float in [-1.,1.]: rod(mask,Vector3(side*.034,.055,-.123),Vector3(side*.074,.061,-.092),.009,.014,INK)
                leaf(t,[Vector3(x*.15-.072,.27,-.15),Vector3(x*.15+.072,.27,-.15),Vector3(x*.244+.095,-.435,.02),Vector3(x*.244,-.58+.08*absf(x),-.085),Vector3(x*.244-.095,-.435,.02)],Vector3(x*.21,-.122,-.197),"795775" if x else "9c6c79")

# Regional costume shapes continue below the belt: at combat distance the silhouettes
# must remain legible even when a hit or guard hides the face.
func _finish_costume(t: Node3D, h: Node3D) -> void:
    for x: float in [-1.,1.]:
        var k := str(int(x)); var thigh: Node3D=bones["Leg"+k]; var shin: Node3D=bones["Knee"+k]; var foot: Node3D=bones["Foot"+k]
        match who:
            "hasanabi":
                rod(shin,Vector3(0,-.16,0),Vector3(0,-.21,0),.098,.091,"985e41"); jewel(foot,Vector3(0,-.011,-.094),Vector3(.105,.058,.144),"3e4758")
                jewel(t,Vector3(x*.18,.36,-.143),Vector3(.074,.067,.044),"435d77",6)
            "ludwig":
                jewel(thigh,Vector3(0,-.12,0),Vector3(.148,.194,.148),"704798",9)
                jewel(foot,Vector3(0,-.005,-.089),Vector3(.113,.066,.152),"9c689d",8)
                rod(shin,Vector3(0,-.31,0),Vector3(0,-.34,0),.077,.078,GOLD)
            "pokimane":
                rod(shin,Vector3(0,-.027,0),Vector3(0,-.35,0),.099,.074,"59344f",7)
                rod(shin,Vector3(x*.081,-.025,-.022),Vector3(x*.052,-.32,-.043),.014,.006,"d58d9e",4)
                var echo := joint("Echo"+k,t,Vector3(x*.65,.67,.031))
                # A pair of disembodied masks splits from the caster on release.
                jewel(echo,Vector3.ZERO,Vector3(.104,.154,.091),"ab81c9",6)
                rod(echo,Vector3(-.052,.03,-.081),Vector3(.052,.03,-.081),.013,.013,"ffe2ec",4)
                for side: float in [-1.,1.]: rod(echo,Vector3(side*.069,.094,0),Vector3(side*.123,.208,.025),.034,.002,ROSE,4)
            "mizkif":
                jewel(thigh,Vector3(0,-.105,.019),Vector3(.128,.172,.135),"224c54")
                jewel(foot,Vector3(0,-.002,-.101),Vector3(.108,.069,.177),"24494e")
            "warden":
                leaf(shin,[Vector3(-.09,.074,-.079),Vector3(.088,.07,-.079),Vector3(.064,-.23,-.087),Vector3(0,-.34,-.068),Vector3(-.07,-.221,-.089)],Vector3(0,-.086,-.141),"607888")
                jewel(foot,Vector3(0,-.005,-.069),Vector3(.121,.067,.19),"4b5967")
                leaf(thigh,[Vector3(-.115,.072,-.12),Vector3(.115,.072,-.12),Vector3(.117,-.163,-.10),Vector3(x*.065,-.229,-.09),Vector3(-.113,-.155,-.09)],Vector3(0,-.08,-.16),"696b72")
            "husk":
                rod(shin,Vector3(x*.064,-.076,0),Vector3(x*.057,-.32,-.039),.021,.012,"a17d59",4)
                if x>0: jewel(h,Vector3(0,.017,-.129),Vector3(.065,.038,.015),"4b392f",6)
            "sentinel":
                rod(shin,Vector3(0,-.075,0),Vector3(0,-.265,0),.09,.067,"618284",5)
                if x>0: jewel(t,Vector3(0,.322,-.175),Vector3(.081,.118,.040),INK,4)
                if x>0: jewel(t,Vector3(0,.322,-.205),Vector3(.048,.078,.023),MINT,4)
            "choir":
                # Moving skirt gores remain attached to each stepping leg.
                leaf(thigh,[Vector3(-.13,.076,-.114),Vector3(.13,.076,-.114),Vector3(.175,-.593,-.067),Vector3(.075*x,-.697,-.079),Vector3(-.163,-.593,-.067)],Vector3(x*.047,-.29,-.166),"704d67")
                rod(thigh,Vector3(x*.087,-.32,-.138),Vector3(x*.128,-.574,-.098),.012,.009,"c38d72",4)

func _build_dog() -> void:
    var body := joint("Body",rig,Vector3(0,.492,0)); var h := joint("Muzzle",body,Vector3(0,.164,-.36))
    jewel(body,Vector3.ZERO,Vector3(.213,.237,.453),"b77a48",12)
    jewel(body,Vector3(0,.058,.068),Vector3(.207,.205,.321),"946341",10)
    jewel(body,Vector3(0,.097,-.278),Vector3(.237,.256,.243),"cd9358",10)
    jewel(h,Vector3(0,.085,-.025),Vector3(.177,.171,.17),"cf995c",10)
    jewel(h,Vector3(0,.018,-.179),Vector3(.105,.073,.13),"8c674a",9)
    jewel(h,Vector3(0,.041,-.276),Vector3(.061,.041,.044),"302b31")
    for x: float in [-1.,1.]:
        var ear := joint("Ear"+str(int(x)),h,Vector3(x*.107,.177,.013))
        leaf(ear,[Vector3(-.053,0,-.039),Vector3(x*.052,.156,.05),Vector3(.057,-.008,-.035)],Vector3(0,.05,-.059),"724835")
        jewel(h,Vector3(x*.092,.1,-.145),Vector3(.029,.027,.023),"362a2b"); jewel(h,Vector3(x*.091,.111,-.165),Vector3.ONE*.007,BONE)
        for i in 3:
            rod(body,Vector3(x*(.09+.045*i),.169-.037*i,-.32),Vector3(x*(.114+.049*i),-.009-.045*i,-.354+.026*i),.069,.004,"e6b67e",5)
    rod(body,Vector3(0,.128,-.301),Vector3(0,.165,-.329),.203,.194,"477c7c",10)
    jewel(body,Vector3(0,.036,-.503),Vector3(.047,.053,.02),GOLD,6)
    var tail := joint("Tail",body,Vector3(0,.078,.348))
    rod(tail,Vector3.ZERO,Vector3(.057,.168,.159),.086,.111,"ab764b")
    rod(tail,Vector3(.057,.168,.159),Vector3(.092,.314,.091),.114,.101,"c39561")
    rod(tail,Vector3(.092,.314,.091),Vector3(.085,.305,-.061),.101,.026,"eed1a0")
    for i in 4:
        var fore := i<2; var x := -1. if i%2==0 else 1.
        var thigh := joint("PawLeg"+str(i),body,Vector3(x*.134,-.018,-.253 if fore else .254))
        var shin := joint("Hock"+str(i),thigh,Vector3(0,-.227,0)); var paw := joint("Paw"+str(i),shin,Vector3(0,-.221,0))
        jewel(thigh,Vector3(0,-.062,0),Vector3(.074 if fore else .095,.152,.089 if fore else .128),"b17a50")
        rod(shin,Vector3.ZERO,Vector3(0,-.224,0),.053,.036,"cd9b69")
        jewel(paw,Vector3(0,-.008,-.024),Vector3(.057,.039,.083),"e3bc84")

func _dog_pose(action: String, p: float) -> void:
    var body: Node3D = bones["Body"]; var head: Node3D = bones["Muzzle"]
    var q := p*TAU; var breath := sin(q); var arch := sin(p*PI); var beat := _beat(p,.11,.37,.60,.93)
    var run := action=="run"; var gait := 1.0 if run else 0.0
    var lift := .009*breath; var pitch := -.021*breath; var reach := 0.; var ears := 0.; var wag := .4
    match action:
        "run": lift=.045*absf(breath); pitch=.086*cos(q); wag=.22
        "light": pitch=-.19*beat; reach=.135*beat; ears=-.24*beat
        "heavy": lift=-.09*_beat(p,0,.22,.33,.46)+.13*beat; pitch=-.25*beat; reach=.2*beat
        "guard": lift=-.08*(.72+.28*arch); pitch=.16*arch; ears=-.59*arch; wag=.12
        "dodge": lift=.135*arch; pitch=-.25*sin(q); ears=-.39*arch
        "hit": lift=-.056*arch; pitch=.26*_beat(p,0,.12,.21,.81); ears=-.73*arch; wag=.08
        "special": lift=.061*beat; pitch=.16*beat; ears=.29*beat; wag=.73 # Nose up, tail curls into a rallying bark.
    body.position=Vector3(.117*arch if action=="dodge" else 0,.492+lift,-reach*.45); body.rotation.x=pitch
    head.position=_rest["Muzzle"]+Vector3(0,0,-reach*.55)
    head.rotation=Vector3(-.055*breath+.57*beat if action=="special" else -.04*breath-pitch*.65,.085*breath if action=="idle" else 0,.068*cos(q) if action=="idle" else 0)
    bones["Tail"].rotation=Vector3(-.12*cos(q),wag*sin(q*2),.20*sin(q*2-.46))
    for x: float in [-1.,1.]: bones["Ear"+str(int(x))].rotation=Vector3(-pitch*.4+ears+.07*sin(q+.58*x),0,x*(.16+.08*breath))
    for i in 4:
        var sign_i := 1. if i in [0,3] else -1.
        var sw := sin(q)*sign_i; var raise := maxf(0,cos(q)*sign_i)*gait*.104
        var thigh: Node3D=bones["PawLeg"+str(i)]; var shin: Node3D=bones["Hock"+str(i)]; var paw: Node3D=bones["Paw"+str(i)]
        var local_origin: Vector3 = body.transform*thigh.position
        var drift := sw*gait*.185-.015 if i<2 else sw*gait*.185+.015
        var ground := .047+raise+(.12*arch if action=="dodge" else 0.)
        var dy := local_origin.y-ground; var dz := drift+thigh.position.z-local_origin.z
        var d := clampf(Vector2(dy,dz).length(),.04,.4479)
        var bend_dir := -1.0 if i<2 else 1.0
        var upper := atan2(-dz,dy)+bend_dir*acos(clampf((.227*.227+d*d-.221*.221)/(2*.227*d),-1,1))
        var knee := -bend_dir*(PI-acos(clampf((.227*.227+.221*.221-d*d)/(2*.227*.221),-1,1)))
        thigh.rotation.x=upper-pitch; shin.rotation.x=knee; paw.rotation.x=-upper-knee

func _beat(t: float,a: float,b: float,c: float,d: float) -> float:
    return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

func pose(action: String, phase: float) -> void:
    if not is_instance_valid(rig): return
    var p := clampf(phase,0.0,1.0)
    # foes.gd supplies split clocks: the last windup tick is exactly the contact tick.
    match action:
        "walk": action="run"
        "windup": action="special"; p*=.49
        "recover": action="special"; p=.49+.51*p
    if who=="kaya":
        _dog_pose(action,p); return
    var q := p*TAU; var breath := sin(q); var arc := sin(PI*p)
    var step_cycle := 0.; var twist := 0.; var lean := -.055; var dip := .0; var travel := .0
    var side := 0.; var bank := 0.; var rise := 0.; var squash := 0.
    var left := .24; var right := .16; var el := .52; var er := .58
    var fan_l := -.12; var fan_r := .13; var turn_l := 0.; var turn_r := 0.
    var release := 0.; var wind := 0.; var head_tilt := 0.; var cue := 0.; var flap := 0.
    match action:
        "run":
            step_cycle=1.; twist=.17*cos(q); lean=-.24; rise=.038*absf(breath); bank=.036*breath
            left=.17-.7*breath; right=.17+.7*breath; el=1.02-.25*breath; er=1.02+.25*breath
            flap=.20*cos(q)
        "light","heavy":
            var heavy := action=="heavy"
            wind=_beat(p,0,.23 if heavy else .14,.28 if heavy else .16,.51 if heavy else .35)
            release=_beat(p,.31 if heavy else .17,.55 if heavy else .36,.62 if heavy else .45,.98 if heavy else .86)
            twist=.57*wind-.73*release; lean+=.12*wind-.21*release; dip=.087*wind+.056*release; travel=.052*wind-.144*release
            right+=(-.72 if heavy else -.4)*wind+(1.67 if heavy else 1.43)*release
            er+=1.67*wind-.48*release; left+=.55*wind+.18*release; el+=.49*wind+.28*release
            fan_r+=.54*wind+.15*release; turn_r=.56*release; head_tilt=.093*wind-.08*release
            if who=="warden" or who=="husk": right+=1.89*wind; fan_r+=.31*wind; er-=.59*wind
            if who=="ludwig": left+=1.10*release; fan_l-=.28*release; squash=.12*wind-.09*release
        "guard":
            var g := .78+.22*arc
            left+=1.06*g; right+=.83*g; el+=.81*g; er+=1.01*g
            twist=.26*g; turn_l=-.54*g; turn_r=.46*g; dip=.102*g; lean=-.15; head_tilt=-.085*g
            if who=="ludwig": left+=.41*g; squash=.11*g+.021*breath
            if who=="mizkif": er-=1.0*g; el-=.87*g; fan_l-=.21*g; fan_r+=.21*g
        "dodge":
            var duck := _beat(p,.01,.22,.57,.99)
            side=.199*arc; bank=-.48*duck; twist=.69*arc; dip=.247*duck; lean=-.33*duck
            left+=.70*duck; right+=.34*duck; er+=.82*duck; el+=.7*duck; travel=-.09*arc; flap=-.27*duck
        "hit":
            release=_beat(p,0,.125,.19,.91); twist=-.46*release; lean=.38*release; head_tilt=.34*release
            dip=.121*release; travel=.116*release; right-=.43*release; left-=.31*release; fan_l-=.42*release; fan_r+=.34*release
        "special":
            wind=_beat(p,0,.23,.31,.51); release=_beat(p,.28,.49,.68,.98); dip=.12*wind+.045*release
            lean+=.10*wind-.17*release; cue=release; head_tilt=.12*wind
            match who:
                "hasanabi":
                    right+=.64*wind+2.67*release; er+=1.56*wind-.43*release; left+=.77*wind; fan_l-=.68*release; twist=.38*wind-.31*release
                "ludwig":
                    squash=.26*wind-.20*release+.13*_beat(p,.66,.78,.81,.99); rise=.37*release; left+=1.35*release; right+=.83*release; fan_l-=.64*release; fan_r+=.55*release; bank=-.18*release
                "pokimane":
                    fan_r+=1.49*release; fan_l-=1.29*release; right+=.82*wind; left+=.59*wind; er-=.38*release; flap=.91*release; rise=.115*release; twist=.50*release
                "mizkif":
                    right+=1.33*release; left+=1.27*release; er-=.53*release; el-=.44*release; flap=1.22*release; travel=-.18*release
                "warden":
                    left+=.70*wind; right+=2.64*wind+1.19*release; er+=.60*wind-.38*release; lean-=.40*release; twist=-.62*release
                "husk":
                    left-=.83*wind; right-=.81*wind; fan_l-=.7*wind; fan_r+=.65*wind; right+=1.41*release; left+=1.26*release; travel=-.22*release
                "sentinel":
                    left+=1.34*wind+.78*release; right+=1.55*release; er-=.56*release; twist=-.36*release; head_tilt=-.12*release
                "choir":
                    fan_l-=1.81*release; fan_r+=1.81*release; left+=.42*wind; right+=.42*wind; head_tilt=.33*release; rise=.12*release
        _:
            twist=.065*breath; bank=.018*cos(q); right+=.051*breath; left-=.043*breath; head_tilt=.032*cos(q)
    if who=="husk": lean-=.17; fan_l-=.13; right-=.19
    if who=="choir": fan_l-=.23; fan_r+=.23
    if who=="ludwig": squash+=.025*breath
    var hip: Node3D=bones["Hip"]; var torso: Node3D=bones["Chest"]; var head: Node3D=bones["Head"]
    rig.scale=Vector3(1+squash*.55,1.-squash,1+squash*.55)*height_scale
    hip.position=Vector3(side,.837+rise-dip+.008*breath,travel)
    torso.rotation=Vector3(lean,twist,bank); head.rotation=Vector3(head_tilt-lean*.43,-twist*.54,-bank*.48)
    for x: float in [-1.,1.]:
        var k := str(int(x)); var lead := x>0; var swing := x*breath
        var arm: Node3D=bones["Arm"+k]; var elbow: Node3D=bones["Elbow"+k]
        arm.rotation=Vector3(right if lead else left,turn_r if lead else turn_l,fan_r if lead else fan_l)
        elbow.rotation=Vector3(er if lead else el,0.,-.12*x)
        # Solve the sagittal leg to an ankle target. Breast/arm anticipation never drags the planted soles.
        var leg: Node3D=bones["Leg"+k]; var knee: Node3D=bones["Knee"+k]; var foot: Node3D=bones["Foot"+k]
        var gait_raise := maxf(0.,cos(q)*x)*step_cycle*.175
        var ankle_y := .073+gait_raise+rise*(1.-step_cycle)
        var ankle_z := -.046*x+step_cycle*.259*swing
        var dy := hip.position.y-ankle_y; var dz := ankle_z-hip.position.z
        var bend := acos(clampf(Vector2(dy,dz).length()/.81,0,1))
        leg.rotation=Vector3(atan2(-dz,dy)+bend,0.,0.); knee.rotation.x=-2.*bend; foot.rotation.x=-leg.rotation.x-knee.rotation.x
        if bones.has("Wing"+k):
            var wing: Node3D=bones["Wing"+k]
            wing.rotation=Vector3(-flap*.12,x*(-.14+.10*sin(q+.4)+flap*.72),x*(.027*breath+flap*.43))

        if bones.has("Echo"+k):
            var echo: Node3D=bones["Echo"+k]; echo.visible=cue>.02
            echo.position=Vector3(x*(.2+cue*.61),.65+.1*sin(q+x),-.103-.15*cue)
            echo.scale=Vector3.ONE*maxf(.02,cue); echo.rotation=Vector3(-.15*sin(q),-.48*x,.16*x)
    if bones.has("Cue"):
        var fx: Node3D=bones["Cue"]; fx.visible=cue>.02; fx.scale=Vector3.ONE*maxf(.02,cue); fx.rotation.y=q if who=="pokimane" else .15*breath
    if bones.has("Disk"): bones["Disk"].rotation=Vector3(-.73 if action=="guard" else -.22,0.,q if action=="special" else .13*breath)
    if who=="choir":
        for x: float in [-1.,0.,1.]:
            var key := "Mask"+str(int(x)); var mask: Node3D=bones[key]
            mask.rotation=Vector3(.1*sin(q+x),-.43*x-.07*breath,0); mask.position=_rest[key]+Vector3(x*cue*.19,.019*sin(q+x)+cue*.058,0)

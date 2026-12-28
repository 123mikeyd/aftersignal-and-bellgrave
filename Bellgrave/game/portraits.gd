extends RefCounted

# Plates are inked back to front in a 500 x 650 design space.
const K = Color("101014")
const D = Color("29292f")
const M = Color("56565c")
const S = Color("929192")
const B = Color("c6c3bd")
const W = Color("eeeae1")
const G = Color("bc9454")
const R = Color("9e2032")
const LIGHT = Color("ffe4a6")
const BRONZE = Color("795039")
const SHADE = Color("43213355")
var pen: Control
var rng := RandomNumberGenerator.new()

func paint(c:Control, id:int, box:Rect2, emotion:int) -> void:
	var zoom := minf(box.size.x / 500.0, box.size.y / 650.0)
	if zoom <= 0: return
	pen = c
	rng.seed = 177 + id
	var flip := -1 if id == 2 else 1
	c.draw_set_transform(box.get_center() - Vector2(250 * flip,325) * zoom, 0, Vector2(flip,1)*zoom)
	var mood := clampi(emotion,0,2)
	_aureole(mood)
	_body(id)
	_head(id,mood)
	match id:
		0: _widow()
		1: _veteran()
		2: _pilgrim()
	c.draw_set_transform(Vector2.ZERO)
	pen = null

# Gold leaf on a dark ground. Keep the negative space around the shoulders.
func _aureole(e:int) -> void:
	var center := Vector2(250,252)
	for i in 14:
		_dot(250,252,231-i*11,Color(0.68,0.16,0.08,0.024 if e!=2 else 0.045))
	for radius in [195,211,215]:
		pen.draw_arc(center,radius,0,TAU,128,BRONZE if radius!=211 else G,1.4,true)
	for i in 96:
		var ray := Vector2.from_angle(i*TAU/96)
		var tip := center+ray*(241 if i%8==0 else (226 if i%2==0 else 205))
		pen.draw_line(center+ray*188,tip,G if i%8==0 else BRONZE,1.3,true)
		if i%8==0: _dot(tip.x,tip.y,2.3,LIGHT)

# Chased leaves between two stitched seams, following a garment edge.
func _braid(a:Array,step:=17.0) -> void:
	var path := _pts(a)
	pen.draw_polyline(path,K,14,true)
	pen.draw_polyline(path,BRONZE,11,true)
	pen.draw_polyline(path,D,8,true)
	for i in range(1,path.size()):
		var u := path[i-1]
		var v := path[i]
		var n := maxi(1,roundi(u.distance_to(v)/step))
		var d := (v-u)/n
		var side := d.normalized().orthogonal()*4
		for j in n:
			var start := u+d*j
			var mid := start+d*0.5
			pen.draw_colored_polygon(PackedVector2Array([start,mid+side,start+d,mid-side]),G)
			pen.draw_line(start,mid+side,LIGHT,1.6,true)
			_dot(mid.x,mid.y,1.8,K)

func _pts(a:Array) -> PackedVector2Array:
	var v := PackedVector2Array()
	for i in range(0,a.size(),2): v.push_back(Vector2(a[i],a[i+1]))
	return v

func _p(col:Color,a:Array,w:=0.0) -> void:
	var v := _pts(a)
	pen.draw_colored_polygon(v,col)
	if w>0:
		v.append(v[0])
		pen.draw_polyline(v,K,w,true)

func _l(a:Array,col:=K,w:=1.3) -> void:
	pen.draw_polyline(_pts(a),col,w,true)

func _dot(x:float,y:float,r:float,col:Color) -> void:
	pen.draw_circle(Vector2(x,y),r,col,true,-1,true)

# Fan of burin cuts between two edges, broken irregularly at the ends.
func _h(a:Array,n:int,col:=K,w:=1.0) -> void:
	var v := _pts(a)
	for i in n:
		var t := (i+rng.randf()*0.45)/n
		var u := v[0].lerp(v[1],t)
		var b := v[2].lerp(v[3],t)
		pen.draw_line(u,u.lerp(b,rng.randf_range(0.67,1.0)),col,w*rng.randf_range(0.55,1.25),true)

func _body(id:int) -> void:
	_p(K,[2,649,13,551,39,500,139,439,167,349,338,309,364,404,396,449,466,495,488,553,499,649])
	_p(S,[168,305,328,278,336,390,360,439,261,530,172,449,184,378],4)
	_p(K,[172,321,328,288,296,388,244,448,226,487,208,419,178,396])
	_p(B,[329,346,331,417,264,483,308,396])
	_h([302,377,261,470,344,337,328,409],26,D)
	_h([191,405,220,470,180,428,215,491],13)
	if id==1: return
	_p(K,[84,442,97,196,142,98,227,55,342,85,401,195,407,440,339,403,316,299,175,287,147,432])
	for i in 15:
		var x := 96+i*3
		_l([x,252,x+6,330,x-9,381,x-5,433],M,1)
	_p(D,[7,646,28,531,80,487,147,469,235,554,347,447,450,498,480,550,494,647])
	_h([28,539,149,469,10,635,102,621],35,M)
	_h([388,479,473,535,423,628,494,642],24,M)

func _head(id:int,e:int) -> void:
	var man := id==1
	var jaw := 368 if man else 350
	var chin := 421 if man else (392 if id==2 else 402)
	_p(B,[129,172,165,97,270,77,343,133,359,215,340,292,314,jaw,249,chin-4,215,chin,187,chin-12,151,jaw,132,291,126,256,133,221],5)
	_p(W,[144,162,224,116,297,145,309,195,265,204,235,229,240,259,282,273,317,259,286,312,267,329,254,368,229,chin-11,206,chin-10,184,365,157,324,143,277,153,255,183,249,197,223,148,206])
	_p(S,[132,220,142,176,173,170,203,203,217,218,200,260,172,276,141,259,154,241])
	_p(S,[243,218,281,194,326,199,336,242,309,252,271,266,247,252,231,242])
	_p(M,[293,193,321,176,347,166,344,272,318,311,311,277,325,244,309,215])
	_p(S,[323,264,329,290,308,jaw,250,chin-8,270,358,286,321,270,306])
	_h([330,277,291,354,273,300,249,389],23,M)
	_h([297,277,266,291,308,317,273,339],12,S)
	_h([138,286,163,346,163,303,186,360],13,M)
	_h([144,172,285,136,169,204,299,185],43,S)
	_l([153,267,177,275,190,269],M)
	_l([264,269,286,270,308,259,322,246],M)
	_l([274,273,293,271,310,263],M,0.8)
	if id==0:
		_p(R,[302,157,280,225,279,244,255,293,273,242,277,212])
		_l([305,155,283,218,281,245,254,301],W,2)
		_h([294,177,265,279,307,185,274,287],10,D)
	# Warm key light breaks across the cheek; the far plane falls into wine shadow.
	_p(SHADE,[290,164,345,181,339,279,306,jaw,248,chin-5,274,350,286,322,264,302,313,270,309,231])
	_p(Color("fff4d599"),[137,272,165,281,189,279,157,304,164,329,146,303])
	_l([136,250,140,283,155,325,181,363],LIGHT,3)
	_h([266,311,255,367,295,332,272,376],17,Color("52344299"))
	_h([142,265,159,282,158,276,183,284],9,BRONZE,0.9)
	_p(SHADE,[228,223,249,249,237,260,243,294,227,283])
	_eye(203,235,-1,0.84,id,e)
	_eye(239,235,1,1.04,id,e)
	if e==2:
		_l([204,189,212,206,211,221,219,230],D,2)
		_l([243,189,231,203,227,218],K,2)
		_h([212,201,226,208,219,217,232,216],5,M)
	elif e==1:
		_l([199,184,214,181,227,183,247,180],M)
		_l([203,191,216,188,234,190],S)
	# Bridge, reflected light, nostrils and lip planes.
	var tip := 187 if man else 196
	_p(B,[207,230,219,241,214,272,tip+7,292,223,301,241,291,233,303,211,312,tip-1,301,tip,294,207,251])
	_l([207,232,209,251,tip,295,tip+2,300,207,304],D,2)
	_l([212,268,205,290,217,287],W,3)
	_p(K,[215,306,228,299,236,301,230,304,225,303])
	_l([238,287,243,294,241,301],M)
	_h([201,302,219,309,207,311,223,317],7,M)
	_l([247,304,257,315,261,330],S)
	_l([185,307,178,320,177,332],S)
	var y := 340 if man else 335
	var f := [2,8,1][e] as int
	var opening := [1,6,14][e] as int
	var lip := Color("713440") if id==0 else Color("805453")
	_p(lip,[180,y+f,198,y-5,207,y-8,215,y-5,226,y-8,241,y-5,259,y+f,238,y+opening+5,222,y+opening+9,204,y+opening+8,193,y+opening+4])
	_p(K,[178,y+f+1,198,y-1,216,y,232,y-3,260,y+f,244,y+opening,213,y+opening+2,194,y+opening])
	if e==2:
		_p(W,[188,y+1,213,y+2,231,y-1,251,y+1,242,y+6,219,y+5,200,y+7])
		_p(B,[201,y+12,221,y+9,240,y+10,233,y+13,211,y+14])
		_l([177,y+4,182,y-3,191,y-6],D,2)
		_l([245,y-9,256,y-5,263,y+5],D,2)
	_l([180,y+f+1,196,y,216,y+1,231,y-1,256,y+f,262,y+f+3],K,2.3)
	_l([201,y+opening+4,212,y+opening+6,221,y+opening+5],W,2.2)
	_l([225,y+opening+5,230,y+opening+4],W,1.5)
	_p(S,[201,y+opening+11,235,y+opening+10,218,y+opening+17])
	_h([204,y+opening+11,229,y+opening+11,208,y+opening+17,231,y+opening+15],8,M)
	if e==1:
		var tx := 157 if id==2 else 289
		var drift := -1 if id==2 else 1
		_l([tx+6*drift,245,tx+9*drift,266,tx+2*drift,286,tx,304],Color("60455388"),6)
		_l([tx+5*drift,245,tx+8*drift,266,tx+drift,286,tx,304],Color.WHITE,2.6)
		_dot(tx,305,4,M)
		_dot(tx-1,304,3,W)
		_dot(tx-2,302,1.5,Color.WHITE)

func _eye(x:int,y:int,s:int,k:float,id:int,e:int) -> void:
	# Coordinates run from tear duct to temple on either side.
	var a := [0,-18,16][e] as int
	var b := [0,9,-7][e] as int
	var t := 15 if id==1 else 8
	_p(K,[x-4*s,y-26+a,x+7*s,y-31+a,x+47*s*k,y-43+b,x+64*s*k,y-42+b,x+82*s*k,y-29+b,x+54*s*k,y-35+b,x+9*s,y-30+a+t,x,y-28+a+t])
	_h([x,y-29+a,x+51*s*k,y-41+b,x+9*s,y-18+a,x+68*s*k,y-35+b],18,D)
	var outer := y-4+b
	var mid := x+s*31*k
	var end := x+s*65*k
	var inner := Vector2(x,y+4)
	var corner := Vector2(end,outer)
	var rise := [26,7,22][e] as int
	if id==1: rise-=5
	if id==2: rise+=4
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	var crease := PackedVector2Array()
	for i in 21:
		var u := i/20.0
		var lid := inner.bezier_interpolate(Vector2(x+s*19*k,y-rise*0.57),Vector2(end-s*21*k,y-rise*0.83),corner,u)
		upper.append(lid)
		crease.append(lid-Vector2(0,5+6*sin(PI*u)))
		lower.append(corner.bezier_interpolate(Vector2(end-s*17*k,y+14),Vector2(mid,y+15),inner,u))
	var white := upper.slice(0,-1)+lower.slice(0,-1)
	pen.draw_colored_polygon(white,Color("fff9e9"))
	var pupil := mid+([-5,3,-2][e] as int)
	var py := y+([0,7,-2][e] as int)
	var radius := 11 if e==2 else 13
	var iris := [Color("a55136"),Color("547a85"),G][clampi(id,0,2)] as Color
	# Clip the iris under the lids, especially when the gaze drops.
	for ring in 3:
		var disc := PackedVector2Array()
		for j in 32:
			disc.append(Vector2(pupil,py)+Vector2.from_angle(j*TAU/32)*(radius-[0,2,7][ring]))
		for patch in Geometry2D.intersect_polygons(white,disc):
			pen.draw_colored_polygon(patch,iris if ring==1 else K)
	for i in 9:
		var ray := Vector2.from_angle(0.4+i*0.29)
		var origin := Vector2(pupil,py)
		var tip := origin+ray*(radius-3)
		if Geometry2D.is_point_in_polygon(tip,white): pen.draw_line(origin+ray*6,tip,LIGHT,1,true)
	pen.draw_polyline(crease,D,1.8,true)
	pen.draw_polyline(upper,Color("25172d66"),9,true)
	pen.draw_polyline(upper,K,4.5,true)
	pen.draw_polyline(lower,K,1.8,true)
	_p(K,[end-s*15,outer-5,end+s*13,outer-10,end,outer+2])
	_dot(pupil-4,py-3,3.1,Color.WHITE)
	_dot(pupil+3,py+2,1.5,W)
	_l([mid-9,y+13,mid,y+14,mid+9,y+12],W,2)
	_l([x+6*s,y+12,mid,y+18,end-9*s,y+12],D)
	_h([x+15*s,y+14,end-9*s,y+10,x+10*s,y+23,end-17*s,y+21],12,M)
	for i in 4:
		_l([end-i*s*3,outer,end+s*(10-i*3),outer-12+i],K,1.4)
		_l([end+2*s,outer+5+i*2,end+s*(17-i),outer+i*6],M,0.9)

func _widow() -> void:
	_p(K,[51,442,69,288,64,202,99,110,159,49,224,20,298,37,360,84,408,166,418,292,445,408,424,452,481,519,492,641,326,567,233,518,310,443,359,340,336,204,280,155,218,136,148,174,122,243,137,372,192,454,228,487,92,517,18,555])
	_p(M,[57,432,80,251,74,192,111,105,173,50,224,26,293,45,336,80,262,54,167,104,114,189,94,291,102,382,162,467,91,452])
	_p(D,[80,346,89,202,129,116,218,56,280,52,356,103,396,168,411,329,436,403,375,470,271,512,360,383,379,284,337,172,238,112,159,147,119,213])
	_p(M,[322,91,381,147,403,258,390,236,402,361,368,414,384,338,359,193])
	_h([224,31,108,116,164,83,77,222],31,D)
	_h([95,255,83,410,74,311,62,439],28,K)
	_h([336,108,385,181,369,219,400,298],19,K)
	_h([432,394,386,456,373,421,297,493],17,M)
	_l([73,279,83,184,117,112,168,63,220,32],B,2)
	_l([109,265,122,190,166,140,225,116,284,138,346,191,376,285,364,365,332,425],G,3)
	_l([103,260,116,185,162,134,225,109,286,132,352,187,382,284,371,369],S)
	_h([165,133,222,110,165,144,226,122],14,G,2)
	_h([233,113,284,133,229,125,279,145],13,G,2)
	_p(K,[226,129,301,146,346,203,362,302,334,379,318,405,335,311,317,207,281,175,292,201,253,159])
	for i in 11:
		_l([239+i*4,137+i*2,300+i*4,181+i*3,327+i*3,246+i*4,325+i*2,333,293+i*3,397+i*4],S if i%4==0 else M,1.1)
	_l([254,139,294,185,306,238,303,282,310,322,288,376],K,2)
	_p(D,[18,554,99,452,178,474,246,508,419,435,475,515,356,492,260,551,100,505],4)
	_p(R,[62,493,131,500,248,539,400,469,441,475,349,506,258,561,149,527])
	_l([52,487,130,494,247,533,396,464,430,467],G,2)
	_h([93,512,205,544,35,604,192,635],24,K,2)
	_h([286,555,417,496,325,647,484,604],33,K,2)
	# Needle and lancet through the mourning clasp.
	for x in [135,153]:
		_l([x-14,544,x+19,639],K,10)
		_l([x-14,544,x+19,639],B,4)
		_dot(x-14,544,7,G)
		_dot(x-14,544,4,K)
	_p(K,[104,578,167,557,192,649,125,649],3)
	_l([109,582,164,564,167,573,112,591],G,2)
	_l([52,426,67,290,65,206,101,110,161,50,222,22],LIGHT,3)
	_l([405,166,416,295,442,408,424,445],BRONZE,4)
	_braid([107,258,120,189,164,137,225,112,285,135,349,189,379,284,368,366,331,425])
	_braid([59,489,132,497,246,535,398,466,431,470],20)
	_h([373,510,462,523,479,582,485,636],24,M)
	_h([20,584,81,539,54,643,98,640],20,S)
	for i in 6:
		_l([233+i*8,571,202+i*14,645],M,1.5)
	_seal(253,547)

func _seal(x:int,y:int) -> void:
	for i in 16:
		var v := Vector2(x,y)+Vector2.from_angle(i*TAU/16)*29
		_dot(v.x,v.y,5,K)
		_dot(v.x,v.y,3,G)
	_dot(x,y,27,G)
	_dot(x,y,24,K)
	_dot(x,y,19,R)
	pen.draw_arc(Vector2(x,y),25,PI,PI*1.65,26,LIGHT,3,true)
	pen.draw_arc(Vector2(x,y),17,0,PI,20,Color("531128"),4,true)
	_dot(x-8,y-9,3,Color("ff8670"))
	_p(G,[x,y-23,x+4,y-4,x+16,y,x+4,y+4,x,y+23,x-4,y+4,x-16,y,x-4,y-4])
	_dot(x,y,3,W)

func _veteran() -> void:
	_p(B,[328,235,355,212,372,218,375,240,359,283,343,301,326,296],4)
	_l([336,247,354,227,364,229,360,249,343,269,347,282,334,286],D,4)
	_p(K,[126,224,115,181,94,145,117,152,91,97,132,113,122,70,156,81,179,43,207,51,246,18,240,44,303,31,291,52,355,52,345,75,394,103,369,113,397,153,378,148,385,202,361,187,344,232,328,267,315,200,292,154,239,149,202,136,167,161,147,155])
	_p(M,[119,120,206,63,290,49,252,73,341,65,307,85,365,103,328,107,378,148,335,133,365,183,311,143,219,111,153,138])
	_h([132,154,222,119,119,106,262,45],29,K,2.5)
	_h([220,119,312,154,278,66,385,133],25,D,3)
	_h([308,155,333,226,344,123,365,189],19,M,2)
	_h([140,152,192,131,159,101,230,70],13,B)
	_l([164,175,199,165,263,172,286,169],M)
	_l([181,183,202,178,232,181],S)
	_p(D,[138,301,163,335,184,357,213,365,254,357,295,320,324,249,331,296,321,371,249,429,209,434,180,414,146,370],3)
	_p(M,[192,358,210,368,248,362,233,388,256,375,219,426,196,411,205,393,182,385])
	_h([142,310,190,363,162,387,218,429],22,K,2)
	_h([326,268,317,365,282,359,241,430],31,K,2)
	_h([295,307,248,354,279,367,225,405],18,S)
	_h([182,360,245,365,200,404,228,420],18,D,2)
	_h([198,317,236,314,174,335,263,329],20,D,2)
	_l([158,261,176,298,174,312],R,2)
	# Worn interlocking links; the near sleeve ends in a tied fold.
	for j in 13:
		var y := 465+j*14
		for i in 24:
			var x := 24+i*19+(j%2)*9
			if y < 455+absf(x-241)*0.43 or x>370 or x<maxf(20,142-j*13): continue
			var col := S if rng.randf()>0.36 else M
			_l([x-6,y-3,x-9,y+3,x-5,y+10,x+2,y+12,x+9,y+5,x+6,y-3,x,y-5],col,3)
			_l([x-7,y+3,x-4,y+8,x+1,y+9],B,1.3)
	_p(M,[363,454,443,480,470,514,477,550,453,580,412,573,385,554,371,513],4)
	_h([379,475,446,492,396,556,470,539],18,D,2)
	_p(D,[478,533,477,560,433,596,395,618,326,632,320,584,382,582,424,563],4)
	_l([468,549,424,578,368,600,324,604],S,3)
	_p(R,[346,571,378,577,392,623,366,632,359,615,340,643,320,630,357,596],3)
	_p(D,[73,469,157,388,186,429,246,475,341,397,391,449,354,485,246,523,159,496],5)
	_l([101,469,176,481,247,509,337,474,380,444],G,3)
	_h([143,416,217,460,167,479,245,500],16,M,2)
	_h([272,460,344,411,290,486,374,449],18,K,2)
	_p(R,[62,510,94,484,291,649,227,649],4)
	_l([86,498,263,645],G,2)
	_braid([101,469,176,481,247,509,337,474,380,444],21)
	_braid([86,498,256,641],19)
	_l([127,219,116,181,95,146,117,152,93,99,132,113,124,72,156,81,180,45,207,52,244,21],LIGHT,3)
	_l([369,113,395,151,379,148,384,200,362,187,348,217],BRONZE,3)
	_h([133,145,175,117,115,112,201,55],14,G)
	_h([146,345,183,375,165,388,207,424],14,B)
	_h([198,379,239,377,213,428,253,402],12,S)
	_p(SHADE,[335,265,349,239,359,236,343,272,345,281,335,284])
	_l([377,472,440,491,466,521],B,3)
	_l([388,510,410,554,454,540],G,2)
	for i in 4:
		_dot(387+17*i,484+6*i,5,K)
		_dot(386+17*i,483+6*i,3,LIGHT)
	_seal(139,542)

func _pilgrim() -> void:
	_p(D,[96,243,84,154,119,83,180,36,265,28,333,57,387,140,404,273,389,351,414,437,352,402,324,289,317,168,194,132,148,174],5)
	_h([118,133,264,38,145,85,344,112],31,S)
	_h([339,96,384,224,389,221,395,394],17,K,2)
	# Overlapping linen strips from the temple down across the injured eye.
	for i in 4:
		var y := 70+i*27
		var x := 136-i*10
		_p(B,[x,y+29,203,y-2,268,y-6,340,y+8,365,y+36,289,y+24,206,y+27,x-7,y+66],3)
		_l([x,y+53,197,y+20,266,y+13,337,y+23],S)
		_l([x+18,y+30,203,y+5,256,y+3],W,3)
		_h([282,y-1,333,y+10,298,y+22,355,y+29],14,M)
	_p(W,[117,132,198,156,245,207,329,225,339,280,279,273,226,250,205,192,111,167],3)
	_p(B,[117,132,198,154,259,205,339,221,341,248,254,226,191,170,113,151],2)
	_l([219,232,269,251,333,266],S,2)
	_h([254,228,332,249,268,266,338,276],23,S)
	_h([121,135,195,157,135,157,202,180],23,M)
	for i in 28:
		_dot(rng.randf_range(149,187),rng.randf_range(274,295),rng.randf_range(0.5,1.6),M)
	for i in 24:
		_dot(rng.randf_range(269,301),rng.randf_range(226,252),rng.randf_range(0.4,3),R)
	for i in 9:
		_l([343+i*4,169,327+i*6,280,339+i*5,355,309+i*7,425],K,2)
	_p(B,[83,430,145,388,197,429,260,449,358,384,404,418,445,487,345,509,227,558,118,502,55,489],5)
	_p(S,[82,435,183,479,227,469,142,418,217,445,242,455,364,398,292,464,381,446,232,531,145,471],2)
	_h([97,438,188,485,123,468,225,515],23,M)
	_h([288,486,394,438,237,536,365,490],28,M)
	_l([83,453,144,489,219,523,340,498,425,453],W,3)
	_p(R,[20,564,84,491,121,509,58,647,17,647],4)
	_l([35,576,91,504,101,510,46,632],G,2)
	_l([96,240,85,156,120,84,181,38,263,30],LIGHT,3)
	for i in 4:
		var y := 70+i*27
		_h([205,y+17,270,y+13,221,y+27,294,y+22],17,S)
		_l([203,y+1,267,y-3,339,y+10],LIGHT,2)
	_l([228,247,282,269,337,277],BRONZE,2)
	for i in 8:
		_l([342+i*3,187,337+i*5,286,349+i*3,343,335+i*6,391],S,1.2)
	_h([99,427,142,398,174,463,209,441],18,M)
	_h([310,441,358,401,349,435,406,431],18,S)
	_h([291,548,410,510,320,643,466,628],31,M)
	_braid([67,481,122,497,228,547,343,501,434,479],19)
	_braid([40,633,96,508],16)
	# Prayer beads and a fluted pilgrim's shell.
	for i in 33:
		var t := i/32.0
		var x := 112+264*t
		var y := 463+112*sin(PI*t)
		_dot(x,y,6,K)
		_dot(x,y,4,G if i%4==0 else M)
		_dot(x-1,y-2,1.4,W)
	_p(G,[243,573,279,599,278,613,265,627,246,635,222,631,206,616,206,600],3)
	for i in 9:
		var a := i*0.24-0.96
		_l([243,582,243+sin(a)*43,582+cos(a)*49],K,2)
	_dot(243,577,7,R)

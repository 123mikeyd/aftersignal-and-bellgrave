extends RefCounted
## Beat data: contact tick, total ticks (60 Hz), stamina, damage, reach, half-angle, kind.
const BEATS := {
	"thrust": [6,16,7,16,2.7,42,"melee"],
	"return_cut": [7,18,7,18,2.8,86,"melee"],
	"diagonal": [8,20,8,21,3.0,70,"melee"],
	"turn": [9,22,8,22,2.95,105,"melee"],
	"sweep": [12,30,12,31,3.35,123,"sweep"],
	"overhead": [22,54,14,46,2.9,44,"crush"],
	"rise": [18,46,15,44,2.95,69,"launch"],
	"slam": [25,62,18,72,3.2,78,"ground_slam"],
}
const ROUTES := {"L":"thrust", "LL":"return_cut", "LLL":"diagonal", "LLLL":"turn", "LLLLL":"sweep", "H":"overhead", "HH":"rise", "HHH":"slam", "LLH":"rise", "HL":"return_cut", "HLL":"sweep"}
# Meters of committed travel, finished at contact; no homing during recovery.
const STRIDE := {"thrust":0.72,"return_cut":0.40,"diagonal":0.56,"turn":0.44,"sweep":0.58,"overhead":0.52,"rise":0.66,"slam":0.75}
const LINK_TICK={"thrust":12,"return_cut":13,"diagonal":15,"turn":17,"sweep":24,"overhead":35,"rise":31,"slam":51}
const HEAVIES=["overhead","rise","slam"]
# Use the current blade position, not an ever-growing input history.
const EXIT_ROUTE={"thrust":["LL","H"],"return_cut":["LLL","LLH"],"diagonal":["LLLL","H"],"turn":["LLLLL","HH"],"sweep":["L","H"],"overhead":["HL","HH"],"rise":["LLL","HHH"],"slam":["L","H"]}
const GRACE := 0.20
const DANCE = {
	"thrust": [
		[-0.105,0.084,-0.234,-74,59,8,-2,0,0.879],
		[-0.19,0.17,-0.21,6,12,-28,5,-0.06,0.8],
		[-0.03,0.33,-0.54,2,3,16,-18,0.02,0.77],
		[0.03,0.31,-0.45,-12,-5,24,-14,0.04,0.76],
		[0.105,0.31,-0.335,40.5,-4.5,33.5,-8.5,0.055,0.775],
	],
	"return_cut": [
		[0.105,0.31,-0.335,40.5,-4.5,33.5,-8.5,0.055,0.775],
		[0.18,0.31,-0.22,93,-4,43,-3,0.07,0.79],
		[-0.04,0.35,-0.43,-11,6,-12,-8,-0.02,0.8],
		[-0.19,0.41,-0.18,-98,23,-47,-2,-0.08,0.84],
		[-0.185,0.475,-0.18,-87.0,46.5,-43.0,2.0,-0.07,0.845],
	],
	"diagonal": [
		[-0.185,0.475,-0.18,-87.0,46.5,-43.0,2.0,-0.07,0.845],
		[-0.18,0.54,-0.18,-76,70,-39,6,-0.06,0.85],
		[0.02,0.3,-0.41,12,-11,12,-13,0.03,0.78],
		[0.19,0.14,-0.24,76,-33,48,-19,0.08,0.74],
		[0.13,0.205,-0.25,93.0,-7.5,40.0,-11.5,0.0625,0.77],
	],
	"turn": [
		[0.13,0.205,-0.25,93.0,-7.5,40.0,-11.5,0.0625,0.77],
		[0.07,0.27,-0.26,110,18,32,-4,0.045,0.8],
		[-0.08,0.41,-0.39,-45,12,-22,-6,-0.03,0.82],
		[-0.15,0.38,-0.24,-82,34,-37,3,-0.05,0.84],
		[-0.175,0.285,-0.205,-92.0,5.5,-41.0,-7.5,-0.0575,0.78],
	],
	"sweep": [
		[-0.175,0.285,-0.205,-92.0,5.5,-41.0,-7.5,-0.0575,0.78],
		[-0.2,0.19,-0.17,-102,-23,-45,-18,-0.065,0.72],
		[0.0,0.13,-0.4,-8,-19,7,-19,0.02,0.71],
		[0.18,0.21,-0.2,90,-9,43,-12,0.07,0.75],
		[0.09,0.445,-0.2,122.5,27.5,28.0,-1.5,0.0425,0.81],
	],
	"overhead": [
		[0.09,0.445,-0.2,122.5,27.5,28.0,-1.5,0.0425,0.81],
		[0.0,0.68,-0.2,155,64,13,9,0.015,0.87],
		[-0.05,0.41,-0.44,-7,17,-9,-13,-0.02,0.81],
		[-0.12,0.15,-0.31,-25,-47,-23,-21,-0.04,0.74],
		[-0.14,0.135,-0.255,-47.0,-47.0,-29.5,-19.5,-0.05,0.73],
	],
	"rise": [
		[-0.14,0.135,-0.255,-47.0,-47.0,-29.5,-19.5,-0.05,0.73],
		[-0.16,0.12,-0.2,-69,-47,-36,-18,-0.06,0.72],
		[0.01,0.38,-0.38,17,38,8,-5,0.01,0.81],
		[0.13,0.59,-0.19,78,76,32,10,0.05,0.86],
		[0.095,0.665,-0.175,108.0,74.5,26.0,10.5,0.0375,0.87],
	],
	"slam": [
		[0.095,0.665,-0.175,108.0,74.5,26.0,10.5,0.0375,0.87],
		[0.06,0.74,-0.16,138,73,20,11,0.025,0.88],
		[0.02,0.2,-0.42,6,-27,3,-22,0.025,0.72],
		[0.04,0.115,-0.27,15,-54,8,-26,0.02,0.68],
		[-0.105,0.084,-0.234,-74,59,8,-2,0,0.879],
	],
}

const DANCE_TIMES = [0.0,.19,.40,.61,1.0]
# Stepping boot, lateral step, fore/aft travel and clearance; other boot stays put.
const STEPS = {"thrust":[1,.045,-.25,.09],"return_cut":[0,-.14,-.09,.08],
 "diagonal":[1,.12,-.15,.10],"turn":[0,-.09,-.14,.20],
 "sweep":[0,-.17,-.04,.07],"overhead":[1,.02,-.18,.10],
 "rise":[0,-.06,-.14,.08],"slam":[1,.10,-.21,.17]}

static func sample(action:String,t:float)->PackedFloat32Array:
	var weight:=action in ["slam","rise","overhead"]
	# Keep the authored strike at .40. Load late, then drive through contact.
	if weight and t<.40:
		t=.19*smoothstep(0.,.285,t) if t<.285 else lerpf(.19,.40,inverse_lerp(.285,.40,t))
	var keys:Array=DANCE[action]
	var i:=0
	while i<3 and t>DANCE_TIMES[i+1]: i+=1
	var u:=inverse_lerp(DANCE_TIMES[i],DANCE_TIMES[i+1],t)
	var q:=PackedFloat32Array()
	for j in 9:
		var a:float=keys[i][j]; var b:float=keys[i+1][j]
		# Carry velocity through contact, soften anticipation and the shared endpoints.
		var m:=0.0; var n:=0.0
		if i==2: m=(b-keys[i-1][j])*.42
		if i==1: n=(keys[i+2][j]-a)*.42
		if not weight:
			# Unevenly spaced Hermite tangents carry the blade through interior poses.
			var span:float=DANCE_TIMES[i+1]-DANCE_TIMES[i]
			if i>0:m=(b-keys[i-1][j])*span/(DANCE_TIMES[i+1]-DANCE_TIMES[i-1])*.82
			if i<3:n=(keys[i+2][j]-a)*span/(DANCE_TIMES[i+2]-DANCE_TIMES[i])*.82
		q.append(lerpf(a,b,u*u*(3.-2.*u))+u*(1.-u)*((1.-u)*m-u*n))
	if weight:
		var brace:=smoothstep(.04,.18,t)*(1.-smoothstep(.19,.40,t));var land:=smoothstep(.29,.40,t)*(1.-smoothstep(.48,.78,t))
		q[8]-=.074*brace+(.065 if action!="rise" else -.045)*land
		q[6]+=8.*brace-6.*land
	return q

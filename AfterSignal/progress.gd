extends RefCounted
var chapter:int=0
var objective:int=0
var flags:Dictionary={}
var hero:int=0
var active_seconds:float=0.0
var credits:bool=false
var training:String=""
var saved_hp:float=-1
var saved_max_hp:float=-1
func fresh():
	chapter=0; objective=0; hero=0; flags={}; active_seconds=0.0; credits=false; training=""; saved_hp=-1
	saved_max_hp=-1
func health_ratio_for(current_max_hp:float,saved_hero_max:float)->float:
	if saved_hp<=0: return 1.0
	# Legacy checkpoints lack a recorded scale; prefer the checkpoint hero's cap.
	var cap:=saved_max_hp if saved_max_hp>0 else saved_hero_max
	if cap<=0: cap=current_max_hp
	if cap<=0: return 1.0
	return clampf(saved_hp/cap,0.55,1.0)
func save_to(path:String)->bool:
	var f=FileAccess.open(path+'.tmp',FileAccess.WRITE)
	if f==null: return false
	f.store_string(JSON.stringify({'v':1,'chapter':chapter,'objective':objective,'flags':flags,'hero':hero,'active_seconds':active_seconds,'credits':credits,'training':training,'hp':saved_hp,'max_hp':saved_max_hp})); f.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+'.tmp'),ProjectSettings.globalize_path(path))==OK
func restore(path:String)->bool:
	if not FileAccess.file_exists(path): return false
	var data=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or data.get('v')!=1 or not data.get('flags') is Dictionary: return false
	chapter=clampi(int(data.get('chapter',0)),0,7); objective=maxi(0,int(data.get('objective',0))); hero=clampi(int(data.get('hero',0)),0,5); flags=data.flags.duplicate(true); active_seconds=maxf(0,float(data.get('active_seconds',0))); credits=bool(data.get('credits',false)); training=str(data.get('training','')); saved_hp=float(data.get('hp',-1))
	saved_max_hp=float(data.get('max_hp',-1)); return true

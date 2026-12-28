extends SceneTree
func _initialize():
 if not ResourceLoader.exists('res://pad.gd'):print('FAIL no gamepad chord layer');quit(1);return
 var pad=load('res://pad.gd').new()
 for mode in ['play','camp','title','talents','citymap','records']:
  var codes=[]
  for btn in [JOY_BUTTON_A,JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_B]:codes.append(pad.key(mode,btn,true))
  if mode=='play':assert(codes==[KEY_1,KEY_2,KEY_3,KEY_X])
  else:assert(codes[0]==KEY_ENTER and codes[3]==KEY_ESCAPE)
 assert(pad.key('camp',JOY_BUTTON_Y,false)==KEY_Y)
 assert(pad.key('citymap',JOY_BUTTON_Y,false)==KEY_F)
 assert(pad.key('play',JOY_BUTTON_DPAD_RIGHT,true)==KEY_U)
 assert(pad.key('play',JOY_BUTTON_DPAD_LEFT,true)==KEY_Z)
 assert(pad.key('play',JOY_BUTTON_B,false)==KEY_SPACE)
 print('PASS pad chords, menu isolation, forge, travel, history')
 quit()

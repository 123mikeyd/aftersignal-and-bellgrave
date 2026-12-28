extends RefCounted
# Only a press which started on a live battlefield is an attack. Menu clicks
# and releases do not leak into the first physics tick after a scene change.
var pending:StringName=&""
func capture(ev:InputEvent,live:bool):
	if not live:
		pending=&""
	elif ev is InputEventMouseButton and ev.pressed:
		if ev.button_index==MOUSE_BUTTON_LEFT: pending=&"light"
		elif ev.button_index==MOUSE_BUTTON_RIGHT: pending=&"heavy"
func take()->StringName:
	var press=pending; pending=&""; return press
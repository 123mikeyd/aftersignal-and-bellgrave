extends RefCounted

const War = preload("res://war.gd")
const Orders = preload("res://orderbook.gd")
const Story = preload("res://story.gd")
const Relics = preload("res://relics.gd")
const LIVE = ["user://last_company.sav", "user://pilgrimage_2.sav", "user://pilgrimage_3.sav"]
const TEST = ["user://test_run.sav", "user://test_run_2.sav", "user://test_run_3.sav"]
const MAX_BYTES = 16 * 1024 * 1024
var _limits := {
	"mirror_fire": [0, 12], "snow_camp": [0, 32], "sentence": [-1, 5],
	"zone": [0, Story.NAMES.size()], "camp": [0, 2], "order_id": [0, Orders.NAMES.size()],
	"trial": [-1, 6], "march_id": [-1, 6], "posted": [0, 25], "style": [0, 3],
	"weapon": [0, 8], "armor": [0, 8], "vault": [-1, Relics.NAMES.size()],
	"relic": [-1, Relics.NAMES.size()], "active_thread": [-1, 3], "rune": [-1, 4],
}

var testing := false
var _schema: Dictionary = War.new().pack()

func path(slot: int) -> String:
	if slot < 0 or slot >= LIVE.size():
		return ""
	return TEST[slot] if testing else LIVE[slot]

func _duration(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and value >= 0

func _valid(data: Dictionary) -> bool:
	# War.restore supplies missing expansion fields and extends early cleared arrays.
	if not data.has_all(["zone", "camp", "stats", "cleared"]):
		return false
	for key in data:
		if not _schema.has(key):
			continue
		var value: Variant = data[key]
		var default_value: Variant = _schema[key]
		if key == "time":
			if not _duration(value):
				return false
		elif typeof(value) != typeof(default_value):
			return false
		if _limits.has(key) and (value < _limits[key][0] or value >= _limits[key][1]):
			return false
		if value is Array and not default_value.is_empty():
			if key not in ["visited", "sleds", "cleared"] and value.size() != default_value.size():
				return false
			for item in value:
				if typeof(item) != typeof(default_value[0]):
					return false
	for key in ["kills", "cycle", "deaths"]:
		if data.get(key, 0) < 0:
			return false
	for level in data.stats:
		if level < 0:
			return false
	for seconds in data.get("watch", {}).values():
		if not _duration(seconds):
			return false
	for cells in data.get("maps", {}).values():
		if not cells is Dictionary:
			return false
	if data.get("debt",-1) not in [-1,0,1,2,3]:return false
	if data.has("deeds"):
		if not data.deeds is Array or data.deeds.size()!=4:return false
		for choice in data.deeds:
			if choice not in [-1,0,1]:return false
	var castle=data.get("keep",{})
	if not castle is Dictionary:return false
	for field in ["fires","seen","clear","keys","switches","freed","relics","defeated"]:
		if not castle.get(field,[]) is Array:return false
		for room in castle.get(field,[]):
			if not room is int or room<0 or room>=24:return false
	for area in [data.get("road", {}), data.get("tides", {}), castle]:
		if not area.get("camp", 0) is int or not area.get("answers", {}) is Dictionary:
			return false
		for key in ["fires", "seen", "clear", "tasks", "secrets", "bosses", "wheels", "divers", "found"]:
			if area.has(key) and not area[key] is Array:
				return false
	return data.get("grave", Vector3.ZERO).is_finite()

func _read(file: String) -> Dictionary:
	if not FileAccess.file_exists(file):
		return {}
	var stream := FileAccess.open(file, FileAccess.READ)
	if not stream:
		return {}
	# Check store_var's length prefix before get_var allocates its buffer.
	var size := stream.get_length()
	if size < 12 or size > MAX_BYTES or stream.get_32() != size - 4 or stream.get_32() != TYPE_DICTIONARY:
		return {}
	stream.seek(0)
	var data: Variant = stream.get_var(false)
	stream.close()
	return data if data is Dictionary and _valid(data) else {}

func _load_slot(slot: int) -> Dictionary:
	var file := path(slot)
	if not file.is_empty():
		# Prefer committed generations over an interrupted first write.
		for suffix in ["", ".bak", ".tmp"]:
			var data := _read(file + suffix)
			if not data.is_empty():
				return {"data": data, "recovered": suffix != ""}
	return {"data": {}, "recovered": false}

func read_slot(slot: int) -> Dictionary:
	return _load_slot(slot).data

func _replace(source: String, target: String) -> bool:
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(source), ProjectSettings.globalize_path(target)) == OK

func write_slot(slot: int, data: Dictionary) -> bool:
	var file := path(slot)
	if file.is_empty() or not _valid(data):
		return false
	var tmp := file + ".tmp"
	var backup := file + ".bak"
	var current := _read(file)
	# Don't truncate the only recoverable generation on a retry.
	if current.is_empty() and _read(backup).is_empty() and not _read(tmp).is_empty():
		if not _replace(tmp, backup):
			return false
	var stream := FileAccess.open(tmp, FileAccess.WRITE)
	if not stream:
		return false
	stream.store_var(data, false)
	stream.flush()
	var error := stream.get_error()
	stream.close()
	if error != OK or _read(tmp) != data:
		DirAccess.remove_absolute(tmp)
		return false
	# Stage the backup separately: a failed copy must leave the primary intact.
	if not current.is_empty():
		var staged := backup + ".tmp"
		if DirAccess.copy_absolute(file, staged) != OK or _read(staged) != current or not _replace(staged, backup):
			DirAccess.remove_absolute(staged)
			DirAccess.remove_absolute(tmp)
			return false
	return _replace(tmp, file)

func _region(data: Dictionary) -> String:
	if data.get('ford',-1)>=8:return 'The Retreat'
	if data.get('ford',-1)>=0:return 'Red Ford'
	if data.get("fort_active", false): return "Fortress of Debts"
	if data.get("drowned", false): return "The Drowned Sea"
	if data.get("crossing", false): return "The Exile Road"
	if data.get("trial", -1) >= 0: return "Order Trial"
	if data.get("under", false): return "The Underworld"
	if data.get("north", false): return "The Winter City"
	if data.get("rebellion", false): return "The Rebellion"
	if data.get("vault", -1) >= 0: return Relics.NAMES[data.vault]
	if data.get("over", false): return "The Dominion"
	if data.get("home", false): return "The Last Supper" if data.get("past", false) else "Company of Ghosts"
	return Story.NAMES[data.zone]

func list_slots() -> Array:
	var slots := []
	for slot in LIVE.size():
		var result := _load_slot(slot)
		var data: Dictionary = result.data
		var exists := not data.is_empty()
		var elapsed := 0.0
		for seconds in data.get("watch", {}).values():
			elapsed += seconds
		slots.append({
			"exists": exists, "recovered": result.recovered,
			"name": Orders.NAMES[data.get("order_id", 0)] if exists else "",
			"region": _region(data) if exists else "",
			"time": elapsed if elapsed > 0.0 else float(data.get("time", 0.0)),
			"kills": data.get("kills", 0), "cycle": data.get("cycle", 0),
		})
	return slots

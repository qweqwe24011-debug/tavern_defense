extends Node
## Persistent progression stored in user://.

const SAVE_PATH := "user://tavern_defense_save.json"

var unlocked_levels := 1
var completed := {}
var _disabled := false


func _ready() -> void:
	load_progress()


func load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		unlocked_levels = clampi(int(parsed.get("unlocked", 1)), 1, GameData.LEVELS.size())
		var raw: Variant = parsed.get("completed", {})
		if raw is Dictionary:
			completed = raw


func save_progress() -> void:
	if _disabled:
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"unlocked": unlocked_levels, "completed": completed}))
	f.close()


func is_unlocked(level_index: int) -> bool:
	return level_index < unlocked_levels


func is_completed(level_index: int) -> bool:
	return completed.has(str(level_index))


func complete_level(level_index: int) -> void:
	completed[str(level_index)] = true
	unlocked_levels = maxi(unlocked_levels, mini(level_index + 2, GameData.LEVELS.size()))
	save_progress()


func reset_progress() -> void:
	unlocked_levels = 1
	completed = {}
	save_progress()


func disable_saving() -> void:
	_disabled = true

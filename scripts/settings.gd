extends Node
## The player's settings: volume, mouse and fullscreen. They are kept in their own
## file, so "Start over" does not wipe them. Use from anywhere: Settings.volume

const PATH := "user://mossback_settings.json"

signal changed

var volume: float = 0.8            ## Everything, 0.0 to 1.0.
var music_volume: float = 0.7      ## The songs, 0.0 to 1.0.
var background_volume: float = 0.7 ## Birds, breeze and rain, 0.0 to 1.0.
var snore_volume: float = 1.0      ## The giant's snoring on top of that, 0.0 to 1.0.
var mouse_speed: float = 1.0       ## 0.3 (slow) to 3.0 (fast).
var invert_y: bool = false         ## Push the mouse up to look down.
var fullscreen: bool = false


func _ready() -> void:
	_load()
	apply()


## Makes the game match the settings, and remembers them.
func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, volume <= 0.001)
	var wanted := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != wanted and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(wanted)
	changed.emit()
	_save()


## How loud the snore should be, in decibels on top of its usual level.
func snore_db() -> float:
	return linear_to_db(maxf(snore_volume, 0.0001))


func _save() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"volume": volume, "music_volume": music_volume,
			"background_volume": background_volume, "snore_volume": snore_volume,
			"mouse_speed": mouse_speed, "invert_y": invert_y, "fullscreen": fullscreen}))


func _load() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var file := FileAccess.open(PATH, FileAccess.READ)
	if not file:
		return
	var data = JSON.parse_string(file.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	volume = clampf(float(data.get("volume", volume)), 0.0, 1.0)
	music_volume = clampf(float(data.get("music_volume", music_volume)), 0.0, 1.0)
	background_volume = clampf(float(data.get("background_volume", background_volume)), 0.0, 1.0)
	snore_volume = clampf(float(data.get("snore_volume", snore_volume)), 0.0, 1.0)
	mouse_speed = clampf(float(data.get("mouse_speed", mouse_speed)), 0.3, 3.0)
	invert_y = bool(data.get("invert_y", false))
	fullscreen = bool(data.get("fullscreen", false))

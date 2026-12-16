extends Node
## Plays the music and the background sounds (birds and a breeze, or rain).
## Songs take turns, with a quiet gap between them so they do not wear thin.
## The files are in audio/music and are written by tools/make_music.py.
## How loud they are is set in the settings menu (Settings.music_volume).

const FOLDER := "res://audio/music/"
const SONGS := ["garden", "lullaby"]      ## Played in this order, round and round.
const FIRST_WAIT := 2.5                   ## Seconds before the first song starts.
const GAP_MIN := 14.0                     ## The shortest quiet gap between songs.
const GAP_MAX := 30.0                     ## The longest.
const SONG_DB := -4.0                     ## How loud songs are with the slider at full.
const BACKGROUND_DB := -7.0               ## The same for the background sounds.
const FADE := 2.5                         ## Seconds to fade the background in or out.

var now_playing: String = ""              ## The song playing now, or "" in a gap.
var background: String = ""               ## The background sound playing now.

var _song: AudioStreamPlayer
var _background: AudioStreamPlayer
var _wait: float = FIRST_WAIT
var _next: int = 0
var _background_fade: Tween


func _ready() -> void:
	# Keep playing if the game is ever paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add_bus("Music")
	_add_bus("Background")
	_song = AudioStreamPlayer.new()
	_song.bus = "Music"
	_song.volume_db = SONG_DB
	add_child(_song)
	_background = AudioStreamPlayer.new()
	_background.bus = "Background"
	_background.volume_db = -60.0
	add_child(_background)
	Settings.changed.connect(_apply_volume)
	_apply_volume()


func _process(delta: float) -> void:
	if not _song.playing:
		now_playing = ""
		_wait -= delta
		if _wait <= 0.0:
			_play_next_song()
	var wanted := "rain" if Game.valley == "rain" else "meadow"
	if wanted != background:
		_change_background(wanted)


## Skips to the next song now. Handy for testing.
func skip() -> void:
	_song.stop()
	_wait = 0.0


func _play_next_song() -> void:
	var song: String = SONGS[_next % SONGS.size()]
	_next += 1
	_wait = randf_range(GAP_MIN, GAP_MAX)
	var stream: AudioStream = load(FOLDER + song + ".ogg")
	if stream == null:
		return
	_song.stream = stream
	_song.play()
	now_playing = song


func _change_background(wanted: String) -> void:
	background = wanted
	if _background_fade:
		_background_fade.kill()
	_background_fade = create_tween()
	if _background.playing:
		_background_fade.tween_property(_background, "volume_db", -60.0, FADE)
	_background_fade.tween_callback(func():
		var stream: AudioStreamOggVorbis = load(FOLDER + wanted + ".ogg")
		if stream == null:
			return
		stream.loop = true
		_background.stream = stream
		_background.play())
	_background_fade.tween_property(_background, "volume_db", BACKGROUND_DB, FADE)


func _add_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, "Master")


func _apply_volume() -> void:
	_set_bus("Music", Settings.music_volume)
	_set_bus("Background", Settings.background_volume)


func _set_bus(bus_name: String, volume: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(index, volume <= 0.001)

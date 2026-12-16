extends Node
## Plays the little sound effects. Use it from anywhere: Sfx.play("coin")

const NAMES := ["plant", "harvest", "water", "chew", "coin", "buy", "error",
	"stage", "snore", "rumble", "click", "mumble", "hiccup", "sneeze", "step", "jump", "land"]

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0

func _ready() -> void:
	for sound_name in NAMES:
		var path := "res://audio/%s.wav" % sound_name
		if ResourceLoader.exists(path):
			_streams[sound_name] = load(path)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)

func stream(sound_name: String) -> AudioStream:
	return _streams.get(sound_name)

func play(sound_name: String, volume_db: float = 0.0, pitch_wobble: float = 0.08) -> void:
	if not _streams.has(sound_name):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[sound_name]
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_wobble, pitch_wobble)
	p.play()

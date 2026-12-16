extends Node3D
## The tinyfolk village beside the stall. It only shows what is in the game data:
## Game.village_size() says how many huts there are, and Game.village_request is
## what the notice board asks for.

const WOOD := Color(0.62, 0.44, 0.28)
const ROOFS := [Color(0.85, 0.4, 0.35), Color(0.4, 0.6, 0.75), Color(0.9, 0.7, 0.3),
	Color(0.5, 0.7, 0.45), Color(0.7, 0.5, 0.75), Color(0.9, 0.55, 0.3)]

var giant: Node3D

var _huts: Array = []        # one Node3D per hut built so far
var _folk: Array = []        # one wandering villager per hut: {"node", "home", "phase"}
var _board: Node3D
var _board_label: Label3D
var _time := 0.0


func _ready() -> void:
	_board = Node3D.new()
	add_child(_board)
	for x in [-1.0, 1.0]:
		Build.cylinder(_board, 0.08, 0.1, 2.4, WOOD.darkened(0.2), Vector3(x, 1.2, 0.0))
	Build.box(_board, Vector3(2.6, 1.4, 0.1), WOOD.lightened(0.2), Vector3(0.0, 1.8, 0.0))
	Build.box(_board, Vector3(2.9, 0.12, 0.5), Color(0.85, 0.4, 0.35), Vector3(0.0, 2.62, 0.0))
	_board_label = Build.label(_board, "", Vector3(0.0, 3.5, 0.0), 40, Color(1.0, 0.95, 0.8))


## Where the notice board stands in the world right now.
func board_position() -> Vector3:
	return GiantShape.VILLAGE_BOARD * giant.size


func _process(delta: float) -> void:
	var size := Game.village_size()
	visible = size > 0
	if not visible:
		return
	_time += delta
	_board.position = board_position()
	while _huts.size() < mini(size, GiantShape.VILLAGE_HUTS.size()):
		_add_hut(_huts.size())
	for i in _huts.size():
		_huts[i].position = GiantShape.VILLAGE_HUTS[i] * giant.size
	# Villagers potter in little circles round their own hut.
	for person in _folk:
		var home: Vector3 = GiantShape.VILLAGE_HUTS[person["home"]] * giant.size
		var angle: float = _time * 0.5 + person["phase"]
		person["node"].position = home + Vector3(cos(angle) * 3.2, 0.06 * absf(sin(_time * 7.0 + person["phase"])), sin(angle) * 3.2)
		person["node"].rotation.y = -angle
	var wanted: Dictionary = Game.village_request
	if wanted.is_empty():
		_board_label.text = "VILLAGE NOTICES"
	else:
		_board_label.text = "WANTED by %s\n%d x %s  (%d given)\nPays %d coins" % [wanted["who"], wanted["need"],
			Balance.item_name(wanted["item"]), wanted["given"], Game.village_reward()]


func _add_hut(index: int) -> void:
	var hut := Node3D.new()
	add_child(hut)
	hut.rotation.y = index * 1.3
	var roof: Color = ROOFS[index % ROOFS.size()]
	# A round mud hut with a pointy roof, a door and a chimney.
	Build.cylinder(hut, 1.5, 1.6, 1.6, Color(0.9, 0.84, 0.72), Vector3(0.0, 0.8, 0.0))
	Build.cylinder(hut, 0.05, 2.0, 1.6, roof, Vector3(0.0, 2.4, 0.0))
	Build.box(hut, Vector3(0.6, 1.0, 0.1), WOOD.darkened(0.15), Vector3(0.0, 0.5, 1.56))
	Build.cylinder(hut, 0.14, 0.14, 0.7, WOOD.darkened(0.3), Vector3(0.7, 2.6, -0.3))
	Build.sphere(hut, 0.2, Color(1.0, 1.0, 1.0, 1.0), Vector3(0.7, 3.2, -0.3), Vector3.ONE, 0.0, 6)
	_huts.append(hut)
	# Each hut comes with one villager in a pointy hat.
	var person := Node3D.new()
	add_child(person)
	Build.sphere(person, 0.3, roof.lightened(0.2), Vector3(0.0, 0.42, 0.0), Vector3(1.0, 1.3, 1.0))
	Build.sphere(person, 0.22, Color(0.96, 0.8, 0.66), Vector3(0.0, 0.95, 0.0))
	Build.cylinder(person, 0.0, 0.26, 0.5, roof.darkened(0.2), Vector3(0.0, 1.35, 0.0))
	_folk.append({"node": person, "home": index, "phase": index * 2.1})

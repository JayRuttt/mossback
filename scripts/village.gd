extends Node3D
## The tinyfolk village beside the stall. It only shows what is in the game data:
## Game.village_size() says how many huts there are, and Game.village_request is
## what the notice board asks for.

const WOOD := Color(0.62, 0.44, 0.28)
## The building each new household puts up: the model, how big it is drawn, and
## how wide a circle its villager walks around it.
const HOMES := [
	["building_home_A_yellow", 3.2, 2.9], ["building_home_B_blue", 3.0, 3.0],
	["building_tavern_red", 2.8, 3.6], ["building_home_A_green", 3.2, 2.9],
	["building_windmill_yellow", 3.0, 3.3], ["building_home_B_red", 3.0, 3.0],
]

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
		var far: float = HOMES[person["home"] % HOMES.size()][2]
		person["node"].position = home + Vector3(cos(angle) * far, 0.0, sin(angle) * far)
		person["node"].rotation.y = atan2(sin(angle), -cos(angle))   # facing the way they walk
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
	# A little tinyfolk building. Each new household gets a different one.
	var home: Array = HOMES[index % HOMES.size()]
	Models.place(hut, "village/%s.gltf" % home[0], Vector3.ZERO, home[1])
	if index == 0:
		# The first family digs the village well.
		Models.place(hut, "village/building_well_blue.gltf", Vector3(-3.6, 0.0, 2.4), 2.6)
	_huts.append(hut)
	# Each hut comes with one villager in a pointy hat.
	var person := Characters.make(["wizard", "bear", "knight"][index % 3], 1.2)
	add_child(person)
	Characters.play(person, "Walking_A")
	_folk.append({"node": person, "home": index, "phase": index * 2.1})

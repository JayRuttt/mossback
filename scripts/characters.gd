class_name Characters
## The real character models and how to use them.
## They are the KayKit Adventurers by Kay Lousberg (free, CC0: see CREDITS.md).
## Every character has the same skeleton and the same list of animations, so
## anything that works for one works for all of them.
##
## Some animation names worth knowing: Idle, Walking_A, Running_A, Jump_Idle,
## Interact, PickUp, Use_Item, Throw, Cheer, Sit_Floor_Idle, Lie_Idle.

const MODELS := {
	"gardener": "res://assets/characters/Rogue.glb",
	"wizard": "res://assets/characters/Mage.glb",
	"knight": "res://assets/characters/Knight.glb",
	"bear": "res://assets/characters/Barbarian.glb",
}
## How tall the models are before we scale them.
const MODEL_HEIGHT := 2.2
## Animations that should repeat for as long as they play.
const LOOPING := ["Idle", "Walking_A", "Running_A", "Jump_Idle", "Sit_Floor_Idle", "Sit_Chair_Idle", "Lie_Idle"]
## The bones above the waist. Used to wave the arms about while the legs keep walking.
const UPPER_BODY := ["spine", "chest", "head", "upperarm.l", "lowerarm.l", "wrist.l", "hand.l", "handslot.l",
	"upperarm.r", "lowerarm.r", "wrist.r", "hand.r", "handslot.r"]


## Makes a character that stands `height` metres tall and faces "forward" (-Z)
## like everything else in the game. It starts out playing Idle.
static func make(kind: String, height: float = 1.5) -> Node3D:
	var character := Node3D.new()
	var model: Node3D = load(MODELS[kind]).instantiate()
	model.name = "Model"
	model.scale = Vector3.ONE * (height / MODEL_HEIGHT)
	model.rotation.y = PI      # the models face the other way round
	character.add_child(model)
	# Nobody in this valley needs a sword: empty both hands.
	for slot in ["handslot_l", "handslot_r"]:
		var hand := model.find_child(slot, true, false)
		if hand:
			for item in hand.get_children():
				item.visible = false
	var player := animation_player(character)
	for animation_name in LOOPING:
		if player.has_animation(animation_name):
			player.get_animation(animation_name).loop_mode = Animation.LOOP_LINEAR
	player.play("Idle")
	# Start everyone at a different moment so a crowd does not move in step.
	player.seek(randf() * 1.0, true)
	return character


static func animation_player(character: Node3D) -> AnimationPlayer:
	return character.get_node("Model/AnimationPlayer")


static func skeleton(character: Node3D) -> Skeleton3D:
	return character.get_node("Model/Rig/Skeleton3D")


## Plays an animation, fading over from whatever was playing. Asking for the one
## that is already playing does nothing, so it is safe to call every frame.
static func play(character: Node3D, animation_name: String, blend: float = 0.25, speed: float = 1.0) -> void:
	var player := animation_player(character)
	if player.current_animation != animation_name or not player.is_playing():
		player.play(animation_name, blend, speed)


## Hides a piece of the model by name, for example "Mage_Hat" or "Rogue_Cape".
static func hide_part(character: Node3D, part_name: String) -> void:
	var part := character.find_child(part_name, true, false)
	if part:
		part.visible = false


## A spot that follows the character's head. Things added to it are measured in
## the model's own size: the head is about 1 wide and its top is 0.95 above here.
static func head_slot(character: Node3D) -> Node3D:
	var bones := skeleton(character)
	var slot := bones.get_node_or_null("HeadSlot")
	if slot == null:
		var attachment := BoneAttachment3D.new()
		attachment.name = "HeadSlot"
		bones.add_child(attachment)
		attachment.bone_name = "head"
		slot = attachment
	return slot


## Takes off whatever the character was born wearing on its head.
static func bare_head(character: Node3D) -> void:
	var own := skeleton(character).get_node_or_null("head")
	if own:
		for item in own.get_children():
			item.visible = false


## A gardener's straw hat with a red band.
static func add_straw_hat(character: Node3D) -> void:
	var slot := head_slot(character)
	var straw := Color(0.93, 0.8, 0.45)
	Build.cylinder(slot, 0.92, 0.96, 0.06, straw, Vector3(0.0, 0.8, 0.0))
	Build.cylinder(slot, 0.4, 0.5, 0.34, straw, Vector3(0.0, 0.98, 0.0))
	Build.cylinder(slot, 0.51, 0.51, 0.1, Color(0.8, 0.3, 0.3), Vector3(0.0, 0.88, 0.0))


## A tall cook's hat in any colour.
static func add_cook_hat(character: Node3D, color: Color = Color(1.0, 1.0, 1.0)) -> void:
	bare_head(character)
	var slot := head_slot(character)
	Build.cylinder(slot, 0.4, 0.36, 0.5, color, Vector3(0.0, 1.05, 0.0))
	Build.sphere(slot, 0.5, color, Vector3(0.0, 1.4, 0.0), Vector3(1.0, 0.65, 1.0))

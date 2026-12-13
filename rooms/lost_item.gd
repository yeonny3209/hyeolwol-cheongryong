@tool
class_name LostItem
extends RoomArea
## 부탁받은 물건. 부탁을 받은 동안에만 보이고, 닿으면 줍는다. (GDD 3.9)

const GLOW: Color = Color(1.0, 0.85, 0.35)

@export var target: StringName = &""

var _clock: float = 0.0


func _wanted() -> bool:
	for id in Quests.IDS:
		var data: QuestData = Quests.data(id)
		if data.target == target and Quests.state(id) == Quests.State.ACTIVE and Quests.progress(id) < data.count:
			return true
	return false


func _process(delta: float) -> void:
	_clock += delta
	if Engine.is_editor_hint():
		return
	visible = _wanted()
	queue_redraw()


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or not _wanted():
		return
	for body in get_overlapping_bodies():
		if body is Player:
			Quests.on_found(target)
			Sfx.play(&"orb", 0.7)
			FxField.sparks(get_parent(), global_position + size * 0.5, 16, Vector2.UP, 90.0, 140.0, GLOW)


func _draw() -> void:
	var center: Vector2 = size * 0.5 + Vector2(0.0, sin(_clock * 2.4) * 2.0)
	draw_circle(center, 11.0, Color(GLOW, 0.14))
	draw_rect(Rect2(center - Vector2(4.0, 5.0), Vector2(8.0, 10.0)), GLOW)
	draw_rect(Rect2(center - Vector2(4.0, 1.0), Vector2(8.0, 2.0)), GLOW.darkened(0.45))

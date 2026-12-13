@tool
class_name Chest
extends Usable
## 보물함. 한 번 열면 세이브에 남는다. (GDD 3.10)

const WOOD: Color = Color(0.48, 0.30, 0.16)
const BRASS: Color = Color(0.95, 0.76, 0.32)

@export var reward_coins: int = 0
@export var reward_stones: int = 0
@export var reward_charm: StringName = &""


func key() -> String:
	var here: Room = room()
	return (here.room_id() if here != null else "") + "/" + String(name)


func opened() -> bool:
	return SaveManager.data != null and key() in SaveManager.data.chests


func hint_text() -> String:
	return "" if opened() else "열기"


func use(_user: Player) -> void:
	if SaveManager.data == null or opened():
		return
	SaveManager.data.chests.append(key())
	Loadout.add_coins(reward_coins)
	Loadout.add_stones(reward_stones)
	Loadout.give_charm(reward_charm)
	SaveManager.save()
	Sfx.play(&"cr_reset")
	FxField.sparks(get_parent(), global_position + Vector2(size.x * 0.5, size.y - 12.0), 24, Vector2.UP, 80.0, 180.0, BRASS)
	var parts: PackedStringArray = []
	if reward_coins > 0:
		parts.append("엽전 %d닢" % reward_coins)
	if reward_stones > 0:
		parts.append("영석 %d개" % reward_stones)
	if reward_charm != &"":
		parts.append(Loadout.charm(reward_charm).display_name)
	_talk([["", "받았다: " + ", ".join(parts)]])


func _draw() -> void:
	var base := Vector2(size.x * 0.5, size.y)
	var lid: float = -20.0 if not Engine.is_editor_hint() and opened() else -14.0
	draw_rect(Rect2(base + Vector2(-11.0, -12.0), Vector2(22.0, 12.0)), WOOD)
	draw_rect(Rect2(base + Vector2(-12.0, lid - 4.0), Vector2(24.0, 6.0)), WOOD.lightened(0.18))
	draw_rect(Rect2(base + Vector2(-2.0, -11.0), Vector2(4.0, 5.0)), BRASS)

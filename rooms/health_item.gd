@tool
class_name HealthItem
extends RoomArea
## 탐험 보상. 먹으면 최대 체력이 늘고 가득 찬다. 한 번 먹으면 세이브에 남아 다시 나오지 않는다. (GDD 3.4)

const CORE: Color = Color(1.0, 0.30, 0.34)
const RIM: Color = Color(1.0, 0.86, 0.80)
const HALF: Vector2 = Vector2(6.0, 8.0)
const BOB_HEIGHT: float = 2.5
const BOB_SPEED: float = 2.4
const PICK_SOUND: StringName = &"cr_reset"

var _time: float = 0.0


func _ready() -> void:
	super()
	if not Engine.is_editor_hint() and SaveManager.data != null and item_id() in SaveManager.data.health_items:
		queue_free()


## 어느 방의 아이템인지까지 붙인 이름. 구역마다 하나씩이라 겹치지 않는다.
func item_id() -> String:
	var owner_room: Room = room()
	return (owner_room.room_id() if owner_room != null else "") + "/" + String(name)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _player_entered(player: Player) -> void:
	if SaveManager.data != null:
		SaveManager.data.take_health_item(item_id())
		SaveManager.save()
	var grown: int = Room.saved_max_health() if SaveManager.data != null else mini(player.max_health + Room.TUNING.PLAYER_HEALTH_FRAGMENT, Room.TUNING.PLAYER_HEALTH_CAP)
	player.set_health(grown, grown)
	Sfx.play(PICK_SOUND)
	FxField.sparks(get_parent(), global_position + size * 0.5, 18, Vector2.UP, 60.0, 180.0, CORE)
	queue_free()


func _draw() -> void:
	var center: Vector2 = size * 0.5 + Vector2(0.0, sin(_time * BOB_SPEED) * BOB_HEIGHT)
	draw_circle(center, HALF.y * 1.8, Color(CORE, 0.12))
	_diamond(center, HALF + Vector2.ONE * 1.5, RIM)
	_diamond(center, HALF, CORE)


func _diamond(center: Vector2, half: Vector2, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([center + Vector2(0.0, -half.y), center + Vector2(half.x, 0.0), center + Vector2(0.0, half.y), center + Vector2(-half.x, 0.0)]), color)

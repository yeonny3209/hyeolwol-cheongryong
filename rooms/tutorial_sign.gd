@tool
class_name TutorialSign
extends RoomArea
## 프롤로그의 조작 안내 (GDD 2.6): 설송암 앞마당의 나무 팻말. 단풍이 곁에 서면 위에 조작법이 떠오른다.
## 글은 Story.TUTORIAL에 있고, 키 이름은 다시 정한 키(InputLabel)를 따른다.

const TEXT_SIZE: int = 10
const FADE_RATE: float = 4.0
const POST: Color = Color(0.30, 0.21, 0.14)
const BOARD: Color = Color(0.52, 0.38, 0.24)
const LIFT: float = 54.0

@export var key: StringName = &""

var _near: bool = false
var _fade: float = 0.0


func _process(delta: float) -> void:
	_fade = move_toward(_fade, 1.0 if _near or Engine.is_editor_hint() else 0.0, FADE_RATE * delta)
	queue_redraw()


func text() -> String:
	var entry: Array = Story.TUTORIAL.get(key, ["", &""])
	if key == &"move":
		return String(entry[0]) % (InputLabel.of(&"move_left") + " " + InputLabel.of(&"move_right"))
	return String(entry[0]) % InputLabel.of(entry[1])


func _draw() -> void:
	var base := Vector2(size.x * 0.5, size.y)
	draw_rect(Rect2(base + Vector2(-1.5, -26.0), Vector2(3.0, 26.0)), POST)
	draw_rect(Rect2(base + Vector2(-11.0, -30.0), Vector2(22.0, 12.0)), BOARD)
	draw_rect(Rect2(base + Vector2(-11.0, -30.0), Vector2(22.0, 1.5)), BOARD.lightened(0.25))
	for i in 3:
		draw_rect(Rect2(base + Vector2(-7.0 + i * 5.0, -26.0), Vector2(3.0, 1.0)), POST)
	if _fade > 0.0 and not Engine.is_editor_hint():
		MenuType.write_over_art(self, MenuType.TEXT, text(), base + Vector2(0.0, -LIFT), TEXT_SIZE, Color(MenuType.PAPER, _fade), 3)


func _player_entered(_player: Player) -> void:
	_near = true


func _player_exited(_player: Player) -> void:
	_near = false

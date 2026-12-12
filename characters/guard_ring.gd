class_name GuardRing
extends Node2D
## 막기의 겉모습. 몸을 두른 고리가 남은 막기 시간만큼 줄어들고, 앞쪽에 막는 날이 선다.
## 처음 맞았을 때는 막는 법을 머리 위에 알려 준다. 한 번이라도 튕겨 내면 더 알리지 않는다.

const RADIUS: float = 24.0
const CENTER: Vector2 = Vector2(0.0, -20.0)
const FRONT_ARC: float = 0.9
const TIP_TEXT: String = "%s 꾹 눌러 막기"
## 화면 단추는 이름이 "막기"라서 위 문장에 넣으면 말이 겹친다
const TOUCH_TIP_TEXT: String = "막기 단추를 꾹 누른다"
const TIP_TIME: float = 3.0
const TIP_AT: Vector2 = Vector2(0.0, -50.0)
const TIP_SIZE: int = 10

## 이번 실행에서 한 번이라도 막기에 성공했는지
static var learned: bool = false

var _player: Player
var _tip_left: float = 0.0


func _init(player: Player) -> void:
	_player = player
	z_index = 1


## 맞았을 때 부른다
func remind() -> void:
	if not learned:
		_tip_left = TIP_TIME


func _process(delta: float) -> void:
	_tip_left = maxf(_tip_left - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	if _tip_left > 0.0 and not learned:
		var tip: String = TOUCH_TIP_TEXT if InputRouter.using_touch else TIP_TEXT % InputLabel.of(&"guard")
		MenuType.write_over_art(self, MenuType.TEXT, tip, TIP_AT, TIP_SIZE, MenuType.PAPER, 3)
	if not _player.is_guarding():
		return
	var tint: Color = ConceptLook.current().accent
	var left: float = _player.guard_fraction()
	draw_arc(CENTER, RADIUS, -PI * 0.5, -PI * 0.5 + TAU * left, 40, Color(tint, 0.55), 1.5)
	var facing_angle: float = 0.0 if _player.facing > 0 else PI
	draw_arc(CENTER, RADIUS - 5.0, facing_angle - FRONT_ARC, facing_angle + FRONT_ARC, 16, Color(1.0, 0.96, 0.9, 0.85), 3.0)

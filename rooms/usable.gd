@tool
class_name Usable
extends RoomArea
## 가까이 서면 안내 글이 뜨고 상호작용(W)으로 쓰는 것의 공통 부분. 상인, 주민, 비밀 틈, 보물함이 잇는다.

const ACTION: StringName = &"interact"
const HINT_SIZE: int = 9
## 닫은 키가 곧바로 다시 열지 않게 잠깐 쉰다
const REOPEN_GUARD: float = 0.35

var _player: Player
var _hint: Label
var _clock: float = 0.0
var _rest: float = 0.0
var _busy: bool = false


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	_hint = Label.new()
	_hint.add_theme_font_override(&"font", MenuType.TEXT)
	_hint.add_theme_font_size_override(&"font_size", HINT_SIZE)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.size = Vector2(140.0, 14.0)
	_hint.position = Vector2(size.x * 0.5 - 70.0, -16.0)
	_hint.visible = false
	add_child(_hint)


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_rest = maxf(_rest - delta, 0.0)
	_hint.visible = _player != null and not _busy and hint_text() != ""
	if not _hint.visible:
		return
	_hint.text = "%s  %s" % [InputLabel.of(ACTION), hint_text()]
	if _rest <= 0.0 and _player.health > 0 and Input.is_action_just_pressed(ACTION):
		use(_player)


## 안내 글. 빈 글이면 지금은 쓸 수 없다.
func hint_text() -> String:
	return ""


func use(_user: Player) -> void:
	pass


func arrival_point() -> Vector2:
	return global_position + Vector2(size.x * 0.5, size.y)


func arrival_facing() -> int:
	return 1


func _talk(lines: Array) -> void:
	_busy = true
	_hint.visible = false
	var box: DialogueBox = DialogueBox.play(self, lines, true)
	await box.finished
	_busy = false
	_rest = REOPEN_GUARD


func _player_entered(player: Player) -> void:
	_player = player


func _player_exited(_left: Player) -> void:
	_player = null


## 임시 그림의 사람: 발밑 가운데를 base로 두루마기, 머리, 갓이나 두건
func draw_person(base: Vector2, robe: Color, hat: Color) -> void:
	var sway: float = sin(_clock * 2.0) * 0.6
	draw_colored_polygon(PackedVector2Array([base + Vector2(-9.0, 0.0), base + Vector2(-5.0, -22.0 + sway), base + Vector2(5.0, -22.0 + sway), base + Vector2(9.0, 0.0)]), robe)
	draw_rect(Rect2(base + Vector2(-6.0, -13.0), Vector2(12.0, 2.0)), robe.darkened(0.4))
	draw_circle(base + Vector2(0.0, -27.0 + sway), 5.5, Color(0.92, 0.76, 0.62))
	draw_colored_polygon(PackedVector2Array([base + Vector2(-10.0, -29.0 + sway), base + Vector2(0.0, -38.0 + sway), base + Vector2(10.0, -29.0 + sway)]), hat)

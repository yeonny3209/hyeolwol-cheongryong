@tool
class_name Lever
extends RoomArea
## 지름길 지렛대. 앞에서 상호작용(W)하면 이어진 쇠살 문이 열리고 세이브에 남는다. 반대편에서는 열 수 없다. (GDD 3.1: 지름길)

const ACTION: StringName = &"interact"
const POST: Color = Color(0.30, 0.24, 0.20)
const HANDLE: Color = Color(0.55, 0.50, 0.46)
const KNOB: Color = Color(0.85, 0.20, 0.18)

@export var gate_path: NodePath

var _gate: Gate
var _player: Player
var _pulled: bool = false
var _hint: Label


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	_gate = get_node_or_null(gate_path) as Gate
	_pulled = _gate != null and _gate.is_open
	_hint = Label.new()
	_hint.add_theme_font_override(&"font", MenuType.TEXT)
	_hint.add_theme_font_size_override(&"font_size", 9)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.size = Vector2(100.0, 14.0)
	_hint.position = Vector2(size.x * 0.5 - 50.0, -18.0)
	_hint.visible = false
	add_child(_hint)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_hint.visible = _player != null and not _pulled
	_hint.text = "%s  당기기" % InputLabel.of(ACTION)
	if _player != null and not _pulled and Input.is_action_just_pressed(ACTION):
		pull()


func pull() -> void:
	_pulled = true
	queue_redraw()
	Sfx.play(&"ui_ok")
	if _gate == null:
		return
	if SaveManager.data != null:
		SaveManager.data.unlock(_gate.save_key())
		SaveManager.save()
	_gate.open()


func _player_entered(player: Player) -> void:
	_player = player


func _player_exited(_left: Player) -> void:
	_player = null


func _draw() -> void:
	var base := Vector2(size.x * 0.5, size.y)
	draw_rect(Rect2(base + Vector2(-7, -4), Vector2(14, 4)), POST.darkened(0.3))
	draw_rect(Rect2(base + Vector2(-2, -14), Vector2(4, 10)), POST)
	var tip: Vector2 = base + (Vector2(9, -20) if _pulled else Vector2(-9, -20))
	draw_line(base + Vector2(0, -12), tip, HANDLE, 2.0)
	draw_circle(tip, 2.5, KNOB)

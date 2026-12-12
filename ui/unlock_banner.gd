class_name UnlockBanner
extends CanvasLayer
## 보스를 쓰러뜨리고 새 힘을 얻었을 때 게임을 멈추고 무엇을 얻었는지, 어떤 키로 쓰는지 알려 준다.
## 잠깐 기다린 뒤 점프, 공격, 상호작용, 확인 키로 닫는다. 이름과 설명은 AbilityText.

signal closed

const LAYER: int = 12
const MIN_SHOW: float = 0.9
const CLOSE_ACTIONS: Array[StringName] = [&"jump", &"attack", &"interact", &"ui_accept"]
const PANEL_WIDTH: float = 360.0
const ROW: float = 40.0
const HEAD: float = 46.0
const DIM: Color = Color(0.0, 0.0, 0.02, 0.72)
const PANEL: Color = Color(0.05, 0.04, 0.07, 0.94)
const EDGE: Color = Color(0.70, 0.58, 0.40, 0.7)

var _ids: Array = []
var _age: float = 0.0
var _canvas: Control


## ids 가운데 이 컨셉에서 보여 줄 것이 있을 때만 띄운다. 띄웠으면 그 알림을 돌려준다.
static func open_for(host: Node, ids: Array) -> UnlockBanner:
	var visible_ids: Array = ids.filter(func(id: Variant) -> bool: return AbilityText.shown(StringName(id)))
	if visible_ids.is_empty():
		return null
	var banner := UnlockBanner.new()
	banner._ids = visible_ids
	host.get_tree().current_scene.add_child(banner)
	return banner


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	MenuType.enter_sharp(get_window())
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_paint)
	add_child(_canvas)
	Sfx.play(&"unlock")


func _process(delta: float) -> void:
	_age += delta
	_canvas.queue_redraw()
	if _age < MIN_SHOW:
		return
	for action in CLOSE_ACTIONS:
		if InputMap.has_action(action) and Input.is_action_just_pressed(action):
			_close()
			return


func _close() -> void:
	get_tree().paused = false
	MenuType.leave_sharp(get_window())
	Sfx.play(&"ui_ok")
	closed.emit()
	queue_free()


func _paint() -> void:
	var view: Vector2 = _canvas.get_viewport_rect().size
	var a: float = minf(_age / 0.3, 1.0)
	_canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(DIM, DIM.a * a))
	var height: float = HEAD + ROW * _ids.size() + 26.0
	var panel := Rect2(Vector2((view.x - PANEL_WIDTH) * 0.5, (view.y - height) * 0.5), Vector2(PANEL_WIDTH, height))
	_canvas.draw_rect(panel, Color(PANEL, PANEL.a * a))
	_canvas.draw_rect(panel, Color(EDGE, EDGE.a * a), false, 1.0)
	var accent: Color = ConceptLook.current().accent
	MenuType.write_over_art(_canvas, MenuType.TEXT, "새로운 힘을 얻었다", Vector2(view.x * 0.5, panel.position.y + 26.0), 15, Color(MenuType.PAPER, a), 2)
	_canvas.draw_rect(Rect2(panel.position + Vector2(40, 34), Vector2(PANEL_WIDTH - 80, 1)), Color(accent, 0.7 * a))
	for i in _ids.size():
		_paint_row(StringName(_ids[i]), Vector2(panel.position.x + 24.0, panel.position.y + HEAD + ROW * i + 14.0), a, accent)
	if _age >= MIN_SHOW:
		var blink: float = 0.55 + 0.45 * sin(_age * 4.0)
		MenuType.write_over_art(_canvas, MenuType.TEXT, "%s 키로 계속" % InputLabel.of(&"jump"), Vector2(view.x * 0.5, panel.end.y - 8.0), 9, Color(MenuType.SOFT, a * blink), 1)


func _paint_row(id: StringName, at: Vector2, a: float, accent: Color) -> void:
	var key: String = AbilityText.key_of(id)
	MenuType.write(_canvas, MenuType.TEXT, AbilityText.name_of(id), at, 13, Color(accent.lightened(0.35), a))
	if key != "":
		var label: String = "[%s]" % key
		var width: float = MenuType.width(MenuType.TEXT, label, 10)
		MenuType.write(_canvas, MenuType.TEXT, label, at + Vector2(PANEL_WIDTH - 48.0 - width, 0), 10, Color(MenuType.SOFT, a))
	MenuType.write(_canvas, MenuType.TEXT, AbilityText.hint_of(id), at + Vector2(0, 15), 9, Color(MenuType.PAPER, 0.85 * a))

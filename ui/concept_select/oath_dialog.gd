class_name OathDialog
extends Control
## 컨셉을 정말 고를지 한 번 더 묻는 확인창. 두루마리가 위아래로 펼쳐지고, 고르면 낙관이 찍힌다. (GDD 1장)

signal sworn
signal declined

const CENTER: Vector2 = Vector2(320.0, 180.0)
const PAPER: Vector2 = Vector2(318.0, 146.0)
const OPEN_TIME: float = 0.30
const CLOSE_TIME: float = 0.18
const DIM: float = 0.66
const ROLLER: Vector2 = Vector2(338.0, 7.0)
const YES_AREA: Rect2 = Rect2(32.0, 110.0, 112.0, 24.0)
const NO_AREA: Rect2 = Rect2(154.0, 110.0, 132.0, 24.0)
const SEAL_AT: Vector2 = Vector2(281.0, 72.0)
const SEAL_SIZE: Vector2 = Vector2(30.0, 52.0)
const SEAL_TILT: float = -0.12
const STAMP_TIME: float = 0.13
## 낙관을 찍고 나서 넘어가기 전까지 보여 주는 시간
const STAMP_HOLD: float = 0.50
const PAPER_COLOR: Color = Color(0.052, 0.038, 0.050)

## 낙관을 찍기 시작했는지
var sealed: bool = false

var _intro: ConceptIntro
var _accent: Color
var _opened: float = 0.0
var _clip: Control
var _page: Control
var _rollers: Control
var _seal: Control
var _yes: InkButton
var _no: InkButton
var _tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# 창 뒤에 있는 것이 눌리지 않게 막는다
	mouse_filter = Control.MOUSE_FILTER_STOP
	_clip = _add_layer(self)
	_clip.clip_contents = true
	_page = _add_layer(_clip, _write_page)
	_page.size = PAPER
	_yes = InkButton.make("선택한다", YES_AREA)
	_no = InkButton.make("다시 생각한다", NO_AREA)
	_yes.pressed.connect(_swear)
	_no.pressed.connect(declined.emit)
	_page.add_child(_yes)
	_page.add_child(_no)
	_yes.focus_neighbor_right = _yes.get_path_to(_no)
	_no.focus_neighbor_left = _no.get_path_to(_yes)
	_seal = _add_layer(self, _draw_seal)
	_rollers = _add_layer(self, _draw_rollers)
	hide()


func _add_layer(parent: Control, painter: Callable = Callable()) -> Control:
	var layer := Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if painter.is_valid():
		layer.draw.connect(painter)
	parent.add_child(layer)
	return layer


func ask(concept: StringName) -> void:
	_intro = ConceptIntro.of(concept)
	_accent = ConceptLook.of(concept).accent
	for button: InkButton in [_yes, _no]:
		button.accent = _accent
		button.disabled = false
	sealed = false
	_seal.hide()
	_seal.position = CENTER - PAPER * 0.5 + SEAL_AT
	show()
	_page.queue_redraw()
	_roll(1.0, OPEN_TIME, Tween.EASE_OUT)
	# 되돌릴 수 없는 선택이라, 무심코 한 번 더 누른 것만으로 정해지지 않게 '다시 생각한다'에서 시작한다
	_no.grab_focus()


func dismiss() -> void:
	_roll(0.0, CLOSE_TIME, Tween.EASE_IN)
	_tween.tween_callback(hide)


func _roll(to: float, time: float, how: Tween.EaseType) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_unroll, _opened, to, time).set_trans(Tween.TRANS_CUBIC).set_ease(how)


func _unroll(amount: float) -> void:
	_opened = amount
	var height: float = PAPER.y * amount
	_clip.position = CENTER - Vector2(PAPER.x, height) * 0.5
	_clip.size = Vector2(PAPER.x, height)
	_page.position = Vector2(0.0, (height - PAPER.y) * 0.5)
	_rollers.queue_redraw()
	queue_redraw()


## 낙관을 찍고 조금 보여 준 뒤 알린다.
func _swear() -> void:
	sealed = true
	for button: InkButton in [_yes, _no]:
		button.disabled = true
	_seal.show()
	_seal.queue_redraw()
	_seal.rotation = SEAL_TILT
	var stamp: Tween = create_tween()
	stamp.set_parallel()
	stamp.tween_property(_seal, "scale", Vector2.ONE, STAMP_TIME).from(Vector2.ONE * 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	stamp.tween_property(_seal, "modulate:a", 1.0, STAMP_TIME).from(0.0)
	await stamp.finished
	Sfx.play(&"hit_heavy", 0.72)
	_jolt()
	await get_tree().create_timer(STAMP_HOLD).timeout
	sworn.emit()


## 도장을 내리찍은 손맛: 창이 짧게 출렁인다.
func _jolt() -> void:
	var jolt: Tween = create_tween()
	jolt.tween_property(self, "position", Vector2.ZERO, 0.22).from(Vector2(0.0, 5.0)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# --- 그리기 ---

func _draw() -> void:
	draw_rect(Rect2(Vector2(-20.0, -20.0), size + Vector2(40.0, 40.0)), Color(0.0, 0.0, 0.0, DIM * minf(_opened * 1.4, 1.0)))


func _write_page() -> void:
	if _intro == null:
		return
	_page.draw_rect(Rect2(Vector2.ZERO, PAPER), PAPER_COLOR)
	for inset: float in [5.0, 7.5]:
		_page.draw_line(Vector2(inset, 0.0), Vector2(inset, PAPER.y), Color(_accent, 0.5), 0.5)
		_page.draw_line(Vector2(PAPER.x - inset, 0.0), Vector2(PAPER.x - inset, PAPER.y), Color(_accent, 0.5), 0.5)
	var middle: float = PAPER.x * 0.5
	MenuType.write_centered(_page, MenuType.TEXT, "%s을 선택하시겠습니까?" % _intro.name, Vector2(middle, 35.0), 16, MenuType.PAPER)
	MenuType.write_centered(_page, MenuType.TEXT, "이 선택은 되돌릴 수 없다.", Vector2(middle, 56.0), 12, _accent.lightened(0.2))
	MenuType.write_centered(_page, MenuType.TEXT, "한 권을 몸에 새기면 다른 쪽의 기운은", Vector2(middle, 78.0), 10, MenuType.SOFT)
	MenuType.write_centered(_page, MenuType.TEXT, "몸이 받아들이지 못한다.", Vector2(middle, 91.0), 10, MenuType.SOFT)


## 종이의 위아래 끝에 달린 축
func _draw_rollers() -> void:
	if _opened <= 0.0:
		return
	var shape := ShapeBatch.new()
	for side: float in [-1.0, 1.0]:
		var at: Vector2 = CENTER + Vector2(0.0, side * PAPER.y * 0.5 * _opened)
		shape.rect(Rect2(at - ROLLER * 0.5, ROLLER), _accent.darkened(0.72))
		shape.rect(Rect2(at - ROLLER * 0.5 + Vector2(0.0, 1.5), Vector2(ROLLER.x, 1.5)), _accent.darkened(0.35))
		for end: float in [-1.0, 1.0]:
			var knob: Vector2 = at + Vector2(end * (ROLLER.x * 0.5 + 3.0), 0.0)
			shape.rect(Rect2(knob - Vector2(4.0, 5.0), Vector2(8.0, 10.0)), _accent.darkened(0.15))
			shape.rect(Rect2(knob - Vector2(4.0, 3.0), Vector2(8.0, 2.0)), _accent.lightened(0.45))
	shape.draw_outlined(_rollers, Color(0.02, 0.0, 0.01), [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)] as Array[Vector2])


## 컨셉의 한자를 새긴 낙관
func _draw_seal() -> void:
	if _intro == null:
		return
	var area := Rect2(-SEAL_SIZE * 0.5, SEAL_SIZE)
	_seal.draw_rect(area, _accent.darkened(0.12))
	_seal.draw_rect(area.grow(-2.2), MenuType.PAPER, false, 1.0)
	for i in 2:
		MenuType.write_centered(_seal, MenuType.TITLE, _intro.hanja[i], Vector2(0.0, -3.5 + i * 22.0), 21, MenuType.PAPER)

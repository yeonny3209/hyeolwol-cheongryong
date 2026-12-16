class_name ConceptSelect
extends Control
## 프롤로그의 바람집에서 설송이 비급 두 권을 내밀면 혈월과 청룡 가운데 하나를 고르는 화면. (GDD 1장, 2.6)
## 나란히 보기 → 한쪽을 누르면 그쪽이 커지며 그림은 왼쪽, 설명은 오른쪽 → 선택하기 → 확인창 → 바람집으로 돌아간다.
## 고른 컨셉은 슬롯에 잠기고, 바람집에서 비급이 몸에 새겨지는 장면이 이어진다.

enum Step { CHOOSE, MOVING, READ, CONFIRM, LEAVE }

## 고른 뒤 돌아가는 바람집과 설 자리 (world_layout.py의 z0_03)
const WIND_HOUSE_SCENE: String = "res://rooms/zone_0/z0_03.tscn"
const CHOSEN_MARK: StringName = &"Chosen"
const SCREEN: Vector2 = Vector2(640.0, 360.0)
const CONCEPTS: Array[StringName] = [GameState.CONCEPT_HYEOLWOL, GameState.CONCEPT_CHEONGRYONG]
const LEFT: int = 0
const RIGHT: int = 1
const NONE: int = -1

## 경계선이 위아래로 기운 정도와, 한쪽을 고르면 그쪽으로 넓어지는 폭(px)
const SLANT: float = 36.0
const LEAN: float = 26.0
## 경계선이 화면 밖으로 완전히 나간 자리 (화면 끝에서 잰 거리)
const OUTSIDE: float = 86.0
const EDGE_WIDTH: float = 76.0
const EDGE: Shader = preload("res://ui/concept_select/split_edge.gdshader")

## 무대의 원점(주인공의 발)이 놓이는 자리(x, y)와 배율(z). 나란히 볼 때와 펼쳐 읽을 때.
const CHOOSE_FRAME: Array[Vector3] = [Vector3(132.0, 252.0, 0.96), Vector3(492.0, 250.0, 0.86)]
const READ_FRAME: Array[Vector3] = [Vector3(122.0, 304.0, 1.18), Vector3(150.0, 306.0, 1.0)]
## 고른 쪽이 살짝 다가오는 정도
const LIT_ZOOM: float = 0.05
const LIT_RATE: float = 7.0

const OPEN_TIME: float = 0.95
const CLOSE_TIME: float = 0.75
## 그림이 거의 다 커졌을 때 글이 들어오기 시작한다
const SHEET_WAIT: float = 0.58
## 골랐을 때 무대가 터지는 것을 보여 주고 나서 먹을 덮는다
const SURGE_TIME: float = 0.55

const DIM: float = 0.52
## 글자 뒤에 까는 어둠의 진하기와 자리(px): 아래쪽이 시작해서 다 어두워지는 높이, 위쪽이 걷히는 높이
const TITLE_SHADE: float = 0.78
const SHADE_FROM: float = 244.0
const SHADE_FULL: float = 322.0
const SHADE_TOP: float = 74.0
const SAYING_SOLID: float = 14.0
const IDLE_LIGHT: float = 0.86
const OVERSCAN: float = 12.0
const SHAKE_DECAY: float = 5.5
const SHAKE_SPEED: float = 46.0

const TITLE_X: Array[float] = [146.0, 474.0]
const TITLE_Y: float = 320.0
const TITLE_SIZE: int = 40
const HANJA_SIZE: int = 15
const SAYING: Array[String] = ["이 한 권만 새겨라. 둘은 상극이다.", "어느 길을 가든 같은 곳에 닿는다. 다만 닿은 뒤에 네가 치를 값이 다를 뿐이다."]

const HOVER_SOUND: Array[StringName] = [&"shift_mark", &"cr_apply"]
const OPEN_SOUND: Array[StringName] = [&"shift", &"cr_wave"]
const OATH_SOUND: Array[StringName] = [&"moon_release", &"cr_roar"]

var _step: Step = Step.CHOOSE
var _side: int = NONE
## 0이면 나란히, 1이면 한쪽이 화면을 다 덮었다
var _open: float = 0.0
var _lit: Array[float] = [0.0, 0.0]
var _split: float = SCREEN.x * 0.5
var _shake: float = 0.0
var _clock: float = 0.0
## 마지막으로 그린 때의 경계, 펼친 정도, 밝기
var _drawn: Array = []
var _stages: Array[ConceptStage] = []
var _buttons: Array[SideButton] = []
var _board: Control
var _edge: ColorRect
var _edge_material: ShaderMaterial
var _titles: Control
var _sheet: ConceptSheet
var _oath: OathDialog


func _ready() -> void:
	MenuType.enter_sharp(get_window())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_add_stages()
	Music.play(MusicScore.TITLE)
	Ambience.stop()
	_board = _add_layer(_draw_board)
	_board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_add_edge()
	_titles = _add_layer(_draw_titles)
	_add_side_buttons()
	_sheet = ConceptSheet.new()
	_sheet.chosen.connect(_ask)
	_sheet.closed.connect(_go_back)
	add_child(_sheet)
	_oath = OathDialog.new()
	_oath.sworn.connect(_leave)
	_oath.declined.connect(_think_again)
	add_child(_oath)
	_arrange()


func _exit_tree() -> void:
	MenuType.leave_sharp(get_window())


func _add_stages() -> void:
	_stages = [HyeolwolStage.new(), CheongryongStage.new()]
	for stage in _stages:
		add_child(stage)


func _add_layer(painter: Callable) -> Control:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.draw.connect(painter)
	add_child(layer)
	return layer


func _add_edge() -> void:
	_edge_material = ShaderMaterial.new()
	_edge_material.shader = EDGE
	_edge_material.set_shader_parameter(&"noise_tex", FxKit.noise())
	_edge = ColorRect.new()
	_edge.material = _edge_material
	_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var along := Vector2(-SLANT * 2.0, SCREEN.y)
	_edge.size = Vector2(along.length() * 1.22, EDGE_WIDTH)
	_edge.pivot_offset = _edge.size * 0.5
	_edge.rotation = along.angle()
	_edge_material.set_shader_parameter(&"area", _edge.size)
	add_child(_edge)


func _add_side_buttons() -> void:
	for i in CONCEPTS.size():
		var button := SideButton.new()
		button.owns = func(point: Vector2) -> bool: return _side_at(point) == i
		button.focus_entered.connect(_on_side_lit.bind(i))
		button.pressed.connect(_open_side.bind(i))
		_buttons.append(button)
		add_child(button)
	_buttons[LEFT].focus_neighbor_right = _buttons[LEFT].get_path_to(_buttons[RIGHT])
	_buttons[RIGHT].focus_neighbor_left = _buttons[RIGHT].get_path_to(_buttons[LEFT])


func _side_at(point: Vector2) -> int:
	return LEFT if point.x < _split_x(point.y) else RIGHT


## 높이 y에서 경계선의 가로 자리
func _split_x(y: float) -> float:
	return _split + lerpf(SLANT, -SLANT, y / SCREEN.y)


# --- 조작 ---

## 초점 이동과 누르기는 엔진의 ui_* 액션이 맡는다. 여기서는 이동 키(A, D)로도 고를 수 있게 하고 되돌아가기를 받는다.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		_cancel()
	elif event.is_action_pressed(&"move_left") or event.is_action_pressed(&"ui_left"):
		_move_focus(SIDE_LEFT)
	elif event.is_action_pressed(&"move_right") or event.is_action_pressed(&"ui_right"):
		_move_focus(SIDE_RIGHT)


func _move_focus(toward: Side) -> void:
	var current: Control = get_viewport().gui_get_focus_owner()
	if current == null:
		if _step == Step.CHOOSE:
			_buttons[LEFT if toward == SIDE_LEFT else RIGHT].grab_focus()
		return
	var path: NodePath = current.get_focus_neighbor(toward)
	if not path.is_empty():
		(current.get_node(path) as Control).grab_focus()


func _cancel() -> void:
	if _step == Step.CHOOSE:
		# 비급은 반드시 한 권을 골라야 한다. 나란히 보는 화면에서는 물러설 곳이 없다.
		pass
	elif _step == Step.READ:
		_go_back()
	elif _step == Step.CONFIRM:
		_think_again()


func _on_side_lit(side: int) -> void:
	if _step != Step.CHOOSE or _side == side:
		return
	_side = side
	Sfx.play(HOVER_SOUND[side], 1.15, -5.0)


# --- 단계 ---

## 누른 쪽이 화면을 다 덮을 때까지 커진 뒤 설명이 들어온다.
func _open_side(side: int) -> void:
	if _step != Step.CHOOSE:
		return
	_step = Step.MOVING
	_side = side
	_set_sides_active(false)
	Sfx.play(OPEN_SOUND[side], 0.9)
	_shake = 2.4
	var tween: Tween = _slide_to(1.0, OPEN_TIME)
	await get_tree().create_timer(SHEET_WAIT).timeout
	_sheet.open(CONCEPTS[side])
	await tween.finished
	# 가려진 쪽은 그리지 않아도 된다
	_stages[1 - side].set_awake(false)
	_step = Step.READ


func _go_back() -> void:
	if _step != Step.READ:
		return
	_step = Step.MOVING
	_stages[1 - _side].set_awake(true)
	_sheet.close()
	Sfx.play(OPEN_SOUND[_side], 1.2, -6.0)
	await _slide_to(0.0, CLOSE_TIME).finished
	_step = Step.CHOOSE
	_set_sides_active(true)
	_buttons[_side].grab_focus()


func _ask() -> void:
	if _step != Step.READ:
		return
	_step = Step.CONFIRM
	_sheet.set_active(false)
	Sfx.play(HOVER_SOUND[_side], 0.8)
	_oath.ask(CONCEPTS[_side])


func _think_again() -> void:
	# 낙관이 이미 찍혔으면 물릴 수 없다
	if _step != Step.CONFIRM or _oath.sealed:
		return
	_step = Step.READ
	_oath.dismiss()
	_sheet.set_active(true)


## 고른 컨셉을 정하고 게임으로 넘어간다.
func _leave() -> void:
	if _step != Step.CONFIRM:
		return
	_step = Step.LEAVE
	# 컨셉은 여기서 슬롯에 잠기고 이후 바뀌지 않는다. (GDD 1장) 세이브 없이 연 시험 화면은 컨셉만 바꾼다.
	if SaveManager.data != null:
		SaveManager.data.choose(CONCEPTS[_side])
		SaveManager.data.see(Story.SEEN_PROLOGUE)
		SaveManager.save()
	GameState.concept = CONCEPTS[_side]
	_oath.dismiss()
	_sheet.close()
	_stages[_side].surge()
	Sfx.play(OATH_SOUND[_side], 1.0, -3.0)
	_shake = 7.0
	await get_tree().create_timer(SURGE_TIME).timeout
	var frame: Vector3 = READ_FRAME[_side]
	GameState.arrival = CHOSEN_MARK
	GameState.carried_health = -1
	InkVeil.travel(get_tree(), WIND_HOUSE_SCENE, GameState.concept, Vector2(frame.x, frame.y - 70.0))


func _slide_to(goal: float, time: float) -> Tween:
	var tween: Tween = create_tween()
	tween.tween_property(self, "_open", goal, time).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN_OUT)
	return tween


func _set_sides_active(active: bool) -> void:
	for button in _buttons:
		button.set_active(active)


# --- 움직임 ---

func _process(delta: float) -> void:
	_clock += delta
	for i in _lit.size():
		_lit[i] = lerpf(_lit[i], 1.0 if i == _side else 0.0, 1.0 - exp(-LIT_RATE * delta))
	_shake *= exp(-SHAKE_DECAY * delta)
	position = Vector2(sin(_clock * SHAKE_SPEED), cos(_clock * SHAKE_SPEED * 1.31)) * _shake * GameState.shake_scale
	_arrange()


func _arrange() -> void:
	var lean: float = SCREEN.x * 0.5 + (_lit[LEFT] - _lit[RIGHT]) * LEAN
	_split = lerpf(lean, SCREEN.x + OUTSIDE if _side == LEFT else -OUTSIDE, _open)
	for i in _stages.size():
		_aim_stage(i)
	_edge.position = Vector2(_split, SCREEN.y * 0.5) - _edge.size * 0.5
	_edge.visible = _open < 1.0
	_edge_material.set_shader_parameter(&"clock", _clock)
	_edge_material.set_shader_parameter(&"power", 1.0 + 1.4 * sin(_open * PI))
	_titles.visible = _open < 0.4
	_redraw_if_moved()


## 무대의 그림은 저절로 바뀌므로, 오려 붙이는 모양과 글자는 움직일 때만 다시 그린다. (웹에서는 다시 그리는 값이 크다)
func _redraw_if_moved() -> void:
	var now: Array = [snappedf(_split, 0.05), snappedf(_open, 0.001), snappedf(_lit[LEFT], 0.002), snappedf(_lit[RIGHT], 0.002)]
	if now == _drawn:
		return
	_drawn = now
	_board.queue_redraw()
	_titles.queue_redraw()


func _aim_stage(i: int) -> void:
	var stage: ConceptStage = _stages[i]
	var opened: float = _open if i == _side else 0.0
	var frame: Vector3 = CHOOSE_FRAME[i].lerp(READ_FRAME[i], opened)
	var zoom: float = frame.z * (1.0 + LIT_ZOOM * _lit[i] * (1.0 - opened))
	# 경계가 옮겨 간 만큼 그림도 따라가 늘 제 칸의 가운데에 있게 한다
	var follow: float = (_lit[LEFT] - _lit[RIGHT]) * LEAN * 0.5 * (1.0 - opened)
	stage.aim(Vector2(frame.x + follow, frame.y), zoom)
	stage.power = _lit[i]


# --- 그리기 ---

func _draw_board() -> void:
	var top: float = -OVERSCAN
	var bottom: float = SCREEN.y + OVERSCAN
	var upper: float = clampf(_split_x(top), -OVERSCAN, SCREEN.x + OVERSCAN)
	var lower: float = clampf(_split_x(bottom), -OVERSCAN, SCREEN.x + OVERSCAN)
	_paste(LEFT, PackedVector2Array([Vector2(-OVERSCAN, top), Vector2(upper, top), Vector2(lower, bottom), Vector2(-OVERSCAN, bottom)]))
	_paste(RIGHT, PackedVector2Array([Vector2(upper, top), Vector2(SCREEN.x + OVERSCAN, top), Vector2(SCREEN.x + OVERSCAN, bottom), Vector2(lower, bottom)]))
	_shade_for_titles()


## 무대의 그림을 제 칸 모양으로 오려 붙인다.
func _paste(side: int, shape: PackedVector2Array) -> void:
	if absf(shape[1].x - shape[0].x) < 1.0 and absf(shape[2].x - shape[3].x) < 1.0:
		return
	var uvs: PackedVector2Array = Transform2D.IDENTITY.scaled(Vector2.ONE / SCREEN) * shape
	var light: float = IDLE_LIGHT + (1.0 - IDLE_LIGHT) * _lit[side] - DIM * _lit[1 - side]
	_board.draw_colored_polygon(shape, Color(light, light, light), uvs, _stages[side].get_texture())


## 아래에 어둠을 깔아 이름이 그림에 묻히지 않게 한다. 펼치면 걷힌다.
func _shade_for_titles() -> void:
	var ink := Color(0.0, 0.0, 0.0, TITLE_SHADE * (1.0 - _open))
	var clear := Color(0.0, 0.0, 0.0, 0.0)
	var left: float = -OVERSCAN
	var right: float = SCREEN.x + OVERSCAN
	_board.draw_polygon(PackedVector2Array([Vector2(left, SHADE_FROM), Vector2(right, SHADE_FROM), Vector2(right, SHADE_FULL), Vector2(left, SHADE_FULL)]), PackedColorArray([clear, clear, ink, ink]))
	_board.draw_rect(Rect2(left, SHADE_FULL, right - left, SCREEN.y + OVERSCAN - SHADE_FULL), ink)


func _draw_titles() -> void:
	var alpha: float = 1.0 - clampf(_open / 0.12, 0.0, 1.0)
	if alpha <= 0.0:
		return
	_shade_for_saying(alpha)
	MenuType.write_over_art(_titles, MenuType.TEXT, SAYING[0], Vector2(SCREEN.x * 0.5, 25.0), 14, Color(MenuType.PAPER, alpha), 4)
	MenuType.write_over_art(_titles, MenuType.TEXT, SAYING[1], Vector2(SCREEN.x * 0.5, 42.0), 10, Color(MenuType.SOFT, alpha), 4)
	for i in CONCEPTS.size():
		_draw_title(i, alpha)


## 경계선의 빛보다 위에 깔아야 가운데를 지나는 글줄이 읽힌다.
func _shade_for_saying(alpha: float) -> void:
	var ink := Color(0.0, 0.0, 0.0, TITLE_SHADE * alpha)
	var clear := Color(0.0, 0.0, 0.0, 0.0)
	var left: float = -OVERSCAN
	var right: float = SCREEN.x + OVERSCAN
	_titles.draw_rect(Rect2(left, -OVERSCAN, right - left, OVERSCAN + SAYING_SOLID), ink)
	_titles.draw_polygon(PackedVector2Array([Vector2(left, SAYING_SOLID), Vector2(right, SAYING_SOLID), Vector2(right, SHADE_TOP), Vector2(left, SHADE_TOP)]), PackedColorArray([ink, ink, clear, clear]))


func _draw_title(i: int, alpha: float) -> void:
	var intro: ConceptIntro = ConceptIntro.of(CONCEPTS[i])
	var look: ConceptLook = ConceptLook.of(CONCEPTS[i])
	var lit: float = _lit[i]
	var strength: float = alpha * (0.80 + 0.20 * lit - 0.42 * _lit[1 - i])
	var at := Vector2(TITLE_X[i] + (_lit[LEFT] - _lit[RIGHT]) * LEAN * 0.5, TITLE_Y - 3.0 * lit)
	var name_width: float = MenuType.width(MenuType.TITLE, intro.name, TITLE_SIZE)
	MenuType.write_over_art(_titles, MenuType.TITLE, intro.name, at, TITLE_SIZE, Color(MenuType.PAPER.lerp(Color.WHITE, lit), strength), 5)
	# 한자는 이름 오른쪽 어깨에 세로로 놓는다
	for n in intro.hanja.length():
		MenuType.write_over_art(_titles, MenuType.TITLE, intro.hanja[n], at + Vector2(name_width * 0.5 + 14.0, -18.0 + n * 16.0), HANJA_SIZE, Color(look.accent, strength), 4)
	MenuType.write_over_art(_titles, MenuType.TEXT, intro.path, at + Vector2(0.0, 20.0), 12, Color(look.accent.lightened(0.30), strength), 4)
	var reach: float = (name_width * 0.5 + 34.0) * lit
	if reach < 1.0:
		return
	var line_y: float = at.y + 28.0
	_titles.draw_polygon(PackedVector2Array([Vector2(at.x - reach, line_y), Vector2(at.x, line_y - 0.9), Vector2(at.x + reach, line_y), Vector2(at.x, line_y + 0.9)]), PackedColorArray([Color(look.accent, 0.0), Color(look.accent, strength), Color(look.accent, 0.0), Color(look.accent, strength)]))

class_name Ending
extends Control
## 엔딩 (GDD 2.8: 컨셉별 1개씩). 최종 보스 천공을 쓰러뜨리면 여기로 온다.
## 끌어당기는 하늘 앞의 대사 → 마지막 한 수(혈월: 공격 키로 월단, 청룡: 공격 키를 길게 눌러 용봉) → 결말 제목
## → 에필로그 → 맺음 글 → 제작진 → 슬롯 화면.

signal acted
signal credits_over

const SCENE: String = "res://ui/story/ending.tscn"
const SLOT_SCENE: String = "res://ui/slot_select/slot_select.tscn"
const SCREEN: Vector2 = Vector2(640.0, 360.0)
const ACT: StringName = &"attack"
const HOLD_TIME: float = 1.2
const STRIKE_TIME: float = 1.8
const FADE_TIME: float = 0.9
const CREDIT_SPEED: float = 24.0
const CREDIT_GAP: float = 22.0
const CREDIT_SIZE: int = 12
const CREDIT_TITLE_SIZE: int = 16
const THE_END_TIME: float = 2.5
const PROMPT_SIZE: int = 12
## 결말 제목과 맺음 글을 보여 주는 시간과 글자 크기
const TITLE_TIME: float = 2.8
const CLOSING_TIME: float = 4.2
const CARD_SIZE: int = 15

## 엔딩에 들어서며 음악이 잦아드는 시간과, 에필로그에서 천천히 돌아오는 시간
const SILENCE_FADE: float = 2.0
const EPILOGUE_MUSIC_FADE: float = 4.0
enum Step { RIFT, ACT, STRIKE, AFTER, TITLE, EPILOGUE, CLOSING, CREDITS, THE_END }

var _step: Step = Step.RIFT
var _clock: float = 0.0
var _fade: float = 1.0
var _hold: float = 0.0
var _strike: float = 0.0
var _credit_y: float = 0.0
var _concept: StringName = GameState.CONCEPT_HYEOLWOL
var _lines: Dictionary = {}
var _tapped: bool = false
var _touch_down: bool = false
var _emitted: bool = false


## 최종 보스를 쓰러뜨린 자리에서 부른다. 그때까지의 진행을 먼저 저장한다.
static func begin(tree: SceneTree) -> void:
	if SaveManager.data != null:
		SaveManager.save()
	InkVeil.travel(tree, SCENE, GameState.concept, SCREEN * 0.5)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_concept = GameState.concept
	_lines = Story.ending(_concept)
	MenuType.enter_sharp(get_window())
	_run()


func _exit_tree() -> void:
	MenuType.leave_sharp(get_window())


func _run() -> void:
	# 마지막 한 수는 고요 속에서. 음악은 에필로그에서 제목 곡으로 돌아온다.
	Music.stop(SILENCE_FADE)
	Ambience.stop(SILENCE_FADE)
	await _fade_to(0.0)
	var opening: Array = []
	opening.append_array(Story.ENDING_RIFT)
	opening.append_array(_lines["before"])
	await _say(opening)
	_step = Step.ACT
	await acted
	await _strike_down()
	_step = Step.AFTER
	await _say(_lines["after"])
	await _fade_to(1.0)
	await _card(Step.TITLE, TITLE_TIME)
	_step = Step.EPILOGUE
	_clock = 0.0
	Music.play(MusicScore.TITLE, EPILOGUE_MUSIC_FADE)
	await _fade_to(0.0)
	await _say(_lines["epilogue"])
	await _fade_to(1.0)
	await _card(Step.CLOSING, CLOSING_TIME)
	_record_clear()
	_step = Step.CREDITS
	_credit_y = SCREEN.y + 20.0
	await _fade_to(0.0)
	await credits_over
	_step = Step.THE_END
	await get_tree().create_timer(THE_END_TIME).timeout
	await _fade_to(1.0)
	InkVeil.travel(get_tree(), SLOT_SCENE, _concept, SCREEN * 0.5)


func _process(delta: float) -> void:
	_clock += delta
	match _step:
		Step.ACT:
			_process_act(delta)
		Step.CREDITS:
			_credit_y -= CREDIT_SPEED * delta
			if _credit_y + Story.CREDITS.size() * CREDIT_GAP < SCREEN.y * 0.45:
				credits_over.emit()
	_tapped = false
	queue_redraw()


## 혈월은 한 번에 베고, 청룡은 눌러 쥔 채 가라앉힌다. 손을 떼면 기운이 천천히 빠진다.
func _process_act(delta: float) -> void:
	if _emitted:
		return
	if _concept == GameState.CONCEPT_CHEONGRYONG:
		var pressing: bool = Input.is_action_pressed(ACT) or _touch_down
		_hold = clampf(_hold + (delta if pressing else -delta * 1.5), 0.0, HOLD_TIME)
		if _hold >= HOLD_TIME:
			_act()
	elif Input.is_action_just_pressed(ACT) or _tapped:
		_act()


func _act() -> void:
	_emitted = true
	_step = Step.STRIKE
	acted.emit()


func _input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse == null or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	_touch_down = mouse.pressed
	_tapped = mouse.pressed


func _strike_down() -> void:
	if _concept == GameState.CONCEPT_CHEONGRYONG:
		Sfx.play(&"cr_roar")
		Sfx.play(&"cr_awaken")
	else:
		Sfx.play(&"moon_impact")
		Sfx.play(&"moon_release")
	var tween: Tween = create_tween()
	tween.tween_property(self, "_strike", 1.0, STRIKE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween.finished


## 검은 화면에 글 한 장(결말 제목, 맺음 글)을 띄웠다가 다시 덮는다.
func _card(step: Step, hold: float) -> void:
	_step = step
	await _fade_to(0.0)
	await get_tree().create_timer(hold).timeout
	await _fade_to(1.0)


func _say(lines: Array) -> void:
	var box: DialogueBox = DialogueBox.play(self, lines)
	await box.finished


func _fade_to(goal: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(self, "_fade", goal, FADE_TIME).set_trans(Tween.TRANS_SINE)
	await tween.finished


func _record_clear() -> void:
	if SaveManager.data == null:
		return
	SaveManager.data.cleared = true
	SaveManager.data.see(Story.SEEN_ENDING)
	SaveManager.save()
	# 제작진과 슬롯 화면은 플레이가 아니므로 시간 세기와 자동 저장을 멈춘다
	SaveManager.stop_playing()


func _draw() -> void:
	match _step:
		Step.RIFT, Step.ACT:
			StoryArt.rift_open(self, _clock, 1.0)
			_draw_figures()
			if _step == Step.ACT:
				_draw_prompt()
		Step.STRIKE, Step.AFTER:
			StoryArt.rift_open(self, _clock, 1.0 - _strike)
			_draw_figures()
			_draw_strike()
		Step.TITLE:
			_draw_card(String(_lines.get("title", "")), 0.0)
		Step.EPILOGUE:
			StoryArt.paint(self, StringName("epilogue_" + String(_concept)), _clock)
		Step.CLOSING:
			_draw_card(String(_lines.get("closing", "")), 1.0)
		Step.CREDITS, Step.THE_END:
			_draw_credits()
	draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0.0, 0.0, 0.0, _fade))


## 결말 제목이나 맺음 글. glow는 0이면 결말의 빛깔로, 1이면 종이 빛으로 쓴다.
func _draw_card(text: String, glow: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0.02, 0.02, 0.03))
	StoryArt.rising(self, _clock, 18, Color(_accent(), 0.35), 4.0, 9.0)
	var tint: Color = _accent().lerp(MenuType.PAPER, glow)
	MenuType.write_centered(self, MenuType.TEXT, text, Vector2(SCREEN.x * 0.5, SCREEN.y * 0.5), CARD_SIZE, tint)


func _draw_figures() -> void:
	var lift: float = sin(_clock * 1.6) * 3.0 * (1.0 - _strike)
	var pull: float = (1.0 - _strike) * 40.0
	InkFigures.boy(self, Vector2(330.0, 230.0 - pull + lift), 1.8, -1, _clock, StoryArt.INK, StoryArt.AZURE)
	InkFigures.swordsman(self, Vector2(296.0, 318.0), 2.2, 1, _clock, StoryArt.INK, _accent())


func _draw_prompt() -> void:
	# 휴대폰에는 공격 단추가 없는 화면이므로 화면 누르기로 안내한다
	var text: String = String(_lines["prompt"]) % ("화면" if InputRouter.using_touch else InputLabel.of(ACT))
	var at := Vector2(SCREEN.x * 0.5, 252.0)
	MenuType.write_over_art(self, MenuType.TEXT, text, at, PROMPT_SIZE, MenuType.PAPER, 4)
	if _concept == GameState.CONCEPT_CHEONGRYONG:
		draw_arc(at + Vector2(0.0, 18.0), 9.0, -PI * 0.5, -PI * 0.5 + TAU * (_hold / HOLD_TIME), 32, _accent(), 2.0)
		draw_arc(at + Vector2(0.0, 18.0), 9.0, 0.0, TAU, 32, Color(MenuType.SOFT, 0.25), 1.0)


## 마지막 한 수: 혈월은 화면을 가르는 붉은 달빛, 청룡은 틈을 휘감는 푸른 용
func _draw_strike() -> void:
	var t: float = _strike
	if _concept == GameState.CONCEPT_CHEONGRYONG:
		var points := PackedVector2Array()
		for i in 40:
			var u: float = float(i) / 39.0 * t
			var a: float = u * TAU * 1.6
			points.append(Vector2(320.0, 124.0) + Vector2(cos(a) * (240.0 - u * 120.0), sin(a) * (70.0 - u * 30.0)))
		if points.size() >= 2:
			draw_polyline(points, Color(StoryArt.AZURE, 0.25), 14.0)
			draw_polyline(points, Color(0.35, 0.65, 1.0, 0.85), 6.0)
			draw_polyline(points, Color(0.9, 1.0, 1.0, 0.9), 2.0)
			draw_circle(points[points.size() - 1], 7.0, Color(0.85, 1.0, 1.0))
		draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0.6, 0.85, 1.0, 0.35 * (1.0 - absf(t * 2.0 - 1.0))))
	else:
		var head: Vector2 = Vector2(-40.0, 40.0).lerp(Vector2(SCREEN.x + 40.0, 210.0), minf(t * 1.6, 1.0))
		draw_line(Vector2(-40.0, 40.0), head, Color(1.0, 0.25, 0.2, 0.35 * (1.0 - t)), 18.0)
		draw_line(Vector2(-40.0, 40.0), head, Color(1.0, 0.4, 0.35, 0.9 * (1.0 - t)), 6.0)
		draw_line(Vector2(-40.0, 40.0), head, Color(1.0, 0.95, 0.9, 1.0 - t), 2.0)
		draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(1.0, 0.9, 0.85, 0.6 * maxf(1.0 - t * 3.0, 0.0)))


func _draw_credits() -> void:
	draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0.02, 0.02, 0.03))
	StoryArt.rising(self, _clock, 30, Color(_accent(), 0.6), 7.0, 14.0)
	if _step == Step.THE_END:
		MenuType.write_centered(self, MenuType.TEXT, "끝", Vector2(SCREEN.x * 0.5, SCREEN.y * 0.5), CREDIT_TITLE_SIZE, MenuType.PAPER)
		return
	for i in Story.CREDITS.size():
		var y: float = _credit_y + i * CREDIT_GAP
		if y < -10.0 or y > SCREEN.y + 10.0:
			continue
		var size: int = CREDIT_TITLE_SIZE if i == 0 else CREDIT_SIZE
		var tint: Color = MenuType.PAPER if i == 0 or Story.CREDITS[i - 1].is_empty() else MenuType.SOFT
		MenuType.write_centered(self, MenuType.TEXT, Story.CREDITS[i], Vector2(SCREEN.x * 0.5, y), size, tint)


func _accent() -> Color:
	return ConceptLook.of(_concept).accent

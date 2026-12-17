class_name ConceptSwitcher
extends CanvasLayer
## 임시 시험용: 게임 중에 혈월과 청룡을 바로 바꾼다.
## 정식 규칙에서는 선택 화면(ConceptSelect)에서 한 번만 고르지만(GDD 1장), 두 컨셉을 견주며 다듬는 동안에는 남겨 둔다. 출시 전에 지운다.

const ACTION: StringName = &"switch_concept"
const NAMES: Dictionary = {
	GameState.CONCEPT_HYEOLWOL: "혈월",
	GameState.CONCEPT_CHEONGRYONG: "청룡",
}
const LAYER: int = 11
const FONT_SIZE: int = 10
const HINT_AT: Vector2 = Vector2(8.0, 340.0)
const HINT_COLOR: Color = Color(1.0, 1.0, 1.0, 0.6)

@export var player: Player

var _hint: Label


func _ready() -> void:
	# 세이브로 하는 정식 게임에서는 컨셉이 슬롯에 잠겨 있으므로(GDD 1장) 편집기에서 방을 바로 열었을 때만 남긴다
	if SaveManager.data != null:
		queue_free()
		return
	layer = LAYER
	HangulFont.install()
	_hint = Label.new()
	_hint.position = HINT_AT
	_hint.add_theme_font_size_override("font_size", FONT_SIZE)
	_hint.add_theme_color_override("font_color", HINT_COLOR)
	add_child(_hint)
	_refresh_hint()


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed(ACTION):
		_switch()


func _switch() -> void:
	var is_hyeolwol: bool = GameState.concept == GameState.CONCEPT_HYEOLWOL
	# 앞 컨셉이 적에게 남긴 표식과 디버프가 새 컨셉에서 터지지 않게 먼저 지운다
	for node in get_tree().get_nodes_in_group(Enemy.GROUP):
		(node as Enemy).clear_effects()
	player.change_concept(GameState.CONCEPT_CHEONGRYONG if is_hyeolwol else GameState.CONCEPT_HYEOLWOL)
	Sfx.play(&"cr_apply" if is_hyeolwol else &"shift_mark")
	_refresh_hint()


func _refresh_hint() -> void:
	_hint.text = "%s   ·   Tab 비급 전환" % NAMES[GameState.concept]

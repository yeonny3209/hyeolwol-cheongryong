class_name Enemy
extends CharacterBody2D
## 적의 공통 기반. 체력, 피해 받기, 표식 보유까지만 있다. (패턴과 AI는 적별 스크립트)

## 스킬이 화면 안의 적을 찾을 때 쓰는 그룹
const GROUP: StringName = &"enemy"
const GRAVITY: float = 900.0
const POPUP_RISE: float = 14.0
const POPUP_TIME: float = 0.6
const POPUP_FONT_SIZE: int = 8
const POPUP_COLOR: Color = Color(1, 1, 1)
const POPUP_BONUS_COLOR: Color = Color(1.0, 0.45, 0.3)
const FLASH_COLOR: Color = Color(2.0, 2.0, 2.0)
const FLASH_TIME: float = 0.08

@export var max_hp: float = 100000.0
## 보스는 폭발성 피해(R, G)에 최대 체력 비율 상한이 걸린다. (GDD 7.2)
@export var is_boss: bool = false

var hp: float

@onready var mark: MarkComponent = $MarkComponent
@onready var _visual: Node2D = $Visual


func _ready() -> void:
	hp = max_hp
	add_to_group(GROUP)


func _physics_process(delta: float) -> void:
	velocity.y += GRAVITY * delta
	move_and_slide()


## is_bonus는 표식 추가 피해처럼 본 공격과 구분해 보여 주기 위한 표시용이다.
func take_damage(amount: float, _source: Node = null, is_bonus: bool = false) -> void:
	hp = maxf(hp - amount, 0.0)
	_flash()
	_show_popup(amount, is_bonus)


func _flash() -> void:
	_visual.modulate = FLASH_COLOR
	create_tween().tween_property(_visual, "modulate", Color.WHITE, FLASH_TIME)


func _show_popup(amount: float, is_bonus: bool) -> void:
	var label := Label.new()
	label.text = str(roundi(amount))
	label.add_theme_font_size_override("font_size", POPUP_FONT_SIZE)
	label.modulate = POPUP_BONUS_COLOR if is_bonus else POPUP_COLOR
	label.position = Vector2(randf_range(-14.0, 6.0), -66.0)
	label.z_index = 10
	add_child(label)
	var tween: Tween = label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - POPUP_RISE, POPUP_TIME)
	tween.tween_property(label, "modulate:a", 0.0, POPUP_TIME)
	tween.chain().tween_callback(label.queue_free)

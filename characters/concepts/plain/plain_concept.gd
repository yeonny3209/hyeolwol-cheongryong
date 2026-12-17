class_name PlainConcept
extends ConceptBase
## 프롤로그에서 비급을 고르기 전의 단풍 (GDD 2.6, 3.2): 스킬 없는 기본 검 3연격. 표식도 청기도 없다.
## 첫 장의 백묵. 비급의 불꽃이나 표식음이 섞이지 않도록 종이색과 먹을 직접 지정한다.

const CHALK := preload("res://characters/fx/shaders/slash.gdshader")
const ARC_START := [-107.0, 29.0, -139.0]
const STROKE := [8.0, 7.0, 13.5]
const HEIGHT := [30.0, 31.0, 43.0]

## 타격 불꽃의 수와 퍼짐 (흰 먹빛 한 줌)
const HIT_SPARKS: int = 10
const HIT_SPREAD: float = 85.0
const HIT_SPEED: float = 300.0

var _steps: Array[AttackStep] = []


func _on_setup() -> void:
	for i in tuning.HW_ATTACK_DURATIONS.size():
		var step := AttackStep.new()
		step.duration = tuning.HW_ATTACK_DURATIONS[i]
		step.hit_time = tuning.HW_ATTACK_HIT_TIMES[i]
		step.lunge_speed = tuning.HW_ATTACK_LUNGE_SPEEDS[i]
		step.reach = tuning.HW_ATTACK_REACH
		step.height = tuning.HW_ATTACK_HEIGHT
		step.damage_mult = tuning.PLAIN_ATTACK_DAMAGE_MULT
		_steps.append(step)


func get_attack_steps() -> Array[AttackStep]:
	return _steps


func combo_window() -> float:
	return tuning.HW_COMBO_WINDOW


func on_attack_start(step_index: int) -> FxQuad:
	var step := _steps[step_index]
	var radii := Vector2(step.reach + Player.HALF_WIDTH, HEIGHT[step_index])
	var life := step.duration + 0.02
	Sfx.play(StringName("plain_swing_%d" % step_index))
	var arc := FxQuad.spawn(player.get_parent(), CHALK, _body_center(), (radii + Vector2.ONE * 18.0) * 2.0, life, {
		&"radii": radii, &"angle_from": deg_to_rad(ARC_START[step_index]),
		&"sweep_end": step.hit_time / life, &"thickness": STROKE[step_index],
		&"c_ink": Vector3(0.04, 0.06, 0.10), &"c_deep": Vector3(0.18, 0.22, 0.30),
		&"c_mid": Vector3(0.48, 0.54, 0.66), &"c_bright": Vector3(0.96, 0.91, 0.78),
		&"c_hot": Vector3(1.0, 1.0, 0.95), &"chalk": 1.0,
	})
	arc.prepare_swing(step, step_index, false, 0.0, radii)
	arc.scale.x = player.facing
	arc.z_index = 8
	return arc


func on_attack_hit(target: Enemy, step_index: int) -> void:
	target.take_damage(tuning.BASE_DAMAGE * _steps[step_index].damage_mult, player)


func on_melee_contact(at: Vector2, step_index: int) -> void:
	Sfx.play(&"hit_heavy" if step_index == _steps.size() - 1 else StringName("hit_%d" % step_index))
	FxField.sparks(player.get_parent(), at, HIT_SPARKS, Vector2(player.facing, -0.2), HIT_SPREAD, HIT_SPEED, ConceptLook.current().accent)

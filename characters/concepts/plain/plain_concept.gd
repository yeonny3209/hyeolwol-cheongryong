class_name PlainConcept
extends ConceptBase
## 프롤로그에서 비급을 고르기 전의 단풍 (GDD 2.6, 3.2): 스킬 없는 기본 검 3연격. 표식도 청기도 없다.
## 베는 모양은 혈월의 기본 베기를 빌려 쓰고, 빛깔은 흰 먹빛(ConceptLook의 기본 검)이다.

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


func on_attack_start(step_index: int) -> void:
	HyeolwolFx.slash(player.get_parent(), _body_center(), player.facing, _steps[step_index], step_index)


func on_attack_hit(target: Enemy, step_index: int) -> void:
	target.take_damage(tuning.BASE_DAMAGE * _steps[step_index].damage_mult, player)
	var at: Vector2 = target.global_position + Vector2(0.0, BODY_CENTER_Y)
	Sfx.play(&"hit_heavy" if step_index == _steps.size() - 1 else &"hit_0")
	FxField.sparks(player.get_parent(), at, HIT_SPARKS, Vector2(player.facing, -0.2), HIT_SPREAD, HIT_SPEED, ConceptLook.current().accent)

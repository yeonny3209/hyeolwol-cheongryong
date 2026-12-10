class_name HyeolwolConcept
extends ConceptBase
## 혈월(GDD 7장). 기본 공격 3단 콤보, 표식, 패시브 붉은 기운(E)을 담당한다.
## 스킬(Q, F, G, Shift, R)은 하나씩 이 모듈에 추가한다.

const BODY_CENTER_Y: float = -20.0

var _steps: Array[AttackStep] = []


func _on_setup() -> void:
	_build_attack_steps()
	GameState.mark_consumed.connect(_on_mark_consumed)


func _build_attack_steps() -> void:
	for i in tuning.HW_ATTACK_DURATIONS.size():
		var step := AttackStep.new()
		step.duration = tuning.HW_ATTACK_DURATIONS[i]
		step.hit_time = tuning.HW_ATTACK_HIT_TIMES[i]
		step.lunge_speed = tuning.HW_ATTACK_LUNGE_SPEEDS[i]
		step.reach = tuning.HW_ATTACK_REACH
		step.height = tuning.HW_ATTACK_HEIGHT
		step.damage_mult = tuning.HW_ATTACK_DAMAGE_MULT
		_steps.append(step)


func get_attack_steps() -> Array[AttackStep]:
	return _steps


func combo_window() -> float:
	return tuning.HW_COMBO_WINDOW


func mark_max() -> int:
	return tuning.HW_MARK_MAX


func on_attack_start(step_index: int) -> void:
	var center: Vector2 = player.global_position + Vector2(0.0, BODY_CENTER_Y)
	SlashEffect.spawn(player.get_parent(), center, player.facing, _steps[step_index].reach, step_index)


## 7.1: 타격이 적중할 때마다 표식 1개를 부여한다. 최대치에서는 아무 일도 없다.
func on_attack_hit(target: Enemy, step_index: int) -> void:
	target.take_damage(tuning.BASE_DAMAGE * _steps[step_index].damage_mult, player)
	target.mark.add(1, mark_max())


## 7.2 붉은 기운(E): 표식이 터질 때마다 개당 추가 피해, Q 쿨타임 초기화.
## 터뜨림은 신호로 들어오므로 어떤 스킬이 터뜨렸는지 신경 쓰지 않는다.
func _on_mark_consumed(target: Node, count: int) -> void:
	if not is_instance_valid(target) or not target is Enemy:
		return
	(target as Enemy).take_damage(count * tuning.BASE_DAMAGE * tuning.HW_MARK_BONUS_MULT, player, true)
	GameState.cooldown_reset.emit(&"skill_q")

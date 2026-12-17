extends Node
## 체력, 저장, 난수 보상에 관여하지 않고 피격 그림과 숫자만 검사한다.

const DUMMY: PackedScene = preload("res://enemies/training_dummy.tscn")
const STEP: float = 1.0 / 60.0

var _failures: int = 0


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
		push_error("피격 연출 검사 실패 · %s" % message)


func run() -> int:
	var host := Node2D.new()
	add_child(host)
	var target := DUMMY.instantiate() as Enemy
	target.position = Vector2(300, 240)
	host.add_child(target)
	target.set_physics_process(false)
	_check_popups(host, target)
	_check_motion(target)
	host.queue_free()
	await get_tree().process_frame
	return _failures


func _check_popups(host: Node2D, target: Enemy) -> void:
	for i in 8:
		DamagePopup.spawn(host, target.position, 3, false, false, target)
		DamagePopup.spawn(host, target.position, 2, true, false, target)
	DamagePopup.spawn(host, target.position, 26, false, true, target)
	var numbers: Array[DamagePopup] = []
	var total: int = 0
	for node in host.get_children():
		if not node is DamagePopup:
			continue
		var popup := node as DamagePopup
		for prior in numbers:
			var gap := (popup.position - prior.position).abs()
			var width := popup._half_width() + prior._half_width()
			# 옆으로 놓거나, 아래 숫자가 끝까지 떠오른 뒤에도 겹치지 않도록 위 행에 놓는다.
			_check(gap.x >= width or gap.y >= DamagePopup.ROW_GAP + DamagePopup.RISE, "숫자 겹침")
		numbers.append(popup)
		total += popup._total
		_check(popup.global_position.y < target.mark.global_position.y, "표식 자리 보존")
	_check(numbers.size() == 3 and total == 66, "8연타의 본타·추가 피해·반격 분리와 표시 합계")
	if numbers.size() == 3:
		_check(numbers[0]._total == 24 and numbers[1]._total == 16 and numbers[2]._counter, "반격 방패 분리")
		numbers[0]._process(DamagePopup.MERGE_TIME + STEP)
		DamagePopup.spawn(host, target.position, 3, false, false, target)
		_check(numbers[0]._total == 24, "연속 피해 이후 별도 표시")


func _check_motion(target: Enemy) -> void:
	var visual: EnemyVisual = target._visual
	var before: Vector2 = target.global_position
	visual.hit(-1.0, 1.0)
	_check(visual.rotation < 0.0 and visual._squash.x < 1.0, "피격 프레임에 방향 반영")
	for i in 60:
		visual._process(STEP)
	_check(absf(visual.rotation) < 0.001 and not visual._squashing(), "휘청임 복원")
	visual.set_warning(0.8)
	var lean: float = visual._tilt_velocity
	visual.hit(1.0, 2.0, ScreenFx.Hit.FINISHER)
	_check(visual._warning == 0.8 and visual._tilt_velocity == lean, "예고 자세 유지")
	visual.set_warning(0.0)
	visual.hit(1.0, 0.0, ScreenFx.Hit.COUNTER)
	_check(visual._tilt_velocity == lean, "고정된 보스 자세 유지")
	visual.die(0.7, 1.0)
	for i in 34:
		visual._process(STEP)
	_check(visual.rotation > 1.0 and visual.modulate.a < 0.5 and target.global_position == before, "쓰러지는 몸과 물리 본체 분리")

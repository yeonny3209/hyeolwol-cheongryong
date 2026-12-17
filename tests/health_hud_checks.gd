extends Node
## 화면을 띄우지 않고 체력 막대의 반 단위 경계와 피격·회복 순서를 검사한다.

var _failed: int = 0


func run() -> int:
	var hud := SkillCooldownHud.new()
	var width := int(SkillCooldownHud.HP_TRACK.size.x)
	for maximum: int in [100, 110, 200, 260]:
		hud._track_health(maximum, maximum, 0.0)
		_check(hud._hp_pixels(0) == 0 and hud._hp_pixels(maximum) == width, "빈 막대와 가득 찬 막대")
		_check(hud._hp_pixels(1) >= 1 and hud._hp_pixels(maximum - 1) < width, "마지막 1과 완전 회복 구분")
		_check(hud._hp_pixels(0.5) >= 1 and hud._hp_pixels(maximum - 0.5) < width, "최소 잔량 및 완전 회복 직전의 0.5 구분")
		var threshold := roundi(maximum * 0.2)
		_check(LowHealthVeil.is_low(threshold, maximum), "저체력 경계 포함")
		_check(not LowHealthVeil.is_low(threshold + 1, maximum), "경계 바로 위 경고 해제")
	_check(not LowHealthVeil.is_low(0, 100), "사망 시 경고 해제")
	hud._track_health(80, 100, 0.0)
	_check(hud._trail_pixels() == hud._hp_pixels(80) and hud._heal_step() == 0, "최대치 변경 시 잔상 초기화")
	hud._track_health(72, 100, 0.0)
	hud._track_health(72, 100, SkillCooldownHud.HP_TRAIL_HOLD)
	_check(hud._trail_pixels() == hud._hp_pixels(80), "피해 잔상 유지")
	hud._track_health(72, 100, SkillCooldownHud.HP_TRAIL_TIME * 0.5)
	_check(hud._hp_pixels(72) < hud._trail_pixels() and hud._trail_pixels() < hud._hp_pixels(80), "피해 잔상 감소")
	hud._track_health(64, 100, 0.0)
	hud._track_health(64, 100, SkillCooldownHud.HP_TRAIL_HOLD + SkillCooldownHud.HP_TRAIL_TIME)
	_check(hud._trail_pixels() == hud._hp_pixels(64), "연속 피격 뒤 잔상 종료")
	hud._track_health(56, 100, 0.0)
	hud._track_health(66, 110, 0.0)
	_check(hud._trail_pixels() == hud._hp_pixels(66) and hud._heal_step() > 0, "강화 시 피해 잔상 대신 회복 표시")
	hud._track_health(66, 110, SkillCooldownHud.HP_HEAL_TIME)
	_check(hud._heal_step() == 0, "회복 표시 종료")
	hud._track_health(92, 100, 0.0)
	hud._track_health(92.5, 100, 1.0)
	_check(SkillCooldownHud.health_text(hud._hp) == "92.5" and hud._heal_step() == 0, "자동 회복 소수 표시와 점멸 방지")
	hud._track_health(93, 100, 1.0)
	_check(SkillCooldownHud.health_text(hud._hp) == "93" and hud._heal_step() == 0, "자동 회복 정수 표시")
	hud._track_health(98.5, 100, 0.0)
	_check(hud._heal_step() > 0, "회복 아이템 효과 유지")
	var label := "%s/260" % SkillCooldownHud.health_text(259.5)
	var size := SkillCooldownHud.health_font_size(label)
	var text_width := ThemeDB.fallback_font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_check(label == "259.5/260" and text_width <= SkillCooldownHud.HP_TEXT_WIDTH, "최대 길이 숫자가 영역 안에 표시됨")
	hud.free()
	return _failed


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failed += 1
		push_error("체력 HUD 검사 실패 · " + label)

extends Node
## 적중·반격의 실효 피해, 화면 충격 우선순위와 지형 예고를 검증한다. 세이브 없이 실행한다.

const DUMMY: PackedScene = preload("res://enemies/training_dummy.tscn")
const PLAYER: PackedScene = preload("res://characters/player.tscn")
const HAZARD_CUES: Script = preload("res://characters/fx/hazard_cues.gd")

var _failures: int = 0
var _last_damage: Vector2


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
		push_error("타격감 검사 실패 · %s" % message)


func _record(_target: Node2D, attempted: float, applied: float) -> void:
	_last_damage = Vector2(attempted, applied)


func run() -> int:
	var learned: bool = GuardRing.learned
	var arena := Node2D.new()
	add_child(arena)
	var hero := PLAYER.instantiate() as Player
	arena.add_child(hero)
	hero.set_physics_process(false)
	hero.concept.set_physics_process(false)
	var target := DUMMY.instantiate() as Enemy
	target.max_hp = 100.0
	target.is_boss = true
	target.position = Vector2(120, 0)
	arena.add_child(target)
	target.set_physics_process(false)
	GameState.combat_damage.connect(_record)
	_check_damage(hero, target)
	_check_guard(hero, target)
	_check_camera()
	_check_hazards()
	for cue in [&"q_note", &"q_last", &"cr_full", &"cr_ready", &"bell", &"parry", &"guard_ready", &"blade_end", &"fall_warn", &"spike_warn"]:
		_check(Sfx._streams.has(cue), "효과음 누락 %s" % cue)
	GameState.combat_damage.disconnect(_record)
	GuardRing.learned = learned
	arena.queue_free()
	await get_tree().process_frame
	return _failures


func _check_damage(hero: Player, target: Enemy) -> void:
	target.take_burst(40.0, hero)
	_check(_last_damage.is_equal_approx(Vector2(40.0, 5.0)), "보스 표식 상한")
	target.take_burst(40.0, hero, true)
	_check(_last_damage.is_equal_approx(Vector2(40.0, 5.0)), "용의 포효 상한")
	target.take_damage(12.0, hero, true)
	_check(is_equal_approx(_last_damage.y, 12.0), "일반 청기 터뜨림에 상한이 남으면 안 된다")
	_check(is_zero_approx(target.knock) and is_zero_approx(target._visual._tilt_velocity), "보스 자세 유지")


func _check_guard(hero: Player, target: Enemy) -> void:
	target.mark.add(1, hero.tuning.HW_MARK_MAX)
	target.debuff.apply()
	hero._start_guard()
	var contact := Vector2(-Player.HALF_WIDTH, Player.BODY_CENTER_Y)
	var health: float = hero.health
	hero.take_hit(target, hero.tuning.ENEMY_ATTACK_DAMAGE, false, contact)
	_check(hero.health == health and _last_damage.y == hero.tuning.BASE_DAMAGE * hero.tuning.PARRY_DAMAGE_MULT, "튕김과 직접 반격")
	_check(hero._guard_ring._incoming.x < 0.0 and hero._guard_ring._return_to.x > 0.0, "접점과 발사자 방향 분리")
	_check(target.mark.count == 1 and target.debuff.active, "반격 시 자원 보존")
	hero._end_guard()
	_check(is_zero_approx(hero.guard_cooldown_fraction()), "성공 뒤 대기 없음")
	hero._start_guard()
	hero._end_guard()
	_check(is_equal_approx(hero.guard_cooldown_fraction(), 1.0), "실패 직후 대기 표시")


func _check_camera() -> void:
	var fx := ScreenFx.new()
	fx._queue_kick(Vector2.LEFT, 4.0, ScreenFx.Hit.NORMAL)
	fx._queue_kick(Vector2.UP, 3.0, ScreenFx.Hit.BURST)
	fx._queue_kick(Vector2.DOWN, 3.0, ScreenFx.Hit.BURST)
	fx._queue_kick(Vector2.RIGHT, 9.0, ScreenFx.Hit.FINISHER)
	_check(fx._pending_kick == Vector2.UP * 3.0, "중복 타격과 대표 접점")
	fx._queue_kick(Vector2.LEFT, ScreenFx.SHAKE_PIXELS * 3.0, ScreenFx.Hit.BOSS_KILL)
	_check(fx._pending_kick == Vector2.LEFT * ScreenFx.SHAKE_PIXELS, "화면 밀림 상한")
	fx.free()


func _check_hazards() -> void:
	var floor_rects: Array[Rect2] = [Rect2(0, 160, 80, 40), Rect2(150, 160, 90, 40)]
	_check(HAZARD_CUES._has_floor(72.0, 160.0, floor_rects), "안전한 바닥 인식")
	_check(not HAZARD_CUES._has_floor(118.0, 160.0, floor_rects), "바닥이 없는 틈 인식")

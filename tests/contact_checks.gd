extends Node
## 실제 물리 형상과 선입력으로 검격 접점, 허공, 방향 유지, 카메라 복원을 확인한다.

const HERO := preload("res://characters/player.tscn")
const TARGET := preload("res://enemies/training_dummy.tscn")
const DT := 1.0 / 60.0
var _errors := 0
var _contacts: Array[Vector2] = []
var _primary: Array[Vector2] = []


func _check(ok: bool, label: String) -> void:
	if not ok:
		push_error("검격 접점 · " + label)
		_errors += 1


func _record(at: Vector2, main: bool) -> void:
	_contacts.append(at)
	if main:
		_primary.append(at)


func run() -> int:
	var previous := GameState.concept
	GameState.concept = GameState.CONCEPT_HYEOLWOL
	var host := Node2D.new()
	add_child(host)
	var player := HERO.instantiate() as Player
	host.add_child(player)
	player.position = Vector2(180, 214)
	player.set_physics_process(false)
	player.concept.set_physics_process(false)
	player.blade_contact.connect(_record)
	var targets: Array[Enemy] = []
	for dx: int in [47, 31]:
		var target := TARGET.instantiate() as Enemy
		target.position = player.position + Vector2(dx, 0)
		host.add_child(target)
		target.set_physics_process(false)
		targets.append(target)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.face(-1)
	player._start_attack()
	var swing := player._swing_fx
	player._process_attack(DT)
	_check(not swing.timed and swing.global_position.is_equal_approx(player.global_position + Vector2.UP * 20.0), "공중 검기 추적")
	for i in 4:
		player._process_attack(DT)
	_check(_contacts.is_empty() and swing.timed, "허공에는 타격 효과 없음")
	_check(player.contact_fx.count() == 0 and player.contact_fx.contacts == 0, "허공에는 접점 없음")
	player._cancel_attack()
	player.face(1)
	player._start_attack()
	var area: Rect2 = player.melee_rect(player._attack_steps[0])
	for i in 4:
		player._process_attack(DT)
	_check(_contacts.is_empty(), "접촉 전까지 피해 없음")
	player._process_attack(DT)
	_check(_contacts.size() == 2 and _primary.size() == 1, "동시 적중마다 한 번의 대표 충격")
	_check(player.contact_fx.contacts == 2 and player.contact_fx.count() == 2, "접점 흔적 두 개")
	for point in _contacts:
		_check(area.has_point(point), "검 영역을 벗어난 접점")
	for target in targets:
		_check(is_equal_approx(target.hp, target.max_hp - player.tuning.BASE_DAMAGE) and target.mark.count == 1, "중복 피해와 표식")
	if _primary.size() == 1:
		_check(_primary[0].x < player.position.x + 40.0, "가까운 쪽 우선")
	# 우클릭을 놓는 틱에 공격도 눌렀다.
	player._cancel_attack()
	player._start_guard()
	player._attack_buffer_left = player.tuning.INPUT_BUFFER_TIME
	player._process_guard(DT)
	_check(player.state == Player.State.ATTACK and player._attack_time > 0.0, "막기 해제와 동시 공격")
	player._cancel_attack()
	await get_tree().process_frame
	_check(player.contact_fx.groups == 1, "두 대상의 재질음은 한 번만")
	_check(player.contact_fx.latest.contains("wood"), "훈련용 나무 재질")
	Input.action_press(&"move_left")
	Input.action_press(&"dash")
	await get_tree().physics_frame
	player._buffer_inputs()
	Input.action_release(&"move_left")
	Input.action_release(&"dash")
	_check(player._dash_buffer_left > 0.0 and player._reserved_facing(player._dash_direction) == -1, "짧은 방향 입력 보관")
	Input.action_press(&"move_right")
	_check(player._reserved_facing(player._dash_direction) == 1, "새 방향 우선")
	Input.action_release(&"move_right")
	player.change_concept(GameState.CONCEPT_CHEONGRYONG)
	_check(player.contact_fx.count() == 0 and ScreenFx.of(player)._shocks.is_empty(), "전환 뒤 이전 화면 충격 없음")
	var cr := player.concept as CheongryongConcept
	cr.set_physics_process(false)
	player.enter_skill(player.position, 1, DT * 3, 0.0)
	await get_tree().process_frame
	Input.action_press(&"interact")
	Input.action_press(&"skill_q")
	await get_tree().physics_frame
	cr._physics_process(DT)
	Input.action_release(&"skill_q")
	Input.action_release(&"interact")
	_check(cr._q_direction() == Vector2.UP, "선입력 W+Q 위쪽 보관")
	player._process_skill(DT * 3)
	cr._physics_process(DT)
	_check(cr._q_direction() == Vector2.RIGHT and cr._cooldowns[&"skill_q"] > 0, "발사 후 다음 Q 방향 초기화")
	_check_camera()
	await _budget(player, targets[0])
	host.queue_free()
	await get_tree().process_frame
	GameState.concept = previous
	return _errors


func _check_camera() -> void:
	var slow := ScreenFx.new()
	var fast := ScreenFx.new()
	for fx in [slow, fast]:
		fx._queue_kick(Vector2.RIGHT, 6.0, ScreenFx.Hit.FINISHER)
	slow._advance_kick(1.0 / 30.0)
	for i in 4:
		fast._advance_kick(1.0 / 120.0)
	_check(slow._kick.is_equal_approx(fast._kick) and slow._kick.x > 0, "30·120Hz 카메라 위치 일치")
	slow._advance_kick(1.0)
	_check(slow._kick.length() < 0.001, "카메라 복귀")
	slow.free()
	fast.free()


func _budget(player: Player, target: Enemy) -> void:
	var marks := player.contact_fx
	marks.clear()
	var host := player.get_parent()
	var flash := GameState.flash_scale
	GameState.flash_scale = 0.0
	ScreenFx.clear_impacts()
	var hp := target.hp
	seed(717)
	var expected := randi()
	seed(717)
	for i in 60:
		marks.strike(target, hp + 1.0, target.position, Vector2.RIGHT, &"attack", i == 0, false)
	FxField.embers(host, player.position, FxField.MAX_PARTICLES, 20.0, 150.0, Color.GOLD)
	var particles := host.get_node(NodePath(FxField.NAME_GLOW)) as FxField
	var count := particles._pos.size()
	FxField.sparks(host, player.position, 4, Vector2.UP, 45.0, 60.0, Color.WHITE)
	_check(particles.dropped > 0 and particles._pos.size() == count + 4, "입자 한도에서 검 불꽃 보존")
	_check(randi() == expected, "장식 난수 분리")
	_check(marks.count() == Player.ContactField.LIMIT and marks.reduced > 0, "과밀 시 흔적 상한")
	await get_tree().process_frame
	_check(marks.groups == 1 and target.hp == hp, "연출은 판정과 독립")
	_check(ScreenFx.of(player)._accent_power == 0.0, "섬광 끄기")
	marks._process(1.0)
	_check(marks.count() == 0 and not marks.is_processing(), "여운 종료 후 그리기 중지")
	GameState.flash_scale = flash

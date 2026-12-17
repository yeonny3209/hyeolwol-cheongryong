class_name ConceptBase
extends Node
## 컨셉(혈월/청룡)이 공통 플레이어에게 꽂는 모듈의 기반. 컨셉별 기본 공격, 스킬, 패시브는 이 클래스를 상속한다.

const BODY_CENTER_Y: float = -20.0
## 충돌 레이어 GROUND, WALL_PASSABLE, BLOCK_STORY (3~5번째 = 4+8+16)
const WALL_MASK: int = 28
## 충돌 레이어 ENEMY (2번째 = 2)
const ENEMY_MASK: int = 2
const AimPreview = preload("res://characters/concepts/aim_preview.gd")

var player: Player
var tuning: Tuning
var _buffers: Dictionary[StringName, float] = {}
var _preview: AimPreview


func setup(owner_player: Player) -> void:
	player = owner_player
	tuning = owner_player.tuning
	_on_setup()


func _on_setup() -> void:
	pass


func _setup_skills(actions: Array[StringName]) -> void:
	for action in actions:
		_buffers[action] = 0.0
	_preview = AimPreview.new()
	# 월드의 줌·이동은 따르고 충격파 굴절은 통과시킨다. HUD와 위험 알림 아래.
	var overlay := CanvasLayer.new()
	overlay.follow_viewport_enabled = true
	overlay.layer = ScreenFx.LAYER + 1
	add_child(overlay)
	overlay.add_child(_preview)


## 잠긴 기술은 해금 직전에 눌러도 예약하지 않는다. 입력은 물리 틱마다 한 번만 읽는다.
func _update_buffers(delta: float) -> void:
	for action: StringName in _buffers:
		if Input.is_action_just_pressed(action) and GameState.has_ability(action):
			_buffers[action] = tuning.INPUT_BUFFER_TIME
		else:
			_buffers[action] = maxf(_buffers[action] - delta, 0.0)


func buffered_skills() -> Dictionary[StringName, float]:
	var pending: Dictionary[StringName, float] = {}
	for action: StringName in _buffers:
		if _buffers[action] > 0.0:
			pending[action] = _buffers[action]
	return pending


## 이 컨셉을 떼어 내기 직전에 켜 둔 연출과 상태를 정리한다. (임시 컨셉 전환에서만 쓴다)
func teardown() -> void:
	pass


## 기본 공격 콤보의 각 타. 플레이어의 공통 공격 상태가 이 목록대로 진행한다.
func get_attack_steps() -> Array[AttackStep]:
	return []


## 콤보가 끊기기까지 다음 입력을 기다리는 시간
func combo_window() -> float:
	return 0.0


func on_attack_start(_step_index: int) -> FxQuad:
	return null


func on_attack_hit(_target: Enemy, _step_index: int) -> void:
	pass


## 한 번의 베기에 여러 대상이 있어도 큰 이펙트와 타격음은 대표 접점에서만 낸다.
func on_melee_contact(_at: Vector2, _step_index: int) -> void:
	pass


## 소모 보너스와 본 피해가 끝난 뒤, 한 대상에 한 번. 전투 수치에는 관여하지 않는다.
func _skill_contact(target: Enemy, hp_before: float, point: Vector2, direction: Vector2, skill: StringName, primary: bool = true, burst: bool = false) -> void:
	if is_instance_valid(player) and player.concept == self and is_instance_valid(target):
		player.contact_fx.strike(target, hp_before, point, direction, skill, primary, burst)


## 피격이 들어왔을 때 컨셉이 막아 낼 수 있으면 true. (혈월 F의 무효화 등)
## unavoidable이 true인 회피 불가 공격은 막을 수 없다.
func intercept_hit(_source: Node, _unavoidable: bool) -> bool:
	return false


## 이동 속도에 곱하는 값. (용 상태의 폭포가 잠시 늘린다)
func move_speed_mult() -> float:
	return 1.0


## 대시 잔상의 색. 두 컨셉은 같은 이동 능력을 쓰고 이펙트 색만 다르다. (GDD 3.2)
func dash_tint(_is_air: bool) -> Color:
	return DashEffect.NEUTRAL_TINT


## HUD에 보여 줄 스킬 쿨타임 목록. 항목은 {"label": 키 이름, "left": 남은 초, "total": 전체 초}.
## "text"를 더하면 남은 초 대신 그 글자를 보여 준다.
func skill_cooldowns() -> Array[Dictionary]:
	return []


## HUD의 체력 아래에 보여 줄 자원 목록. 항목은 {"count": 개수, "max": 최대치, "shape": 모양, "ratio": 남은 시간 비율}.
func gauges() -> Array[Dictionary]:
	return []


# --- 두 컨셉이 함께 쓰는 조준과 범위 검사 ---

func _body_center() -> Vector2:
	return player.global_position + Vector2(0.0, BODY_CENTER_Y)


## 오른쪽 스틱 방향. 기울이지 않았으면 Vector2.ZERO.
func _stick() -> Vector2:
	return Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down", tuning.AIM_STICK_DEADZONE).normalized()


## 커서(월드 좌표). 스틱이 기울어 있으면 그 방향의 가상 커서, 패드인데 기울이지 않았으면 정면을 쓴다. (GDD 4장)
func _cursor_world() -> Vector2:
	var stick: Vector2 = _stick()
	if stick != Vector2.ZERO:
		return _body_center() + stick * tuning.AIM_STICK_DISTANCE
	if InputRouter.aims_forward():
		return _body_center() + Vector2(player.facing * tuning.AIM_PAD_FORWARD, 0.0)
	return player.get_global_mouse_position()


## 몸 중심이 원 안에 있는 적. 스킬을 쓰는 순간이나 정해진 간격에만 부른다. 매 프레임 계산하지 않는다.
func _enemies_within(center: Vector2, radius: float) -> Array[Enemy]:
	var found: Array[Enemy] = []
	for node in player.get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy != null and (enemy.global_position + Vector2(0.0, BODY_CENTER_Y)).distance_to(center) <= radius:
			found.append(enemy)
	return found

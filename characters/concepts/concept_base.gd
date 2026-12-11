class_name ConceptBase
extends Node
## 컨셉(혈월/청룡)이 공통 플레이어에게 꽂는 모듈의 기반. 컨셉별 기본 공격, 스킬, 패시브는 이 클래스를 상속한다.

var player: Player
var tuning: Tuning


func setup(owner_player: Player) -> void:
	player = owner_player
	tuning = owner_player.tuning
	_on_setup()


func _on_setup() -> void:
	pass


## 기본 공격 콤보의 각 타. 플레이어의 공통 공격 상태가 이 목록대로 진행한다.
func get_attack_steps() -> Array[AttackStep]:
	return []


## 콤보가 끊기기까지 다음 입력을 기다리는 시간
func combo_window() -> float:
	return 0.0


func on_attack_start(_step_index: int) -> void:
	pass


func on_attack_hit(_target: Enemy, _step_index: int) -> void:
	pass


## 피격이 들어왔을 때 컨셉이 막아 낼 수 있으면 true. (혈월 F의 무효화 등)
## unavoidable이 true인 회피 불가 공격은 막을 수 없다.
func intercept_hit(_source: Node, _unavoidable: bool) -> bool:
	return false


## 대시 잔상의 색. 두 컨셉은 같은 이동 능력을 쓰고 이펙트 색만 다르다. (GDD 3.2)
func dash_tint(_is_air: bool) -> Color:
	return DashEffect.NEUTRAL_TINT


## HUD에 보여 줄 스킬 쿨타임 목록. 항목은 {"label": 키 이름, "left": 남은 초, "total": 전체 초}.
func skill_cooldowns() -> Array[Dictionary]:
	return []

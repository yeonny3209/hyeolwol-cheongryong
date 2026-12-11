extends Node
## 전역 상태와 이벤트 신호. 패시브는 여기 신호를 구독하고, 스킬이 패시브를 직접 부르지 않는다. (GDD 11.2)

## 표식이 터졌다(소모됐다). count는 한 번의 행동에서 터진 개수.
signal mark_consumed(target: Node, count: int)
signal cheonggi_changed(value: int)
signal skill_used(skill_id: StringName)
signal cooldown_reset(skill_id: StringName)

const CONCEPT_HYEOLWOL: StringName = &"hyeolwol"
const CONCEPT_CHEONGRYONG: StringName = &"cheongryong"
## 히트스톱 중 시간 배율. 0이면 타이머까지 멈출 수 있어 아주 작은 값으로 둔다.
const HIT_STOP_SCALE: float = 0.05

## 세이브 시스템이 생기기 전까지 기본값. 이후에는 세이브의 concept를 읽고 바꾸지 않는다.
var concept: StringName = CONCEPT_HYEOLWOL

## 방을 옮길 때 다음 방에 넘겨줄 것. 방마다 플레이어를 새로 만들기 때문에 여기 잠깐 맡겨 둔다.
## arrival은 다음 방에서 설 자리(문이나 쉼터 노드 이름), carried_health는 남은 체력(-1이면 가득).
var arrival: StringName = &""
var carried_health: int = -1

## 접근성 옵션의 자리. 0이면 화면 흔들림과 번쩍임이 꺼진다. (설정 화면이 생기면 거기서 바꾼다)
var shake_scale: float = 1.0
var flash_scale: float = 1.0

var _hit_stop_active: bool = false


## 타격감을 위해 잠깐 시간을 거의 멈춘다. 실제 시간 기준으로 복구한다.
func hit_stop(duration: float) -> void:
	if duration <= 0.0 or _hit_stop_active:
		return
	_hit_stop_active = true
	Engine.time_scale = HIT_STOP_SCALE
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_hit_stop_active = false

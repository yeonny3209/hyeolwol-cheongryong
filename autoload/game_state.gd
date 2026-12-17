extends Node
## 전역 상태와 이벤트 신호. 패시브는 여기 신호를 구독하고, 스킬이 패시브를 직접 부르지 않는다. (GDD 11.2)

## 표식이 터졌다(소모됐다). count는 한 번의 행동에서 터진 개수.
signal mark_consumed(target: Node, count: int)
signal cheonggi_changed(value: int)
signal skill_used(skill_id: StringName)
signal cooldown_reset(skill_id: StringName)
## 실효 피해는 남은 체력까지만 센다. 패시브를 발동시키는 전투 신호와 분리한다.
signal combat_damage(target: Node2D, attempted: float, applied: float)
signal hit_stop_changed(active: bool)
## 보스를 쓰러뜨려 새 능력을 얻었다. (해금 안내 화면이 듣는다)
signal abilities_changed(gained: Array)

const CONCEPT_HYEOLWOL: StringName = &"hyeolwol"
const CONCEPT_CHEONGRYONG: StringName = &"cheongryong"
## 프롤로그에서 비급을 고르기 전의 단풍: 스킬 없는 기본 검 (GDD 3.2)
const CONCEPT_PLAIN: StringName = &"plain"
## 히트스톱 중 시간 배율. 0이면 타이머까지 멈출 수 있어 아주 작은 값으로 둔다.
const HIT_STOP_SCALE: float = 0.05

## 해금 이름. 세이브의 unlocks 목록에 그대로 적힌다. 스킬은 입력 액션 이름을 그대로 쓴다. (GDD 3.2)
const ABILITY_DOUBLE_JUMP: StringName = &"double_jump"
const ABILITY_WALL_CLIMB: StringName = &"wall_climb"
const ABILITY_AIR_DASH: StringName = &"air_dash"
## 하늬의 바람 방울. 깊은 물속을 헤엄친다 (GDD 3.2: 지금까지의 수중 이동과 같은 열쇠)
const ABILITY_SWIM: StringName = &"swim"
## 하늬의 바람 능력 (GDD 3.2, 3.3): 바람 발판이 보인다, 안개 벽이 걷힌다, 바람 기둥을 오른다
const ABILITY_WIND_READ: StringName = &"wind_read"
const ABILITY_FOG_PATH: StringName = &"fog_path"
const ABILITY_WIND_STEPS: StringName = &"wind_steps"
## 프롤로그에서 비급을 고른 뒤부터 쓸 수 있는 스킬 (GDD 3.2: 시작 시 이동, 점프, 대시, 기본 공격, Q)
const STARTING_SKILL: StringName = &"skill_q"
## 처음부터 쓸 수 있는 이동 능력. 초반 난이도를 낮추려고 2단 점프를 기본으로 준다. (GDD 3.2)
const BASE_ABILITIES: Array[StringName] = [ABILITY_DOUBLE_JUMP]
## 마지막 구역 (GDD 3.2: 6구역 천문)
const FINAL_ZONE: int = 6
## 최종 보스 천공의 번호. 구역 보스 1~6 뒤의 번호를 쓰고, 쓰러뜨리면 결말로 간다 (GDD 2.7, 3.5)
const FINAL_ID: int = 7

## 구역 보스를 쓰러뜨리면 얻는 것 (GDD 3.2). 두 컨셉이 같은 순서를 따른다.
const BOSS_REWARDS: Dictionary = {
	1: [&"skill_shift", &"wind_read"],
	2: [&"wall_climb", &"skill_f", &"fog_path"],
	3: [&"air_dash", &"skill_g", &"swim"],
	4: [&"skill_r", &"transform", &"wind_steps"],
}

## 세이브 시스템이 생기기 전까지 기본값. 이후에는 세이브의 concept를 읽고 바꾸지 않는다.
var concept: StringName = CONCEPT_HYEOLWOL

## 방을 옮길 때 다음 방에 넘겨줄 것. 방마다 플레이어를 새로 만들기 때문에 여기 잠깐 맡겨 둔다.
## arrival은 다음 방에서 설 자리(문이나 쉼터 노드 이름), carried_health는 남은 체력(-1이면 가득).
var arrival: StringName = &""
var carried_health: float = -1.0
var carried_regen_elapsed: float = 0.0
## 지금 방이 수련장이면 모든 기술을 시험할 수 있다. (임시: 출시 전에 수련장과 함께 지운다)
var practice: bool = false

## 접근성 옵션의 자리. 0이면 화면 흔들림과 번쩍임이 꺼진다. (설정 화면이 생기면 거기서 바꾼다)
var shake_scale: float = 1.0
var flash_scale: float = 1.0

var _hit_stop_active: bool = false
## 느린 화면(보스 처치)이 걸려 있으면 멈춤이 끝난 뒤 이 빠르기로 돌아간다
var _base_scale: float = 1.0


## 세이브에 적는 보스 이름 (구역 번호를 넣는다. 최종 보스는 FINAL_ID)
const BOSS_ID: String = "boss_%d"


## 이 구역의 보스를 쓰러뜨렸는가. 세이브 없이 연 시험 장면에서는 아직 쓰러뜨리지 않은 것으로 본다.
func boss_defeated(zone: int) -> bool:
	if SaveManager.data == null:
		return false
	return (BOSS_ID % zone) in SaveManager.data.bosses_defeated


## 비급을 골랐는가 (프롤로그 바람집). 세이브 없이 연 시험 장면에서는 고른 것으로 본다.
func concept_chosen() -> bool:
	return SaveManager.data == null or SaveManager.data.concept_locked


## 쓰러뜨린 구역 보스 수. 중간 보스와 최종 보스는 세지 않는다.
func zone_bosses_defeated(defeated: Array) -> int:
	var count: int = 0
	for zone in range(1, FINAL_ZONE + 1):
		if (BOSS_ID % zone) in defeated:
			count += 1
	return count


## 해금했는가. 세이브 없이 방만 연 시험 장면이나 수련장에서는 모두 열려 있다.
## Q는 비급을 고른 뒤부터 쓴다 (프롤로그의 기본 검에는 스킬이 없다).
func has_ability(id: StringName) -> bool:
	if id in BASE_ABILITIES or practice or SaveManager.data == null:
		return true
	if id == STARTING_SKILL:
		return SaveManager.data.concept_locked
	return SaveManager.data.has_unlocked(String(id))


## 보상을 세이브에 적고 바로 저장한다.
func grant(ids: Array) -> void:
	if SaveManager.data == null:
		return
	var gained: Array = []
	for id in ids:
		if not SaveManager.data.has_unlocked(String(id)):
			SaveManager.data.unlock(String(id))
			gained.append(id)
	SaveManager.save()
	abilities_changed.emit(gained)


## 타격감을 위해 잠깐 시간을 거의 멈춘다. 실제 시간 기준으로 복구한다.
func hit_stop(duration: float) -> void:
	# 표식, 막타, 처치가 같은 순간에 겹쳐도 멈춤은 한 번이다. (GDD 10)
	if duration <= 0.0 or _hit_stop_active:
		return
	_hit_stop_active = true
	Engine.time_scale = HIT_STOP_SCALE
	hit_stop_changed.emit(true)
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = _base_scale
	_hit_stop_active = false
	hit_stop_changed.emit(false)


## 잠깐 세상을 느리게 한다(보스의 마지막 일격). 실제 시간으로 재서 되돌린다.
func slow_motion(scale: float, duration: float) -> void:
	_base_scale = scale
	if not _hit_stop_active:
		Engine.time_scale = scale
	await get_tree().create_timer(duration, true, false, true).timeout
	_base_scale = 1.0
	if not _hit_stop_active:
		Engine.time_scale = 1.0

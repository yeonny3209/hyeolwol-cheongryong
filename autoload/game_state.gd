extends Node
## 전역 상태와 이벤트 신호. 패시브는 여기 신호를 구독하고, 스킬이 패시브를 직접 부르지 않는다. (GDD 11.2)

## 표식이 터졌다(소모됐다). count는 한 번의 행동에서 터진 개수.
signal mark_consumed(target: Node, count: int)
signal cheonggi_changed(value: int)
signal skill_used(skill_id: StringName)
signal cooldown_reset(skill_id: StringName)
## 보스를 쓰러뜨려 새 능력을 얻었다. (해금 안내 화면이 듣는다)
signal abilities_changed(gained: Array)

const CONCEPT_HYEOLWOL: StringName = &"hyeolwol"
const CONCEPT_CHEONGRYONG: StringName = &"cheongryong"
## 히트스톱 중 시간 배율. 0이면 타이머까지 멈출 수 있어 아주 작은 값으로 둔다.
const HIT_STOP_SCALE: float = 0.05

## 해금 이름. 세이브의 unlocks 목록에 그대로 적힌다. 스킬은 입력 액션 이름을 그대로 쓴다. (GDD 3.2)
const ABILITY_DOUBLE_JUMP: StringName = &"double_jump"
const ABILITY_WALL_CLIMB: StringName = &"wall_climb"
const ABILITY_AIR_DASH: StringName = &"air_dash"
const ABILITY_SWIM: StringName = &"swim"
## 처음부터 쓸 수 있는 스킬 (GDD 3.2: 시작 시 이동, 점프, 대시, 기본 공격, Q)
const STARTING_SKILL: StringName = &"skill_q"
## 처음부터 쓸 수 있는 이동 능력. 초반 난이도를 낮추려고 2단 점프를 기본으로 준다. (GDD 3.2)
const BASE_ABILITIES: Array[StringName] = [ABILITY_DOUBLE_JUMP]
## 구역 보스를 쓰러뜨리면 얻는 것 (GDD 3.2). 두 컨셉이 같은 순서를 따른다.
## 이 구역의 보스를 쓰러뜨리면 엔딩으로 간다 (GDD 3장: 6구역 균열이 마지막)
const FINAL_ZONE: int = 6

const BOSS_REWARDS: Dictionary = {
	1: [&"skill_shift"],
	2: [&"wall_climb", &"skill_f"],
	3: [&"air_dash", &"skill_g"],
	4: [&"swim", &"skill_r", &"transform"],
}

## 세이브 시스템이 생기기 전까지 기본값. 이후에는 세이브의 concept를 읽고 바꾸지 않는다.
var concept: StringName = CONCEPT_HYEOLWOL

## 방을 옮길 때 다음 방에 넘겨줄 것. 방마다 플레이어를 새로 만들기 때문에 여기 잠깐 맡겨 둔다.
## arrival은 다음 방에서 설 자리(문이나 쉼터 노드 이름), carried_health는 남은 체력(-1이면 가득).
var arrival: StringName = &""
var carried_health: float = -1.0
## 지금 방이 수련장이면 모든 기술을 시험할 수 있다. (임시: 출시 전에 수련장과 함께 지운다)
var practice: bool = false

## 접근성 옵션의 자리. 0이면 화면 흔들림과 번쩍임이 꺼진다. (설정 화면이 생기면 거기서 바꾼다)
var shake_scale: float = 1.0
var flash_scale: float = 1.0

var _hit_stop_active: bool = false
## 히트스톱 중에 새로 들어온 요청이 남긴 연장 시간
var _hit_stop_more: float = 0.0
## 느린 화면(보스 처치)이 걸려 있으면 멈춤이 끝난 뒤 이 빠르기로 돌아간다
var _base_scale: float = 1.0


## 세이브에 적는 보스 이름 (구역 번호를 넣는다)
const BOSS_ID: String = "boss_%d"
## 6구역 앞 사부와의 결투는 구역 보스가 아니라서 구역 번호 뒤의 번호를 쓴다 (GDD 2장)
const DUEL_ID: int = 7


## 이 구역의 보스를 쓰러뜨렸는가. 세이브 없이 연 시험 장면에서는 아직 쓰러뜨리지 않은 것으로 본다.
func boss_defeated(zone: int) -> bool:
	if SaveManager.data == null:
		return false
	# 결투가 생기기 전에 이미 6구역에 들어간 세이브는 돌아올 때 갇히지 않도록 지난 것으로 본다
	if zone == DUEL_ID and SaveManager.data.visited_rooms.any(func(id: String) -> bool: return id.begins_with("z6_")):
		return true
	return (BOSS_ID % zone) in SaveManager.data.bosses_defeated


## 쓰러뜨린 구역 보스 수. 중간 보스와 결투는 세지 않는다.
func zone_bosses_defeated(defeated: Array) -> int:
	var count: int = 0
	for zone in range(1, FINAL_ZONE + 1):
		if (BOSS_ID % zone) in defeated:
			count += 1
	return count


## 해금했는가. 세이브 없이 방만 연 시험 장면이나 수련장에서는 모두 열려 있다.
func has_ability(id: StringName) -> bool:
	if id == STARTING_SKILL or id in BASE_ABILITIES or practice or SaveManager.data == null:
		return true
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
	if duration <= 0.0:
		return
	# 이미 멈춘 동안 들어온 요청(같은 일격의 마무리 등)은 한 번만 이어 붙여 멈춤을 늘린다
	if _hit_stop_active:
		_hit_stop_more = maxf(_hit_stop_more, duration)
		return
	_hit_stop_active = true
	Engine.time_scale = HIT_STOP_SCALE
	var wait: float = duration
	while wait > 0.0:
		await get_tree().create_timer(wait, true, false, true).timeout
		wait = _hit_stop_more
		_hit_stop_more = 0.0
	Engine.time_scale = _base_scale
	_hit_stop_active = false


## 잠깐 세상을 느리게 한다(보스의 마지막 일격). 실제 시간으로 재서 되돌린다.
func slow_motion(scale: float, duration: float) -> void:
	_base_scale = scale
	if not _hit_stop_active:
		Engine.time_scale = scale
	await get_tree().create_timer(duration, true, false, true).timeout
	_base_scale = 1.0
	if not _hit_stop_active:
		Engine.time_scale = 1.0

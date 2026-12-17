class_name Tuning
extends Resource
## 튜닝 수치의 형식 정의. 실제 값은 data/tuning.tres에만 둔다.
## 기본값을 일부러 0으로 비워 두었다. 값이 두 곳에 있으면 어느 쪽이 맞는지 헷갈리기 때문이다.
## 이름은 GDD 11.3의 상수 이름 표기를 따른다.

@export_group("이동 (GDD 5장)")
@export var MOVE_SPEED: float
@export var JUMP_HEIGHT: float
@export var DOUBLE_JUMP_HEIGHT: float
@export var DASH_DISTANCE: float
@export var DASH_DURATION: float
@export var DASH_COOLDOWN: float
## 공중 대시 거리. GDD에 값이 없어 지상 대시(96)보다 살짝 길게 잡은 임시값
@export var AIR_DASH_DISTANCE: float
## 대시 중 잔상을 남기는 간격과 사라지는 시간 (초)
@export var DASH_GHOST_INTERVAL: float
@export var DASH_GHOST_FADE: float
## 공중 대시 후 기울어진 몸이 똑바로 돌아오는 시간 (초)
@export var DASH_TILT_RECOVER: float

@export_group("전투 공통")
## 기본 공격 1타(배율 1.0)를 절대 피해로 바꾸는 기준. 적 체력이 정해지면 함께 정한다. (GDD 6장)
@export var BASE_DAMAGE: float
## 적중 시 시간을 거의 멈추는 길이 (GDD 10장: 0.04초)
@export var HIT_STOP_TIME: float
## 시작 최대 체력(HP)과 피격 후 무적 시간(초)
@export var PLAYER_MAX_HEALTH: int
## 전투 중에도 게임 시간 1초마다 회복하는 HP
@export_range(0.0, 100.0, 0.5, "or_greater") var PLAYER_HP_REGEN_PER_SECOND: float
@export var PLAYER_HIT_INVULN: float
## 일반 공격·파동과 보스 내려찍기 직격이 주는 기본 피해(HP)
@export var ENEMY_ATTACK_DAMAGE: int
@export var BOSS_HEAVY_DAMAGE: int
## 막기(패링, GDD 3.6): 버티는 최대 시간, 튕겨 내지 못하고 끝났을 때의 대기, 막는 동안 걷는 빠르기 배율,
## 튕겨 낸 직후 무적, 공격한 적에게 돌려주는 피해 (기본 피해의 배수)
@export var GUARD_MAX_TIME: float
@export var GUARD_COOLDOWN: float
@export var GUARD_MOVE_SCALE: float
@export var PARRY_INVULN: float
@export var PARRY_DAMAGE_MULT: float

@export_group("적 반응")
## 맞은 적이 밀려나는 속도(px/s)는 휘청이는 세기(피해 / 10, 상한 2.6)에 이 값을 곱한다. GDD에 값이 없어 플레이로 조정하는 임시값
@export var ENEMY_KNOCKBACK_SPEED: float
## 밀려난 속도가 줄어드는 비율(1/s). 클수록 짧게 밀려난다
@export var ENEMY_KNOCKBACK_DECAY: float
## 보스가 밀려나는 정도. 0이면 밀리지 않는다 (보스 패턴이 흐트러지지 않게)
@export var BOSS_KNOCKBACK_SCALE: float
## 숨이 끊긴 적이 쓰러지며 사라지는 시간(초)과, 마지막 일격에 더해지는 밀림 배수
@export var ENEMY_DEATH_TIME: float
@export var ENEMY_DEATH_KNOCKBACK: float

@export_group("이동 능력 (GDD 3.2) — 값은 GDD에 없어 플레이로 조정하는 임시값")
## 벽 타기: 벽에 붙어 미끄러지는 최대 속도(px/s), 벽을 차고 튀어 나가는 가로 속도, 그동안 입력을 무시하는 시간
@export var WALL_SLIDE_SPEED: float
@export var WALL_JUMP_PUSH: float
@export var WALL_JUMP_LOCK: float
## 벽에서 막 떨어진 뒤에도 벽 점프를 받아 주는 시간
@export var WALL_JUMP_GRACE: float
## 수중 이동: 가로 속도 배율, 가라앉는 속도, 아래로 잠수하는 속도, 속도가 바뀌는 빠르기, 한 번 헤엄쳐 오르는 속도
@export var WATER_MOVE_SCALE: float
@export var WATER_SINK_SPEED: float
@export var WATER_DIVE_SPEED: float
@export var WATER_DRAG: float
@export var WATER_STROKE_SPEED: float
## 수중 이동 전에 깊은 물에 빠지면 받는 피해(HP). 빠지면 직전 안전 지점으로 돌아간다
@export var WATER_SINK_DAMAGE: int
## 사다리를 오르내리는 속도와 사다리 가운데로 몸을 맞추는 속도
@export var LADDER_SPEED: float
@export var LADDER_SNAP_SPEED: float

@export_group("방과 쉼터 (GDD 3.1, 3.4)")
## 탐험으로 얻는 최대 체력 증가량과 탐험 보상까지의 상한. 단심환과 부적은 별도로 더한다.
@export var PLAYER_HEALTH_FRAGMENT: int
@export var PLAYER_HEALTH_CAP: int
## 가시와 낭떠러지가 주는 피해(HP)
@export var HAZARD_DAMAGE: int
## 문으로 들어선 뒤 문 안쪽으로 얼마나 떨어진 곳에 서는지(px). 문에 다시 닿아 되돌아가지 않을 만큼 둔다. 임시값
@export var ROOM_ARRIVE_INSET: float
## 쓰러진 뒤 쉼터로 돌아가기 전에 기다리는 시간(초). 임시값
@export var DEATH_RESPAWN_DELAY: float
## 방 아래로 이만큼(px) 떨어지면 낭떠러지에 빠진 것으로 본다. 임시값
@export var FALL_OUT_MARGIN: float
## 일반 적이 쓰러질 때 회복 구슬을 떨어뜨릴 확률 (GDD 3.4: 낮은 확률). 임시값
@export var HEALTH_ORB_CHANCE: float
@export var HEALTH_ORB_HEAL: int

@export_group("혈월 (GDD 7장)")
@export var HW_MARK_MAX: int
@export var HW_MARK_MAX_AWAKE: int
## 표식 1개가 터질 때 붙는 추가 피해 배율 (붉은 기운 E)
@export var HW_MARK_BONUS_MULT: float
@export var HW_ATTACK_DAMAGE_MULT: float
## 프롤로그의 기본 검 (비급을 고르기 전, GDD 3.2): 타이밍과 범위는 혈월 기본 공격을 빌려 쓴다
@export var PLAIN_ATTACK_DAMAGE_MULT: float
## 아래는 GDD에 없는 기본 공격 임시값. 3타가 약간 전진한다는 설명만 있다.
@export var HW_ATTACK_DURATIONS: PackedFloat32Array
@export var HW_ATTACK_HIT_TIMES: PackedFloat32Array
@export var HW_ATTACK_LUNGE_SPEEDS: PackedFloat32Array
## 몸 앞쪽 끝에서 뻗는 거리 (GDD 5장: 약 40px)와 판정 높이
@export var HW_ATTACK_REACH: float
@export var HW_ATTACK_HEIGHT: float
@export var HW_COMBO_WINDOW: float
## Q 붉은 이동 (GDD 7.3, 7.4)
@export var HW_Q_COOLDOWN: float
@export var HW_Q_DAMAGE_MULT: float
@export var HW_Q_PATH_WIDTH: float
## 대상 앞(이동해 온 쪽)에 도착하는 거리
@export var HW_Q_ARRIVE_OFFSET: float
@export var HW_Q_INVULN_TIME: float
@export var HW_Q_RECOVERY_TIME: float
## G 붉은 낙인 (GDD 7.3, 7.6)
@export var HW_G_COOLDOWN: float
@export var HW_G_MARK_COUNT: int
@export var HW_G_DELAY: float
## 터뜨린 표식 1개당 폭발 피해 배율 (E의 추가 0.6은 별도)
@export var HW_G_BURST_MULT: float
## 커서에서 이 거리 안의 적만 대상이 된다
@export var HW_G_SELECT_RANGE: float
## 보스에게 들어가는 폭발성 피해(R, G)의 상한: 최대 체력 대비 비율 (GDD 7.2)
@export var BOSS_BURST_CAP: float
## 천관의 사슬을 끊거나 이은 동안 갑주가 받는 피해 배율 (GDD 3.5: 2배)과 그 시간(초, 임시값)
@export var BOSS_EXPOSE_MULT: float
@export var BOSS_EXPOSE_TIME: float
## 혈월이 사슬을 끊으면 갑주가 무릎 꿇는 시간(초, 임시값)
@export var BOSS_KNEEL_TIME: float
## 사슬 하나를 끊거나 잇는 데 드는 타격 수와, 다시 늘어지기까지의 시간(초, 임시값)
@export var BOSS_CHAIN_HITS: int
@export var BOSS_CHAIN_REGROW: float
## 소랑의 안개 분신이 남아 있는 시간(초, 임시값)
@export var BOSS_MIRAGE_TIME: float
## 묵설 2단계에서 자세가 바뀌는 간격의 배율 (임시값)
@export var BOSS_STANCE_STAGE2_SCALE: float
## F 붉은 잔영 (GDD 7.3, 7.5)
@export var HW_F_COOLDOWN: float
## 회피 자세 시간. 이 안에 피격되면 무효화하고 반격한다
@export var HW_F_STANCE_TIME: float
## 피격이 없으면 쿨타임이 이 비율만 소모된다 (GDD: 절반)
@export var HW_F_MISS_COOLDOWN_RATIO: float
## 반격 대상 뒤쪽으로 도착하는 거리와 부여하는 표식 수
@export var HW_F_BEHIND_OFFSET: float
@export var HW_F_MARK_COUNT: int
## Shift 달의 이동 (GDD 7.3, 7.7)
@export var HW_SHIFT_COOLDOWN: float
@export var HW_SHIFT_DISTANCE: float
## 도착 지점에서 표식을 줄 적을 찾는 반지름
@export var HW_SHIFT_MARK_RADIUS: float
@export var HW_SHIFT_MARK_COUNT: int
## R 붉은 달의 폭발과 각성 (GDD 7.3, 7.8)
@export var HW_R_COOLDOWN: float
@export var HW_R_RADIUS: float
## 터뜨린 표식 1개당 폭발 피해 배율 (E의 추가 0.6은 별도)
@export var HW_R_BURST_MULT: float
@export var HW_R_AWAKE_TIME: float
## 각성 중 범위 안 모든 적에게 표식을 주는 간격 (초)와 1회 개수
@export var HW_R_AWAKE_TICK: float
@export var HW_R_AWAKE_MARK_COUNT: int
## 각성 중 Q 피해 증가율 (0.5 = +50%)
@export var HW_R_AWAKE_Q_BONUS: float
## 이동 경로에 남기는 잔상 개수와 사라지는 시간 (임시 연출값)
@export var HW_Q_GHOST_COUNT: int
@export var HW_Q_GHOST_FADE: float
## 패드 조준: 오른쪽 스틱을 커서 대신 쓸 때 몸 중심에서 떨어진 가상 커서 거리와 데드존 (GDD에 없는 임시값)
@export var AIM_STICK_DISTANCE: float
@export var AIM_STICK_DEADZONE: float
## 패드에서 스틱 입력이 없을 때 커서로 삼는 정면 거리 (GDD 4장)
@export var AIM_PAD_FORWARD: float
## Q가 벽을 돌아갈 때 허용하는 길이. 직선 거리의 배수다. (GDD 7.4)
@export var HW_Q_DETOUR_RATIO: float

@export_group("청룡 (GDD 8장)")
## Q 청기 에너지와 Shift 용의 폭포가 함께 쓰는 사거리 (GDD 8.4: 같은 상수)
@export var SKILL_RANGE_QWATER: float
## 패시브 용의 기운: 청기 최대치, 마지막 스킬 뒤 유지 시간, 그 뒤 1개씩 줄어드는 간격 (GDD 8.2)
@export var CR_CHEONGGI_MAX: int
@export var CR_CHEONGGI_HOLD: float
@export var CR_CHEONGGI_DECAY: float
## 변신에 필요한 용의 기운, 용 상태 지속 시간, 변신 연출(무적) 시간
@export var CR_DRAGON_QI_NEEDED: int
@export var CR_DRAGON_FORM_TIME: float
@export var CR_DRAGON_FORM_INVULN: float
## 파란 기운(E): 디버프 청기가 터질 때의 추가 피해 배율. 용 상태에서는 청기 1개당 더 늘어난다.
@export var CR_BURST_MULT: float
@export var CR_BURST_MULT_DRAGON: float
@export var CR_BURST_PER_CHEONGGI_DRAGON: float
@export var CR_ATTACK_DAMAGE_MULT: float
## 아래는 GDD에 없는 기본 공격 임시값. 2단이라는 설명만 있어 혈월의 1~2타에 맞췄다.
@export var CR_ATTACK_DURATIONS: PackedFloat32Array
@export var CR_ATTACK_HIT_TIMES: PackedFloat32Array
@export var CR_ATTACK_LUNGE_SPEEDS: PackedFloat32Array
@export var CR_ATTACK_REACH: float
@export var CR_ATTACK_HEIGHT: float
@export var CR_COMBO_WINDOW: float
## Q 청기 에너지 (GDD 8.4). 피해 = 배율 + 청기 1개당 배율 × 사용 직전의 청기
@export var CR_Q_COOLDOWN: float
@export var CR_Q_DAMAGE_MULT: float
@export var CR_Q_PER_CHEONGGI: float
@export var CR_Q_DAMAGE_MULT_DRAGON: float
@export var CR_Q_PER_CHEONGGI_DRAGON: float
@export var CR_Q_RADIUS_DRAGON: float
## 물줄기의 굵기(px). GDD에 없는 임시값
@export var CR_Q_WIDTH: float
## F 물결 베기 (GDD 8.4)
@export var CR_F_COOLDOWN: float
@export var CR_F_DAMAGE_MULT: float
@export var CR_F_RANGE: float
## 물결이 날아가는 속도와 판정 크기(px). GDD에 없는 임시값
@export var CR_F_SPEED: float
@export var CR_F_SIZE: Vector2
## G 용의 포효 (GDD 8.4)
@export var CR_G_COOLDOWN: float
@export var CR_G_RADIUS: float
@export var CR_G_RADIUS_DRAGON: float
@export var CR_G_BIND_TIME: float
@export var CR_G_BIND_TIME_DRAGON: float
## Shift 용의 폭포 (GDD 8.4): 예고 시간, 피해 간격과 횟수, 1회 피해 배율, 반지름
@export var CR_SHIFT_COOLDOWN: float
@export var CR_SHIFT_WARNING: float
@export var CR_SHIFT_TICK: float
@export var CR_SHIFT_TICK_COUNT: int
@export var CR_SHIFT_DAMAGE_MULT: float
@export var CR_SHIFT_DAMAGE_MULT_DRAGON: float
@export var CR_SHIFT_RADIUS: float
@export var CR_SHIFT_RADIUS_DRAGON: float
## 용 상태에서 쓰면 이동 속도가 잠시 늘어난다 (0.1 = +10%)
@export var CR_SHIFT_HASTE_TIME: float
@export var CR_SHIFT_HASTE_BONUS: float
## R 푸른 용의 각성 (GDD 8.4): 모든 스킬 쿨타임이 짧아지고(하한 있음) 터뜨림 피해가 늘어난다
@export var CR_R_COOLDOWN: float
@export var CR_R_AWAKE_TIME: float
@export var CR_R_COOLDOWN_CUT: float
@export var CR_R_COOLDOWN_FLOOR: float
@export var CR_R_BURST_BONUS: float

@export_group("조작감 보정 (GDD 4장)")
@export var INPUT_BUFFER_TIME: float
@export var COYOTE_TIME: float

@export_group("GDD에 없는 임시값 (플레이로 조정)")
## 정지에서 최고 속도까지의 가속도 (px/s²)
@export var MOVE_ACCEL: float
## 입력을 뗐을 때의 감속도 (px/s²)
@export var MOVE_DECEL: float
## 점프 시작부터 정점까지 걸리는 시간 (초)
@export var JUMP_TIME_TO_APEX: float
## 버튼을 일찍 뗐을 때 남기는 상승 속도의 비율
@export_range(0.0, 1.0) var JUMP_CUT_RATIO: float
## 떨어질 때 중력에 곱하는 배율
@export var FALL_GRAVITY_SCALE: float
@export var MAX_FALL_SPEED: float
## 얇은 발판을 내려갈 때 발판을 무시하는 시간과 내려가기 시작하는 속도
@export var DROP_THROUGH_TIME: float
@export var DROP_START_SPEED: float
## 더블 점프 때 한 바퀴 도는 연출 시간 (초)
@export var DOUBLE_JUMP_SPIN_TIME: float

@export_group("마무리 손맛 (GDD에 없는 임시값)")
## 단풍이 쓰러질 때 잠깐 느려지는 배율과 실제 시간 (초)
@export var PLAYER_DEATH_SLOW_SCALE: float
@export var PLAYER_DEATH_SLOW_TIME: float

@export_group("접근성 (GDD 13장 출시 전 점검, 값은 임시)")
## 피해 감소를 켰을 때 받는 피해에 곱하는 배율
@export_range(0.0, 1.0) var ASSIST_DAMAGE_SCALE: float


## 높이와 시간으로 중력을 역산한다. 중력을 직접 튜닝하면 GDD의 점프 높이가 틀어지기 때문이다.
func rise_gravity() -> float:
	return 2.0 * JUMP_HEIGHT / (JUMP_TIME_TO_APEX * JUMP_TIME_TO_APEX)


func jump_speed() -> float:
	return 2.0 * JUMP_HEIGHT / JUMP_TIME_TO_APEX


## 같은 중력에서 추가 높이만큼 올라가는 데 필요한 초기 속도: v = sqrt(2·g·h)
func double_jump_speed() -> float:
	return sqrt(2.0 * rise_gravity() * DOUBLE_JUMP_HEIGHT)


func dash_speed() -> float:
	return DASH_DISTANCE / DASH_DURATION


func air_dash_speed() -> float:
	return AIR_DASH_DISTANCE / DASH_DURATION

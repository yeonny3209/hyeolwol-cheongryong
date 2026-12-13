class_name MonsterData
extends Resource
## 적 한 종의 정보. 몸, 체력, 움직임, 공격 목록. 같은 몸에 빛깔과 공격만 바꿔 여러 종을 만든다. (GDD 3.5)
## 체력 기준: 기본 공격 1타 = BASE_DAMAGE(10). 수치는 GDD에 없는 임시값이다.

enum Body { HUMANOID, QUADRUPED, BIRD, WISP, SHOOT_SPROUT, SLIME, STATUE, SERPENT, CRAB }

@export var id: StringName = &""
@export var display_name: String = ""
@export var body: Body = Body.HUMANOID
## 같은 몸 안에서 모양을 가르는 이름 (예: 짐승 몸의 boar, wolf, turtle / 사람 몸의 무기 sword, spear...)
@export var art: StringName = &""
## 빛깔: [몸, 밝은 면, 그늘, 장식, 눈]
@export var palette: PackedColorArray = PackedColorArray([Color(0.3, 0.3, 0.35), Color(0.45, 0.45, 0.5), Color(0.15, 0.15, 0.2), Color(0.7, 0.2, 0.2), Color(1, 0.85, 0.4)])
## 그림 크기 배율 (정예는 크게)
@export var art_scale: float = 1.0
## 몸 판정 크기 (발이 원점)
@export var body_size: Vector2 = Vector2(24, 40)
@export var max_hp: float = 40.0
@export var walk_speed: float = 40.0
@export var chase_speed: float = 70.0
## 날아다닌다 (중력 없음)
@export var flying: bool = false
## 이 거리 안에 들어와야 알아챈다
@export var detect_range: float = 220.0
## 쫓을 때 플레이어와 이 거리를 두려 한다 (쏘는 적은 멀리)
@export var keep_distance: float = 30.0
## 정예(중간 보스): 처치하면 다시 나오지 않고, 싸우는 동안 체력 막대를 보여 준다
@export var elite: bool = false
## 넉백을 받는 정도 (무거운 적은 작게)
@export var knock_scale: float = 1.0
## 쓰러뜨리면 주는 것 (중간 보스)
@export var reward_stones: int = 0
@export var reward_charm: StringName = &""
@export var moves: Array[MonsterMove] = []

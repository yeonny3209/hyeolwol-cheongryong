class_name MonsterMove
extends Resource
## 적의 공격 하나. 예고(telegraph) → 공격(active) → 빈틈(recover) 순서로 흐른다. (GDD 3.5: 모든 공격에 예고가 있다)
## 수치는 GDD에 없는 임시값이며 data/monsters/*.tres에서 고친다.

enum Kind {
	SLASH,    ## 앞쪽을 벤다 (reach 상자 안이면 맞는다)
	THRUST,   ## 앞으로 길게 찌르며 조금 미끄러져 나간다
	CHARGE,   ## 정한 쪽으로 빠르게 달린다. 닿으면 맞는다
	POUNCE,   ## 플레이어가 있던 자리로 뛰어든다. 내려앉을 때 땅울림(count>0)
	DIVE,     ## 날던 적이 플레이어가 있던 자리로 곧장 내리꽂힌다
	SHOOT,    ## 플레이어를 겨눠 쏜다 (count발, spread 각도로 퍼진다)
	RING,     ## 사방으로 쏜다
	LOB,      ## 포물선으로 던지고 떨어진 자리에서 터진다. 떨어질 자리를 미리 보여 준다
	SLAM,     ## 땅을 내리쳐 양옆으로 땅울림을 보낸다
	BLINK,    ## 플레이어 가까이로 사라졌다 나타난 뒤 follow 공격을 잇는다
	ERUPT,    ## 플레이어 발밑에서 솟구친다. 솟을 자리를 미리 보여 준다
	SPLASH,   ## 제자리에서 튀어 오르고 내려앉으며 물방울을 흩뿌린다
	RAIN,     ## 위에서 쏟아진다. 떨어질 자리들을 먼저 보여 준다 (reach.x = 흩어지는 폭)
	SUMMON,   ## 부하(summon)를 count만큼 불러낸다
	COLLAPSE, ## 피할 수 없는 큰 공격. 붉은 경고 뒤에 반드시 맞는다 (보스만, 구역당 1개 이하: GDD 3.5)
	BEAM,     ## 앞으로 길게 뻗는 줄기. 예고선을 먼저 긋는다 (reach = 길이, 굵기)
	SWEEP,    ## 발밑에서 양옆으로 큰 땅울림(회오리)을 보낸다. 뛰어넘어 피한다 (reach.y = 높이, count = 박자를 두고 잇는 겹)
	MIRAGE,   ## 안개로 흩어져 같은 모습 count개로 나타난다. 진짜만 칼이 운다 (보스만: 소랑, GDD 3.5)
	PULL,     ## 공격하는 동안 플레이어를 몸 쪽으로 끌어당긴다 (speed = 끄는 빠르기, reach.x = 닿는 거리)
}

@export var kind: Kind = Kind.SLASH
## 이 거리(px) 안에 플레이어가 있어야 고른다
@export var range_min: float = 0.0
@export var range_max: float = 48.0
## 예고 시간(초). 이 동안 무기 끝이 번쩍이고 테두리가 달아오른다
@export var telegraph: float = 0.5
## 공격이 이어지는 시간(초)
@export var active: float = 0.2
## 공격 뒤 아무것도 못 하는 빈틈(초). 반격할 틈이다
@export var recover: float = 0.6
## 다시 쓰기까지의 시간(초)
@export var cooldown: float = 2.0
## 플레이어 체력 피해 (GDD 3.4: 일반 1칸, 강한 공격 2칸)
## 체력 칸 단위. 0.5면 반 칸이다.
@export var damage: float = 1.0
## 투사체, 돌진, 뛰어듦의 속도 (px/초)
@export var speed: float = 160.0
## 근접 판정 상자 (앞쪽 너비, 높이)
@export var reach: Vector2 = Vector2(40, 40)
## 투사체 수, 땅울림 수, 솟구침 수
@export var count: int = 1
## 투사체가 퍼지는 각도(도)
@export var spread: float = 0.0
## 고를 확률의 무게
@export var weight: float = 1.0
## BLINK 뒤에 잇는 공격의 번호 (-1이면 없음)
@export var follow: int = -1
## 공격이 나갈 때의 소리
@export var sound: StringName = &"enemy_slash"
## SUMMON이 불러내는 적
@export var summon: MonsterData

class_name BossData
extends MonsterData
## 보스 한 명의 정보. 일반 적 정보에 구역, 부제, 2단계 공격을 더한다. (GDD 3.1: 구역당 보스 1명, 6구역은 최종 보스)

## 구역 번호. 처치하면 이 구역의 보상을 받는다 (GameState.BOSS_REWARDS)
@export var zone: int = 1
## 이름 아래에 뜨는 부제
@export var title: String = ""
## 체력이 이 비율 아래로 내려가면 2단계
@export var phase2_ratio: float = 0.5
@export var phase2_moves: Array[MonsterMove] = []
## 2단계의 예고 시간 배율
@export var phase2_telegraph: float = 0.85

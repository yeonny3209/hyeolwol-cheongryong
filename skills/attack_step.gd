class_name AttackStep
extends RefCounted
## 기본 공격 콤보의 한 타. 컨셉이 수치(tuning)로 채워서 플레이어에게 넘긴다.

## 이 타가 끝나기까지의 전체 시간
var duration: float = 0.0
## 시작 후 타격 판정이 나오는 시점
var hit_time: float = 0.0
## 몸 앞쪽 끝에서 뻗는 거리와 판정 높이
var reach: float = 0.0
var height: float = 0.0
## 판정 시점까지 앞으로 나아가는 속도 (0이면 제자리)
var lunge_speed: float = 0.0
## 기본 공격 1타 = 1.0 기준 배율
var damage_mult: float = 1.0

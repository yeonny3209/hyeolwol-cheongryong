class_name QiStrike
extends RefCounted
## 청룡의 공격 한 번이 들고 다니는 값. 청기와 용 상태는 쓰는 순간의 것으로 정해 두어,
## 물결이 날아가는 사이에 상태가 바뀌어도 피해가 달라지지 않는다. (GDD 8.4: 사용 직전의 값)

## 본 피해 배율. 0이면 피해 없이 터뜨리기만 한다(G).
var damage_mult: float = 0.0
## 디버프 청기가 터질 때의 추가 피해 배율
var burst_mult: float = 0.0
## 디버프가 없는 적에게 새로 부여하는지
var applies: bool = false
## 보스에게 최대 체력 비율의 상한이 걸리는 폭발성 피해인지 (G)
var capped: bool = false
## 발사 후 각성·용이 끝나도 파열 그림은 그 공격에 실제로 들어간 강화와 맞춘다.
var enhanced: bool = false

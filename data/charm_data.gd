class_name CharmData
extends Resource
## 부적 하나. 끼우면 stat에 amount가 더해진다. (GDD 3.7)

@export var id: StringName = &""
@export var display_name: String = ""
@export var description: String = ""
## Loadout이 읽는 이름: damage, cooldown, move_speed, guard_time, invuln, dash_cooldown, coin, orb_chance, parry, health
@export var stat: StringName = &""
@export var amount: float = 0.0
## 봇짐장수가 파는 값 (0이면 팔지 않는다. 비밀 방, 부탁, 중간 보스에게서 얻는다)
@export var price: int = 0

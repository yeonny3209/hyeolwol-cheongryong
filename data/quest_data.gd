class_name QuestData
extends Resource
## 주민의 부탁 하나 (GDD 3.9). KILL은 target 종의 적을 count마리, FIND는 잃어버린 물건 찾기.

enum Kind { KILL, FIND }

@export var id: StringName = &""
@export var zone: int = 1
@export var giver: String = ""
@export var title: String = ""
@export var kind: Kind = Kind.KILL
## KILL이면 적의 id, FIND면 물건 이름
@export var target: StringName = &""
@export var target_name: String = ""
@export var count: int = 1
@export var offer: PackedStringArray = []
@export var waiting: PackedStringArray = []
@export var thanks: PackedStringArray = []
@export var reward_coins: int = 0
@export var reward_stones: int = 0
@export var reward_charm: StringName = &""

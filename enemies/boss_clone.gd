class_name BossClone
extends Monster
## 소랑의 안개 분신 (GDD 3.5). 생김새도 칼놀림도 같지만 칼이 울지 않는다.
## 한 대에 흩어지고, 엽전도 구슬도 남기지 않는다. 진짜가 맞으면 보스가 모두 흩뜨린다.

## 장면이 이 스크립트를 쓰므로 미리 불러 두지 않고 부를 때 읽는다 (서로 물고 읽히지 않게)
const SCENE_FILE: String = "res://enemies/boss_clone.tscn"
const FOG: Color = Color(0.78, 0.86, 0.92, 0.6)
## 분신이 쓰는 공격: 베기와 찌르기, 뛰어들기만 (분신이 다시 분신을 부르거나 부하를 부르지 않는다)
const KEPT: Array[MonsterMove.Kind] = [MonsterMove.Kind.SLASH, MonsterMove.Kind.THRUST, MonsterMove.Kind.POUNCE, MonsterMove.Kind.BLINK]


static func spawn(real: Boss, at: Vector2) -> BossClone:
	var clone := (load(SCENE_FILE) as PackedScene).instantiate() as BossClone
	clone.data = real.data
	clone.patrol = 0.0
	real.get_parent().add_child(clone)
	clone.global_position = at
	clone._face(real.facing)
	FxField.mist(real.get_parent(), at + Vector2(0, -real.data.body_size.y * 0.5), 10, 20.0, 70.0, FOG, 0.6, 14.0)
	return clone


func _ready() -> void:
	super()
	max_hp = 1.0
	hp = 1.0
	var kept: Array[MonsterMove] = []
	for move in data.moves:
		if move.kind in KEPT:
			kept.append(move)
	use_moves(kept)
	_become_aware()


## 분신은 처음부터 단풍을 노린다
func _notices_player() -> bool:
	return true


func _die(_source: Node) -> void:
	vanish()


## 안개로 흩어진다. 판정과 적 목록에서 바로 빠진다.
func vanish() -> void:
	if is_dead:
		return
	is_dead = true
	remove_from_group(GROUP)
	collision_layer = 0
	clear_effects()
	FxField.mist(get_parent(), global_position + Vector2(0, -data.body_size.y * 0.5), 12, 20.0, 80.0, FOG, 0.6, 14.0)
	Sfx.play(&"mon_blink")
	died.emit(self)
	queue_free()

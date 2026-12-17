class_name BossChain
extends Enemy
## 천관의 금빛 사슬 (GDD 3.5). 하늘에서 늘어져 갑주를 붙든다.
## 혈월은 사슬을 끊어 갑주를 무릎 꿇리고, 청룡은 사슬을 이어 갑주의 가슴까지 닿는 발판을 만든다.
## 어느 쪽이든 그동안 갑주가 받는 피해가 2배다. 끊기거나 이어진 사슬은 얼마 뒤 다시 늘어진다.
## 체력 대신 맞은 횟수(Tuning.BOSS_CHAIN_HITS)를 센다.

## 사슬 아래 끝은 땅에서 이만큼 위에 있다 (칼이 닿는 높이)
const HANG_LIFT: float = 26.0
const MAX_LENGTH: float = 260.0
const WIDTH: float = 14.0
const FALL_TIME: float = 0.8
const MARK_LIFT: float = 30.0
const SIGHT_MASK: int = 4 + 16

var boss: Boss
var _hits: int = 0
var _spent: bool = false
var _regrow_left: float = 0.0
var _fall_left: float = 0.0
var _length: float = MAX_LENGTH


static func spawn(owner_boss: Boss, floor_at: Vector2) -> BossChain:
	var chain := BossChain.new()
	chain.name = &"SkyChain"
	chain.boss = owner_boss
	chain.max_hp = 1000000.0
	chain.is_boss = true
	chain.collision_layer = 2
	chain.collision_mask = 0
	var visual := BossPropVisual.new()
	visual.name = &"Visual"
	visual.prop = &"chain"
	visual.chain_hits = chain.tuning.BOSS_CHAIN_HITS
	chain.add_child(visual)
	var mark := MarkComponent.new()
	mark.name = &"MarkComponent"
	mark.position = Vector2(0.0, -MARK_LIFT)
	chain.add_child(mark)
	var debuff := DebuffCheonggiComponent.new()
	debuff.name = &"DebuffCheonggiComponent"
	debuff.position = Vector2(0.0, -MARK_LIFT - 4.0)
	chain.add_child(debuff)
	owner_boss.get_parent().add_child(chain)
	chain.global_position = floor_at + Vector2(0.0, -HANG_LIFT)
	chain._fit_to_ceiling()
	return chain


## 천장(또는 하늘 끝)까지 늘어진 길이에 맞춰 판정을 만든다.
func _fit_to_ceiling() -> void:
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, -MAX_LENGTH), SIGHT_MASK)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	_length = global_position.y - (hit["position"] as Vector2).y if not hit.is_empty() else MAX_LENGTH
	var rect := RectangleShape2D.new()
	rect.size = Vector2(WIDTH, _length)
	var shape := CollisionShape2D.new()
	shape.shape = rect
	shape.position = Vector2(0.0, -_length * 0.5)
	add_child(shape)
	(_visual as BossPropVisual).length = _length


## 사슬은 하늘에 매달려 있어 떨어지거나 밀리지 않는다
func _move_body(delta: float) -> void:
	var visual := _visual as BossPropVisual
	if _fall_left > 0.0:
		_fall_left = maxf(_fall_left - delta, 0.0)
		visual.fall = 1.0 - _fall_left / FALL_TIME
	if _spent:
		_regrow_left -= delta
		visual.regrow = maxf(0.0, _regrow_left / maxf(tuning.BOSS_CHAIN_REGROW, 0.01))
		if _regrow_left <= 0.0:
			_regrow()


## 맞은 횟수를 센다. 다 차면 컨셉에 따라 끊기거나 이어진다.
func take_damage(amount: float, source: Node = null, _is_bonus: bool = false) -> void:
	if is_dead or _spent or amount < 1.0 or not is_instance_valid(boss) or boss.is_dead:
		return
	_hits += 1
	(_visual as BossPropVisual).cracks = _hits
	_visual.hit(signf(global_position.x - ((source as Node2D).global_position.x if source is Node2D else global_position.x - 1.0)), 0.6)
	Sfx.play(&"hit_1", 1.4)
	FxField.sparks(get_parent(), global_position + Vector2(0, -12), 6, Vector2.UP, 220.0, 150.0, BossPropVisual.GOLD)
	if _hits >= tuning.BOSS_CHAIN_HITS:
		_resolve()


func _resolve() -> void:
	_spent = true
	_regrow_left = tuning.BOSS_CHAIN_REGROW
	remove_from_group(GROUP)
	if GameState.concept == GameState.CONCEPT_CHEONGRYONG:
		(_visual as BossPropVisual).joined = true
		Sfx.play(&"chain_healed")
		boss.chain_joined(self)
		Boss.Crest.new().tether(get_parent(), global_position, boss.opening_cue(), Color(0.50, 0.94, 1.0))
	else:
		_fall_left = FALL_TIME
		Sfx.play(&"chain_freed")
		FxField.sparks(get_parent(), global_position + Vector2(0, -_length * 0.5), 24, Vector2.DOWN, 360.0, 200.0, BossPropVisual.GOLD)
		boss.chain_cut()
		Boss.Crest.new().tether(get_parent(), global_position, boss.opening_cue(), BossPropVisual.GOLD)


## 하늘에서 사슬이 다시 늘어진다.
func _regrow() -> void:
	_spent = false
	_hits = 0
	var visual := _visual as BossPropVisual
	visual.cracks = 0
	visual.fall = 0.0
	visual.joined = false
	add_to_group(GROUP)
	FxField.embers(get_parent(), global_position + Vector2(0, -_length), 10, 10.0, 40.0, BossPropVisual.GOLD)

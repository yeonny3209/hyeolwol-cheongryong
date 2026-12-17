class_name BossFlag
extends Enemy
## 염무의 군기 (GDD 3.5). 장군의 몸은 칼을 튕겨 내고, 이 깃발을 쓰러뜨리면 이긴다. 보스 체력 막대는 이 깃발의 체력이다.
## 장군과 같은 보스 규칙(폭발성 피해 상한, 속박 무효, 밀려나지 않음)을 따른다.

const BODY_SIZE: Vector2 = Vector2(24.0, 96.0)
const MARK_LIFT: float = 100.0
const DEBUFF_LIFT: float = 104.0
const BODY_MASK: int = 4 + 8 + 16

var boss: Boss


## 장군 곁에 군기를 세운다. 체력은 장군의 체력과 같다.
static func spawn(owner_boss: Boss, feet: Vector2) -> BossFlag:
	var flag := BossFlag.new()
	flag.name = &"WarFlag"
	flag.boss = owner_boss
	flag.max_hp = owner_boss.max_hp
	flag.is_boss = true
	flag.collision_layer = 2
	flag.collision_mask = BODY_MASK
	var rect := RectangleShape2D.new()
	rect.size = BODY_SIZE
	var shape := CollisionShape2D.new()
	shape.shape = rect
	shape.position = Vector2(0.0, -BODY_SIZE.y * 0.5)
	flag.add_child(shape)
	var visual := BossPropVisual.new()
	visual.name = &"Visual"
	visual.prop = &"flag"
	flag.add_child(visual)
	var mark := MarkComponent.new()
	mark.name = &"MarkComponent"
	mark.position = Vector2(0.0, -MARK_LIFT)
	flag.add_child(mark)
	var debuff := DebuffCheonggiComponent.new()
	debuff.name = &"DebuffCheonggiComponent"
	debuff.position = Vector2(0.0, -DEBUFF_LIFT)
	flag.add_child(debuff)
	owner_boss.get_parent().add_child(flag)
	flag.global_position = feet
	FxField.ink(owner_boss.get_parent(), feet + Vector2(0, -BODY_SIZE.y * 0.5), 16, Vector2.UP, 200.0, 120.0, Color(0.74, 0.12, 0.12, 0.8))
	return flag


func take_damage(amount: float, source: Node = null, is_bonus: bool = false) -> void:
	if is_dead:
		return
	super(amount, source, is_bonus)
	(_visual as BossPropVisual).cloth_left = hp / maxf(max_hp, 1.0)
	if is_dead:
		Sfx.play(&"flag_broken")
	if is_instance_valid(boss):
		boss.flag_hurt(source)


## 깃발은 쓰러지는 장군과 함께 흩어진다. 먹 자국은 크게 남는다.
func _stain_size() -> float:
	return 30.0

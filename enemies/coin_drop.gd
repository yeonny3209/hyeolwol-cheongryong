class_name CoinDrop
extends HealthOrb
## 적이 떨어뜨리는 엽전. 구슬처럼 튀다가 가까이 가면 빨려 온다. (GDD 3.7)

const COIN: Color = Color(1.0, 0.80, 0.28)
const COIN_LIFE: float = 20.0
const PIECES: int = 3

var value: int = 1


static func scatter(host: Node, at: Vector2, total: int) -> void:
	var pieces: int = clampi(total, 1, PIECES)
	for i in pieces:
		var coin := CoinDrop.new()
		coin.value = total / pieces + (1 if i < total % pieces else 0)
		coin._life = COIN_LIFE
		coin.velocity = Vector2(randf_range(-0.7, 0.7), -1.0).normalized() * POP_SPEED
		host.add_child.call_deferred(coin)
		coin.position = at


func _can_take(_player: Player) -> bool:
	return true


func _take(player: Player) -> void:
	Loadout.add_coins(value)
	Sfx.play(&"orb", 1.5, -8.0)
	FxField.sparks(player.get_parent(), global_position, 4, Vector2.UP, 180.0, 60.0, COIN)
	queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 3.5, COIN)
	draw_rect(Rect2(-1.0, -1.0, 2.0, 2.0), COIN.darkened(0.55))

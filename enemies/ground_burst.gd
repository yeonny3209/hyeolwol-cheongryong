class_name GroundBurst
extends Node2D
## 예고한 자리에서 솟구치는 기둥. 먼저 땅에 깜빡이는 표시를 보여 주고(warn), 그다음 짧게 솟아 닿으면 맞는다.
## height가 0이면 떨어질 자리를 보여 주는 표시만 한다. (포물선 폭탄의 예고)

const RISE_TIME: float = 0.28
const BLINK_RATE: float = 14.0
const PLAYER_HALF: Vector2 = Vector2(12, 40)
const MOTES_INTERVAL: float = 0.07

var rain_height: float = 0.0
var warn: float = 0.6
var width: float = 24.0
var height: float = 60.0
var damage: float = Enemy.DEFAULT_TUNING.ENEMY_ATTACK_DAMAGE
var source: Enemy
var tint: Color = Color(1.0, 0.7, 0.35)
## 경고 색. 보스의 회피 불가 패턴만 붉은색을 쓴다. (GDD 3.5)
var warn_color: Color = Color(1.0, 0.84, 0.36)
var _left: float = 0.0
var _rising: bool = false
var _hit_done: bool = false
var _motes_left: float = 0.0


static func spawn(host: Node, feet: Vector2, warn_time: float, span: float, tall: float, from: Enemy, hurt: float, color: Color) -> GroundBurst:
	var burst := GroundBurst.new()
	burst.warn = warn_time
	burst.width = span
	burst.height = tall
	burst.source = from
	burst.damage = hurt
	burst.tint = color
	host.add_child(burst)
	burst.global_position = feet
	return burst


func _ready() -> void:
	if height > 0.0:
		add_to_group(&"hostile_hazards")
	z_index = 10
	material = FxKit.unshaded()
	_left = warn
	if warn <= 0.0:
		_rise()


## 피해 없는 착탄 예고는 발사체가 벽에 부딪히거나 막히면 즉시 거둔다.
func follow_shot(shot: EnemyProjectile) -> void:
	if height <= 0 and is_instance_valid(shot):
		shot.tree_exiting.connect(queue_free, CONNECT_ONE_SHOT)


func _physics_process(delta: float) -> void:
	# 예고 중에 쏜 적이 쓰러지거나 묶이면 기둥은 솟지 않는다. 높이 0은 날아오는 것의 낙하 표시라 남긴다.
	if not _rising and height > 0.0 and (not is_instance_valid(source) or source.is_dead or source.is_bound()):
		queue_free()
		return
	_left -= delta
	if not _rising:
		_scatter_motes(delta)
		if _left <= 0.0:
			if height <= 0.0:
				queue_free()
				return
			_rise()
	else:
		_hurt_player()
		if _left <= 0.0:
			queue_free()
			return
	queue_redraw()


func _rise() -> void:
	_rising = true
	_left = RISE_TIME
	Sfx.play(&"mon_burst")
	ScreenFx.shake(self, 0.18)
	FxField.shards(get_parent(), global_position + Vector2(0, -4), 8, 170.0, tint.darkened(0.3), 0.5, Vector2.UP, 50.0)
	FxField.sparks(get_parent(), global_position + Vector2(0, -height * 0.5), 10, Vector2.UP, 40.0, 200.0, tint)
	_hurt_player()


func _scatter_motes(delta: float) -> void:
	_motes_left -= delta
	if _motes_left > 0.0:
		return
	_motes_left = MOTES_INTERVAL
	FxField.embers(get_parent(), global_position + Vector2(FxKit.art_rng.randf_range(-width, width) * 0.5, -2.0), 1, 2.0, 30.0, warn_color, 0.4)


func attack_rect() -> Rect2:
	return Rect2(global_position + Vector2(-width * 0.5, -height), Vector2(width, height))


func _hurt_player() -> void:
	if _hit_done or damage <= 0:
		return
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player == null:
		return
	var body := Rect2(player.global_position - PLAYER_HALF, Vector2(PLAYER_HALF.x * 2.0, PLAYER_HALF.y))
	if attack_rect().intersects(body):
		_hit_done = true
		player.take_hit(source if is_instance_valid(source) else null, damage, false, global_position)


func _draw() -> void:
	if not _rising:
		_draw_warning()
		return
	var k: float = _left / RISE_TIME
	var up: float = height * minf((1.0 - k) * 4.0, 1.0)
	var fade: float = minf(k * 3.0, 1.0)
	var half: float = width * 0.5
	draw_colored_polygon(PackedVector2Array([Vector2(-half * 1.3, 0), Vector2(0, -up * 1.1), Vector2(half * 1.3, 0)]), Color(tint, 0.3 * fade))
	for i in 3:
		var x: float = (i - 1) * half * 0.55
		var h: float = up * (0.75 + 0.25 * float(i == 1))
		draw_colored_polygon(PackedVector2Array([Vector2(x - half * 0.35, 0), Vector2(x, -h), Vector2(x + half * 0.35, 0)]), Color(tint.lightened(0.2 * i), fade))
	draw_colored_polygon(PackedVector2Array([Vector2(-2, 0), Vector2(0, -up * 0.9), Vector2(2, 0)]), Color(1, 1, 1, 0.8 * fade))


## 땅에 깔리는 깜빡이는 띠와 위로 그은 금. 터질 때가 다가올수록 빨리 깜빡인다.
func _draw_warning() -> void:
	var progress: float = 1.0 - _left / maxf(warn, 0.01)
	var blink: float = 0.8 + 0.2 * GameState.flash_scale * sin((warn - _left) * BLINK_RATE * (1.0 + progress))
	var half: float = width * 0.5
	var color := Color(warn_color, (0.35 + 0.5 * progress) * blink)
	draw_rect(Rect2(-half - 1.0, -3.0, width + 2.0, 4.0), Color(0.08, 0.04, 0.01, 0.65))
	draw_rect(Rect2(-half, -2.0, width, 2.0), color)
	draw_rect(Rect2(-half, -1.0, 2.0, -6.0), color)
	draw_rect(Rect2(half - 2.0, -1.0, 2.0, -6.0), color)
	if height > 0.0:
		var crack := PackedVector2Array([Vector2(-half, -2), Vector2(-half * 0.3, -4), Vector2(0, -2), Vector2(half * 0.35, -5), Vector2(half, -2)])
		draw_polyline(crack, Color(0.07, 0.05, 0.1), 4.0)
		draw_polyline(crack, color, 1.6)
		for side: int in [-1, 1]:
			var lip := Vector2(half * side, -2)
			draw_line(lip, lip + Vector2.UP * height, Color(warn_color, 0.1 + progress * 0.28), 1.0)
			var upward := Vector2(side * half * 0.3, -height * fposmod(progress * 1.8 + side * 0.22, 1.0))
			draw_line(upward, upward + Vector2.DOWN * 5.0, color, 2.0)
	else:
		if rain_height > 0.0:
			var origin := Vector2.UP * rain_height
			draw_dashed_line(origin, Vector2(0, -14), Color(0.08, 0.045, 0.02, 0.42), 2.5, 5.0)
			draw_dashed_line(origin, Vector2(0, -14), Color(warn_color, 0.55), 1.0, 5.0)
			var down: Vector2 = origin.lerp(Vector2(0, -17), fposmod(progress * 2.0, 1.0))
			draw_polyline(PackedVector2Array([down + Vector2(-4, -5), down, down + Vector2(4, -5)]), color, 1.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.34))
		draw_arc(Vector2.ZERO, half, 0.25, PI - 0.25, 18, color, 2)
		draw_arc(Vector2.ZERO, half, PI + 0.25, TAU - 0.25, 18, color, 2)
		draw_set_transform(Vector2.ZERO)
		for side: int in [-1, 1]:
			draw_line(Vector2(side * 4.0, -14.0), Vector2(0.0, -9.0), Color(warn_color, blink), 1.7)

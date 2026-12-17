class_name GroundWave
extends Node2D
## 땅을 타고 미끄러져 가는 땅울림. 내려찍기와 내려앉기가 양옆으로 보낸다. 뛰어넘으면 피한다.
## 벽에 막히거나 땅이 끊기면 사라진다.

const HEIGHT: float = 18.0
const HALF_WIDTH: float = 9.0
const LIFE: float = 1.4
const FADE: float = 0.2
const PROBE: float = 12.0
const MASK: int = 4 + 16
const DUST_INTERVAL: float = 0.06
const PLAYER_HALF: Vector2 = Vector2(12, 40)
const Edge = preload("res://enemies/danger_edge.gd")

var direction: int = 1
var speed: float = 160.0
var damage: float = Enemy.DEFAULT_TUNING.ENEMY_ATTACK_DAMAGE
var source: Enemy
var tint: Color = Color(1.0, 0.7, 0.35)
## 회오리처럼 큰 땅울림은 높이를 키운다 (뛰어넘을 수 있는 높이로 둔다)
var height: float = HEIGHT
var _life: float = LIFE
var _hit_done: bool = false
var _dust_left: float = 0.0


static func spawn(host: Node, feet: Vector2, toward: int, move_speed: float, from: Enemy, hurt: float, color: Color) -> GroundWave:
	var wave := GroundWave.new()
	wave.direction = toward
	wave.speed = move_speed
	wave.source = from
	wave.damage = hurt
	wave.tint = color
	host.add_child(wave)
	wave.global_position = feet
	Sfx.play(&"mon_wave")
	return wave


## 이만큼 멀리까지 번지게 한다. 기본 수명보다 짧아지지는 않는다.
func reach_out(distance: float) -> void:
	_life = maxf(LIFE, distance / maxf(speed, 1.0))


func _ready() -> void:
	add_to_group(&"hostile_hazards")
	z_index = 10
	material = FxKit.unshaded()


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0 or (not _has_floor() and _life < LIFE - FADE):
		queue_free()
		return
	var step: float = direction * speed * delta
	if _wall_ahead(step):
		_life = minf(_life, FADE)
	else:
		position.x += step
	_hurt_player()
	_kick_dust(delta)
	queue_redraw()


func _has_floor() -> bool:
	return not _ray(global_position + Vector2(0, -4), global_position + Vector2(0, PROBE)).is_empty()


func _wall_ahead(step: float) -> bool:
	var from: Vector2 = global_position + Vector2(0, -minf(height, HEIGHT) * 0.5)
	return not _ray(from, from + Vector2(step + direction * HALF_WIDTH, 0)).is_empty()


func _ray(from: Vector2, to: Vector2) -> Dictionary:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, MASK))


func _hurt_player() -> void:
	if _hit_done:
		return
	var player := get_tree().get_first_node_in_group(Player.GROUP) as Player
	if player == null:
		return
	var box := Rect2(global_position + Vector2(-HALF_WIDTH, -height), Vector2(HALF_WIDTH * 2.0, height))
	var body := Rect2(player.global_position - PLAYER_HALF + Vector2(0, 0), Vector2(PLAYER_HALF.x * 2.0, PLAYER_HALF.y))
	if box.intersects(body):
		_hit_done = true
		player.take_hit(source if is_instance_valid(source) else null, damage, false, global_position - Vector2(0, height * 0.5))


func _kick_dust(delta: float) -> void:
	_dust_left -= delta
	if _dust_left > 0.0:
		return
	_dust_left = DUST_INTERVAL
	FxField.mist(get_parent(), global_position + Vector2(0, -3), 1, 4.0, 25.0, Color(0.7, 0.66, 0.6, 0.4), 0.5, 8.0)


## 앞으로 기운 바위 이빨 셋. 나아가는 쪽이 높다. 끝날 무렵 낮아지며 옅어진다.
func _draw() -> void:
	if not _hit_done:
		Edge.draw(self, global_position, Vector2(direction, 0.0), MonsterMove.Kind.SWEEP)
	var k: float = clampf(_life / FADE, 0.0, 1.0)
	if not _hit_done:
		var heel := Vector2(HALF_WIDTH * direction, 0)
		var line := PackedVector2Array([heel, heel + Vector2(0,-height), heel + Vector2(-direction * 4,-height + 4)])
		draw_polyline(line, Color(0.07, 0.04, 0.025), 3.4)
		draw_polyline(line, Color(1.0, 0.87, 0.38), 1.4)
	else:
		k *= 0.38
	if height > HEIGHT:
		_draw_whirl(k)
		return
	var tall: float = height * (0.6 + 0.4 * k)
	var d: float = float(direction)
	var glow := Color(tint, 0.35 * k)
	draw_colored_polygon(PackedVector2Array([Vector2(-HALF_WIDTH * 1.6 * d, 0), Vector2(0, -tall * 1.2), Vector2(HALF_WIDTH * 1.4 * d, 0)]), glow)
	for i in 3:
		var x: float = (i - 1) * 6.0 * d
		var h: float = tall * (0.55 + 0.22 * i)
		var rock := Color(0.42, 0.38, 0.36, k).lerp(Color(tint, k), 0.25 * i)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 4.0, 0), Vector2(x + 2.0 * d, -h), Vector2(x + 4.0, 0)]), rock)
	draw_line(Vector2(-HALF_WIDTH, -1), Vector2(HALF_WIDTH, -1), Color(tint, 0.8 * k), 2.0)


## 회오리: 위로 갈수록 넓어지는 바람 띠들이 돌며 올라간다.
func _draw_whirl(k: float) -> void:
	var turn: float = Time.get_ticks_msec() * 0.012
	for i in 7:
		var y: float = -height * (float(i) + 0.5) / 7.0
		var half: float = lerpf(4.0, HALF_WIDTH * 1.6, float(i) / 6.0)
		var shift: float = sin(turn + i * 0.9) * 3.0
		draw_line(Vector2(-half + shift, y), Vector2(half + shift, y + 2.0), Color(tint.lightened(0.3), 0.75 * k), 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-3, 0), Vector2(-HALF_WIDTH * 1.7, -height), Vector2(HALF_WIDTH * 1.7, -height), Vector2(3, 0)]), Color(tint, 0.18 * k))

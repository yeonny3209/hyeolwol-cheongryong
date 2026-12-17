class_name WaterBind
extends Node2D
## 용의 포효에 묶인 적의 몸을 감는 물줄기. 속박이 풀리면 끊어져 흩어진다. (GDD 8.4 G)
## 시간은 적이 잰다. 여기서는 묶여 있는지만 보고 그린다.

const BODY_CENTER: Vector2 = Vector2(0.0, -20.0)
## 물줄기마다의 높이(px), 기울기(라디안), 도는 방향
const ROPES: Array[Vector3] = [Vector3(-11.0, -0.30, 1.0), Vector3(0.0, 0.24, -1.0), Vector3(11.0, -0.16, 1.0)]
const REACH: Vector2 = Vector2(17.0, 5.5)
const STEPS: int = 12
const THICK: float = 5.2
const TIGHTEN_TIME: float = 0.16
const LOOSE: float = 2.4
const SPIN: float = 7.0
const DROP_INTERVAL: float = 0.07
const Z_BACK: int = -1
const Z_FRONT: int = 2

const BLUE: Color = Color(0.06, 0.46, 0.92)
const BRIGHT: Color = Color(0.45, 0.96, 1.0)
const PALE: Color = Color(0.94, 1.0, 1.0)
const INK: Color = Color(0.0, 0.03, 0.08)

var _enemy: Enemy
var _age: float = 0.0
var _drop_left: float = 0.0
var _batches: Array[ShapeBatch] = [ShapeBatch.new(), ShapeBatch.new()]
var _layers: Array[Node2D] = []


static func attach(enemy: Enemy) -> void:
	var rope := WaterBind.new()
	rope._enemy = enemy
	rope.position = BODY_CENTER
	enemy.add_child(rope)


func _ready() -> void:
	add_to_group(CheongryongFx.LINGER_GROUP)
	for i in 2:
		var layer := Node2D.new()
		layer.z_index = Z_BACK if i == 0 else Z_FRONT
		layer.material = FxKit.unshaded()
		layer.draw.connect(func() -> void: _batches[i].draw(layer))
		add_child(layer)
		_layers.append(layer)


func _process(delta: float) -> void:
	_age += delta
	if not _enemy.is_bound():
		_snap()
		return
	var tight: float = 1.0 - pow(1.0 - minf(_age / TIGHTEN_TIME, 1.0), 3.0)
	for batch in _batches:
		batch.clear()
	for rope in ROPES:
		for half in 2:
			_add_half(_batches[half], rope, half, lerpf(LOOSE, 1.0, tight))
	for layer in _layers:
		layer.queue_redraw()
	_drip(delta)


## 한 바퀴를 앞쪽과 뒤쪽 반으로 나눠, 뒤쪽 반은 적의 몸에 가려지게 한다.
func _add_half(batch: ShapeBatch, rope: Vector3, half: int, loose: float) -> void:
	var line := PackedVector2Array()
	var widths := PackedFloat32Array()
	var tints := PackedColorArray()
	for i in STEPS:
		var k: float = float(i) / (STEPS - 1)
		var angle: float = PI * (k + (0.0 if half == 1 else 1.0))
		var flow: float = angle * 3.0 - _age * SPIN * 2.4 * rope.z
		var reach: Vector2 = REACH * loose * (1.0 + 0.05 * sin(flow * 0.5))
		line.append((Vector2(cos(angle) * reach.x, sin(angle) * reach.y)).rotated(rope.y) + Vector2(0.0, rope.x * lerpf(1.0, loose, 0.4)))
		widths.append(THICK * (0.80 + 0.34 * sin(flow)))
		tints.append(BLUE.lerp(BRIGHT, 0.5 + 0.5 * sin(flow + 1.0)).darkened(0.45 if half == 0 else 0.0))
	var outline := PackedFloat32Array()
	var inks := PackedColorArray()
	var cores := PackedFloat32Array()
	var pales := PackedColorArray()
	for i in STEPS:
		outline.append(widths[i] + 2.2)
		inks.append(INK)
		cores.append(widths[i] * 0.30)
		pales.append(Color(PALE, 0.9 if half == 1 else 0.3))
	batch.strip(line, outline, inks)
	batch.strip(line, widths, tints)
	batch.strip(line, cores, pales)


func _drip(delta: float) -> void:
	_drop_left -= delta
	if _drop_left > 0.0:
		return
	_drop_left = DROP_INTERVAL
	var at: Vector2 = global_position + Vector2(FxKit.art_rng.randf_range(-15.0, 15.0), FxKit.art_rng.randf_range(-12.0, 14.0))
	FxField.drops(_enemy.get_parent(), at, 1, Vector2.UP, 160.0, 46.0, BLUE, 0.5)


func _snap() -> void:
	CheongryongFx.bind_snap(_enemy.get_parent(), global_position)
	queue_free()

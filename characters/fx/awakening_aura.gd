class_name AwakeningAura
extends Node2D
## 붉은 달의 각성 중 몸 주위의 기운. 범위(R과 같은 원)를 점선으로 보여 주고 붉은 불씨가 피어오른다.

const Z: int = -1
const CENTER_Y: float = -20.0
const SEGMENTS: int = 48
const DASH_RATIO: float = 0.5
const SPIN_SPEED: float = 0.25
const RING_WIDTH: float = 1.0
const RING_ALPHA_MIN: float = 0.12
const RING_ALPHA_MAX: float = 0.3
const PULSE_SPEED: float = 3.0
const EMBER_AMOUNT: int = 22
const EMBER_LIFETIME: float = 0.9
const EMBER_RADIUS: float = 14.0
const COLOR: Color = Color(0.95, 0.12, 0.2)

var _radius: float = 0.0
var _time: float = 0.0
var _embers: CPUParticles2D


static func attach(player: Node2D, radius: float) -> AwakeningAura:
	var aura := AwakeningAura.new()
	aura._radius = radius
	aura.position = Vector2(0.0, CENTER_Y)
	aura.z_index = Z
	player.add_child(aura)
	aura._start_embers()
	return aura


func _start_embers() -> void:
	_embers = CPUParticles2D.new()
	_embers.amount = EMBER_AMOUNT
	_embers.lifetime = EMBER_LIFETIME
	_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_embers.emission_sphere_radius = EMBER_RADIUS
	_embers.direction = Vector2.UP
	_embers.spread = 25.0
	_embers.gravity = Vector2.ZERO
	_embers.initial_velocity_min = 14.0
	_embers.initial_velocity_max = 34.0
	_embers.scale_amount_min = 1.0
	_embers.scale_amount_max = 2.5
	_embers.color = Color(COLOR, 0.9)
	add_child(_embers)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_time * PULSE_SPEED)
	var color := Color(COLOR, lerpf(RING_ALPHA_MIN, RING_ALPHA_MAX, pulse))
	var step: float = TAU / SEGMENTS
	for i in SEGMENTS:
		var start: float = _time * SPIN_SPEED + i * step
		draw_arc(Vector2.ZERO, _radius, start, start + step * DASH_RATIO, 4, color, RING_WIDTH, true)


## 각성이 끝나면 불씨 생성을 멈추고 남은 불씨가 사라진 뒤 지운다.
func detach() -> void:
	_embers.emitting = false
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, EMBER_LIFETIME)
	tween.tween_callback(queue_free)

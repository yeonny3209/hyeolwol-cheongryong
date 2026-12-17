class_name FxLight
extends Node2D
## 번쩍이는 순간 주변 지형과 적까지 물들이는 조명. 그림만 밝은 것보다 힘이 실려 보인다.
## 엔진의 2D 조명(PointLight2D)은 처음 켜질 때 셰이더마다 0.3~0.4초씩 다시 컴파일되어 첫 타격이 끊긴다. (Iris Xe에서 측정)
## 그래서 이 노드는 위치와 색만 들고 있고, 밝히는 계산은 화면 후처리(ScreenFx)가 한꺼번에 한다.

const GROUP: StringName = &"fx_light"
## 늘 켜져 있는 방의 빛 (등롱, 창, 횃불, 수정). 연출 빛과 자리를 다투지 않게 따로 센다.
const AMBIENT_GROUP: StringName = &"fx_light_ambient"

var color: Color = Color.WHITE
var radius: float = 64.0
var energy: float = 1.0
## 불꽃처럼 일렁이는 정도 (0이면 고르다)
var flicker: float = 0.0


## 켜지자마자 가장 밝고 life초에 걸쳐 꺼진다.
static func flash(host: Node, at: Vector2, tint: Color, reach: float, power: float, life: float) -> void:
	if GameState.flash_scale <= 0.0:
		return
	var light: FxLight = make(tint, reach, power * GameState.flash_scale)
	host.add_child(light)
	light.global_position = at
	var tween: Tween = light.create_tween()
	tween.tween_property(light, "energy", 0.0, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(light.queue_free)


## at에 닿는 빛의 세기. 주인공이 역광의 그림자로 어두워질 정도를 정한다.
static func level_at(tree: SceneTree, at: Vector2) -> float:
	var total: float = 0.0
	for node in tree.get_nodes_in_group(GROUP):
		var light: FxLight = node as FxLight
		var reach: float = light.global_position.distance_to(at) / light.radius
		total += light.energy * maxf(1.0 - reach * reach, 0.0)
	return total


## 방에 늘 켜 두는 빛. 낮인 구역에서는 ScreenFx가 구역의 등불 세기(ZoneMood.lantern_power)만큼 줄인다.
static func ambient(host: Node, at: Vector2, tint: Color, reach: float, power: float, waver: float = 0.0) -> FxLight:
	var light := FxLight.new()
	light.color = tint
	light.radius = reach
	light.energy = power
	light.flicker = waver
	light.position = at
	light.add_to_group(AMBIENT_GROUP)
	host.add_child(light)
	return light


## 계속 켜 두는 조명 (각성, 인장 등). 붙이고 지우는 것은 부른 쪽이 한다.
static func make(tint: Color, reach: float, power: float) -> FxLight:
	var light := FxLight.new()
	light.color = tint
	light.radius = reach
	light.energy = power
	light.add_to_group(GROUP)
	return light

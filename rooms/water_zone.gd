@tool
class_name WaterZone
extends RoomArea
## 깊은 물. 수중 이동을 얻은 뒤에는 헤엄치고, 얻기 전에 빠지면 직전 안전 지점으로 돌아간다. (GDD 3.2: 4구역 보스 보상)
## 사각형 윗변이 수면이다.

const DEEP: Color = Color(0.03, 0.10, 0.20, 0.78)
const SHALLOW: Color = Color(0.10, 0.32, 0.48, 0.55)
const SURFACE: Color = Color(0.62, 0.88, 1.0, 0.85)
const GLINT: Color = Color(0.85, 0.97, 1.0, 0.6)
## 물결과 반사, 굴절, 빛 그물은 셰이더가 그린다
const SHADER: Shader = preload("res://rooms/water.gdshader")
## 물결 마루가 수면 위로 솟을 자리를 위해 그림을 이만큼 위로 넓힌다
const WAVE_ROOM: float = 4.0

var _clock: float = 0.0
var _material: ShaderMaterial


func _ready() -> void:
	super()
	z_index = 2
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter(&"noise_tex", FxKit.noise())
	_material.set_shader_parameter(&"shallow_col", SHALLOW)
	_material.set_shader_parameter(&"deep_col", DEEP)
	_material.set_shader_parameter(&"surface_col", SURFACE)
	_material.set_shader_parameter(&"glint_col", GLINT)
	material = _material


func _process(delta: float) -> void:
	_clock += delta
	_material.set_shader_parameter(&"clock", _clock)
	_material.set_shader_parameter(&"size", size + Vector2(0.0, WAVE_ROOM))
	_material.set_shader_parameter(&"surface_at", WAVE_ROOM)


func _player_entered(player: Player) -> void:
	player.enter_water(self)
	Sfx.play(&"splash_in")
	if not player.has_swim():
		var owner_room: Room = room()
		if owner_room != null:
			owner_room.sink_in_water()


func _player_exited(player: Player) -> void:
	player.exit_water(self)
	Sfx.play(&"splash_out")


func _draw() -> void:
	draw_texture_rect(FxKit.white(), Rect2(0.0, -WAVE_ROOM, size.x, size.y + WAVE_ROOM), false)

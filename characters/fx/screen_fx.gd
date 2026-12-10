class_name ScreenFx
extends RefCounted
## 화면 흔들림과 번쩍임. 출시 전에 끌 수 있도록 세기는 GameState의 배율로 한 번 더 곱한다. (GDD 10장, 12장 접근성)

const SHAKE_AMP_META: StringName = &"fx_shake_amp"
const SHAKE_END_META: StringName = &"fx_shake_end_msec"
const SHAKE_TWEEN_META: StringName = &"fx_shake_tween"
## 번쩍임 레이어가 UI보다 위에 오도록 큰 값을 쓴다
const FLASH_LAYER: int = 100


## 카메라를 짧게 흔든다. 더 센 흔들림이 진행 중이면 약한 새 흔들림은 무시한다.
static func shake(host: Node, strength: float, duration: float) -> void:
	var amplitude: float = strength * GameState.shake_scale
	var camera: Camera2D = host.get_viewport().get_camera_2d()
	if amplitude <= 0.0 or camera == null:
		return
	if _remaining_amplitude(camera) > amplitude:
		return
	if camera.has_meta(SHAKE_TWEEN_META):
		var old: Tween = camera.get_meta(SHAKE_TWEEN_META)
		if old != null and old.is_valid():
			old.kill()
	camera.set_meta(SHAKE_AMP_META, amplitude)
	camera.set_meta(SHAKE_END_META, Time.get_ticks_msec() + int(duration * 1000.0))
	var tween: Tween = camera.create_tween()
	camera.set_meta(SHAKE_TWEEN_META, tween)
	tween.tween_method(_apply_shake.bind(camera, amplitude), 0.0, 1.0, duration)
	tween.tween_callback(_reset_shake.bind(camera))


## 진행 중인 흔들림이 지금 얼마나 남았는지(세기 기준)
static func _remaining_amplitude(camera: Camera2D) -> float:
	if not camera.has_meta(SHAKE_END_META):
		return 0.0
	var left_msec: int = int(camera.get_meta(SHAKE_END_META)) - Time.get_ticks_msec()
	return float(camera.get_meta(SHAKE_AMP_META)) if left_msec > 0 else 0.0


static func _apply_shake(t: float, camera: Camera2D, amplitude: float) -> void:
	if is_instance_valid(camera):
		camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * amplitude * (1.0 - t)


static func _reset_shake(camera: Camera2D) -> void:
	if is_instance_valid(camera):
		camera.offset = Vector2.ZERO


## 화면 전체를 한 색으로 번쩍였다가 사라지게 한다.
static func flash(host: Node, color: Color, duration: float) -> void:
	var alpha: float = color.a * GameState.flash_scale
	if alpha <= 0.0:
		return
	var layer := CanvasLayer.new()
	layer.layer = FLASH_LAYER
	var rect := ColorRect.new()
	rect.color = Color(color, alpha)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	host.get_tree().current_scene.add_child(layer)
	rect.size = host.get_viewport().get_visible_rect().size
	var tween: Tween = rect.create_tween()
	tween.tween_property(rect, "modulate:a", 0.0, duration)
	tween.tween_callback(layer.queue_free)

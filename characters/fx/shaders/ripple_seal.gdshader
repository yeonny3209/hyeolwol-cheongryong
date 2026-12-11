shader_type canvas_item;
// 용의 폭포가 떨어질 자리. 붓으로 돌려 그린 원 안에 청해파 물결무늬가 돌고 가운데에서 동그란 물결이 번진다.
// 바깥 원의 크기가 실제로 맞는 범위다. (GDD 8.4: 0.2초 예고 원)
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform float radius = 40.0;
uniform float clock = 0.0;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
// 물이 쏟아지는 동안에는 무늬를 줄여 적과 물을 가리지 않는다
uniform float pouring : hint_range(0.0, 1.0) = 0.0;

const float WAVES = 14.0;

float line_at(float value, float at, float half_width) {
	return 1.0 - smoothstep(half_width, half_width + 0.8, abs(value - at));
}

void fragment() {
	vec2 px = floor(UV * half_size * 2.0) + 0.5 - half_size;
	float r = max(length(px), 0.001);
	float turn = fract(atan(px.x, -px.y) / TAU + 1.0);

	// 예고 시간 동안 붓이 한 바퀴를 돈다
	float drawn = step(turn, progress * 1.7);
	float brush = noise_at(vec2(turn * 3.0, 0.2));
	float rim = line_at(r, radius - 1.0, 0.7 + brush * 2.4) * drawn;
	float inner = line_at(r, radius * 0.68, 0.45) * step(turn, progress * 2.2);

	// 청해파: 겹쳐 오르는 부채꼴 물결
	float spin = fract(turn + clock * 0.05);
	float cell = fract(spin * WAVES) - 0.5;
	vec2 local = vec2(cell * TAU / WAVES * r, r - radius * 0.70);
	float fan = length(local);
	float tooth = (line_at(fan, radius * 0.205, 0.5) + line_at(fan, radius * 0.125, 0.4)) * step(0.0, local.y);
	tooth *= step(r, radius - 2.0) * drawn;

	// 가운데에서 번지는 물결
	float ripple = 0.5 + 0.5 * sin(r * 0.62 - clock * 17.0);
	float rings = smoothstep(0.86, 1.0, ripple) * smoothstep(radius * 0.66, radius * 0.1, r);

	float calm = mix(1.0, 0.38, pouring);
	float alpha = clamp(rim + (inner * 0.7 + tooth * 0.85 + rings * 0.6) * calm, 0.0, 1.0) * strength;
	float t = max(rim * (0.74 + brush * 0.5), max(tooth * 0.66, max(inner * 0.5, rings * 0.72)));
	float pool = (1.0 - smoothstep(radius * 0.55, radius, r)) * 0.20 + smoothstep(radius * 0.7, radius, r) * step(r, radius) * 0.22;
	float glow = exp(-abs(r - radius) / 5.0) * 0.55 * drawn;
	COLOR = vec4(heat(t, px) * alpha + c_mid * (glow + pool) * strength * edge_fade(px), max(alpha * 0.9, pool * 0.6 * strength));
}

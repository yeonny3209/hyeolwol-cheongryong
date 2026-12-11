shader_type canvas_item;
// 각성의 영역. 표식이 새겨지는 범위를 바닥의 먹선과 떠도는 안개로 보여 준다. (GDD 7.8)
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform float radius = 160.0;
uniform float clock = 0.0;
// 1초마다 안에서 밖으로 지나가는 물결의 위치 (0~1, 음수면 없음)
uniform float wave = -1.0;
uniform float strength = 1.0;

void fragment() {
	vec2 px = floor(UV * half_size * 2.0) + 0.5 - half_size;
	float r = length(px);
	float turn = atan(px.y, px.x) / TAU;
	float brush = noise_at(vec2(turn * 2.0 + clock * 0.018, 0.2));
	float width = 0.5 + brush * brush * 5.0;
	float edge = 1.0 - smoothstep(width * 0.6, width, abs(radius - r - width * 0.5));
	edge *= step(0.30, noise_at(vec2(turn * 7.0 - clock * 0.03, 0.6)));
	float glow = exp(-abs(r - radius) / 7.0) * 0.28;
	float mist = noise_at(px * 0.0042 + vec2(clock * 0.02, -clock * 0.05)) * noise_at(px * 0.011 - vec2(clock * 0.03, 0.0));
	float inside = step(r, radius) * smoothstep(0.20, 1.0, r / radius) * smoothstep(0.16, 0.42, mist) * 0.20;
	float ripple = 0.0;
	if (wave >= 0.0) {
		float at = radius * ease_out(wave, 1.8);
		ripple = exp(-abs(r - at) / 3.0) * step(r, at + 4.0) + exp(-max(at - r, 0.0) / 26.0) * step(r, at) * 0.30;
		ripple *= (1.0 - wave) * smoothstep(0.1, 0.35, r / radius + 0.1);
	}
	float alpha = edge * 0.85 * strength;
	vec3 col = heat(0.50 + brush * 0.35, px) * alpha;
	COLOR = vec4(col + (c_mid * (glow + inside) + c_bright * ripple * 0.75) * strength, alpha * 0.7);
}

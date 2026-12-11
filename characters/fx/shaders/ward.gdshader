shader_type canvas_item;
// 붉은 잔영의 회피 자세. 초승달 두 개가 몸을 감싸 돌며 남은 시간만큼 닫혀 간다.
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform float radius = 30.0;

float blade(vec2 px, float angle, float length_turn, float size, float thick, out float depth) {
	float u = fract((atan(px.y, px.x) - angle) / TAU + 1.0) / length_turn;
	float body = sin(clamp(u, 0.0, 1.0) * PI);
	depth = size - length(px);
	float width = thick * body + 0.01;
	return step(u, 1.0) * step(0.0, depth) * (1.0 - step(width, depth)) ;
}

void fragment() {
	vec2 px = floor(UV * half_size * 2.0) + 0.5 - half_size;
	float r = length(px);
	float open = ease_out(progress * 7.0, 2.0);
	float size = radius * mix(1.35, 1.0, open);
	float spin = progress * 9.0 + seed * TAU;
	float reach = mix(0.46, 0.10, progress);
	float depth_a;
	float depth_b;
	float a = blade(px, spin, reach, size, 6.5, depth_a);
	float b = blade(px, spin + PI, reach, size, 6.5, depth_b);
	float fill = max(a, b);
	float t = 1.06 - depth_a / 6.5 * 0.7;
	float thin = (1.0 - smoothstep(0.3, 1.0, abs(r - size * 0.80))) * step(0.45, noise_at(vec2(atan(px.y, px.x) / TAU, progress * 0.6)));
	float glow = exp(-abs(r - size) / 4.5) * 0.55 + exp(-abs(r - size * 0.8) / 3.0) * 0.18;
	float field = (1.0 - smoothstep(size * 0.5, size, r)) * 0.10;
	float fade = 1.0 - smoothstep(0.86, 1.0, progress);
	COLOR = vec4((heat(t, px) * fill + c_bright * thin * 0.55 + c_mid * (glow + field) * edge_fade(px)) * fade, fill * fade);
}

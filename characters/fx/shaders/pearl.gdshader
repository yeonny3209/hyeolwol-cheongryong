shader_type canvas_item;
// 여의주. 각성의 남은 시간만큼 물이 차 있고, 둘레로 푸른 불꽃이 오른다. (청룡 R)
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform float radius = 30.0;
uniform float clock = 0.0;
uniform float level : hint_range(0.0, 1.0) = 1.0;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 px = floor(UV * half_size * 2.0) + 0.5 - half_size;
	float r = max(length(px), 0.001);
	float turn = atan(px.y, px.x) / TAU;
	float inside = step(r, radius);
	float bowl = r / radius;

	// 담긴 물: 두 물결이 어긋나 출렁인다
	float surface = radius * (1.0 - 2.0 * level);
	surface += sin(px.x * 0.17 + clock * 3.4) * 1.7 + sin(px.x * 0.09 - clock * 2.3) * 1.4;
	float under = px.y - surface;
	float wet = step(0.0, under) * inside;
	float caustic = abs(noise_at(vec2(px.x * 0.018 + clock * 0.05, px.y * 0.030 - clock * 0.09)) - 0.5);
	float t = 0.44 - under / (radius * 2.0) * 0.26 + (1.0 - smoothstep(0.0, 0.05, caustic)) * 0.20;
	t = mix(t, 1.0, step(under, 1.6));
	// 물이 빠진 자리는 어두운 유리
	t = mix(0.10 + 0.14 * bowl * bowl, t, wet);

	// 테두리의 붓선과 왼쪽 위에 걸린 빛
	float brush = noise_at(vec2(turn * 2.0 + clock * 0.02, 0.25));
	float rim = step(radius - 0.9 - brush * 2.6, r) * inside;
	t = mix(t, 0.82 + brush * 0.25, rim);
	vec2 shine = (px + vec2(radius * 0.40, radius * 0.46)) * mat2(vec2(0.75, 0.66), vec2(-0.66, 0.75));
	float glint = step(length(shine / vec2(radius * 0.10, radius * 0.26)), 1.0);
	t = mix(t, 1.0, glint * 0.9);

	// 위로 쓸려 오르는 불꽃
	float lift = 1.0 - 0.45 * (px.y / r);
	float tongue = noise_at(vec2(turn * 5.0, r * 0.012 - clock * 0.55)) * 0.65 + noise_at(vec2(turn * 11.0, r * 0.026 - clock * 0.95)) * 0.35;
	float flame = tongue * 1.55 - 0.42 - (r - radius) / (17.0 * lift);
	float fire = step(radius, r) * step(0.0, flame);
	float ember = 0.34 + flame * 1.5;

	float alpha = max(inside * 0.86, fire * 0.82) * opacity;
	vec3 col = heat(mix(ember, t, inside), px) * alpha;
	float glow = exp(-max(r - radius, 0.0) / 11.0) * (1.0 - inside) * 0.55;
	COLOR = vec4(col + c_mid * glow * opacity * edge_fade(px), alpha);
}

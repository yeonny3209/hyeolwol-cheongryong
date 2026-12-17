shader_type canvas_item;
// 물로 그은 초승달. 바깥 날에는 물거품이 손가락처럼 말려 오르고 안쪽에는 물살의 결이 먹선으로 흐른다. (청룡의 기본 공격)
// 물살과 검이 접촉각을 같은 물리 틱에 지난다.
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform float angle_from = -2.2;
uniform float angle_to = 0.8;
uniform vec2 radii = vec2(54.0, 34.0);
uniform float thickness = 16.0;
uniform float sweep_end = 0.25;
#include "res://characters/fx/shaders/blade_path.gdshaderinc"

void fragment() {
	vec2 px = floor(UV * half_size * 2.0) + 0.5 - half_size;
	vec2 e = px / radii;
	float r = max(length(e), 0.001);
	float span = angle_to - angle_from;
	float u = mod((atan(e.y, e.x) - angle_from) * sign(span), TAU) / abs(span);

	float head = blade_head(span);
	float late = clamp((progress - sweep_end) / (1.0 - sweep_end), 0.0, 1.0);
	float tail = late * late * 0.82;
	float v = (u - tail) / max(head - tail, 0.001);
	float on_arc = step(0.0, v) * step(v, 1.0) * smoothstep(0.0, 0.12, head);
	v = clamp(v, 0.0, 1.0);
	float body = pow(v, 0.70) * (1.0 - pow(v, 14.0));
	float width = max(thickness * body * (1.0 - late * 0.55), 0.01);

	// 바깥 날에서 안쪽으로 잰 거리(px). 음수면 날 바깥이다.
	float depth = length(px) * (1.0 / r - 1.0);
	float arc_px = u * abs(span) * (radii.x + radii.y) * 0.5;
	float grain = noise_at(vec2(u * 0.42, depth * 0.047));

	// 둥근 물거품이 나란히 말려 오른다. 흩어질수록 더 높이 튄다.
	float cell = arc_px / 6.5;
	float f = fract(cell) * 2.0 - 1.0;
	float tall = mix(0.45, 1.0, hash1(floor(cell) + seed * 40.0)) * (3.0 + late * 6.0) * body;
	float crest = tall * sqrt(max(1.0 - f * f, 0.0));
	float foam = step(-crest, depth) * step(depth, 1.6 + body * 1.6);

	float d = max(depth, 0.0) / width;
	float water = step(0.0, depth) * (1.0 - smoothstep(0.62, 1.0, d + (grain - 0.5) * 0.9));
	float fill = max(foam, water) * on_arc;
	fill *= step(late * 1.15 - 0.14 - v * 0.12, noise_at(vec2(u * 1.7 + 0.3, depth * 0.11 + 0.5)));

	// 물살의 결: 날과 나란한 먹선이 안쪽으로 갈수록 성겨진다
	float flow = abs(fract(depth / 4.2 + grain * 1.6 - late * 1.2) - 0.5) * 2.0;
	float t = 0.86 - d * 0.58 + (grain - 0.5) * 0.45 - late * 0.22;
	t -= (1.0 - smoothstep(0.10, 0.34, flow)) * 0.34 * step(0.12, d);
	t = mix(t, 1.0 - late * 0.25, foam);

	// 날 앞으로 튀는 물방울
	vec2 grid = vec2(arc_px, depth - late * 16.0) / 6.0;
	float drop_seed = hash1(dot(floor(grid), vec2(1.0, 57.0)) + seed * 91.0);
	float drop = step(length(fract(grid) - 0.5), 0.10 + 0.16 * drop_seed) * step(0.80, drop_seed);
	drop *= step(depth, -crest) * step(-18.0 * body, depth) * on_arc * (1.0 - late);

	float calm = (1.0 - late) * (1.0 - late);
	float outside = exp(min(depth + crest, 0.0) / 5.5) * step(depth, -crest);
	vec3 glow = c_mid * outside * body * on_arc * calm * 0.85;
	float alpha = max(fill, drop) * (1.0 - smoothstep(0.80, 1.0, late));
	vec3 col = mix(heat(t, px), c_hot, drop * (1.0 - fill));
	// 검등을 따라 얇게 늦어지는 물막과 마디마다 맺히는 반사광.
	float wake = abs(depth - width * 0.78 - 3.5 - grain * 2.4 - late * 7.0);
	float thread = (1.0 - smoothstep(0.38, 1.35, wake)) * smoothstep(0.13, 0.40, grain);
	thread *= on_arc * body * calm;
	glow += mix(c_mid, c_hot, smoothstep(0.36, 0.63, grain)) * thread;
	float lip = brush_echo(depth + crest * 0.6, v, late, grain, -1.0) * on_arc;
	glow += mix(c_bright, c_hot, smoothstep(0.4, 0.68, grain)) * lip;
	glow += c_bright * foam * body * on_arc * calm * hit_weight * 0.45;
	col = mix(col, c_deep, smoothstep(0.33, 0.67, d) * 0.55 * (1.0 - foam));
	COLOR = vec4(col * alpha + glow * edge_fade(px), alpha * 0.95);
}

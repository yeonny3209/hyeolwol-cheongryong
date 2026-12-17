shader_type canvas_item;
// 초승달 검기. 칼끝이 지나간 자리를 따라 펼쳐졌다가 꼬리부터 붓결로 갈라지며 부서진다.
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform float angle_from = -2.2;
uniform float angle_to = 0.8;
uniform vec2 radii = vec2(54.0, 34.0);
uniform float thickness = 16.0;
uniform float chalk = 0.0;
// 칼날과 적이 만나는 시점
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
	float tail = late * late * 0.80;
	float v = (u - tail) / max(head - tail, 0.001);
	float on_arc = step(0.0, v) * step(v, 1.0) * smoothstep(0.0, 0.12, head);
	v = clamp(v, 0.0, 1.0);
	float body = pow(v, 0.75) * (1.0 - pow(v, 12.0));
	float width = max(thickness * body * (1.0 - late * 0.72), 0.01);

	// 바깥 날에서 안쪽으로 잰 거리(px)
	float depth = length(px) * (1.0 / r - 1.0);
	float d = depth / width;
	float grain = noise_at(vec2(u * 0.42, depth * 0.047));
	float fleck = noise_at(vec2(u * 1.7 + 0.3, depth * 0.11 + 0.5));

	float fill = step(0.0, depth) * (1.0 - smoothstep(0.58, 1.0, d + (grain - 0.5) * 1.1)) * on_arc;
	fill *= step(late * 1.15 - 0.16 - v * 0.12, fleck);
	float t = 1.08 - d * 0.95 + (grain - 0.5) * 0.55 - late * 0.40;
	t = mix(t, 1.0, (1.0 - step(0.20, d)) * (1.0 - late * 0.6));

	// 날 바깥에 번지는 빛과, 뒤따르는 가는 선
	float outside = exp(min(depth, 0.0) / 5.0) * body * on_arc * step(depth, 0.0);
	float inside = exp(-max(depth - width, 0.0) / 7.0) * body * on_arc * step(width, depth) * 0.45;
	float calm = (1.0 - late) * (1.0 - late);
	vec3 glow = c_mid * (outside * 0.95 + inside) * calm;
	float echo = 1.0 - smoothstep(0.35, 0.95, abs(depth + 5.0 + late * 5.0));
	echo += 1.0 - smoothstep(0.35, 0.95, abs(depth - width - 4.0 - late * 3.0));
	echo *= on_arc * step(0.47, noise_at(vec2(u * 0.9, 0.77))) * step(0.12, v) * step(v, 0.86) * (1.0 - late);
	glow += c_bright * echo * 0.85;

	float alpha = fill * (1.0 - smoothstep(0.82, 1.0, late));
	// 붓이 갈라진 내측 평행선. 백묵은 살짝 부서지고 혈월은 먹 틈을 남긴다.
	float fiber = abs(fract(depth * 0.225 + grain * 0.43 + v * 0.44) - 0.5);
	float teeth = smoothstep(0.30, 0.48, fiber) * smoothstep(0.19, 0.44, d);
	alpha *= 1.0 - teeth * (0.36 + chalk * 0.46);
	float lip = smoothstep(0.10, 0.85, d) * (1.0 - smoothstep(0.86, 1.12, d));
	vec3 pigment = mix(heat(t, px), c_ink, lip * (0.65 + 0.2 * grain));
	float second = brush_echo(depth, v, late, grain, -1.0) * on_arc;
	float spine = (1.0 - smoothstep(0.38, 1.25, abs(depth - 1.5))) * body * calm * on_arc;
	glow += mix(c_mid, c_hot, smoothstep(0.45, 0.76, fleck)) * second;
	glow += c_hot * spine * (0.36 + hit_weight * 0.59) * swing_weight;
	glow += c_mid * smoothstep(0.32, 0.64, grain) * brush_echo(depth - width, v, late, fleck, 1.0) * on_arc;
	COLOR = vec4(pigment * alpha + glow * (1.0 - chalk * 0.48), alpha * 0.96);
}

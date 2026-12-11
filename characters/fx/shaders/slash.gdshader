shader_type canvas_item;
// 초승달 검기. 칼끝이 지나간 자리를 따라 펼쳐졌다가 꼬리부터 붓결로 갈라지며 부서진다.
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform float angle_from = -2.2;
uniform float angle_to = 0.8;
uniform vec2 radii = vec2(54.0, 34.0);
uniform float thickness = 16.0;
// 칼끝이 끝까지 닿는 시점. 이 뒤로는 부서지기만 한다.
uniform float sweep_end = 0.25;

void fragment() {
	vec2 px = floor(UV * half_size * 2.0) + 0.5 - half_size;
	vec2 e = px / radii;
	float r = max(length(e), 0.001);
	float span = angle_to - angle_from;
	float u = mod((atan(e.y, e.x) - angle_from) * sign(span), TAU) / abs(span);

	// 칼이 치켜든 채 머물다 확 나가는 박자와 맞춘다 (PlayerVisual.SWING_POWER와 같은 값)
	float head = pow(clamp(progress / sweep_end, 0.0, 1.0), 1.8);
	float late = clamp((progress - sweep_end) / (1.0 - sweep_end), 0.0, 1.0);
	float tail = late * late * 0.80;
	float v = (u - tail) / max(head - tail, 0.001);
	float on_arc = step(0.0, v) * step(v, 1.0);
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
	COLOR = vec4(heat(t, px) * alpha + glow, alpha * 0.94);
}

shader_type canvas_item;
// 하늘에서 내리꽂히는 달빛 기둥. 위는 흐리고 바닥에서 가장 밝다.
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

void fragment() {
	vec2 px = floor(UV * half_size * 2.0) + 0.5 - half_size;
	float down = UV.y;
	float close = pow(1.0 - progress, 1.7);
	float foot = smoothstep(0.80, 1.0, down);
	float width = half_size.x * (0.30 + 0.45 * foot * foot) * close + 0.4;
	float dist = abs(px.x);
	float d = dist / width;
	float grain = noise_at(vec2(px.x * 0.045, down * 0.35 - progress * 0.5));
	float fill = (1.0 - smoothstep(0.55, 1.0, d + (grain - 0.5) * 0.9)) * smoothstep(0.0, 0.35, down);
	fill *= step(progress * 1.1 - 0.2, noise_at(vec2(px.x * 0.09, down * 0.9 + 0.4)));
	float t = 1.05 - d * 0.75 + (grain - 0.5) * 0.4 - progress * 0.45 - (1.0 - down) * 0.25;
	float glow = exp(-max(dist - width, 0.0) / 8.0) * smoothstep(0.0, 0.5, down) * close * (1.0 - smoothstep(half_size.x * 0.6, half_size.x, dist));
	COLOR = vec4(heat(t, px) * fill + c_mid * glow * 0.7, fill * smoothstep(0.25, 0.7, t));
}

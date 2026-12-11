shader_type canvas_item;
// 붓으로 한 번에 돌려 그린 동그라미가 퍼져 나간다. 처음 댄 자리는 먹이 고여 굵고,
// 끝으로 갈수록 말라 갈라지다 끊긴다. 굵기가 고른 원은 비눗방울처럼 보여서 쓰지 않는다.
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform float radius_from = 8.0;
uniform float radius_to = 60.0;
uniform float band = 12.0;
// 바닥에 눕거나 진행 방향으로 선 파동은 한쪽 축을 납작하게 한다
uniform vec2 flatten = vec2(1.0);
uniform float power = 3.0;
uniform float ink : hint_range(0.0, 1.0) = 1.0;
// 붓을 뗀 자리에 남는 틈 (한 바퀴에 대한 비율)
uniform float gap = 0.08;
// 1이면 굵기가 고른 물결이 된다. 바닥에 눕힌 파동은 붓 자국이 갈고리처럼 보여서 고르게 그린다.
uniform float even : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 px = floor(UV * half_size * 2.0) + 0.5 - half_size;
	vec2 q = px / flatten;
	float r = max(length(q), 0.001);
	float turn = fract(atan(q.y, q.x) / TAU + seed + progress * 0.12);
	float radius = mix(radius_from, radius_to, ease_out(progress, power));
	float fade = 1.0 - progress;

	float v = turn / mix(1.0 - gap - progress * 0.25, 1.0, even);
	float on = step(v, 1.0);
	v = min(v, 1.0);
	float press = mix(smoothstep(0.0, 0.04, v) * mix(1.0, 0.16, smoothstep(0.10, 1.0, v)), 0.55, even);

	// 눕힌 동그라미는 가까운 쪽과 먼 쪽의 획이 얇아 보인다. 그래도 한 점보다 얇아지지는 않게 한다.
	float slope = length(q / (r * flatten));
	float depth = radius - r;
	float width = max(band * press * (0.30 + 0.70 * fade), 1.1 * slope);
	float d = depth / width;
	float bristle = noise_at(vec2(turn, depth * 0.085 + 0.2));
	float dry = smoothstep(0.20, 1.0, v) * 0.42 * (1.0 - even) + progress * 0.62;
	float fill = on * step(0.0, d) * step(d + (bristle - 0.5) * 0.7, 1.0);
	fill *= step(dry, bristle + 0.45 * (1.0 - clamp(d, 0.0, 1.0)));

	// 바깥 날만 달아오르고 안쪽은 먹으로 남는다
	float t = 0.98 - d * 0.95 + (bristle - 0.5) * 0.5 - progress * 0.42;
	float glow = exp(-abs(depth / slope) / (1.5 + 3.0 * fade)) * press * on * fade * fade;
	float alpha = fill * smoothstep(0.0, 0.30, fade);
	float cover = mix(smoothstep(0.30, 0.80, t), 1.0, ink);
	COLOR = vec4(heat(t, px) * alpha * cover + c_mid * glow * 0.55 * edge_fade(px), alpha * cover * 0.96);
}

shader_type canvas_item;
// 먹과 피가 튄 자국. +x 쪽으로 길게 뻗고 갈래 끝에서 방울이 떨어져 나간다.
// 붉은빛 위에 검은 모양이 얹혀야 하얀 검기가 또렷이 선다. (GDD 10장: 혈월의 색은 검정 + 빨강)
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform float bias = 0.5;
// 0이면 먹, 1이면 핏빛
uniform float blood : hint_range(0.0, 1.0) = 0.3;

void fragment() {
	vec2 px = floor(UV * half_size * 2.0) + 0.5 - half_size;
	vec2 q = px / half_size;
	float r = max(length(q), 0.001);
	float turn = atan(q.y, q.x) / TAU;
	float lean = q.x / r;
	float grow = 0.66 + 0.34 * ease_out(progress, 3.5);

	// 굵은 갈래 몇 개에 가는 갈래를 얹는다. 잡음을 정수 배로 읽어야 한 바퀴 돌아 이어진다.
	float lobe = smoothstep(0.40, 0.74, noise_at(vec2(turn * 3.0, 0.15))) * 0.62;
	lobe += smoothstep(0.46, 0.72, noise_at(vec2(turn * 9.0, 0.65))) * 0.38;
	float reach = grow * mix(0.24, 1.0, lobe) * (1.0 + bias * lean) / (1.0 + bias);
	float body = reach - r + (noise_at(q * 0.55) - 0.5) * 0.20;
	float drop = step(0.66, noise_at(q * 1.25 + 0.37)) * step(r, min(reach * 1.75 + 0.10, 0.98)) * step(reach * 0.8, r);

	float fill = max(step(0.0, body), drop);
	fill *= step(progress * progress * 1.15 - 0.12, noise_at(q * 0.8 + 0.2));
	float wet = 1.0 - smoothstep(0.0, 0.16, body);
	float t = 0.03 + blood * (0.34 * wet + 0.22 * smoothstep(0.5, 0.7, noise_at(q * 0.9)));
	float alpha = fill * (1.0 - smoothstep(0.72, 1.0, progress)) * 0.96;
	COLOR = vec4(heat(t, px) * alpha, alpha);
}

shader_type canvas_item;
// 용의 몸통. 먹선을 두른 몸에 비늘이 겹치고, 등에는 갈기가 서고, 배에는 마디가 진다. 꼬리로 갈수록 붓이 말라 갈라진다.
// UV.x는 머리에서 잰 거리(px), UV.y는 몸 가운데에서 잰 거리(px)다.
// 꼭짓점 색은 그림 값이 아니라 모양 값이다: r 반지름(px/64), g 앞쪽인 정도, b 등이 향하는 쪽(0~1), a 진하기.
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform vec3 jade = vec3(0.30, 0.94, 0.66);
uniform float length_px = 160.0;
// 흩어진 정도. 꼬리부터 붓결을 따라 사라진다.
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
// 하얗게 달아오른 정도 (나타날 때와 포효할 때)
uniform float flare : hint_range(0.0, 1.0) = 0.0;

const float RADIUS_RANGE = 64.0;

void fragment() {
	float w = max(COLOR.r * RADIUS_RANGE, 0.4);
	float near = COLOR.g;
	float side = COLOR.b * 2.0 - 1.0;
	float s = UV.x;
	float y = UV.y * (side < 0.0 ? -1.0 : 1.0);
	float v = y / w;
	float k = clamp(s / length_px, 0.0, 1.0);
	vec2 at = FRAGCOORD.xy;

	// 비늘: 끝이 꼬리를 향하는 둥근 조각을 반 칸씩 어긋나게 겹친다
	float pitch = clamp(w * 0.80, 3.4, 15.0);
	float row_h = pitch * 0.52;
	float across = (1.0 - v) * w / row_h;
	float row = floor(across);
	vec2 cell = vec2(fract(s / pitch + 0.5 * mod(row, 2.0)), fract(across) - 0.5);
	float bow = cell.x - 0.62 + cell.y * cell.y * 1.5;
	float seam = 1.0 - smoothstep(0.0, 0.22, abs(bow));
	float shine = smoothstep(-0.55, -0.05, bow) * step(bow, 0.0);

	// 둥근 몸에 위에서 빛이 얹힌다
	float roll = sqrt(max(1.0 - v * v, 0.0));
	float t = 0.22 + roll * 0.26 + exp(-pow((v - 0.42) * 2.6, 2.0)) * 0.24;
	t += shine * 0.12 - seam * 0.22;
	float belly = smoothstep(-0.12, -0.34, v);
	float plate = step(0.70, fract(s / (pitch * 0.92)));
	t = mix(t, 0.74 - plate * 0.36 - (1.0 - roll) * 0.25, belly);
	t = t * mix(0.52, 1.0, near) + flare * 0.5;

	float inside = step(abs(v), 1.0);
	float line = step(w - 1.15, abs(y)) * inside;

	// 등의 갈기: 꼬리 쪽으로 누운 톱니
	float over = y - w;
	float tall = min(w * 0.95 + 1.5, 13.0) * abs(side) * (1.0 - k * 0.55);
	float tooth = fract(s / (pitch * 1.35) - over / (pitch * 2.6));
	float fin_edge = tall * pow(1.0 - tooth, 0.8);
	float fin = step(0.0, over) * step(over, fin_edge);
	float fin_line = fin * step(fin_edge - 1.0, over);

	float grain = noise_at(vec2(s * 0.011, UV.y * 0.052 + 0.3));
	// a가 1보다 작은 곳(연기에 잠긴 목의 밑동 등)은 옅어지는 대신 붓결로 끊어진다
	float dry = smoothstep(0.62, 1.0, k) * 0.58 + dissolve * 1.12 + (1.0 - COLOR.a) * 1.05;
	float left = step(dry - 0.06, grain);

	vec3 skin = mix(heat(t, at), jade * (0.42 + 0.72 * t), belly * 0.55);
	skin = mix(skin, c_ink, line * (1.0 - flare * 0.6));
	vec3 mane = mix(jade, c_hot, smoothstep(0.25, 0.9, over / max(tall, 0.1))) * mix(0.50, 0.95, near);
	mane = mix(mane, c_ink, fin_line * 0.85);
	float alpha = max(inside, fin) * left;
	vec3 col = mix(mane, skin, inside);
	float rim = exp(-max(abs(y) - w, 0.0) / 2.4) * (1.0 - inside) * (1.0 - fin) * left;
	COLOR = vec4(col * alpha + c_mid * rim * (0.22 + flare * 0.6) * near, alpha);
}

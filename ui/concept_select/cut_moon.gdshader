shader_type canvas_item;
// 칼에 베인 붉은 달. 벤 선을 따라 두 쪽이 어긋나고 그 틈으로 빛이 새어 나온다. (GDD 2장: 혈월은 베어 끊는 길)
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform float radius = 90.0;
// 벤 선의 기울기(라디안)
uniform float cut_angle = -0.6;
// 두 쪽이 선을 따라 어긋난 거리와 벌어진 거리(px)
uniform float slip = 10.0;
uniform float gap = 2.5;
uniform float clock = 0.0;

void fragment() {
	vec2 px = floor(UV * half_size * 2.0) + 0.5 - half_size;
	vec2 along = vec2(cos(cut_angle), sin(cut_angle));
	vec2 across = vec2(-along.y, along.x);
	float side = dot(px, across);
	float half_of = side < 0.0 ? -1.0 : 1.0;
	// 두 쪽을 서로 반대로 밀어 놓고, 선을 넘어간 부분은 없는 것으로 친다
	vec2 q = (px - along * half_of * slip * 0.5 - across * half_of * gap) / radius;
	float own = step(0.0, dot(q, across) * half_of);
	float r = length(q);
	float disc = step(r, 1.0) * own;

	float sea = noise_at(q * 0.17) * 0.65 + noise_at(q * 0.46 + 0.3) * 0.35;
	float ball = sqrt(max(1.0 - r * r, 0.0));
	float t = 0.54 + ball * 0.16 - smoothstep(0.42, 0.66, sea) * 0.30;
	// 가장자리와 벤 자리가 하얗게 탄다
	t += smoothstep(0.86, 1.0, r) * 0.40 * smoothstep(-0.9, 0.7, q.x - q.y);
	t += exp(-abs(side) / 2.2) * 0.75 + exp(-abs(side) / 9.0) * 0.16;

	// 달 밖까지 뻗은 벤 빛. 끝으로 갈수록 가늘다.
	float reach = abs(dot(px, along)) / (radius * 1.62);
	float flicker = 0.82 + 0.18 * sin(clock * 2.1);
	float blade = exp(-abs(side) / mix(2.1, 0.45, min(reach, 1.0))) * step(reach, 1.0) * flicker;
	// 벤 자리에서 떨어져 나온 부스러기
	float dust = step(0.80, noise_at(vec2(px.x * 0.021 + clock * 0.012, side * 0.047))) * exp(-abs(side) / 15.0) * step(reach, 0.92) * (1.0 - disc);

	float halo = exp(-max(r - 1.0, 0.0) * radius / 22.0) * (1.0 - disc);
	vec3 light = c_mid * halo * 0.62 + c_bright * blade * 0.75 + c_hot * pow(blade, 3.0) + c_bright * dust * 0.7;
	COLOR = vec4(heat(t, px) * disc + light * edge_fade(px), disc);
}

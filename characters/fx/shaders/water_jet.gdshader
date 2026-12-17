shader_type canvas_item;
// 세차게 뻗는 물줄기(청룡 Q). 붓으로 그린 물결처럼 둥근 물마루가 앞으로 넘어지며 이어지고, 물살마다 먹선이 들어간다.
// 쏘는 순간 끝까지 뻗어 있고, 시작한 쪽부터 붓결로 갈라지며 끊어진다.
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform float length_px = 160.0;
uniform float width_px = 40.0;
// 사라질 때까지 물살이 흘러가는 거리(px)
uniform float run_px = 250.0;
uniform float charge = 0.0;

// 둥근 마루와 뾰족한 골. lean만큼 바깥쪽이 앞으로 기운다.
float crest(float along, float out_px, float lean, float freq, float phase) {
	return pow(abs(sin((along - out_px * lean) * freq + phase)), 0.6);
}

void fragment() {
	vec2 px = vec2(UV.x * length_px, (UV.y - 0.5) * width_px);
	float half_w = width_px * 0.5;
	float along = px.x - progress * run_px;
	float y = px.y - sin(along * 0.040 + seed * 6.0) * half_w * 0.13 * smoothstep(0.0, 0.3, UV.x);
	float out_px = abs(y);
	float below = step(0.0, y);

	// 판정 순간에는 가는 직선, 수막은 손에서부터 한 박자 늦게 따라온다.
	float pressure = smoothstep(0.0, 0.16, progress - UV.x * 0.08);
	float radius = half_w * mix(0.30, 0.60, smoothstep(0.0, 0.28, UV.x)) * (1.0 - 0.35 * progress * progress) * mix(0.36, 1.0, pressure);
	// 앞 끝은 둥글게 오므려 잘린 자리가 보이지 않게 한다
	float front = clamp((1.0 - UV.x) * length_px / (radius * 1.3), 0.0, 1.0);
	radius *= sqrt(1.0 - (1.0 - front) * (1.0 - front));
	float big = crest(along, out_px, 1.1, 0.056, below * 1.9 + seed * 9.0);
	float small = crest(along * 1.25, out_px, 0.8, 0.135, below * 0.8 + seed * 4.0);
	float edge = max(radius * (0.50 + 0.60 * big + 0.12 * small), 0.5);
	float d = out_px / edge;

	// 붓털 한 올마다 끊어지는 때가 달라 끝이 가닥으로 갈라진다
	float bristle = noise_at(vec2(px.x * 0.0012, px.y * 0.085));
	float tail = smoothstep(0.24, 1.0, progress) * 1.5 - 0.02;
	float alive = step(tail - bristle * 0.5, UV.x);

	// 물살: 가장자리와 나란히 흐르는 결. 결과 결 사이에 먹선이 지나간다.
	float drift = noise_at(vec2((px.x - progress * run_px * 1.5) * 0.0055, y * 0.045));
	float vein = d * 2.7 + sin(along * 0.050 + below * 2.1) * 0.30 + (drift - 0.5) * 1.25;
	float ridge = abs(fract(vein) - 0.5) * 2.0;
	float t = 0.60 - d * 0.20 + (0.5 - ridge) * 0.50 + (drift - 0.5) * 0.25 - progress * 0.16;
	t = mix(t, 0.08, step(0.86, ridge) * step(0.22, d));

	// 한가운데의 밝은 물살은 곧지 않고 굽이친다
	float core_y = sin(along * 0.058 + 0.8) * radius * 0.26;
	float core = radius * 0.22 * (1.0 - 0.75 * progress) * (0.65 + 0.5 * drift);
	t = mix(t, 1.0, step(abs(y - core_y), core));
	// 물마루에 얹힌 거품
	float foam = step(0.74 + 0.16 * small, d) * smoothstep(0.30, 0.62, big);
	t = mix(t, 1.0, foam);

	float body = step(d, 1.0) * alive;
	float rim = step(out_px, edge + 1.9) * alive * (1.0 - body) * step(0.02, front);
	// 마루 앞으로 튀어 나간 물방울
	vec2 cell = vec2((along - out_px * 1.1) * 0.11, y * 0.15 + below * 3.0);
	vec2 id = floor(cell);
	vec2 spot = fract(cell) - vec2(0.3 + 0.4 * hash1(id.x * 1.7 + id.y * 5.3), 0.3 + 0.4 * hash1(id.x * 3.1 + id.y * 2.3));
	float spray = step(length(spot), 0.20 * hash1(id.x + id.y * 7.7)) * step(1.12, d) * step(d, 1.75) * alive * step(0.08, UV.x);

	float fade = 1.0 - smoothstep(0.86, 1.0, progress);
	float fill = max(max(body, rim), spray) * fade;
	vec3 col = mix(heat(t, px), c_ink, rim * (1.0 - spray));
	col = mix(col, c_hot, spray);
	float spine = (1.0 - smoothstep(0.65, 2.0 + 0.95 * charge, abs(px.y))) * (1.0 - smoothstep(0.10, 0.43, progress));
	float braid = (1.0 - smoothstep(0.40, 1.35, abs(abs(px.y) - 3.0 - 1.8 * sin(along * 0.11)))) * charge;
	col = mix(col, c_hot, max(spine, braid * body * 0.82));
	fill = max(fill, spine);
	float glow = exp(-max(out_px - radius, 0.0) / (half_w * 0.20)) * alive * (1.0 - progress) * (1.0 - smoothstep(0.72, 1.0, abs(px.y) / half_w));
	COLOR = vec4(col * fill + c_mid * glow * 0.42, fill * 0.97);
}

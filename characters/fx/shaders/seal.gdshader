shader_type canvas_item;
// 붉은 낙인. 팔괘를 두른 달의 인장이 남은 시간만큼 테두리를 태워 가며 조여 온다.
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform float radius = 30.0;
uniform float clock = 0.0;
// 심장 박동처럼 밝아지는 정도. 터질 때가 가까울수록 자주 1이 된다.
uniform float beat = 0.0;
uniform float charges = 0.0;

float line_at(float value, float at, float half_width) {
	return 1.0 - smoothstep(half_width, half_width + 0.8, abs(value - at));
}

// 괘 하나: 짧은 막대 세 줄. 비트가 켜진 줄은 가운데가 끊긴다.
float trigram(float across, float out_px, float sector) {
	float total = 0.0;
	for (int i = 0; i < 3; i++) {
		float bar = line_at(out_px, (float(i) - 1.0) * 2.6, 0.45) * (1.0 - step(3.6, abs(across)));
		float broken = mod(floor(sector / pow(2.0, float(i))), 2.0);
		total += bar * (1.0 - broken * (1.0 - step(1.0, abs(across))));
	}
	return total;
}

void fragment() {
	vec2 px = floor(UV * half_size * 2.0) + 0.5 - half_size;
	float r = length(px);
	float squeeze = 1.0 - 0.16 * smoothstep(0.75, 1.0, progress);
	float size = radius * squeeze;
	float turn = fract(atan(px.x, -px.y) / TAU + 1.0);

	// 남은 시간은 바깥 고리로 보여 준다. 다 타면 터진다.
	float left = step(turn, 1.0 - progress);
	float timer = line_at(r, size, 1.0);
	float spark = exp(-abs(turn - (1.0 - progress)) * 60.0) * exp(-abs(r - size) / 2.5);

	float spin = fract(turn + clock * 0.045);
	float sector = floor(spin * 8.0);
	float across = (fract(spin * 8.0) - 0.5) * TAU / 8.0 * r;
	float signs = trigram(across, r - size * 0.76, sector);
	float rings = line_at(r, size * 0.58, 0.35) + line_at(r, size * 0.92, 0.1) * 0.6;

	// 바깥 고리는 예약 시계, 안쪽 검흔은 남은 표식이다. 시간과 달리 검흔은 재충전될 수 있다.
	float charged = step(0.5, charges);
	float cell = turn * 7.0;
	float stroke = step(floor(cell) + 0.5, charges) * line_at(r, size * 0.57, 1.6);
	stroke *= 1.0 - smoothstep(0.27, 0.38, abs(fract(cell) - 0.5));
	signs *= mix(0.19, 1.0, charged);
	rings *= mix(0.27, 0.75, charged);
	vec2 q = px / (size * 0.40);
	float moon = step(sqrt(max(1.0 - q.y * q.y, 0.0)) * (1.0 - 2.0 * mix(0.22, 1.0, charges / 7.0)), q.x) * step(length(q), 1.0) * charged;
	float sea = noise_at(q * 0.2);

	float glow = exp(-abs(r - size) / 5.0) * mix(0.25, 0.6, left) + exp(-r / (size * 0.42)) * (0.45 + beat * 0.8);
	float t_line = 0.55 + beat * 0.35;
	float alpha = clamp(signs * 0.95 + rings * 0.75 + timer * mix(0.35, 1.0, left) + moon, 0.0, 1.0);
	float t = max(signs * t_line, rings * 0.5);
	glow *= mix(0.14, 1.0, charged);
	alpha = max(alpha, stroke);
	t = max(t, stroke);
	t = max(t, timer * mix(0.30, 0.88, left));
	t = max(t, moon * (0.60 + beat * 0.4 - smoothstep(0.45, 0.6, sea) * 0.12));
	vec3 col = heat(t, px) * alpha + c_mid * glow * 0.8 * edge_fade(px) + c_hot * spark;
	// 인장 안쪽은 먹으로 어둡게 깔아 문양이 또렷이 보이게 한다
	float base = (1.0 - smoothstep(size * 0.9, size, r)) * 0.50;
	COLOR = vec4(col, max(alpha, base));
}

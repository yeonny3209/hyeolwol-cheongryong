shader_type canvas_item;
// 경로를 따라 그은 검기. 붓으로 단번에 그은 획이다. 시작은 마른 붓처럼 여러 가닥으로 갈라지고,
// 끝으로 갈수록 먹이 차올라 굵어지다가 날카롭게 빠진다.
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform float length_px = 200.0;
uniform float width_px = 30.0;
// 끝이 뾰족해지는 구간과 시작 쪽 굵기 (전체 길이/폭에 대한 비율)
uniform float tip = 0.30;
uniform float root = 0.10;
// 먹으로 칠하는 정도. 0이면 빛만 남아 달빛처럼 보인다.
uniform float ink : hint_range(0.0, 1.0) = 1.0;
uniform float core = 1.0;

void fragment() {
	vec2 px = vec2(UV.x * length_px, (UV.y - 0.5) * width_px);
	float along = UV.x;
	// 획이 살짝 휘청여 자로 그은 선처럼 보이지 않게 한다
	float waver = (noise_at(vec2(px.x * 0.0016, 0.35)) - 0.5) * 0.30 * (1.0 - along);
	float offset = (UV.y - 0.5) * 2.0 * 1.5 + waver;
	float across = abs(offset);

	float tail = progress * progress * 1.02;
	float v = clamp((along - tail) / max(1.0 - tail, 0.001), 0.0, 1.0);
	float alive = step(tail, along);
	float swell = mix(root, 1.0, pow(smoothstep(0.0, 1.0 - tip * 0.6, v), 1.25));
	float body = swell * pow(clamp((1.0 - along) / tip, 0.0, 1.0), 0.75);
	float width = max(body * (1.0 - progress * 0.82), 0.02);
	float d = across / width;

	// 가닥: 길이 방향으로 길게 이어지고 폭 방향으로 촘촘하다. 시작 쪽일수록 성기다.
	float strand = noise_at(vec2(px.x * 0.0022, px.y * 0.075));
	float fine = noise_at(vec2(px.x * 0.0060 + 0.4, px.y * 0.190));
	float bristle = strand * 0.6 + fine * 0.4;
	float dry = mix(0.60, 0.16, smoothstep(0.05, 0.75, v)) + progress * 0.55;
	float stroke = step(d + (bristle - 0.5) * 0.7, 1.0) * step(dry, bristle + 0.30 * (1.0 - min(d, 1.0))) * alive;

	// 가운데의 하얀 날 한 줄과, 먹 속에 비치는 붉은 결
	float blade = 1.0 - step(max(0.085 * swell * (1.0 - progress * 0.6), 0.5 / width_px), across);
	blade *= alive * step(progress * 0.9 - 0.1, fine) * core;
	float t = 0.62 - d * 0.60 + (bristle - 0.5) * 1.15 - progress * 0.25;
	t = mix(t, 1.05 - progress * 0.35, blade);

	float glow = exp(-across / max(body, 0.04) * 2.2) * body * alive * (1.0 - progress) * (1.0 - progress) * (1.0 - smoothstep(1.0, 1.45, across));
	float fill = max(stroke, blade) * (1.0 - smoothstep(0.78, 1.0, progress));
	// 먹을 뺀 궤적은 어두운 부분이 배경을 가리지 않고 사라진다
	float cover = mix(smoothstep(0.30, 0.75, t), 0.94, ink);
	COLOR = vec4(heat(t, px) * fill * cover + c_mid * glow * 0.55, fill * cover);
}

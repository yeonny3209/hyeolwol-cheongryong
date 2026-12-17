shader_type canvas_item;
// 쏟아지는 물기둥. 붓으로 내리그은 물살 여러 가닥이 나란히 흐르고 가닥 사이마다 먹선이 남는다.
// 위에서 떨어져(head) 흐르다가 위쪽부터 끊긴다(tail). 뒤집어 놓으면 솟구치는 물기둥이 된다.
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform float clock = 0.0;
// 물이 닿은 곳과 끊긴 곳 (조각의 높이에 대한 비율)
uniform float head = 1.0;
uniform float tail = 0.0;
// 기둥의 반 너비(px)
uniform float reach = 34.0;
// 1이면 성긴 가닥만 남는다. 적을 가리지 않고 앞쪽에 겹칠 때 쓴다.
uniform float sparse : hint_range(0.0, 1.0) = 0.0;
// 1이면 clock, head, tail 대신 progress 하나로 뻗었다가 끊긴다 (한 번 솟고 사라지는 물기둥)
uniform float self_timed : hint_range(0.0, 1.0) = 0.0;
// 물이 떨어지는 빠르기(px/초)
uniform float fall_speed = 520.0;
uniform float impact = 0.0;

// 둥근 마루와 뾰족한 골
float crest(float v) {
	return pow(abs(sin(v)), 0.6);
}

void fragment() {
	vec2 px = floor(UV * half_size * 2.0) + 0.5 - half_size;
	float down = UV.y;
	float y = down * half_size.y * 2.0;
	float now = mix(clock, progress * 0.8, self_timed);
	float run = y - now * fall_speed;
	float sway = (noise_at(vec2(down * 0.45, now * 0.35)) - 0.5) * 9.0;
	float x = px.x - sway * (1.0 - down);
	float side = step(0.0, x);

	// 떨어지는 앞머리는 혀처럼 갈라지고, 솟는 물기둥은 끝이 뾰족하게 오므라든다
	float reached = mix(head * 1.12 - 0.06, (0.30 + 0.70 * ease_out(progress * 4.0, 2.0)) * 0.86, self_timed);
	float ended = mix(tail, smoothstep(0.42, 1.0, progress), self_timed);
	float lead = reached + (noise_at(vec2(x * 0.034, 0.6)) - 0.5) * 0.20;
	float cut = ended * 1.30 - 0.16 + (noise_at(vec2(x * 0.075, 0.1)) - 0.5) * 0.36;
	float alive = step(down, lead) * step(cut, down);
	float tip = clamp((lead - down) * half_size.y * 2.0 / (reach * 2.2), 0.0, 1.0);

	float big = crest((run - abs(x) * 0.9) * 0.044 + side * 1.9 + seed * 9.0);
	float small = crest(run * 0.125 + side * 0.8);
	float width = reach * (0.72 + 0.18 * down * down) + reach * 0.20 * big + 1.6 * small;
	width *= mix(1.0, 0.35 + 0.65 * sqrt(tip), self_timed);
	float d = abs(x) / max(width, 1.0);

	// 가닥: 흐르며 서로 밀고 당긴다
	float lane = x / reach * 2.3 + (noise_at(vec2(0.31, run * 0.0016)) - 0.5) * 1.5 + sin(run * 0.021) * 0.16 + seed * 5.0;
	float id = floor(lane);
	float ridge = abs(fract(lane) - 0.5) * 2.0;
	float streak = noise_at(vec2(x * 0.050, (y - now * fall_speed * 1.25) * 0.0042));
	float t = 0.46 - ridge * 0.15 + (streak - 0.5) * 1.35 + (hash1(id) - 0.5) * 0.16;
	t = mix(t, 0.10, step(0.86, ridge) * step(streak, 0.60) * step(d, 0.86));
	t = mix(t, 1.0, step(0.87, d) * smoothstep(0.30, 0.60, big));
	t = mix(t, 1.0, smoothstep(0.045, 0.0, lead - down) * step(reached, 1.0));
	t += smoothstep(0.86, 1.0, down) * 0.26 * (1.0 - self_timed);

	float body = step(d, 1.0) * alive;
	float rim = step(abs(x), width + 2.0) * alive * (1.0 - body);
	// 앞에 겹치는 성긴 가닥은 밝은 물살만 골라 남긴다
	float curl = 1.0 - smoothstep(0.0, 11.0, abs((1.0 - down) * half_size.y * 2.0 - 34.0 * (1.0 - impact) - abs(x) * 0.4));
	float foam = curl * impact * step(0.33, streak) * step(d, 0.91);
	float strand = step(0.66, streak) * step(d, 0.90) * (1.0 - 0.6 * impact);
	body *= mix(1.0, strand, sparse);
	rim *= 1.0 - sparse;
	t = mix(t, max(t, 0.82), sparse);
	t = mix(t, 1.0, foam);

	float glow = exp(-max(abs(x) - width, 0.0) / 8.0) * alive * (1.0 - sparse) * (1.0 - smoothstep(0.72, 1.0, abs(px.x) / half_size.x));
	float alpha = max(body * mix(0.91, 0.54, sparse), rim * 0.85);
	COLOR = vec4(mix(heat(t, px), c_ink, rim) * alpha + c_mid * glow * 0.32, alpha);
}

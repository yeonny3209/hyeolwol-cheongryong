shader_type canvas_item;
// 먹으로 그린 밤바다. 뾰족하게 솟는 물마루가 겹겹이 밀려오고, 주인공이 선 자리만 잔잔해져 동심원이 번진다. (GDD 2장: 청룡은 다스려 가라앉히는 길)
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform float clock = 0.0;
// 조각의 위 끝에서 주인공의 발까지(px)
uniform float foot = 60.0;
// 달빛이 물에 비치는 자리 (원점에서 잰 가로 거리)
uniform float moon_x = 0.0;
// 그릴 물결의 범위. 주인공의 뒤에 깔 것과 앞에 깔 것을 나눈다.
uniform int first = 0;
uniform int last = 4;

float crest(float x, float layer) {
	float calm = smoothstep(20.0, 165.0, abs(x));
	float tall = mix(1.0, 9.0 + layer * 6.5, calm);
	float speed = (mod(layer, 2.0) * 2.0 - 1.0) * (0.45 + layer * 0.10);
	float k = x / (44.0 + layer * 15.0) + clock * speed + layer * 2.1;
	// |sin|을 뒤집으면 골은 둥글고 마루는 뾰족한 파도가 된다
	float wave = 1.0 - abs(sin(k + 0.35 * sin(k * 1.7)));
	wave = pow(wave, 1.6) + 0.22 * sin(k * 3.1 + clock);
	return foot - 11.0 + layer * 8.5 + max(layer - 1.0, 0.0) * 4.5 - wave * tall;
}

void fragment() {
	vec2 px = floor(UV * half_size * 2.0) + 0.5;
	px.x -= half_size.x;
	vec4 col = vec4(0.0);
	for (int i = first; i <= last; i++) {
		float layer = float(i);
		float top = crest(px.x, layer);
		float deep = px.y - top;
		if (deep < 0.0) {
			continue;
		}
		float slope = crest(px.x + 2.0, layer) - top;
		// 물마루를 따라 겹친 붓줄
		float grain = noise_at(vec2(px.x * 0.012 + layer * 0.3 + clock * 0.02, deep * 0.020));
		float strokes = smoothstep(0.62, 0.95, fract(deep / (7.0 + layer * 1.4) + grain * 1.3)) * exp(-deep / (20.0 + layer * 7.0));
		float t = 0.16 + layer * 0.012 + strokes * 0.30 + exp(-deep / 5.0) * 0.20;
		t += clamp(-slope, 0.0, 1.5) * 0.10 * exp(-deep / 12.0);
		// 부서지는 흰 거품
		float foam = noise_at(vec2(px.x * 0.030 - clock * 0.05, layer * 0.27 + deep * 0.035));
		t = mix(t, 0.98, step(deep, 0.6 + 3.4 * smoothstep(0.48, 0.74, foam)));
		t = mix(t, 0.80, step(0.70, foam) * step(deep, 8.0) * 0.8);
		// 물에 길게 늘어진 달빛
		float shine = exp(-abs(px.x - moon_x + sin(px.y * 0.9 + clock * 3.0) * 4.0) / 26.0);
		t += shine * 0.34 * step(0.50, noise_at(vec2(px.x * 0.010, px.y * 0.085 - clock * 0.05)));
		col = vec4(heat(t, px) * mix(0.82, 1.0, layer / 4.0), 1.0);
	}
	// 발끝에서 번지는 동심원
	vec2 far = vec2(px.x, (px.y - foot) * 3.6);
	float dist = length(far);
	float ring = smoothstep(0.80, 1.0, sin(dist * 0.21 - clock * 2.6)) * exp(-dist / 74.0) * step(-3.0, px.y - foot);
	col.rgb += (c_bright * 0.85 + c_hot * 0.15) * floor(ring * 5.0 + bayer4(px)) / 5.0 * col.a;
	COLOR = col;
}

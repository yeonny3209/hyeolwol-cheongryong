shader_type canvas_item;
// 날아가는 물결(청룡 F). +x로 휘어 나가는 초승달 파도다. 앞날은 물거품이 말리고 뒤로는 물줄기가 끌려온다.
// progress는 부서지는 정도다. 날아가는 동안에는 0이고 움직임은 clock으로 만든다.
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform float clock = 0.0;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
// 용 상태의 꿰뚫는 물결. 더 길고 날카롭다.
uniform float fury : hint_range(0.0, 1.0) = 0.0;
// 조각의 중심에서 물결 맨 앞까지의 거리(px)와 높이의 절반
uniform float front = 27.0;
uniform float tall = 33.0;
uniform float compression = 0.0;
uniform float contact_y = 0.0;

void fragment() {
	vec2 px = floor(UV * half_size * 2.0) + 0.5 - half_size;
	float high = tall * mix(0.35, 1.0, strength) * (1.0 + 0.25 * progress);
	float q = px.y / high;
	float inside = step(abs(q), 1.0);
	float bow = max(1.0 - q * q, 0.0);
	// 위쪽이 앞으로 말리는 파도의 앞날
	float dent = (1.0 - smoothstep(0.0, 19.0, abs(px.y - contact_y))) * compression;
	float edge = front - (24.0 + fury * 5.0) * q * q - 5.0 * q * bow - progress * 7.0 - 9.0 * dent;
	float depth = edge - px.x;
	float width = (15.0 + fury * 4.0) * pow(bow, 0.75) * strength * (1.0 - progress * 0.6) + 0.6;
	float d = max(depth, 0.0) / width;
	float grain = noise_at(vec2(px.y * 0.021 + clock * 0.35, depth * 0.034 - clock * 1.1));

	float cell = (px.y + clock * 46.0) / 6.0;
	float f = fract(cell) * 2.0 - 1.0;
	float crest = mix(0.4, 1.0, hash1(floor(cell) + seed * 40.0)) * (4.2 + progress * 8.0) * bow * sqrt(max(1.0 - f * f, 0.0));
	float foam = step(-crest, depth) * step(depth, (2.6 + dent * 3.0) * bow) * step(px.x, front);
	float water = step(0.0, depth) * step(d + (grain - 0.5) * 0.7, 1.0);

	// 뒤로 끌려오는 물줄기
	float back = depth - width;
	float strand = noise_at(vec2(px.y * 0.062, depth * 0.007 + clock * 1.5));
	float reach = mix(34.0, 58.0, fury) * pow(bow, 0.6);
	float trail = step(0.0, back) * step(0.46 + 0.22 * back / max(reach, 1.0), strand) * step(back, reach);

	float flow = abs(fract(depth / 4.0 + grain * 1.8 + clock * 3.0) - 0.5) * 2.0;
	float t = 0.88 - d * 0.50 + (grain - 0.5) * 0.4;
	t -= (1.0 - smoothstep(0.10, 0.34, flow)) * 0.32 * step(0.2, d);
	t = mix(t, 0.52 - 0.30 * back / max(reach, 1.0) + (strand - 0.5) * 0.4, step(width, depth) * (1.0 - water));
	t = mix(t, 1.0, foam);
	t = mix(t, 0.88, dent * (1.0 - smoothstep(3.0, 11.0, depth)));

	float fill = max(max(foam, water), trail) * inside;
	fill *= step(progress * 1.2 - 0.1, noise_at(px * 0.028 + 0.3));
	float alpha = fill * (1.0 - smoothstep(0.7, 1.0, progress));
	float glow = exp(-max(-depth - crest, 0.0) / 6.0) * step(depth, -crest) * bow * inside * 0.8;
	glow += exp(-abs(depth - width * 0.5) / 26.0) * bow * inside * 0.22;
	COLOR = vec4(heat(t, px) * alpha + c_mid * glow * strength * (1.0 - progress) * edge_fade(px), alpha * 0.94);
}

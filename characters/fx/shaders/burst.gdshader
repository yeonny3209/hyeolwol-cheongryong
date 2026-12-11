shader_type canvas_item;
// 타격의 불꽃 별. 첫 프레임에 가장 크게 터져 있고 가운데부터 비어 간다.
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform float spikes = 13.0;
// 가시가 한쪽으로 쏠리는 정도 (1이면 앞쪽이 두 배로 길다)
uniform float bias = 0.0;
uniform float inner = 0.30;

float star(vec2 q, float grow) {
	float turn = atan(q.y, q.x) / TAU + 0.5;
	float cell = floor(turn * spikes);
	float f = abs(fract(turn * spikes) - 0.5);
	float lean = cos((cell + 0.5) / spikes * TAU - PI);
	float reach = mix(inner, 1.0, pow(hash1(cell + seed * 37.0), 1.4)) * (1.0 + bias * lean) / (1.0 + bias);
	return (1.0 - length(q) / max(reach * grow, 0.001)) * 0.5 - f;
}

void fragment() {
	vec2 px = floor(UV * half_size * 2.0) + 0.5 - half_size;
	vec2 q = px / half_size;
	float r = length(q);
	float grow = 0.86 + 0.14 * ease_out(progress, 3.0);
	float body = star(q, grow);
	float edge = star(q * 0.90, grow);
	float hollow = ease_out(progress, 2.2) * 0.98;
	float ragged = hollow + (noise_at(q * 0.35) - 0.5) * 0.5 * progress;
	float open = step(ragged, r + 0.02);
	float fill = step(0.0, body) * open;
	float rim = step(0.0, edge) * open;
	float t = 1.25 - r * 0.75 - progress * 0.62 + body * 0.5;
	vec3 col = mix(c_ink, heat(t, px), fill);
	float alpha = rim * (1.0 - smoothstep(0.65, 1.0, progress));
	float glow = exp(-r * 3.2) * (1.0 - progress) * (1.0 - progress);
	COLOR = vec4(col * alpha + mix(c_mid, c_bright, 0.4) * glow * 0.85 * edge_fade(px), alpha * 0.95);
}

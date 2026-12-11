shader_type canvas_item;
// 각성한 몸에서 치솟는 붉은 기운. 먹빛 불꽃 안쪽에 핏빛이 비친다. (GDD 10장: 각성 시 붉은 오라)
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform float clock = 0.0;
uniform float strength = 1.0;

void fragment() {
	vec2 px = floor(UV * half_size * 2.0) + 0.5 - half_size;
	// 위로 갈수록 좁아지고 흔들리는 불꽃 모양
	float up = clamp(1.0 - UV.y, 0.0, 1.0);
	float sway = (noise_at(vec2(0.3, up * 0.35 + clock * 0.42)) - 0.5) * 26.0 * up;
	float n = noise_at(vec2(px.x * 0.0135, px.y * 0.0095 + clock * 0.62)) * 0.62;
	n += noise_at(vec2(px.x * 0.034 + 0.5, px.y * 0.021 + clock * 1.15)) * 0.38;
	float width = half_size.x * (0.66 - 0.48 * up) ;
	float side = abs(px.x - sway) / max(width, 1.0);
	float shape = 1.0 - side * side - up * 0.72 + smoothstep(0.0, 0.10, up) * 0.12;
	float flame = (shape + (n - 0.5) * 1.75) * smoothstep(0.0, 0.05, up) * strength;
	float t = (flame - 0.16) * 0.95;
	float fill = step(0.10, flame);
	float core = smoothstep(0.1, 0.75, flame);
	COLOR = vec4(heat(min(t, 0.66), px) * fill * 0.92 + c_mid * core * 0.12, fill * mix(0.62, 0.35, core));
}

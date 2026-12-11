shader_type canvas_item;
// 억새밭. 세 겹의 먹빛 억새가 바람에 눕고, 사이로 붉은 안개가 흐른다. 원점(주인공이 선 자리)은 둔덕으로 솟는다.
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform float clock = 0.0;
// 조각의 위 끝에서 주인공의 발까지(px)
uniform float foot = 60.0;
uniform vec3 rim = vec3(1.0, 0.20, 0.16);

float ground(float x, float layer) {
	float bump = exp(-x * x / 5200.0) * 15.0;
	float rough = noise_at(vec2(x * 0.0021, layer * 0.31)) * 22.0 - 11.0;
	return foot + 13.0 + layer * 17.0 - bump * (1.0 - layer * 0.34) + rough * (0.35 + layer * 0.4);
}

// 한 겹의 억새. x는 덮은 정도, y는 바람을 맞아 빛나는 정도.
vec2 reeds(vec2 px, float layer) {
	float width = 5.0 + layer * 2.0;
	vec2 found = vec2(0.0);
	float gust = noise_at(vec2(px.x * 0.0030 - clock * 0.085, layer * 0.2)) - 0.42;
	for (int i = -5; i <= 5; i++) {
		float cell = floor(px.x / width) + float(i);
		float dice = hash1(cell + layer * 57.0);
		float root = (cell + 0.2 + 0.6 * hash1(cell * 1.7 + layer)) * width;
		float tall = (17.0 + dice * 23.0) * (0.85 + layer * 0.25);
		float up = (ground(root, layer) + 3.0 - px.y) / tall;
		if (up < 0.0 || up > 1.0) {
			continue;
		}
		float lean = (-0.45 - gust * 2.2 + (dice - 0.5) * 0.7) * tall * 0.62;
		float bend = root + lean * up * up;
		// 끝에 이삭이 달린 것은 위가 부푼다
		float ear = step(0.55, dice) * smoothstep(0.58, 0.80, up) * (1.0 - smoothstep(0.88, 1.0, up)) * 1.7;
		float thick = mix(1.25, 0.35, up) + ear;
		if (abs(px.x - bend) < thick) {
			found.x = 1.0;
			found.y = max(found.y, smoothstep(0.35, 1.0, up) * (0.35 + gust * 1.3));
		}
	}
	return found;
}

void fragment() {
	vec2 size = half_size * 2.0;
	vec2 px = floor(UV * size) + 0.5;
	px.x -= half_size.x;
	vec4 col = vec4(0.0);
	for (int i = 0; i < 3; i++) {
		float layer = float(i);
		// 겹 사이에 깔리는 안개
		float fog = noise_at(vec2(px.x * 0.0032 - clock * (0.010 + layer * 0.006), px.y * 0.010 + layer * 0.4));
		fog = smoothstep(0.36, 0.78, fog) * smoothstep(-34.0, 22.0, px.y - ground(px.x, layer) + 18.0) * 0.40;
		col = mix(col, vec4(c_mid * 0.62, 0.75), floor(fog * 7.0 + bayer4(px)) / 7.0);

		vec2 grass = reeds(px, layer);
		float top = ground(px.x, layer);
		float soil = step(top, px.y);
		vec3 ink = mix(c_deep * 0.42, c_ink * 0.65, (layer + 1.0) / 3.0);
		if (soil > 0.0 || grass.x > 0.0) {
			vec3 tint = mix(ink, rim, clamp(grass.y, 0.0, 1.0) * (0.62 - layer * 0.10));
			tint += rim * soil * (1.0 - step(top + 1.0, px.y)) * 0.32 * exp(-abs(px.x) / 90.0);
			col = vec4(tint, 1.0);
		}
	}
	COLOR = col;
}

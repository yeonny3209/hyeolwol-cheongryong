shader_type canvas_item;
// 두 컨셉을 가르는 선. 먹을 두껍게 그은 획 한가운데로 빛이 흐르고, 양쪽으로 각자의 기운이 번진다.
render_mode unshaded, blend_premul_alpha;

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec2 area = vec2(420.0, 72.0);
uniform float clock = 0.0;
uniform float power = 1.0;
uniform vec3 left_tint = vec3(1.0, 0.16, 0.14);
uniform vec3 right_tint = vec3(0.20, 0.78, 1.0);

float ribbon(float s, float row, float speed) {
	return texture(noise_tex, vec2(s * 0.0062 - clock * speed, row)).r - 0.5;
}

void fragment() {
	vec2 px = floor(UV * area) + 0.5;
	float s = px.x;
	float y = px.y - area.y * 0.5;
	float bend = ribbon(s, 0.17, 0.060) * 9.0 + ribbon(s * 3.1, 0.61, 0.11) * 4.0;
	float d = y - bend;
	float rough = texture(noise_tex, vec2(s * 0.016, y * 0.09 + 0.3)).r;
	float ink = step(abs(y - bend * 0.4), 4.2 + rough * 5.4);
	float core = exp(-abs(d) / (0.9 + 0.5 * power));
	// 조각은 위에서 아래로 눕혀 놓으므로 y가 큰 쪽이 화면의 왼쪽이다
	float below = exp(-max(d, 0.0) / (9.0 + 5.0 * power)) * smoothstep(-1.5, 1.0, d);
	float above = exp(-max(-d, 0.0) / (9.0 + 5.0 * power)) * smoothstep(-1.5, 1.0, -d);
	float wisp = 0.55 + 0.75 * texture(noise_tex, vec2(s * 0.011 - clock * 0.16, y * 0.030)).r;
	vec3 light = (left_tint * below + right_tint * above) * wisp * 0.62 * power;
	light += vec3(1.0, 0.97, 0.95) * core * (0.75 + 0.35 * power);
	float tip = smoothstep(0.0, 26.0, s) * smoothstep(0.0, 26.0, area.x - s);
	float fade = 1.0 - smoothstep(area.y * 0.30, area.y * 0.5, abs(y));
	COLOR = vec4(light * tip * fade, ink * 0.96);
}

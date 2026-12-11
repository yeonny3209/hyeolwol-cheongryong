shader_type canvas_item;
// 화면을 덮는 먹. 한 점에서 붓끝이 번지듯 퍼지고 가장자리가 컨셉의 색으로 빛난다.
render_mode unshaded, blend_premul_alpha;

uniform sampler2D noise_tex : repeat_enable, filter_linear;
// 0이면 비어 있고 1이면 화면을 다 덮는다
uniform float cover = 0.0;
uniform vec2 center = vec2(320.0, 180.0);
uniform vec3 ink = vec3(0.03, 0.0, 0.012);
uniform vec3 rim = vec3(1.0, 0.16, 0.14);
const vec2 RES = vec2(640.0, 360.0);

void fragment() {
	vec2 px = floor(UV * RES);
	vec2 away = px - center;
	float wild = texture(noise_tex, px * 0.0016).r * 0.74 + texture(noise_tex, px * 0.0047 + 0.31).r * 0.26 - 0.5;
	float spread = texture(noise_tex, vec2(atan(away.y, away.x) * 0.31, 0.43)).r - 0.5;
	float reach = length(away * vec2(1.0, 1.25)) / 560.0;
	float k = cover * 1.75 - reach - wild * 0.55 - spread * 0.35 - 0.36;
	float body = step(0.0, k);
	float glow = exp(-abs(k) / 0.022) * step(0.001, cover) * step(cover, 0.999);
	COLOR = vec4(ink * body + rim * glow * 0.95, body);
}

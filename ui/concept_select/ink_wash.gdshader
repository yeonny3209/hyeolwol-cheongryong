shader_type canvas_item;
// 글을 얹을 자리에 깔리는 먹. 마른 붓으로 오른쪽에서 왼쪽으로 쓸어 넣은 것처럼 왼쪽 끝이 붓결로 갈라진다.
render_mode unshaded;

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec2 area = vec2(380.0, 360.0);
// 쓸어 넣은 정도 (0~1)
uniform float open = 0.0;
uniform vec3 ink = vec3(0.02, 0.0, 0.01);
uniform vec3 rim = vec3(0.9, 0.1, 0.1);

void fragment() {
	vec2 px = floor(UV * area * 2.0) / 2.0;
	float hair = texture(noise_tex, vec2(px.x * 0.0011, px.y * 0.043)).r - 0.5;
	float wide = texture(noise_tex, vec2(0.37, px.y * 0.0058 + 0.2)).r - 0.5;
	float edge = mix(area.x + 60.0, 46.0, open) + wide * 74.0 + hair * 62.0;
	float body = smoothstep(edge - 16.0, edge + 74.0, px.x + hair * 22.0);
	float wet = smoothstep(edge - 10.0, edge + 6.0, px.x) * (1.0 - smoothstep(edge + 6.0, edge + 46.0, px.x));
	COLOR = vec4(mix(ink, rim, wet * 0.16), clamp(body * 0.93 + wet * 0.16, 0.0, 1.0));
}

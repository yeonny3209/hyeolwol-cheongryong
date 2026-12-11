shader_type canvas_item;
// 용의 머리와 다리. 도형의 색을 그대로 쓰되 붓이 스친 결을 얹고, 흩어질 때는 몸통과 같은 붓결로 사라진다.
render_mode unshaded, blend_premul_alpha;

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float seed = 0.0;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float flare : hint_range(0.0, 1.0) = 0.0;
uniform vec3 c_hot = vec3(0.92, 1.0, 0.99);

varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float grain = texture(noise_tex, local * vec2(0.012, 0.040) + seed).r;
	float left = step(dissolve * 1.12 - 0.06, grain) * COLOR.a;
	float light = dot(COLOR.rgb, vec3(0.25, 0.45, 0.30));
	vec3 col = COLOR.rgb * (0.86 + 0.28 * smoothstep(0.35, 0.65, grain));
	col = mix(col, c_hot, flare * smoothstep(0.02, 0.35, light) * 0.75);
	COLOR = vec4(col * left, left);
}

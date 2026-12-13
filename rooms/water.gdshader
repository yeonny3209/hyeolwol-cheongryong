shader_type canvas_item;
// 깊은 물. 물결치는 수면, 수면 바로 아래에 비치는 위쪽 풍경(반사), 일렁이는 물속(굴절), 바닥에 어른거리는 빛 무늬.
// 그림은 WaterZone이 수면 위로 WAVE_ROOM만큼 더 넓힌 사각형에 그린다. UV로 물 안의 자리를 잰다.
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
// 그리는 사각형의 크기(px)와, 그 안에서 실제 수면이 시작하는 높이(px)
uniform vec2 size = vec2(100.0, 50.0);
uniform float surface_at = 4.0;
uniform float clock = 0.0;
uniform vec4 shallow_col : source_color = vec4(0.10, 0.32, 0.48, 0.55);
uniform vec4 deep_col : source_color = vec4(0.03, 0.10, 0.20, 0.78);
uniform vec4 surface_col : source_color = vec4(0.62, 0.88, 1.0, 0.85);
uniform vec4 glint_col : source_color = vec4(0.85, 0.97, 1.0, 0.6);

const float REFLECT_DEPTH = 26.0;
const float STEPS = 6.0;

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x / 2.0 + a.y * a.y * 0.75);
}

void fragment() {
	vec2 local = floor(UV * size);
	float wave = sin(local.x * 0.11 + clock * 2.4) * 1.5 + sin(local.x * 0.29 - clock * 1.3) * 0.6;
	float top = surface_at + floor(wave);
	if (local.y < top) {
		discard;
	}
	float depth = local.y - top;
	float k = clamp(depth / max(size.y - surface_at, 1.0), 0.0, 1.0);
	k = floor(k * STEPS + bayer2(local)) / STEPS;
	vec4 body = mix(shallow_col, deep_col, k);

	// 물속은 조금씩 일렁여 보인다. 도트가 번지지 않게 한 화소 단위로만 민다.
	float wobble = floor((texture(noise_tex, vec2(local.x / 40.0 + clock * 0.05, local.y / 30.0)).r - 0.5) * 4.0);
	vec2 bent = SCREEN_UV + vec2(wobble, 0.0) * SCREEN_PIXEL_SIZE;
	vec3 under = texture(screen_tex, bent).rgb;
	vec3 col = mix(under, body.rgb, body.a);

	// 수면 바로 아래에는 위쪽 풍경이 거꾸로 비친다
	float mirror = 1.0 - smoothstep(0.0, REFLECT_DEPTH, depth);
	if (mirror > 0.0) {
		vec2 above = SCREEN_UV - vec2(-wobble, (depth * 2.0 + 2.0)) * SCREEN_PIXEL_SIZE;
		vec3 sky = texture(screen_tex, above).rgb;
		col = mix(col, sky, mirror * 0.32);
	}

	// 물속을 천천히 지나가는 넓은 빛 얼룩. 깊을수록 옅다.
	float shine = texture(noise_tex, local / vec2(90.0, 60.0) + vec2(clock * 0.02, clock * 0.01)).r;
	shine = floor(smoothstep(0.55, 0.78, shine) * 3.0 + bayer2(local)) / 3.0;
	col += glint_col.rgb * shine * glint_col.a * 0.12 * (1.0 - k * 0.85);

	// 수면 한 줄과 반짝임
	if (depth < 1.0) {
		col = mix(col, surface_col.rgb, surface_col.a);
	} else if (depth < 4.0 && fract(local.x / 13.0 + floor(clock * 2.0) * 0.37) < 0.18) {
		col = mix(col, glint_col.rgb, glint_col.a * 0.8);
	}
	COLOR = vec4(col, 1.0);
}

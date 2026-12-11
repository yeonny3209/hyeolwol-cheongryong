// 연출 셰이더가 함께 쓰는 색과 함수. 색은 컨셉마다 갈아 끼울 수 있게 uniform으로 두고 기본값은 혈월이다.
// 모든 조각은 premultiplied alpha로 그린다. 알파 0이면 빛(더하기), 1이면 먹(덮기)이 되어 한 번에 둘 다 그릴 수 있다.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float seed = 0.0;
uniform vec2 half_size = vec2(32.0);

uniform vec3 c_hot = vec3(1.0, 0.95, 0.88);
uniform vec3 c_bright = vec3(1.0, 0.34, 0.20);
uniform vec3 c_mid = vec3(0.90, 0.05, 0.09);
uniform vec3 c_deep = vec3(0.38, 0.0, 0.05);
uniform vec3 c_ink = vec3(0.045, 0.0, 0.02);

const float HEAT_STEPS = 9.0;

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x / 2.0 + a.y * a.y * 0.75);
}

float bayer4(vec2 a) {
	return bayer2(0.5 * a) * 0.25 + bayer2(a);
}

float hash1(float n) {
	return fract(sin(n * 91.3458 + 0.17) * 47453.5453);
}

float noise_at(vec2 uv) {
	return texture(noise_tex, uv + vec2(seed * 7.31, seed * 3.17)).r;
}

// 0(먹)에서 1(하얗게 달아오름)까지의 색. 도트 그림과 어울리게 몇 단계로 끊고 경계는 망점으로 섞는다.
vec3 heat(float t, vec2 px) {
	t = clamp((floor(clamp(t, 0.0, 1.0) * HEAT_STEPS + bayer4(px))) / HEAT_STEPS, 0.0, 1.0);
	vec3 col = mix(c_ink, c_deep, smoothstep(0.02, 0.25, t));
	col = mix(col, c_mid, smoothstep(0.22, 0.48, t));
	col = mix(col, c_bright, smoothstep(0.48, 0.74, t));
	return mix(col, c_hot, smoothstep(0.74, 0.94, t));
}

// 네모 조각의 가장자리에서 빛을 0으로 떨어뜨려 경계가 비치지 않게 한다
float edge_fade(vec2 px) {
	vec2 k = 1.0 - smoothstep(half_size * 0.70, half_size, abs(px));
	return k.x * k.y;
}

float ease_out(float t, float power) {
	return 1.0 - pow(1.0 - clamp(t, 0.0, 1.0), power);
}

shader_type canvas_item;
// 달밤 배경. 하늘, 별, 달, 구름, 먹으로 그린 듯한 산 세 겹, 안개를 한 장에 그린다.
// awaken이 1에 가까워지면 달이 커지며 핏빛(혈월) 또는 물빛(청룡, azure)으로 물든다.
// storm은 용 상태의 비구름과 비다.
render_mode unshaded;

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec2 camera = vec2(0.0);
uniform float awaken : hint_range(0.0, 1.0) = 0.0;
uniform float azure : hint_range(0.0, 1.0) = 0.0;
uniform float storm : hint_range(0.0, 1.0) = 0.0;
uniform float clock = 0.0;
// 달의 자리(px)와 크기. 선택 화면은 주인공 등 뒤에 큰 달을 걸려고 옮긴다.
uniform vec2 moon_place = vec2(438.0, 104.0);
uniform float moon_size = 1.0;

const vec2 RES = vec2(640.0, 360.0);
const float SKY_STEPS = 18.0;

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x / 2.0 + a.y * a.y * 0.75);
}

float bayer4(vec2 a) {
	return bayer2(0.5 * a) * 0.25 + bayer2(a);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ridge(float x, float stretch, float row) {
	float n = texture(noise_tex, vec2(x / stretch, row)).r * 0.62;
	n += texture(noise_tex, vec2(x / (stretch * 0.37), row + 0.31)).r * 0.27;
	n += texture(noise_tex, vec2(x / (stretch * 0.11), row + 0.67)).r * 0.11;
	return n;
}

// 뾰족한 나무 끝을 얹은 가까운 능선
float pines(float x) {
	float total = 0.0;
	for (int i = 0; i < 3; i++) {
		float gap = 9.0 + float(i) * 6.0;
		float cell = floor(x / gap);
		float inside = abs(fract(x / gap) - 0.5) * 2.0;
		float tall = hash(vec2(cell, float(i) * 7.3)) * (9.0 + float(i) * 7.0);
		total = max(total, tall * (1.0 - inside));
	}
	return total;
}

// 각성했을 때 향하는 색. 컨셉에 따라 붉은 쪽과 푸른 쪽 가운데 하나를 쓴다.
vec3 toward(vec3 calm, vec3 red, vec3 blue) {
	return mix(calm, mix(red, blue, azure), awaken);
}

// 비스듬히 내리는 빗줄기 한 겹. 칸마다 떨어지는 때가 달라 줄지어 보이지 않는다.
float rain(vec2 px, float gap, float speed, float tall) {
	float x = px.x + px.y * 0.22;
	float lane = floor(x / gap);
	float drop = fract((px.y - clock * speed) / 190.0 + hash(vec2(lane, gap)));
	return step(fract(x / gap) * gap, 1.0) * step(drop, tall) * (drop / tall) * step(0.35, hash(vec2(lane, gap * 3.1)));
}

vec3 sky(vec2 px, float dither) {
	float h = clamp(px.y / 300.0, 0.0, 1.0);
	h = floor(h * SKY_STEPS + dither) / SKY_STEPS;
	vec3 top = toward(vec3(0.020, 0.022, 0.060), vec3(0.050, 0.000, 0.016), vec3(0.000, 0.016, 0.052));
	vec3 mid = toward(vec3(0.062, 0.050, 0.135), vec3(0.190, 0.010, 0.036), vec3(0.008, 0.078, 0.170));
	vec3 low = toward(vec3(0.190, 0.105, 0.215), vec3(0.480, 0.050, 0.065), vec3(0.040, 0.260, 0.360));
	return mix(mix(top, mid, smoothstep(0.0, 0.42, h)), low, smoothstep(0.28, 0.80, h));
}

void fragment() {
	vec2 px = floor(UV * RES);
	float dither = bayer4(px);
	vec3 col = sky(px, dither);

	// 별
	vec2 star_px = px + floor(camera * vec2(0.01, 0.0));
	float star = step(0.9972, hash(star_px)) * (1.0 - smoothstep(120.0, 230.0, px.y));
	float twinkle = 0.45 + 0.55 * sin(clock * 1.7 + hash(star_px.yx) * 40.0);
	col += vec3(0.75, 0.76, 0.95) * star * twinkle * (1.0 - awaken * 0.7);

	// 달
	vec2 moon_at = moon_place - camera * vec2(0.025, 0.02) + vec2(0.0, awaken * 10.0);
	float radius = mix(33.0, 56.0, awaken) * moon_size;
	vec2 d = px - moon_at;
	float dist = length(d);
	vec3 moon_light = toward(vec3(0.80, 0.68, 0.64), vec3(0.95, 0.13, 0.10), vec3(0.48, 0.90, 0.98));
	float halo = exp(-max(dist - radius, 0.0) / mix(30.0, 62.0, awaken));
	halo = floor(halo * 14.0 + dither) / 14.0;
	col += moon_light * halo * mix(0.26, 0.42, awaken);
	if (dist < radius) {
		vec2 surface = d / (radius * 3.4) + vec2(0.31, 0.62);
		float sea = texture(noise_tex, surface).r * 0.7 + texture(noise_tex, surface * 2.7).r * 0.3;
		sea = floor(smoothstep(0.42, 0.66, sea) * 4.0 + dither * 0.9) / 4.0;
		float ball = sqrt(1.0 - (dist * dist) / (radius * radius));
		vec3 face = moon_light * mix(0.72, 1.0, ball);
		col = mix(face, face * toward(vec3(0.74, 0.66, 0.68), vec3(0.50, 0.36, 0.36), vec3(0.42, 0.56, 0.66)), sea);
	}

	// 달을 스치는 구름
	vec2 cloud_uv = vec2((px.x + camera.x * 0.05) / 620.0 + clock * 0.006, px.y / 150.0);
	float cloud = texture(noise_tex, cloud_uv).r * 0.65 + texture(noise_tex, cloud_uv * vec2(2.3, 1.9) + vec2(clock * 0.004, 0.2)).r * 0.35;
	// 비구름이 끼면 하늘을 넓게 덮고 낮게 깔린다
	cloud = smoothstep(mix(0.52, 0.34, storm), mix(0.80, 0.70, storm), cloud) * (1.0 - smoothstep(130.0, 250.0, px.y));
	cloud = floor(cloud * 6.0 + dither) / 6.0;
	vec3 cloud_col = mix(vec3(0.060, 0.045, 0.110), moon_light * 0.50, exp(-dist / 95.0));
	cloud_col = mix(cloud_col, mix(vec3(0.16, 0.01, 0.03), vec3(0.012, 0.072, 0.130), azure) + moon_light * 0.4 * exp(-dist / 120.0), max(awaken, storm) * 0.7);
	col = mix(col, cloud_col, cloud * 0.72);

	// 산 세 겹. 아래로 갈수록 안개에 잠긴다.
	vec3 mist = toward(vec3(0.200, 0.130, 0.235), vec3(0.420, 0.055, 0.075), vec3(0.050, 0.235, 0.320));
	mist = mix(mist, vec3(0.085, 0.170, 0.250), storm * (1.0 - awaken) * 0.8);
	float far_top = 252.0 - ridge(px.x + camera.x * 0.06, 760.0, 0.13) * 140.0 + 24.0;
	float mid_top = 292.0 - ridge(px.x + camera.x * 0.14, 560.0, 0.47) * 118.0 + 22.0;
	float near_x = px.x + camera.x * 0.28;
	float near_top = 318.0 - ridge(near_x, 420.0, 0.81) * 70.0 + 18.0 - pines(near_x);
	if (px.y > far_top) {
		float depth = floor(smoothstep(196.0, 300.0, px.y) * 9.0 + dither) / 9.0;
		col = mix(toward(vec3(0.078, 0.056, 0.138), vec3(0.185, 0.015, 0.045), vec3(0.014, 0.086, 0.150)), mist, depth * 0.80);
	}
	if (px.y > mid_top) {
		float depth = floor(smoothstep(232.0, 330.0, px.y) * 8.0 + dither) / 8.0;
		col = mix(toward(vec3(0.058, 0.042, 0.108), vec3(0.115, 0.008, 0.030), vec3(0.008, 0.052, 0.102)), mist * 0.85, depth * 0.75);
	}
	if (px.y > near_top) {
		float depth = floor(smoothstep(272.0, 352.0, px.y) * 6.0 + dither) / 6.0;
		col = mix(toward(vec3(0.026, 0.018, 0.052), vec3(0.052, 0.002, 0.014), vec3(0.002, 0.020, 0.044)), mist * 0.55, depth * 0.55);
	}

	// 바닥에 깔린 안개가 천천히 흐른다
	vec2 fog_uv = vec2((px.x + camera.x * 0.4) / 420.0 - clock * 0.012, px.y / 130.0 + 0.4);
	float fog = texture(noise_tex, fog_uv).r * 0.6 + texture(noise_tex, fog_uv * 2.1 + vec2(clock * 0.01, 0.0)).r * 0.4;
	fog = smoothstep(0.38, 0.78, fog) * smoothstep(225.0, 330.0, px.y);
	fog = floor(fog * 7.0 + dither) / 7.0;
	col = mix(col, mist * 1.05, fog * 0.42);

	if (storm > 0.001) {
		vec2 fall_px = px + floor(camera * vec2(0.35, 0.0));
		float wet = rain(fall_px, 11.0, 520.0, 0.16) * 0.30 + rain(fall_px + 37.0, 17.0, 680.0, 0.22) * 0.42;
		col += vec3(0.36, 0.62, 0.76) * wet * storm;
	}

	COLOR = vec4(col, 1.0);
}

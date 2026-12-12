shader_type canvas_item;
// 구역별 먼 배경. 하늘, 별, 달, 구름, 먹으로 그린 듯한 능선 세 겹, 안개를 한 장에 그린다.
// zone: 1 대나무 숲, 2 폐허 사원, 3 산중 요새, 4 안개 협곡, 5 지하 수맥(동굴), 6 갈라진 하늘
// 색은 ZoneBackdrop이 구역마다 넣어 준다. awaken, azure, storm은 수련장 배경과 같은 뜻이다.
render_mode unshaded;

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec2 camera = vec2(0.0);
uniform int zone = 1;
uniform float awaken : hint_range(0.0, 1.0) = 0.0;
uniform float azure : hint_range(0.0, 1.0) = 0.0;
uniform float storm : hint_range(0.0, 1.0) = 0.0;
uniform float clock = 0.0;
uniform vec3 sky_top = vec3(0.02, 0.03, 0.06);
uniform vec3 sky_mid = vec3(0.05, 0.08, 0.13);
uniform vec3 sky_low = vec3(0.14, 0.20, 0.24);
uniform vec3 far_col = vec3(0.07, 0.10, 0.13);
uniform vec3 mid_col = vec3(0.05, 0.08, 0.10);
uniform vec3 near_col = vec3(0.02, 0.04, 0.05);
uniform vec3 mist_col = vec3(0.16, 0.22, 0.26);
uniform vec3 moon_col = vec3(0.80, 0.84, 0.78);
uniform vec3 glow_col = vec3(1.0, 0.3, 0.2);
uniform float moon_amount = 1.0;
uniform float star_amount = 1.0;
uniform float fog_amount = 0.45;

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

// 대나무 줄기: 칸마다 줄기 하나, 꼭대기 높이는 칸마다 다르다. 마디 자리는 조금 굵다. 줄기 위에 있으면 1.
float bamboo(vec2 px, float gap, float width, float row) {
	float cell = floor(px.x / gap);
	float off = hash(vec2(cell, row)) * (gap - width);
	float knot = step(fract(px.y / (26.0 + hash(vec2(cell, row + 5.0)) * 10.0)), 0.06);
	float local = mod(px.x, gap);
	float inside = step(off - knot, local) * step(local, off + width + knot);
	float top = 20.0 + hash(vec2(cell, row + 3.0)) * 120.0;
	return inside * step(top, px.y) * step(0.25, hash(vec2(cell, row + 7.0)));
}

// 절집 지붕: 처마가 휘어 오른 건물 덩어리. 반환값은 지붕선의 높이(px).
float temple(float x, float base, float row) {
	float gap = 150.0;
	float cell = floor(x / gap);
	float t = fract(x / gap);
	float present = step(0.35, hash(vec2(cell, row)));
	float width = 0.55 + hash(vec2(cell, row + 1.0)) * 0.3;
	float inside = step(abs(t - 0.5), width * 0.5);
	float u = abs(t - 0.5) / (width * 0.5);
	float roof = base - 46.0 - hash(vec2(cell, row + 2.0)) * 40.0 + u * u * 14.0 - step(0.82, u) * (u - 0.82) * 60.0;
	return mix(base, roof, present * inside);
}

// 성벽: 톱니 모양 여장과 군데군데 솟은 망루
float fortress(float x, float base) {
	float notch = step(0.5, fract(x / 14.0)) * 8.0;
	float cell = floor(x / 220.0);
	float tower = step(abs(fract(x / 220.0) - 0.5), 0.09) * (40.0 + hash(vec2(cell, 9.0)) * 30.0);
	return base - notch - tower;
}

// 바위 기둥: 꼭대기가 평평한 절벽 기둥들
float pillars(float x, float base, float spread, float row) {
	float cell = floor(x / spread);
	float t = fract(x / spread);
	float width = 0.3 + hash(vec2(cell, row)) * 0.4;
	float inside = step(abs(t - 0.5), width * 0.5);
	float top = base - 60.0 - hash(vec2(cell, row + 4.0)) * 150.0;
	return mix(RES.y + 10.0, top, inside);
}

vec3 toward(vec3 calm, vec3 red, vec3 blue) {
	return mix(calm, mix(red, blue, azure), awaken);
}

float rain(vec2 px, float gap, float speed, float tall) {
	float x = px.x + px.y * 0.22;
	float lane = floor(x / gap);
	float drop = fract((px.y - clock * speed) / 190.0 + hash(vec2(lane, gap)));
	return step(fract(x / gap) * gap, 1.0) * step(drop, tall) * (drop / tall) * step(0.35, hash(vec2(lane, gap * 3.1)));
}

vec3 sky(vec2 px, float dither) {
	float h = clamp(px.y / 300.0, 0.0, 1.0);
	h = floor(h * SKY_STEPS + dither) / SKY_STEPS;
	vec3 top = toward(sky_top, vec3(0.050, 0.000, 0.016), vec3(0.000, 0.016, 0.052));
	vec3 mid = toward(sky_mid, vec3(0.190, 0.010, 0.036), vec3(0.008, 0.078, 0.170));
	vec3 low = toward(sky_low, vec3(0.480, 0.050, 0.065), vec3(0.040, 0.260, 0.360));
	return mix(mix(top, mid, smoothstep(0.0, 0.42, h)), low, smoothstep(0.28, 0.80, h));
}

// 동굴: 하늘 대신 어두운 바위, 위의 종유석과 아래의 석순, 바닥에서 올라오는 물빛
vec3 cave(vec2 px, float dither) {
	float h = floor(clamp(px.y / RES.y, 0.0, 1.0) * 12.0 + dither) / 12.0;
	vec3 col = mix(sky_top, sky_mid, h);
	float x_far = px.x + camera.x * 0.10;
	float rock = texture(noise_tex, vec2(x_far / 300.0, px.y / 260.0)).r;
	col = mix(col, far_col, floor(smoothstep(0.45, 0.75, rock) * 4.0 + dither) / 4.0 * 0.6);
	float x_mid = px.x + camera.x * 0.22;
	float drip = 30.0 + ridge(x_mid, 90.0, 0.2) * 90.0 * (0.4 + 0.6 * step(0.5, fract(x_mid / 23.0)));
	if (px.y < drip) col = mid_col;
	float x_near = px.x + camera.x * 0.35;
	float mound = RES.y - 30.0 - ridge(x_near, 120.0, 0.6) * 80.0;
	if (px.y > mound) col = near_col;
	float shimmer = texture(noise_tex, vec2(px.x / 90.0 + clock * 0.03, px.y / 40.0 - clock * 0.05)).r;
	col += glow_col * smoothstep(200.0, 360.0, px.y) * floor(smoothstep(0.55, 0.85, shimmer) * 4.0 + dither) / 4.0 * 0.22;
	return col;
}

void fragment() {
	vec2 px = floor(UV * RES);
	float dither = bayer4(px);
	if (zone == 5) {
		COLOR = vec4(cave(px, dither), 1.0);
	} else {
		vec3 col = sky(px, dither);

		vec2 star_px = px + floor(camera * vec2(0.01, 0.0));
		float star = step(0.9972, hash(star_px)) * (1.0 - smoothstep(120.0, 230.0, px.y));
		float twinkle = 0.45 + 0.55 * sin(clock * 1.7 + hash(star_px.yx) * 40.0);
		col += vec3(0.75, 0.76, 0.95) * star * twinkle * star_amount * (1.0 - awaken * 0.7);

		// 달
		vec2 moon_at = vec2(470.0, 96.0) - camera * vec2(0.025, 0.02);
		float radius = mix(30.0, 52.0, awaken);
		vec2 d = px - moon_at;
		float dist = length(d);
		vec3 moon_light = toward(moon_col, vec3(0.95, 0.13, 0.10), vec3(0.48, 0.90, 0.98));
		float halo = exp(-max(dist - radius, 0.0) / mix(30.0, 62.0, awaken));
		halo = floor(halo * 14.0 + dither) / 14.0;
		col += moon_light * halo * mix(0.22, 0.40, awaken) * moon_amount;
		if (dist < radius && moon_amount > 0.01) {
			vec2 surface = d / (radius * 3.4) + vec2(0.31, 0.62);
			float sea = texture(noise_tex, surface).r * 0.7 + texture(noise_tex, surface * 2.7).r * 0.3;
			sea = floor(smoothstep(0.42, 0.66, sea) * 4.0 + dither * 0.9) / 4.0;
			float ball = sqrt(1.0 - (dist * dist) / (radius * radius));
			vec3 face = moon_light * mix(0.72, 1.0, ball);
			col = mix(col, mix(face, face * 0.72, sea), moon_amount);
		}

		// 갈라진 하늘 (최종 구역)
		if (zone == 6) {
			float crack_x = px.x + camera.x * 0.02;
			float crack_y = 70.0 + (texture(noise_tex, vec2(crack_x / 520.0, 0.9)).r - 0.5) * 90.0 + (texture(noise_tex, vec2(crack_x / 140.0, 0.4)).r - 0.5) * 14.0;
			float gap = abs(px.y - crack_y);
			float core = 1.0 - smoothstep(0.0, 3.0 + 2.0 * sin(clock * 2.0 + px.x * 0.02), gap);
			float glow = exp(-gap / 26.0);
			col += glow_col * (core * 1.2 + floor(glow * 8.0 + dither) / 8.0 * 0.45);
		}

		// 구름
		vec2 cloud_uv = vec2((px.x + camera.x * 0.05) / 620.0 + clock * (zone == 4 ? 0.02 : 0.006), px.y / 150.0);
		float cloud = texture(noise_tex, cloud_uv).r * 0.65 + texture(noise_tex, cloud_uv * vec2(2.3, 1.9) + vec2(clock * 0.004, 0.2)).r * 0.35;
		cloud = smoothstep(mix(0.52, 0.34, storm), mix(0.80, 0.70, storm), cloud) * (1.0 - smoothstep(130.0, 250.0, px.y));
		cloud = floor(cloud * 6.0 + dither) / 6.0;
		vec3 cloud_col = mix(sky_mid * 1.2, moon_light * 0.5, exp(-dist / 95.0) * moon_amount);
		col = mix(col, cloud_col, cloud * 0.72);

		vec3 mist = toward(mist_col, vec3(0.420, 0.055, 0.075), vec3(0.050, 0.235, 0.320));
		float far_x = px.x + camera.x * 0.06;
		float mid_x = px.x + camera.x * 0.14;
		float near_x = px.x + camera.x * 0.28;
		float far_top = 252.0 - ridge(far_x, 760.0, 0.13) * 140.0 + 24.0;
		float mid_top = 292.0 - ridge(mid_x, 560.0, 0.47) * 118.0 + 22.0;
		float near_top = 318.0 - ridge(near_x, 420.0, 0.81) * 70.0 + 18.0;
		bool near_hit = false;
		if (zone == 1) {
			near_top -= pines(near_x) * 0.3;
		} else if (zone == 2) {
			mid_top = temple(mid_x, mid_top, 2.0);
		} else if (zone == 3) {
			far_top -= 60.0 + ridge(far_x, 200.0, 0.3) * 60.0;
			mid_top = fortress(mid_x, 250.0 - ridge(mid_x, 700.0, 0.5) * 50.0);
			near_top -= pines(near_x);
		} else if (zone == 4) {
			far_top = min(far_top, pillars(far_x, 300.0, 140.0, 1.0));
			mid_top = pillars(mid_x, 330.0, 110.0, 2.0);
			near_top = pillars(near_x, 360.0, 90.0, 3.0);
		} else if (zone == 6) {
			mid_top = min(mid_top, pillars(mid_x, 330.0, 170.0, 5.0) + 40.0);
		}
		if (px.y > far_top) {
			float depth = floor(smoothstep(196.0, 300.0, px.y) * 9.0 + dither) / 9.0;
			vec3 base = far_col;
			if (zone == 3) base = mix(far_col, vec3(0.42, 0.46, 0.54), (1.0 - floor(smoothstep(far_top, far_top + 50.0, px.y) * 4.0 + dither) / 4.0) * 0.45);
			col = mix(base, mist, depth * 0.80);
		}
		if (px.y > mid_top) {
			float depth = floor(smoothstep(232.0, 330.0, px.y) * 8.0 + dither) / 8.0;
			col = mix(mid_col, mist * 0.85, depth * 0.75);
		}
		if (zone == 1) {
			near_hit = bamboo(px + vec2(camera.x * 0.28, 0.0), 23.0, 3.0, 1.0) > 0.5 || bamboo(px + vec2(camera.x * 0.18, 0.0), 17.0, 2.0, 2.0) > 0.5;
			if (bamboo(px + vec2(camera.x * 0.18, 0.0), 17.0, 2.0, 2.0) > 0.5) col = mix(mid_col, mist, 0.35);
			if (bamboo(px + vec2(camera.x * 0.28, 0.0), 23.0, 3.0, 1.0) > 0.5) col = near_col;
		}
		if (px.y > near_top && !near_hit) {
			float depth = floor(smoothstep(272.0, 352.0, px.y) * 6.0 + dither) / 6.0;
			col = mix(near_col, mist * 0.55, depth * 0.55);
		}

		// 땅에 깔린 안개
		vec2 fog_uv = vec2((px.x + camera.x * 0.4) / 420.0 - clock * (zone == 4 ? 0.05 : 0.012), px.y / 130.0 + 0.4);
		float fog = texture(noise_tex, fog_uv).r * 0.6 + texture(noise_tex, fog_uv * 2.1 + vec2(clock * 0.01, 0.0)).r * 0.4;
		fog = smoothstep(0.38, 0.78, fog) * smoothstep(zone == 4 ? 120.0 : 225.0, 330.0, px.y);
		fog = floor(fog * 7.0 + dither) / 7.0;
		col = mix(col, mist * 1.05, fog * fog_amount);

		if (storm > 0.001) {
			vec2 fall_px = px + floor(camera * vec2(0.35, 0.0));
			float wet = rain(fall_px, 11.0, 520.0, 0.16) * 0.30 + rain(fall_px + 37.0, 17.0, 680.0, 0.22) * 0.42;
			col += vec3(0.36, 0.62, 0.76) * wet * storm;
		}
		COLOR = vec4(col, 1.0);
	}
}

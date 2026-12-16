shader_type canvas_item;
// 구역별 먼 배경. 하늘, 해와 달, 빛줄기, 구름, 새 떼, 먹으로 그린 능선 세 겹, 땅 안개를 한 장에 그린다.
// 능선은 수묵화처럼 윗선에 먹이 고이고 아래로 번지다가 안개(종이) 속으로 사라진다.
// zone: 그림 갈래(ZoneMood.sky_style). 0 능선만, 1 소나무와 대숲, 2 사원과 탑, 3 성채, 4 바위 기둥, 5 동굴, 6 갈라진 하늘
// 색과 세기는 NightBackdrop이 ZoneMood에서 읽어 넣는다. awaken, azure, storm은 수련장 배경과 같은 뜻이다.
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
uniform vec3 sun_col = vec3(0.80, 0.84, 0.78);
uniform vec2 sun_pos = vec2(470.0, 96.0);
uniform float sun_radius = 30.0;
uniform float sun_amount = 1.0;
uniform float halo_size = 30.0;
uniform float halo_amount = 0.22;
uniform float moon_face = 1.0;
uniform vec3 cloud_col = vec3(0.3, 0.3, 0.3);
uniform float cloud_amount = 0.7;
uniform float star_amount = 1.0;
uniform float fog_amount = 0.45;
uniform float rays_amount = 0.0;
uniform float snow_caps = 0.0;
// 능선의 먹이 아래로 번지는 길이 배율. 눈 덮인 산처럼 몸통이 짙어야 하는 구역은 길게 둔다.
uniform float bleed_scale = 1.0;
uniform float birds = 0.0;
uniform vec3 bird_col = vec3(0.05, 0.05, 0.05);
uniform vec3 glow_col = vec3(1.0, 0.3, 0.2);

const vec2 RES = vec2(640.0, 360.0);
const float SKY_STEPS = 22.0;
// 먹의 짙기를 끊는 단계. 도트 그림이라 매끈한 번짐 대신 몇 단계로 끊고 디더로 잇는다.
const float INK_STEPS = 9.0;
const vec3 SNOW = vec3(0.93, 0.95, 0.98);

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

// 탑: 칸마다 가끔 서는 여러 층의 석탑. 층마다 지붕돌이 조금씩 좁아진다.
float pagoda(float x, float base, float row) {
	float gap = 260.0;
	float cell = floor(x / gap);
	float t = fract(x / gap) - 0.5;
	float present = step(0.55, hash(vec2(cell, row)));
	float floors = 3.0 + floor(hash(vec2(cell, row + 1.0)) * 3.0);
	float best = base;
	for (int i = 0; i < 6; i++) {
		float fi = float(i);
		if (fi < floors) {
			// 위층일수록 좁고 높다. 칸마다 가장 높은 층의 윗선을 고르면 층층이 줄어드는 탑 모양이 된다.
			float half_width = 0.11 - fi * 0.014;
			float roof_top = base - 30.0 - fi * 15.0;
			best = min(best, mix(base, roof_top, step(abs(t), half_width)));
		}
	}
	best = min(best, mix(base, base - 44.0 - floors * 15.0, step(abs(t), 0.006)));
	return mix(base, best, present);
}

// 성벽: 톱니 모양 여장과 군데군데 솟은 망루
float fortress(float x, float base) {
	float notch = step(0.5, fract(x / 14.0)) * 8.0;
	float cell = floor(x / 220.0);
	float tower = step(abs(fract(x / 220.0) - 0.5), 0.09) * (40.0 + hash(vec2(cell, 9.0)) * 30.0);
	return base - notch - tower;
}

// 바위 기둥: 어깨가 둥글고 꼭대기가 울퉁불퉁한 절벽 기둥. 몇몇 기둥 위에는 소나무가 한 그루 선다.
float pillars(float x, float base, float spread, float row) {
	float cell = floor(x / spread);
	float t = fract(x / spread);
	float width = 0.3 + hash(vec2(cell, row)) * 0.4;
	float u = abs(t - 0.5) / (width * 0.5);
	float top = base - 60.0 - hash(vec2(cell, row + 4.0)) * 150.0;
	float shoulder = u * u * u * 18.0;
	float bumps = (texture(noise_tex, vec2(x / 23.0, row * 0.37)).r - 0.5) * 14.0;
	float pine_at = 0.5 + (hash(vec2(cell, row + 8.0)) - 0.5) * width * 0.6;
	float pine = max(0.0, 1.0 - abs(t - pine_at) / 0.025) * 12.0 * step(0.45, hash(vec2(cell, row + 9.0)));
	return mix(RES.y + 10.0, top + shoulder + bumps - pine, step(u, 1.0));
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
	return mix(mix(top, mid, smoothstep(0.0, 0.42, h)), low, smoothstep(0.28, 0.85, h));
}

// 먹 한 겹: top 아래를 칠한다. 윗선에 먹이 고이고 아래로 bleed(px)만큼 번지며 under(안개)로 옅어진다.
// haze에는 이 픽셀에 남은 안개의 양을 적는다. 빛줄기는 안개가 남은 곳에서만 보인다.
vec3 ink_layer(vec3 col, vec2 px, float top, vec3 ink, vec3 under, float bleed, float row, float dither, inout float haze) {
	float d = px.y - top;
	if (d < 0.0) {
		return col;
	}
	// 젖은 붓은 번짐 길이가 들쭉날쭉하고, 마른 붓은 결이 남는다
	float grain = texture(noise_tex, vec2(px.x / 90.0 + row, px.y / 160.0)).r;
	float dry = texture(noise_tex, vec2(px.x / 11.0 + px.y / 30.0 + row * 3.0, px.y / 23.0)).r;
	float edge = 1.0 - smoothstep(0.0, 1.5 + grain * 2.5, d);
	float body = exp(-d / (bleed * bleed_scale * (0.5 + grain)));
	float amount = clamp(max(edge, body * (0.86 + dry * 0.2)), 0.0, 1.0);
	float cap = 0.0;
	if (snow_caps > 0.0) {
		// 눈 덮인 봉우리: 윗선 바로 아래를 종이 빛으로 비워 둔다
		cap = snow_caps * step(1.0, d) * (1.0 - smoothstep(2.0, 4.0 + grain * 8.0, d));
		amount *= 1.0 - cap;
	}
	amount = floor(amount * INK_STEPS + dither) / INK_STEPS;
	haze = 1.0 - amount;
	vec3 painted = mix(under, ink, amount);
	return mix(painted, SNOW, cap);
}

vec3 sun_and_halo(vec3 col, vec2 px, vec2 at, float dither) {
	float dist = length(px - at);
	vec3 light = toward(sun_col, vec3(0.95, 0.13, 0.10), vec3(0.48, 0.90, 0.98));
	float radius = mix(sun_radius, sun_radius * 1.6, awaken);
	float halo = exp(-max(dist - radius, 0.0) / mix(halo_size, halo_size * 2.0, awaken));
	halo = floor(halo * 14.0 + dither) / 14.0;
	col += light * halo * mix(halo_amount, halo_amount * 1.6, awaken) * sun_amount;
	if (dist < radius && sun_amount > 0.01) {
		float ball = sqrt(max(1.0 - (dist * dist) / (radius * radius), 0.0));
		vec3 face = mix(light, vec3(1.0), 0.35) * mix(0.9, 1.0, ball);
		if (moon_face > 0.5) {
			vec2 surface = (px - at) / (radius * 3.4) + vec2(0.31, 0.62);
			float sea = texture(noise_tex, surface).r * 0.7 + texture(noise_tex, surface * 2.7).r * 0.3;
			sea = floor(smoothstep(0.42, 0.66, sea) * 4.0 + dither * 0.9) / 4.0;
			face = light * mix(0.72, 1.0, ball);
			face = mix(face, face * 0.72, sea);
		}
		col = mix(col, face, sun_amount);
	}
	return col;
}

// 해에서 뻗는 빛줄기. 방향마다 잡음을 읽어 굵고 가는 줄을 만든다. 원을 따라 읽어 이음매가 없다.
float rays(vec2 px, vec2 at) {
	vec2 d = px - at;
	float len = length(d);
	vec2 dir = d / max(len, 0.001);
	float n = texture(noise_tex, dir * 0.42 + vec2(clock * 0.004, 0.13)).r * 0.65;
	n += texture(noise_tex, dir * 1.1 + vec2(0.5, clock * 0.007)).r * 0.35;
	float beam = smoothstep(0.50, 0.78, n);
	return beam * exp(-len / 300.0) * smoothstep(sun_radius, sun_radius * 2.0, len);
}

vec3 clouds(vec3 col, vec2 px, vec2 sun_at, float dither) {
	vec2 cloud_uv = vec2((px.x + camera.x * 0.05) / 680.0 + clock * (zone == 4 ? 0.012 : 0.004), px.y / 110.0);
	float cloud = texture(noise_tex, cloud_uv).r * 0.65 + texture(noise_tex, cloud_uv * vec2(2.3, 3.1) + vec2(clock * 0.003, 0.2)).r * 0.35;
	cloud = smoothstep(mix(0.54, 0.34, storm), mix(0.80, 0.70, storm), cloud) * (1.0 - smoothstep(120.0, 240.0, px.y));
	cloud = floor(cloud * 6.0 + dither) / 6.0;
	float lit = exp(-length(px - sun_at) / 160.0) * sun_amount;
	vec3 tone = mix(cloud_col * 0.82, mix(cloud_col, sun_col, 0.5) * 1.12, lit);
	tone = mix(tone, sky_mid * 0.55, storm * 0.6);
	return mix(col, tone, cloud * max(cloud_amount, storm * 0.8));
}

// 먹으로 찍은 새 한 마리. 날개를 퍼덕이는 갈매기 모양이다.
float bird_at(vec2 px, vec2 center, float flap) {
	vec2 q = px - center;
	float wing = abs(q.x);
	if (wing > 3.5 || abs(q.y) > 4.0) {
		return 0.0;
	}
	float line = -wing * (0.15 + 0.55 * flap) + wing * wing * 0.08;
	return step(abs(q.y - line), 0.55 + step(wing, 0.8) * 0.5);
}

// 새 떼: 두 무리가 서로 다른 높이로 천천히 하늘을 가로지른다.
float flock(vec2 px) {
	float hit = 0.0;
	for (int i = 0; i < 7; i++) {
		float fi = float(i);
		float speed = 9.0 + hash(vec2(fi, 3.0)) * 6.0;
		float span = RES.x + 160.0;
		float x = mod(clock * speed + hash(vec2(fi, 1.0)) * span, span) - 80.0;
		float y = 64.0 + floor(fi / 3.5) * 40.0 + hash(vec2(fi, 2.0)) * 26.0 + sin(clock * 0.6 + fi) * 4.0;
		float flap = 0.5 + 0.5 * sin(clock * (7.0 + fi) + fi * 2.1);
		hit = max(hit, bird_at(px, vec2(x - camera.x * 0.03, y), flap));
	}
	return hit;
}

// 동굴: 하늘 대신 어두운 바위, 천장 틈의 빛, 위의 종유석과 아래의 먹빛 바위 더미, 바닥에서 올라오는 물빛
vec3 cave(vec2 px, float dither) {
	float h = floor(clamp(px.y / RES.y, 0.0, 1.0) * 12.0 + dither) / 12.0;
	vec3 col = mix(sky_top, sky_mid, h);
	float x_far = px.x + camera.x * 0.10;
	float rock = texture(noise_tex, vec2(x_far / 300.0, px.y / 260.0)).r;
	col = mix(col, far_col, floor(smoothstep(0.45, 0.75, rock) * 4.0 + dither) / 4.0 * 0.6);
	if (rays_amount > 0.0) {
		// 천장 틈으로 드는 빛기둥: 칸마다 하나씩 비스듬히 내려오고, 세기가 천천히 일렁인다
		float lane_x = px.x + camera.x * 0.15 + px.y * 0.22;
		float lane = floor(lane_x / 150.0);
		float local = fract(lane_x / 150.0) - 0.5;
		float width = 0.08 + hash(vec2(lane, 4.0)) * 0.12;
		float beam = step(0.4, hash(vec2(lane, 5.0))) * (1.0 - smoothstep(width * 0.5, width, abs(local)));
		beam *= (0.7 + 0.3 * texture(noise_tex, vec2(lane * 0.31, clock * 0.02)).r) * (1.0 - smoothstep(20.0, 330.0, px.y));
		col += sun_col * floor(beam * 5.0 + dither) / 5.0 * 0.2 * rays_amount;
	}
	float x_mid = px.x + camera.x * 0.22;
	float drip = 30.0 + ridge(x_mid, 90.0, 0.2) * 90.0 * (0.4 + 0.6 * step(0.5, fract(x_mid / 23.0)));
	if (px.y < drip) {
		col = mix(mid_col, far_col, smoothstep(drip - 30.0, drip, px.y) * 0.5);
	}
	float haze = 1.0;
	float x_near = px.x + camera.x * 0.35;
	float mound = RES.y - 30.0 - ridge(x_near, 120.0, 0.6) * 80.0;
	col = ink_layer(col, px, mound, near_col, mist_col, 40.0, 0.6, dither, haze);
	float shimmer = texture(noise_tex, vec2(px.x / 90.0 + clock * 0.03, px.y / 40.0 - clock * 0.05)).r;
	col += glow_col * smoothstep(200.0, 360.0, px.y) * floor(smoothstep(0.55, 0.85, shimmer) * 4.0 + dither) / 4.0 * 0.22;
	// 멀리 바위에 붙은 빛 이끼가 천천히 숨 쉬듯 깜박인다
	vec2 moss_px = px + vec2(camera.x * 0.2, 0.0);
	vec2 cell = floor(moss_px / 14.0);
	float spark = step(0.985, hash(cell)) * (0.5 + 0.5 * sin(clock * 1.3 + hash(cell.yx) * 30.0));
	col += glow_col * spark * step(length(mod(moss_px, 14.0) - 7.0), 1.0) * 0.5;
	return col;
}

void fragment() {
	vec2 px = floor(UV * RES);
	float dither = bayer4(px);
	vec3 col;
	if (zone == 5) {
		col = cave(px, dither);
	} else {
		col = sky(px, dither);

		if (star_amount > 0.0) {
			vec2 star_px = px + floor(camera * vec2(0.01, 0.0));
			float star = step(0.9972, hash(star_px)) * (1.0 - smoothstep(90.0, 200.0, px.y));
			float twinkle = 0.45 + 0.55 * sin(clock * 1.7 + hash(star_px.yx) * 40.0);
			col += vec3(0.75, 0.76, 0.95) * star * twinkle * star_amount * (1.0 - awaken * 0.7);
		}

		vec2 sun_at = sun_pos - camera * vec2(0.025, 0.02);
		col = sun_and_halo(col, px, sun_at, dither);

		// 갈라진 하늘 (최종 구역)
		if (zone == 6) {
			float crack_x = px.x + camera.x * 0.02;
			float crack_y = 70.0 + (texture(noise_tex, vec2(crack_x / 520.0, 0.9)).r - 0.5) * 90.0 + (texture(noise_tex, vec2(crack_x / 140.0, 0.4)).r - 0.5) * 14.0;
			float gap = abs(px.y - crack_y);
			float core = 1.0 - smoothstep(0.0, 3.0 + 2.0 * sin(clock * 2.0 + px.x * 0.02), gap);
			float glow = exp(-gap / 26.0);
			col += glow_col * (core * 1.2 + floor(glow * 8.0 + dither) / 8.0 * 0.45);
		}

		col = clouds(col, px, sun_at, dither);

		vec3 mist = toward(mist_col, vec3(0.420, 0.055, 0.075), vec3(0.050, 0.235, 0.320));
		vec3 far_ink = toward(far_col, vec3(0.20, 0.02, 0.04), vec3(0.02, 0.10, 0.18));
		float far_x = px.x + camera.x * 0.06;
		float mid_x = px.x + camera.x * 0.14;
		float near_x = px.x + camera.x * 0.28;
		float far_top = 252.0 - ridge(far_x, 760.0, 0.13) * 140.0 + 24.0;
		float mid_top = 292.0 - ridge(mid_x, 560.0, 0.47) * 118.0 + 22.0;
		float near_top = 318.0 - ridge(near_x, 420.0, 0.81) * 70.0 + 18.0;
		if (zone == 1) {
			near_top -= pines(near_x) * 0.3;
		} else if (zone == 2) {
			mid_top = min(temple(mid_x, mid_top, 2.0), pagoda(mid_x + 80.0, mid_top + 6.0, 4.0));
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
		float haze = 1.0;
		col = ink_layer(col, px, far_top, far_ink, mix(mist, sky_low, 0.35), 26.0, 0.13, dither, haze);
		if (birds > 0.0) {
			col = mix(col, bird_col, flock(px) * birds);
		}
		col = ink_layer(col, px, mid_top, mid_col, mist, 21.0, 0.47, dither, haze);
		bool near_hit = false;
		if (zone == 1) {
			// 대나무: 먼 줄기는 안개에 묻히고 가까운 줄기는 먹으로 진하게, 아래로 갈수록 안개에 잠긴다
			float sink = smoothstep(200.0, 360.0, px.y) * 0.45;
			if (bamboo(px + vec2(camera.x * 0.18, 0.0), 17.0, 2.0, 2.0) > 0.5) {
				col = mix(mix(mid_col, mist, 0.35), mist, sink);
				haze = 0.3;
			}
			if (bamboo(px + vec2(camera.x * 0.28, 0.0), 23.0, 3.0, 1.0) > 0.5) {
				col = mix(near_col, mist, sink);
				near_hit = true;
				haze = 0.0;
			}
		}
		if (!near_hit) {
			col = ink_layer(col, px, near_top, near_col, mist * 0.92, 16.0, 0.81, dither, haze);
		}

		// 땅에 깔린 안개
		vec2 fog_uv = vec2((px.x + camera.x * 0.4) / 420.0 - clock * (zone == 4 ? 0.05 : 0.012), px.y / 130.0 + 0.4);
		float fog = texture(noise_tex, fog_uv).r * 0.6 + texture(noise_tex, fog_uv * 2.1 + vec2(clock * 0.01, 0.0)).r * 0.4;
		fog = smoothstep(0.38, 0.78, fog) * smoothstep(zone == 4 ? 120.0 : 225.0, 330.0, px.y);
		fog = floor(fog * 7.0 + dither) / 7.0;
		col = mix(col, mist * 1.05, fog * fog_amount);
		haze = max(haze, fog * fog_amount);

		if (rays_amount > 0.0) {
			float ray = rays(px, sun_at);
			ray = floor(ray * 6.0 + dither) / 6.0;
			col += toward(sun_col, vec3(0.95, 0.13, 0.10), vec3(0.48, 0.90, 0.98)) * ray * rays_amount * 0.32 * haze;
		}

		if (storm > 0.001) {
			vec2 fall_px = px + floor(camera * vec2(0.35, 0.0));
			float wet = rain(fall_px, 11.0, 520.0, 0.16) * 0.30 + rain(fall_px + 37.0, 17.0, 680.0, 0.22) * 0.42;
			col += vec3(0.36, 0.62, 0.76) * wet * storm;
		}
	}
	COLOR = vec4(col, 1.0);
}

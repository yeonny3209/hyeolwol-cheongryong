shader_type canvas_item;
// 구역의 날씨와 앞쪽 안개를 화면 한 장에 그린다. 입자 하나하나를 노드로 만들지 않고, 화면을 칸으로 나눠
// 칸마다 입자 하나를 둔다. 칸 전체가 시간에 따라 흘러가므로 입자가 떨어지고 날리는 것처럼 보인다.
// kind: ZoneMood.Weather (0 없음, 1 대숲 잎, 2 사원 먼지, 3 눈, 4 바람, 5 동굴 물방울과 포자, 6 불티와 재)
render_mode unshaded;

uniform sampler2D noise_tex : repeat_enable, filter_linear;
// 화면 왼쪽 위의 월드 좌표. 입자가 세상에 붙어 있는 것처럼 카메라를 따라 밀린다.
uniform vec2 camera = vec2(0.0);
uniform float clock = 0.0;
uniform int kind = 0;
uniform float density = 1.0;
uniform float wind = 0.0;
uniform vec3 fog_col = vec3(1.0);
uniform float fog_amount = 0.0;
// 화면 높이 비율. 이 아래로 갈수록 앞 안개가 짙다 (0이면 화면 전체에 고르게)
uniform float fog_low = 0.6;

const vec2 RES = vec2(640.0, 360.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x / 2.0 + a.y * a.y * 0.75);
}

float bayer4(vec2 a) {
	return bayer2(0.5 * a) * 0.25 + bayer2(a);
}

// 앞의 것(color, alpha)을 아래 것 위에 겹친다. 안개 빛깔이 입자 색에 섞여 들지 않게 알파로 나눠 합친다.
vec4 over(vec4 below, vec3 color, float alpha) {
	float a = alpha + below.a * (1.0 - alpha);
	vec3 rgb = (color * alpha + below.rgb * below.a * (1.0 - alpha)) / max(a, 0.001);
	return vec4(rgb, a);
}

// 입자 한 겹. 칸(cell)마다 입자 하나가 chance 확률로 있다. 반환: x=입자 위인가(0/1), y=입자의 무작위값, z=칸 안 상대 위치(가로)
// velocity는 초당 px, parallax는 카메라를 따라가는 정도(1이면 세상에 붙어 있음, 1보다 크면 화면 앞쪽).
vec3 particle(vec2 px, vec2 cell, vec2 velocity, float parallax, vec2 size, float sway, float chance, float seed, float spin) {
	vec2 p = px + camera * parallax - velocity * clock;
	vec2 id = floor(p / cell);
	vec2 local = p - id * cell;
	float r = hash(id + seed);
	if (r > chance) {
		return vec3(0.0);
	}
	float r2 = hash(id + seed + 7.7);
	vec2 margin = size + vec2(sway + 1.0, 1.0);
	vec2 center = margin + vec2(hash(id + seed + 3.1), hash(id + seed + 5.3)) * max(cell - margin * 2.0, vec2(0.0));
	center.x += sin(clock * (1.0 + r2 * 1.5) + r * 40.0) * sway;
	vec2 d = local - center;
	if (spin > 0.0) {
		// 잎처럼 빙글빙글 돈다
		float a = clock * spin * (0.5 + r2) + r * 6.28;
		d = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d;
	}
	vec2 q = d / max(size, vec2(0.5));
	return vec3(step(dot(q, q), 1.0), r2, local.x / cell.x);
}

void fragment() {
	vec2 px = floor(UV * RES) + 0.5;
	float dither = bayer4(px);
	vec4 col = vec4(fog_col, 0.0);

	if (fog_amount > 0.0) {
		vec2 fog_uv = (px + camera * 1.1) / vec2(380.0, 150.0) + vec2(-clock * (0.008 + wind * 0.035), 0.0);
		float fog = texture(noise_tex, fog_uv).r * 0.6 + texture(noise_tex, fog_uv * 2.3 + vec2(clock * 0.01, 0.3)).r * 0.4;
		fog = smoothstep(0.42, 0.82, fog);
		float low = fog_low > 0.0 ? smoothstep(fog_low * RES.y - 90.0, RES.y + 20.0, px.y) : 1.0;
		col.a = floor(fog * low * 6.0 + dither) / 6.0 * fog_amount;
	}

	vec3 hit;
	float twinkle;
	if (kind == 1) {
		// 새벽 대숲: 떠도는 꽃가루와 이슬빛, 천천히 떨어지는 댓잎
		hit = particle(px, vec2(26.0), vec2(wind * 8.0 + 2.0, -3.0), 0.9, vec2(0.5), 3.0, 0.22 * density, 1.0, 0.0);
		twinkle = 0.55 + 0.45 * sin(clock * 2.3 + hit.y * 30.0);
		col = over(col, vec3(1.0, 0.93, 0.70), hit.x * twinkle * 0.8);
		hit = particle(px, vec2(70.0), vec2(wind * 40.0 + 9.0, 20.0), 1.2, vec2(2.5, 0.8), 6.0, 0.12 * density, 4.0, 1.6);
		col = over(col, mix(vec3(0.22, 0.34, 0.18), vec3(0.46, 0.60, 0.30), hit.y), hit.x);
	} else if (kind == 2) {
		// 노을 사원: 햇빛에 반짝이는 먼지, 드문드문 날리는 재
		hit = particle(px, vec2(20.0), vec2(wind * 6.0 + 2.0, -1.5), 0.8, vec2(0.5), 4.0, 0.28 * density, 2.0, 0.0);
		twinkle = 0.4 + 0.6 * sin(clock * 1.7 + hit.y * 30.0);
		col = over(col, vec3(1.0, 0.78, 0.48), hit.x * twinkle * 0.75);
		hit = particle(px, vec2(80.0), vec2(wind * 20.0 + 6.0, 12.0), 1.15, vec2(1.2, 0.7), 5.0, 0.10 * density, 5.0, 1.2);
		col = over(col, vec3(0.30, 0.20, 0.22), hit.x * 0.9);
	} else if (kind == 3) {
		// 눈: 먼 눈은 작고 느리며, 가까운 눈은 크고 빠르다. 바람에 비스듬히 흐른다.
		hit = particle(px, vec2(10.0), vec2(wind * 20.0, 16.0), 0.6, vec2(0.5), 1.5, 0.34 * density, 3.0, 0.0);
		col = over(col, vec3(0.86, 0.90, 0.96), hit.x * 0.7);
		hit = particle(px, vec2(17.0), vec2(wind * 36.0, 30.0), 1.0, vec2(0.9), 2.5, 0.4 * density, 6.0, 0.0);
		col = over(col, vec3(0.94, 0.96, 1.0), hit.x * 0.85);
		hit = particle(px, vec2(36.0), vec2(wind * 60.0, 52.0), 1.35, vec2(1.6), 4.0, 0.32 * density, 9.0, 0.0);
		col = over(col, vec3(1.0, 1.0, 1.0), hit.x * 0.9);
	} else if (kind == 4) {
		// 안개 협곡: 거센 바람결과 날려 가는 잎
		vec3 streak = particle(px, vec2(96.0, 12.0), vec2(230.0 * wind + 40.0, 0.0), 1.1, vec2(22.0, 0.5), 0.0, 0.22 * density, 7.0, 0.0);
		float fade = 1.0 - abs(streak.z - 0.5) * 2.0;
		col = over(col, vec3(0.98, 0.98, 0.94), streak.x * 0.35 * smoothstep(0.0, 0.5, fade));
		hit = particle(px, vec2(64.0), vec2(150.0 * wind + 20.0, 26.0), 1.25, vec2(2.2, 0.8), 6.0, 0.08 * density, 8.0, 3.0);
		col = over(col, mix(vec3(0.20, 0.22, 0.16), vec3(0.42, 0.40, 0.26), hit.y), hit.x);
	} else if (kind == 5) {
		// 동굴: 천장에서 떨어지는 물방울 줄기와 천천히 떠오르는 빛 포자
		hit = particle(px, vec2(46.0, 110.0), vec2(0.0, 170.0), 1.0, vec2(0.5, 3.0), 0.0, 0.2 * density, 10.0, 0.0);
		col = over(col, vec3(0.62, 0.90, 1.0), hit.x * 0.6);
		hit = particle(px, vec2(28.0), vec2(0.0, -7.0), 0.85, vec2(0.7), 5.0, 0.24 * density, 11.0, 0.0);
		twinkle = 0.5 + 0.5 * sin(clock * 1.4 + hit.y * 30.0);
		col = over(col, vec3(0.45, 1.0, 0.92), hit.x * twinkle * 0.85);
	} else if (kind == 6) {
		// 핏빛 달밤: 솟아오르는 불티, 떨어지는 잿조각
		hit = particle(px, vec2(30.0), vec2(wind * 10.0, -28.0), 1.0, vec2(0.7), 5.0, 0.3 * density, 12.0, 0.0);
		twinkle = 0.5 + 0.5 * sin(clock * 6.0 + hit.y * 40.0);
		col = over(col, vec3(1.0, mix(0.32, 0.62, twinkle), 0.18), hit.x * (0.55 + 0.45 * twinkle));
		hit = particle(px, vec2(24.0), vec2(wind * 12.0, 12.0), 0.8, vec2(0.8, 0.6), 3.0, 0.22 * density, 13.0, 1.0);
		col = over(col, vec3(0.16, 0.10, 0.11), hit.x * 0.85);
	}
	COLOR = col;
}

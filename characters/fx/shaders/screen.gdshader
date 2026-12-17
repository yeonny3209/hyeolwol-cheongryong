shader_type canvas_item;
// 화면 전체 후처리. 월드를 다 그린 뒤 HUD 아래에서 한 번만 돈다.
render_mode unshaded;

const int MAX_SHOCKS = 4;
// 연출 빛 8개 + 방의 빛 8개 (ScreenFx.MAX_LIGHTS + MAX_AMBIENT)
const int MAX_LIGHTS = 16;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec2 resolution = vec2(640.0, 360.0);

// 충격파: xy 중심(px), z 반지름(px), w 밀어내는 세기(px)
uniform vec4 shocks[4];
uniform float shock_widths[4];

// 조명: xy 중심(px), z 반지름(px), w 세기. 엔진의 2D 조명 대신 여기서 한 번에 계산한다.
uniform vec4 lights[16];
uniform vec3 light_colors[16];

uniform vec2 focus = vec2(320.0, 180.0);
uniform float chroma = 0.0;      // 색이 갈라지는 거리(px)
uniform vec3 split_tint = vec3(1.0, 0.10, 0.16);
uniform float zoom_blur = 0.0;   // 중심으로 빨려 드는 번짐 (0~1)
uniform float impact = 0.0;      // 한 컷 반전 (0~1)
uniform float darken = 0.0;      // 중심만 남기고 어둡게 (0~1)
uniform float awaken = 0.0;      // 각성 색감 (0~1)
uniform vec4 flash : source_color = vec4(0.0);
uniform float bloom = 0.70;
uniform vec4 edge_cut = vec4(0.0);
uniform float edge_power = 0.0;

// 구역의 시간대 색보정 (ZoneMood): 어두운 곳과 밝은 곳에 따로 색을 얹고, 채도와 대비를 조금 바꾼다
uniform vec3 grade_shadow = vec3(0.0);
uniform vec3 grade_light = vec3(0.0);
uniform float grade_saturation = 1.0;
uniform float grade_contrast = 1.0;
// 화면 가장자리: 어두운 구역은 먹으로, 밝은 구역은 종이 빛으로 번진다. 가장자리 모양은 잡음으로 흔들어 붓으로 칠한 듯 보이게 한다.
uniform vec3 edge_color = vec3(0.0);
uniform float edge_amount = 0.32;
// 종이 결 (수묵화 느낌). 아주 옅게만 얹는다.
uniform float paper = 0.0;

// 컨셉마다 다른 색 (ConceptLook). 기본값은 혈월이다.
uniform vec3 ink_color = vec3(0.035, 0.0, 0.015);
uniform vec3 paper_color = vec3(1.0, 0.95, 0.91);
uniform vec3 accent_color = vec3(0.86, 0.02, 0.07);
uniform vec3 awaken_tone = vec3(1.15, 0.62, 0.66);
uniform vec3 awaken_gain = vec3(1.06, 0.92, 0.94);
uniform vec3 awaken_edge = vec3(0.20, 0.0, 0.015);
// 한 컷 반전에서 강조색으로 남길 쪽. 0이면 붉은 것, 1이면 푸른 것.
uniform float azure : hint_range(0.0, 1.0) = 0.0;

vec2 shock_offset(vec2 px) {
	vec2 total = vec2(0.0);
	for (int i = 0; i < MAX_SHOCKS; i++) {
		if (shocks[i].w == 0.0) {
			continue;
		}
		vec2 away = px - shocks[i].xy;
		float dist = length(away);
		float band = max(1.0 - abs(dist - shocks[i].z) / max(shock_widths[i], 1.0), 0.0);
		total -= away / max(dist, 0.001) * band * band * shocks[i].w;
	}
	return total;
}

// 픽셀 중심으로 맞춰 읽어 왜곡 중에도 도트가 흐려지지 않게 한다
vec3 read(vec2 px) {
	return textureLod(screen_tex, (floor(px) + 0.5) / resolution, 0.0).rgb;
}

// 색을 R, G, B로 가르면 흰 날에서 무지개가 생겨 검정과 빨강의 화면이 깨진다. 그래서 한 가지 색으로만 번져 나가게 한다.
vec3 read_split(vec2 px, vec2 split) {
	vec3 col = read(px);
	if (dot(split, split) < 0.25) {
		return col;
	}
	return max(col, max(read(px + split), read(px - split)) * split_tint);
}

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x / 2.0 + a.y * a.y * 0.75);
}

float bayer4(vec2 a) {
	return bayer2(0.5 * a) * 0.25 + bayer2(a);
}

// 빛이 닿은 곳은 원래 색에 곱해 밝힌다. 도트 그림에 맞게 세기를 몇 단계로 끊는다.
vec3 relight(vec3 col, vec2 px) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < MAX_LIGHTS; i++) {
		if (lights[i].w <= 0.0) {
			continue;
		}
		vec2 d = (px - lights[i].xy) / lights[i].z;
		float near = max(1.0 - dot(d, d), 0.0);
		near = floor(near * near * near * 10.0 + bayer4(px)) / 10.0;
		sum += light_colors[i] * near * lights[i].w;
	}
	// 이미 빛나는 연출까지 밝히면 하얗게 타 버리므로 어두운 지형과 몸에만 빛이 얹히게 한다
	float room = 1.0 - smoothstep(0.22, 0.75, max(col.r, max(col.g, col.b)));
	// 먹색에는 빛이 얹히지 않는다. 그래야 주인공과 산이 물든 안개 앞의 검은 윤곽으로 남는다.
	room *= smoothstep(0.035, 0.125, dot(col, vec3(0.35, 0.45, 0.20)));
	// 조명이 여러 개 겹쳐도 화면이 한 가지 색으로 타지 않게 더해지는 양에 윗선을 둔다
	return col + min((col * 2.2 + 0.02) * sum, vec3(0.46)) * room;
}

vec3 bloom_light(vec2 uv) {
	vec3 wide = textureLod(screen_tex, uv, 2.0).rgb * 0.45;
	wide += textureLod(screen_tex, uv, 3.0).rgb * 0.35;
	wide += textureLod(screen_tex, uv, 4.0).rgb * 0.30;
	// 붉은 면까지 번지면 화면이 평평한 빨강으로 뭉개진다. 밝기로 재서 하얗게 달아오른 날 주변만 번지게 한다.
	float l = dot(wide, vec3(0.42, 0.40, 0.18));
	return wide * smoothstep(0.34, 0.90, l);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec3 grade_mood(vec3 col) {
	float l = dot(col, vec3(0.30, 0.55, 0.15));
	col = mix(vec3(l), col, grade_saturation);
	col = (col - 0.5) * grade_contrast + 0.5;
	col += grade_shadow * (1.0 - smoothstep(0.0, 0.45, l)) + grade_light * smoothstep(0.35, 1.0, l);
	return max(col, vec3(0.0));
}

// 종이 결: 가로세로로 늘인 잡음은 섬유, 화소마다 다른 값은 종이의 잔 티끌이다
vec3 paper_grain(vec3 col, vec2 px) {
	float fiber = texture(noise_tex, px / vec2(6.0, 53.0)).r + texture(noise_tex, px / vec2(47.0, 5.0) + 0.37).r;
	float speck = hash(floor(px));
	return col * (1.0 + ((fiber - 1.0) * 0.045 + (speck - 0.5) * 0.03) * paper);
}

vec3 grade_awaken(vec3 col) {
	float l = dot(col, vec3(0.30, 0.55, 0.15));
	return mix(col, l * awaken_tone, 0.42) * awaken_gain;
}

// raw는 조명, 번짐, 어둡기를 먹이기 전의 색. 물든 안개까지 먹으로 잡히면 달 둘레에 검은 얼룩이 생긴다.
vec3 grade_impact(vec3 raw) {
	float l = dot(raw, vec3(0.35, 0.5, 0.15));
	float accent = mix(raw.r - max(raw.g, raw.b), min(raw.b, raw.g + 0.35) - raw.r, azure);
	// 밝은 것은 검게 뒤집고 먹은 검은 채로 둔다. 밤하늘도 어둡지만 푸른 기가 남아 있어 먹과 구분된다.
	float brush = step(max(raw.g, raw.b), 0.030) * step(raw.r, 0.16) * (1.0 - awaken);
	vec3 ink = mix(paper_color, ink_color, max(step(0.22, l), brush));
	return mix(ink, accent_color, step(0.40, accent));
}

void fragment() {
	vec2 px = SCREEN_UV * resolution;
	vec2 from_focus = px - focus;
	float reach = length(from_focus) / resolution.x;
	vec2 bent = px + shock_offset(px);
	vec2 split = normalize(from_focus + vec2(0.001)) * chroma * smoothstep(0.0, 0.35, reach);
	vec3 raw = read(bent);
	vec3 col = read_split(bent, split);

	if (zoom_blur > 0.001) {
		vec3 streak = col;
		for (int i = 1; i <= 5; i++) {
			streak += read(bent - from_focus * zoom_blur * 0.035 * float(i));
		}
		col = mix(col, streak / 6.0, min(zoom_blur * 1.4, 1.0) * smoothstep(0.04, 0.22, reach));
	}

	col = relight(col, floor(bent));
	col += bloom_light(bent / resolution) * bloom * (1.0 - clamp(col, 0.0, 1.0) * 0.85);

	col = grade_mood(col);
	col = paper_grain(col, px);

	vec2 centered = SCREEN_UV - 0.5;
	float wash = texture(noise_tex, SCREEN_UV * vec2(1.7, 0.95) + vec2(0.13, 0.41)).r;
	float edge = smoothstep(0.26 + wash * 0.14, 0.86, length(centered * vec2(1.0, 0.82)));
	if (awaken > 0.001) {
		col = mix(col, grade_awaken(col), awaken);
		col = mix(col, awaken_edge, edge * 0.55 * awaken);
	}
	col = mix(col, edge_color, edge * edge_amount);

	// 타격축 뒤편의 여백만 잠깐 눌러 준다. 밝은 예고선이나 HUD는 어둡게 하지 않는다.
	if (edge_power > 0.001) {
		vec2 delta = px - edge_cut.xy;
		float along = dot(delta, edge_cut.zw);
		float across = dot(delta, vec2(-edge_cut.w, edge_cut.z));
		float margin = smoothstep(44.0, 270.0, length(vec2(along, across * 1.32)));
		float protect = 1.0 - smoothstep(0.33, 0.74, max(col.r, max(col.g, col.b)));
		float fibers = texture(noise_tex, vec2(along * 0.0028, across * 0.073)).r;
		float stroke = smoothstep(0.59, 0.73, fibers) * smoothstep(0.3, 0.64, edge);
		col = mix(col, ink_color, protect * margin * edge_power * (0.29 + stroke * 0.21));
		col += accent_color * edge_power * stroke * 0.055;
	}

	float spot = smoothstep(0.05, 0.34, reach);
	col = mix(col, ink_color * 0.85, darken * spot);

	col = mix(col, grade_impact(raw), impact);
	col = mix(col, flash.rgb, flash.a);
	COLOR = vec4(col, 1.0);
}

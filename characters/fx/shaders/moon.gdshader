shader_type canvas_item;
// 붉은 달. 위상(그믐에서 보름)과 크기를 정해 궤적, 폭발, 각성의 후광에 두루 쓴다.
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

uniform float radius = 20.0;
uniform vec2 scale_range = vec2(1.0);
// 시작 위상과 끝 위상 (0 그믐, 0.5 반달, 1 보름)
uniform vec2 phase = vec2(1.0);
uniform float tilt = 0.0;
uniform float corona = 9.0;
uniform float glow_power = 0.7;
// 이 시점부터 부서지기 시작한다
uniform float break_at = 0.35;
// 금이 간 정도. 금은 빛으로 새어 나온다.
uniform vec2 crack = vec2(0.0);
// 빛나지 않는 쪽을 덮는 먹의 진하기
uniform float shade = 0.75;
uniform float opacity = 1.0;
// 빛을 받는 가장자리가 하얗게 타기 시작하는 시점. R은 반전 컷이 끝날 때까지 온전한 붉은 원으로 둔다.
uniform float limb_from = -1.0;

vec2 cell_point(vec2 cell) {
	return cell + vec2(hash1(dot(cell, vec2(12.9, 78.2)) + seed), hash1(dot(cell, vec2(39.3, 11.1)) + seed * 2.0));
}

// 가장 가까운 두 조각까지 거리의 차. 0에 가까우면 조각과 조각 사이, 곧 금이다.
float seam(vec2 p) {
	vec2 base = floor(p);
	float first = 9.0;
	float second = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			float dist = length(cell_point(base + vec2(float(x), float(y))) - p);
			if (dist < first) {
				second = first;
				first = dist;
			} else {
				second = min(second, dist);
			}
		}
	}
	return second - first;
}

void fragment() {
	vec2 px = floor(UV * half_size * 2.0) + 0.5 - half_size;
	float size = radius * mix(scale_range.x, scale_range.y, ease_out(progress, 3.0));
	float c = cos(tilt);
	float s = sin(tilt);
	vec2 q = mat2(vec2(c, -s), vec2(s, c)) * px / max(size, 0.5);
	float r = length(q);
	float disc = step(r, 1.0);
	float late = clamp((progress - break_at) / max(1.0 - break_at, 0.001), 0.0, 1.0);

	float p = mix(phase.x, phase.y, progress);
	float lit = step(sqrt(max(1.0 - q.y * q.y, 0.0)) * (1.0 - 2.0 * p), q.x) * disc;
	float sea = noise_at(q * 0.17) * 0.65 + noise_at(q * 0.46 + 0.3) * 0.35;
	float ball = sqrt(max(1.0 - r * r, 0.0));
	float t = 0.58 + ball * 0.16 - smoothstep(0.44, 0.66, sea) * 0.26;
	// 빛을 받는 가장자리는 하얗게 탄다
	t += smoothstep(0.80, 0.98, r) * 0.42 * smoothstep(-0.3, 0.6, q.x) * smoothstep(limb_from, limb_from + 0.06, progress);

	float broken = mix(crack.x, crack.y, progress);
	if (broken > 0.001) {
		float gap = seam(q * 2.3 + 5.0);
		t = mix(t, 1.1, (1.0 - smoothstep(0.0, 0.16 * broken + 0.02, gap)) * min(broken * 1.6, 1.0));
	}
	float crumble = step(late * 1.1 - 0.06, noise_at(q * 0.30 + 0.6));
	float face = lit * crumble;
	float dark = disc * (1.0 - lit) * shade * crumble;
	float fade = 1.0 - smoothstep(0.55, 1.0, late);
	float halo = exp(-max(r - 1.0, 0.0) * size / corona) * (0.25 + 0.75 * p);
	float inner_glow = disc * 0.10;
	vec3 glow = c_mid * (halo * (1.0 - disc) + inner_glow) * glow_power * (1.0 - late) * edge_fade(px);
	float alpha = max(face, dark) * fade;
	vec3 col = mix(c_ink, heat(t, px), face);
	COLOR = vec4(col * alpha + glow, alpha) * opacity;
}

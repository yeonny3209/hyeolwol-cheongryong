shader_type canvas_item;
// 한 줄로 그어진 베인 자국. 나타나는 순간 끝까지 그어져 있고, 실처럼 가늘어지다 끊어진다.
render_mode unshaded, blend_premul_alpha;
#include "res://characters/fx/shaders/fx_common.gdshaderinc"

// 가운데에서 가장 굵은 곳의 두께(px)
uniform float thickness = 7.0;

void fragment() {
	vec2 px = floor(UV * half_size * 2.0) + 0.5 - half_size;
	float along = abs(px.x) / half_size.x;
	float shut = pow(1.0 - progress, 2.2);
	float width = thickness * 0.5 * pow(max(1.0 - along, 0.0), 1.25) * shut + 0.35;
	float dist = abs(px.y + (noise_at(vec2(px.x * 0.004, 0.3)) - 0.5) * 3.0 * (1.0 - along));
	float alive = step(along, 1.0) * step(progress * 1.15 - 0.25, hash1(floor(px.x * 0.34) + seed * 50.0));
	float blade = (1.0 - step(width, dist)) * alive;
	float rim = (1.0 - step(width + 1.6 * shut + 0.2, dist)) * alive * (1.0 - smoothstep(0.75, 1.0, along));
	float glow = exp(-max(dist - width, 0.0) / (1.2 + 3.6 * shut)) * (1.0 - along) * (1.0 - along) * shut;
	float t = 1.10 - dist / max(width, 0.5) * 0.42 - progress * 0.30;
	vec3 col = mix(c_ink, heat(t, px), blade);
	float alpha = max(blade, rim * 0.9) * (1.0 - smoothstep(0.85, 1.0, progress));
	COLOR = vec4(col * alpha + mix(c_mid, c_bright, 0.35) * glow * 0.9 * edge_fade(px), alpha);
}

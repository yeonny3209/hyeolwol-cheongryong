shader_type canvas_item;
// 피격 방향으로 짧게 흐르는 빛. 도형의 원래 색을 남겨 공격 예고와 자세를 읽을 수 있게 한다.
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float sweep = 0.0;
uniform float side = 1.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.95, 0.92, 1.0);
varying vec2 body_point;

void vertex() {
	body_point = VERTEX;
}

void fragment() {
	if (amount > 0.0) {
		float x = side * body_point.x + (body_point.y + 20.0) * 0.32;
		float glint = 1.0 - smoothstep(1.25, 6.0, abs(x - sweep));
		vec3 tint = mix(flash_color.rgb, vec3(1.0), glint * 0.6);
		COLOR.rgb = mix(COLOR.rgb, tint, amount * (0.48 + 0.52 * glint));
	}
}

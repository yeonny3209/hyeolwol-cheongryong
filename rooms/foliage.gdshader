shader_type canvas_item;
// 풀과 잎이 바람에 흔들리고 주인공이 지나가면 옆으로 눕는다.
// UV.y는 꼭짓점이 밑동에서 얼마나 높은가(px)다. 밑동(0)은 움직이지 않고 높을수록 크게 흔들린다.

uniform float clock = 0.0;
// 바람 세기 (ZoneMood.wind). 세면 한쪽으로 눕고 더 크게 흔들린다.
uniform float wind = 0.0;
// 주인공 발 자리(월드)와 밀어내는 세기(0~1)
uniform vec2 push_at = vec2(-99999.0);
uniform float push_power = 0.0;

const float SWAY_PER_PX = 0.35;
const float PUSH_REACH = 60.0;
const float PUSH_HEIGHT = 14.0;

void vertex() {
	if (UV.y > 0.0) {
		vec2 world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
		float sway = sin(clock * 1.6 + world.x * 0.07) * 0.55 + sin(clock * 2.7 + world.x * 0.19) * 0.25;
		sway = sway * (0.5 + wind * 0.6) + wind * 0.8;
		float dx = world.x - push_at.x;
		float near = exp(-dx * dx / PUSH_REACH) * step(abs(world.y - push_at.y), PUSH_HEIGHT);
		sway += sign(dx) * near * push_power * 2.2;
		VERTEX.x += sway * UV.y * SWAY_PER_PX;
	}
}

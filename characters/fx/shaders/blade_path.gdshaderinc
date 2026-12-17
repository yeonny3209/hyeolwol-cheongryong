// 손과 같은 시간축을 쓴다. 실제 적중 틱에서 접촉각을 지나며 정지 뒤에만 나머지 호가 그려진다.
uniform float contact_angle = 0.0;
uniform float windup = 0.3;
uniform float follow_end = 0.0;
uniform float swing_power = 1.7;
uniform float swing_weight = 0.0;
uniform float hit_weight = 0.0;

// 판정 후에만 갈라지는 두 번째 붓끝. 폭은 각도에 따라 열리고 끝에서 본래 칼날과 만난다.
float brush_echo(float depth, float v, float late, float grain, float sign_dir) {
	float phase = (v - 0.12) / 0.87;
	float taper = max(0.0, 4.0 * phase * (1.0 - phase));
	float lifted = sign_dir * (2.2 + (4.0 + late * 7.0) * swing_weight + grain * 3.0) * taper;
	float dist = abs(depth - lifted);
	float ink = 1.0 - smoothstep(0.28, 0.60 + 1.52 * taper * swing_weight, dist);
	return ink * taper * (1.0 - late) * hit_weight;
}

float blade_head(float span) {
	// 같은 셰이더를 쓰는 적은 별도의 검끝 접촉 자세가 없다.
	if (follow_end <= sweep_end) {
		return pow(clamp(progress / sweep_end, 0.0, 1.0), 1.8);
	}
	float impact = clamp((contact_angle - angle_from) / span, 0.0, 1.0);
	float swing = clamp((progress / sweep_end - windup) / (1.0 - windup), 0.0, 1.0);
	float follow = smoothstep(sweep_end, follow_end, progress);
	return mix(impact * pow(swing, swing_power), 1.0, follow);
}

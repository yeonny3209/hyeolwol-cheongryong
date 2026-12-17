shader_type canvas_item;
// 잔영. 먹빛 몸에 달아오른 테두리를 두르고, 잡음을 따라 가로로 타들어 간다.
render_mode unshaded, blend_premul_alpha;

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float progress = 0.0;
uniform float seed = 0.0;
uniform vec4 tint : source_color = vec4(0.95, 0.12, 0.2, 0.8);
// 베인 선: xy 법선, z 중심에서의 거리, w 남길 쪽(+1, -1). w가 0이면 자르지 않는다.
uniform vec4 cut = vec4(0.0);

// 1이면 먹빛 몸, 0이면 tint 색의 몸
uniform float inked = 1.0;
// 가장 밝은 곳과 타들어 가는 가장자리의 색. 컨셉마다 다르다. (ConceptLook)
uniform vec3 light_color = vec3(1.0, 0.80, 0.72);
uniform vec3 ember_color = vec3(1.0, 0.62, 0.42);

varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float side = dot(local, cut.xy) - cut.z;
	if (cut.w != 0.0 && side * cut.w < 0.0) {
		discard;
	}
	// 테두리로 그린 조각은 알파를 절반으로 넣어 구분한다 (AfterImage.RIM_MARK)
	bool rim = COLOR.a < 0.75;
	float light = dot(COLOR.rgb, vec3(0.42, 0.40, 0.18));
	float grain = texture(noise_tex, local * 0.019 + vec2(seed * 5.3, seed * 2.1)).r;
	grain = mix(grain, texture(noise_tex, local * vec2(0.010, 0.070) + seed).r, 0.60);
	// 처음 한동안은 구멍 없이 또렷한 윤곽으로 남아야 잔영으로 읽힌다
	float left = grain - mix(-0.02, 0.84, smoothstep(0.08, 1.0, progress));
	if (left < 0.0) {
		discard;
	}
	vec3 body = mix(tint.rgb, tint.rgb * 1.6, smoothstep(0.08, 0.19, light)) * mix(0.42, 0.08, inked);
	body = mix(body, tint.rgb * 0.88, smoothstep(0.22, 0.34, light));
	body = mix(body, light_color, smoothstep(0.60, 0.85, light) * 0.8);
	body = rim ? tint.rgb * 1.1 + 0.06 : body;
	float ember = (1.0 - smoothstep(0.0, 0.10, left)) * smoothstep(0.02, 0.2, progress);
	body = mix(body, ember_color, ember);
	if (cut.w != 0.0) {
		body = mix(body, vec3(1.0, 0.95, 0.9), 1.0 - smoothstep(0.0, 2.0, abs(side)));
	}
	// 먹빛 몸이 비치면 뒤에 깔린 붉은 테두리가 배어 나와 온통 붉어진다. 그래서 옅어지지 않고 타서만 사라지게 한다.
	float alpha = mix(tint.a * (1.0 - progress * progress) * 0.92, 1.0, inked);
	// 손과 금속은 남기고 어두운 면은 먼저 걷어 뒤의 실제 몸을 드러낸다.
	if (inked < 0.5) {
		float steel = smoothstep(0.47, 0.81, light);
		alpha *= mix(0.75 - progress * 0.35, 1.0, steel);
		body += light_color * steel * (1.0 - progress) * 0.37;
	}
	COLOR = vec4(body * alpha, alpha);
}

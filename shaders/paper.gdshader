shader_type canvas_item;

// Arka plan: lifli, hafif lekeli, katlanma izleri olan eski kağıt.
uniform vec4 paper_color : source_color = vec4(0.93, 0.89, 0.80, 1.0);
uniform float grain = 0.07;
uniform float fold_strength = 0.06;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(a, b, u.x) + (c - a) * u.y * (1.0 - u.x) + (d - b) * u.x * u.y;
}

void fragment() {
	vec2 uv = UV;
	vec2 px = FRAGCOORD.xy;
	float fine = noise(px * 0.9);
	float blotch = noise(px * 0.012);
	float fibers = noise(vec2(px.x * 0.02, px.y * 0.7));
	vec3 col = paper_color.rgb;
	col -= grain * (fine - 0.5);
	col -= 0.05 * (blotch - 0.5);
	col -= 0.025 * fibers;

	// katlanma izleri: bir dikey, iki yatay
	float fold = smoothstep(0.004, 0.0, abs(uv.x - 0.5));
	fold += smoothstep(0.003, 0.0, abs(uv.y - 0.34)) * 0.7;
	fold += smoothstep(0.003, 0.0, abs(uv.y - 0.67)) * 0.7;
	col -= fold * fold_strength;
	// katın bir yanı hafif aydınlık
	col += smoothstep(0.0, 0.02, uv.x - 0.5) * smoothstep(0.06, 0.02, uv.x - 0.5) * 0.02;

	float vig = smoothstep(0.95, 0.35, distance(uv, vec2(0.5)));
	col *= mix(0.82, 1.0, vig);
	COLOR = vec4(col, 1.0);
}

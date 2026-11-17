shader_type canvas_item;

// Arka plan: koyu renkli bir kağıdın origami için önceden katlanıp açılmış hâli.
// Üçgen kat yüzleri (her yüz biraz farklı ışık alır), kat çizgileri ve kağıt lifi.
uniform vec4 paper_color : source_color = vec4(0.16, 0.19, 0.29, 1.0);
uniform vec4 glow_color : source_color = vec4(0.30, 0.22, 0.32, 1.0);
uniform float grain = 0.035;
uniform float fold_strength = 0.05;
uniform float facet_size = 190.0;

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
	vec2 px = UV / SCREEN_PIXEL_SIZE;
	vec3 col = mix(paper_color.rgb, glow_color.rgb, smoothstep(0.0, 1.0, uv.x * 0.6 + uv.y * 0.5));

	// Üçgen ızgara: kareleri çaprazdan ikiye böl, komşu kareler ters çaprazı kullansın.
	vec2 g = px / facet_size;
	vec2 cell = floor(g);
	vec2 f = fract(g);
	float odd = mod(cell.x + cell.y, 2.0);
	float diag = mix(f.x + f.y - 1.0, f.x - f.y, odd);
	float side = step(0.0, diag);
	float shade = hash(cell * 1.7 + vec2(side * 13.0, odd * 5.0));
	col += (shade - 0.5) * fold_strength;

	// Kat çizgileri: hücre kenarları ve çapraz; bir yanı aydınlık, öbür yanı gölge.
	float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float crease = smoothstep(0.012, 0.0, edge) + smoothstep(0.012, 0.0, abs(diag) * 0.7071);
	col += crease * 0.035;
	col -= smoothstep(0.03, 0.012, abs(diag) * 0.7071 + 0.012 * side) * 0.012;

	float fine = noise(px * 0.9);
	float fibers = noise(vec2(px.x * 0.03, px.y * 0.8));
	col -= grain * (fine - 0.5);
	col -= 0.015 * fibers;

	float vig = smoothstep(1.0, 0.35, distance(uv, vec2(0.5)));
	col *= mix(0.72, 1.0, vig);
	COLOR = vec4(col, 1.0);
}

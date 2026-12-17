shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
varying vec2 point;

void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	// 50 model mm per cell in the tabletop frame.
	vec2 cells = point / 0.05;
	vec2 edge = abs(fract(cells + 0.5) - 0.5) / max(fwidth(cells), vec2(0.0001));
	float grid = (1.0 - smoothstep(0.0, 0.85, min(edge.x, edge.y)));
	float radius = length(point);
	grid *= smoothstep(0.13, 0.28, radius) * (1.0 - smoothstep(0.40, 0.75, radius));
	vec3 paper = mix(vec3(0.966, 0.964, 0.932), vec3(0.860, 0.893, 0.863), smoothstep(0.12, 0.79, radius));
	ALBEDO = paper - grid * vec3(0.055, 0.041, 0.040);
}

void light() {
	DIFFUSE_LIGHT += vec3(0.67 + 0.33 * ATTENUATION);
}

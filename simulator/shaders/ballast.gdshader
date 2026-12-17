shader_type spatial;
render_mode specular_disabled;
uniform float stone_size = 0.047619;
uniform vec3 base = vec3(0.45,0.43,0.40);
varying vec3 world_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}
float grain(vec2 p) {
	vec3 h = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}
void fragment() {
	vec2 uv = world_pos.xz / stone_size;
	float first = 4.0;
	float second = 4.0;
	float grey = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 cell = floor(uv) + vec2(float(i),float(j));
			vec2 seed = cell + vec2(grain(cell),grain(cell+17.23));
			float d = dot(seed-uv,seed-uv);
			if (d < first) {
				second = first;
				first = d;
				grey = grain(cell+6.7);
			} else {
				second = min(second,d);
			}
		}
	}
	float detail = (grey-0.5)*0.28 + (smoothstep(0.0,0.2,second-first)-0.65)*0.16;
	float fade = 1.0 - smoothstep(0.4,1.8,length(fwidth(uv)));
	ALBEDO = base + detail*fade;
	ROUGHNESS = 1.;
}

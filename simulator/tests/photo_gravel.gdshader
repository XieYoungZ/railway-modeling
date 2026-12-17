shader_type spatial;
// Moulded ballast. Keep the grain continuous over the shoulder and lip.
uniform float stone_size = .075;
varying vec3 pos;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
float hash(vec2 p) {
	vec3 v = fract(p.xyx * vec3(.1031, .103, .0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}
void fragment() {
	vec2 uv = (pos.xz + vec2(.44,-.7) * pos.y) / stone_size;
	float d = 4.;
	float edge = 4.;
	float color = 0.;
	vec2 slope = vec2(0.);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 id = floor(uv) + vec2(float(x), float(y));
			vec2 v = uv - id - vec2(hash(id), hash(id+17.23));
			float dd = dot(v, v);
			if (dd < d) {
				edge = d;
				d = dd;
				slope = v;
				color = hash(id+6.7) - .5;
			} else {
				edge = min(edge, dd);
			}
		}
	}
	float fade = 1. - smoothstep(.32,1.6,length(fwidth(uv)));
	float cleft = smoothstep(.0, .12, edge - d);
	ALBEDO = vec3(.188,.186,.18) + fade * (vec3(.158,.148,.135) * color + (cleft-.7)*.072);
	vec3 normal = mat3(VIEW_MATRIX) * vec3(slope.x,0.,slope.y);
	NORMAL = normalize(NORMAL + normal * .53 * fade);
	ROUGHNESS = .88;
	SPECULAR = .24;
}

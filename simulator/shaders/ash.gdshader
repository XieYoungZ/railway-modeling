shader_type spatial;
render_mode specular_disabled;
varying vec3 pos;
void vertex() { pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float hash21(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.163, .117, .187));
	q += dot(q, q.yxz + 19.31);
	return fract((q.x + q.y) * q.z);
}
float noise(vec2 p) {
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	vec2 a = floor(p);
	return mix(mix(hash21(a), hash21(a+vec2(1.,0.)), f.x),
		mix(hash21(a+vec2(0.,1.)),hash21(a+vec2(1.,1.)), f.x), f.y);
}
void fragment() {
	vec2 uv = pos.xz;
	float base = noise(uv * vec2(.014,.09));
	float ripple = noise(uv * vec2(.043,.12));
	uv.y += base * 3. + ripple * .64;
	float band = noise(uv * vec2(.023,1.20));
	float fine = noise(uv * vec2(.31,7.))-.5;
	float fade = 1. - smoothstep(.05,.42,fwidth(uv.y));
	float t = clamp(.3 * base + band*.35 + .27*ripple + .115*fine*fade, 0., 1.);
	ALBEDO = mix(vec3(.76,.589,.384), vec3(.95,.828,.617), t);
	ROUGHNESS = .85;
}

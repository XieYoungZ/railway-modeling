shader_type spatial;
// Continuous quarter-sawn grain. Filter the small pores out at table scale.
varying vec3 pos;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}
float grain(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031, .1030, .0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float noise(vec2 p) {
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	vec2 a = floor(p);
	return mix(mix(grain(a), grain(a+vec2(1.,0.)), f.x),
		mix(grain(a+vec2(0.,1.)), grain(a+vec2(1.,1.)), f.x), f.y);
}
void fragment() {
	vec2 p = vec2(pos.x, pos.z - pos.y * .7);
	float burl = noise(p * vec2(.038, .13));
	p.y += 2.3 * noise(p * vec2(.012, .051)) + .42 * burl + .06 * noise(p * .33);
	float roll = noise(p * vec2(.013,.39));
	float ring = noise(p * vec2(.043,1.3));
	float mask = 1. - smoothstep(.09,.52,fwidth(p.y));
	float fibres = noise(p * vec2(.49, 10.)) - .5;
	float line = noise(p * vec2(.089, 4.6)) - .5;
	float pores = noise(p * vec2(2.8, 27.)) - .5;
	float value = .30 * roll + .33 * ring + .37 * burl + mask * (.26 * line + .2 * fibres + .13 * pores);
	ALBEDO = mix(vec3(.151, .061, .025), vec3(.448,.244,.107), value);
	ROUGHNESS = .53 + .14 * value + .04 * pores;
	SPECULAR = .22;
}

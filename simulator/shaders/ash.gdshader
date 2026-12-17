shader_type spatial;
render_mode specular_disabled;
uniform int terrain : hint_enum("Maple", "Grass", "Desert") = 0;
varying vec3 pos;
varying vec4 rim;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Only exterior edges fall to zero. The underside and fascia stay wood.
	rim = COLOR * vec4(242., 132., 242., 132.);
}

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
vec3 maple(vec2 uv) {
	float base = noise(uv * vec2(.014,.09));
	float ripple = noise(uv * vec2(.043,.12));
	uv.y += base * 3. + ripple * .64;
	float band = noise(uv * vec2(.023,1.20));
	float fine = noise(uv * vec2(.31,7.))-.5;
	float fade = 1. - smoothstep(.05,.42,fwidth(uv.y));
	float t = clamp(.3 * base + band*.35 + .27*ripple + .115*fine*fade, 0., 1.);
	return mix(vec3(.76,.589,.384), vec3(.95,.828,.617), t);
}

// Coordinate scales are in prototype metres. The broad variation survives
// the overhead view; resolve flock fibres and sand grains only up close.
vec3 grass(vec2 p, float pixel) {
	vec2 v = mat2(vec2(.8,.6),vec2(-.6,.8)) * p;
	float clump = mix(noise(v*.64),.5,smoothstep(.60,2.0,pixel));
	float mottling = mix(noise(p*.19),.5,smoothstep(2.,6.,pixel));
	float field = noise(v*vec2(.021,.032)+.35*mottling);
	float patches = .54*field + .28*noise(p*.067) + .12*mottling + .06*clump;
	vec3 tint = mix(vec3(.232,.351,.219),vec3(.428,.526,.284),smoothstep(.14,.70,patches));
	tint = mix(tint,vec3(.668,.596,.338),smoothstep(.59,.86,patches)*.76);
	float blade = noise(p * vec2(7.,3.3)+clump);
	float fleck = hash21(floor(v*9.));
	float close_up = 1.-smoothstep(.04,.28,pixel);
	float tufts = (clump-.5)*.058;
	float grain = (blade-.5)*.135*(1.-smoothstep(.085,.33,pixel)) + (fleck-.5)*.096*close_up;
	return tint + tufts + grain*vec3(1.,.94,.58);
}

vec3 desert(vec2 p, float pixel) {
	vec2 v = mat2(vec2(.917,-.399),vec2(.399,.917)) * p;
	float drift = noise(v*vec2(.018,.032));
	float dust = mix(noise(p*.33),.5,smoothstep(.9,3.,pixel));
	float wash = noise(v*vec2(.04,.096)+1.4*drift);
	float sand = .54*drift+.34*wash+.12*dust;
	vec3 tint = mix(vec3(.564,.261,.149),vec3(.879,.663,.409),smoothstep(.04,.90,sand));
	// Wind-carved ripples, with a narrower shaded flank and broken crests.
	float wave = (v.y + 1.42*noise(v*.21)+7.4*drift+.14*dust)*5.9;
	float ridge = sin(wave)+.3*sin(wave*2.);
	tint += vec3(.030,.031,.024)*ridge*smoothstep(.32,.75,wash)*(1.-smoothstep(.19,.56,pixel));
	float grit = hash21(floor(p*9.));
	float pebble = smoothstep(.74,.94,noise(v*4.2)) * (1.-smoothstep(.27,.63,wash));
	tint -= vec3(.24,.22,.16)*pebble*(1.-smoothstep(.10,.48,pixel));
	return tint + (grit-.5)*.095*(1.-smoothstep(.04,.23,pixel));
}

void fragment() {
	vec3 finish = maple(pos.xz);
	if (terrain != 0) {
		float pixel = max(.004,length(fwidth(pos.xz))*.65);
		float edge = min(min(rim.x,rim.y),min(rim.z,rim.w));
		float lip = clamp(pixel*.5,.03,.8);
		float cover = smoothstep(.85-lip,.85+lip,edge);
		vec3 cover_color = terrain == 1 ? grass(pos.xz,pixel) : desert(pos.xz,pixel);
		finish = mix(finish,cover_color,cover);
	}
	// Distances to the board joints, in metres. Fade subpixel seams at a distance.
	float joint = min(min(UV.x, UV.y), min(UV2.x, UV2.y));
	float pixel = max(fwidth(joint), .08);
	float seam = 1. - smoothstep(.025, .085 + pixel, joint);
	ALBEDO = finish * (1. - seam * min(.17, .072 / pixel));
	ROUGHNESS = .85;
}

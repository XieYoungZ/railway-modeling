shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
uniform vec3 tint : source_color = vec3(0.87,0.875,0.86);
uniform float curve = 0.0;
varying vec3 pos;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 p = pos.xz;
	vec2 pixels = max(fwidth(p), vec2(0.00001));
	vec2 grid = abs(fract(p-0.5)-0.5)/pixels;
	float line = (1.-smoothstep(0.,0.8,min(grid.x,grid.y))) * (1.-smoothstep(9.,25.,length(p)));
	float side = p.y + curve*dot(p,p)*0.5;
	float contact = (1.-smoothstep(1.8,2.46,abs(side))) * (1.-smoothstep(26.7,27.5,abs(p.x)));
	float studio = smoothstep(2.,22.,length(p));
	float dither = (fract(dot(FRAGCOORD.xy,vec2(0.754877,0.56984))) - 0.5) / 255.0;
	ALBEDO = vec3(dither) + tint * (0.92 + 0.08*studio - 0.06*line - 0.35*contact);
	ROUGHNESS = 1.;
}
void light() {
	DIFFUSE_LIGHT += vec3(1.) * (0.59 + 0.41 * ATTENUATION);
}

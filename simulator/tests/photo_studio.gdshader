shader_type sky;
// A neutral studio with a warm bounce card below and two banks of windows.
// Only used for reflections. Diffuse light and the background are independent.
void sky() {
	vec3 ray = EYEDIR;
	vec3 room = mix(vec3(.22,.134,.083), vec3(.30,.4,.52), smoothstep(-.48,.8,ray.y));
	vec2 uv = vec2(ray.z,ray.y) / max(abs(ray.x),.001);
	float pane = 1. - smoothstep(.65,.72,abs(uv.y-.55));
	pane *= 1. - smoothstep(1.45,1.49,abs(uv.x));
	pane *= smoothstep(.01,.027,abs(fract(uv.x * 1.32)-.5));
	vec3 window_light = ray.x > 0. ? vec3(2.8,3.2,3.9) : vec3(4.6,4.3,3.95);
	float softbox = smoothstep(.935,.993,dot(ray, normalize(vec3(-.4,.75,-.64))));
	COLOR = room * .5 + window_light * .32 * pane + vec3(.9) * softbox;
	if (!AT_CUBEMAP_PASS) {
		// Frosted upper windows on a dark wall beyond the table.
		float u = atan(ray.z, -ray.x);
		float x = fract((u+.96) * 4.9);
		float panes = smoothstep(.01,.07,x) * (1. - smoothstep(.91,.995,x));
		float horizon = smoothstep(.01,.025,ray.y + .031 * u);
		float daylight = 1. - smoothstep(-.195,.00,u);
		COLOR = mix(vec3(.037,.056,.061),vec3(.086,.068,.043),smoothstep(-.4,.48,u));
		COLOR += (vec3(.84,1.,1.18) * daylight + vec3(.042,.03,.018)) * horizon * panes;
	}
}

shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled, shadows_disabled;
uniform vec3 haut : source_color; uniform vec3 bas : source_color; uniform vec3 cs : source_color; uniform vec3 astre; uniform float nuit;
varying vec3 d;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
void vertex() { d = normalize(VERTEX); }
void fragment() {
	vec3 v = normalize(d); float y = max(v.y, 0.); vec3 c = mix(bas, haut, pow(smoothstep(0., .55, y), .7));
	float a = max(dot(v, astre), 0.); c += cs * (pow(a, 14.) * .35 * (1. - nuit) + pow(a, 90.) * .5);
	c = mix(c, mix(vec3(1., .94, .7), vec3(.85, .89, 1.), nuit), smoothstep(.9975, .9982, a));
	vec2 g = vec2(atan(v.z, v.x) * 38., v.y * 60.); float e = h(floor(g));
	ALBEDO = c + step(.965, e) * smoothstep(.16, .02, length(fract(g) - .5)) * nuit * smoothstep(.02, .2, y);
}

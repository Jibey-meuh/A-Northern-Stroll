shader_type spatial;
// Étoiles filantes (ciel.gd) : chaque trait repart d'un nouvel endroit à chaque tour. dense = part des traits allumés
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, blend_add, skip_vertex_transform;
uniform float ciel; uniform float dense; uniform float force; uniform float t; varying float f;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
void vertex() {
	float T = 2.6 + COLOR.g * 3.4, q = t / T + COLOR.b, n = floor(q), u = fract(q) * T / .9; vec2 g = vec2(n * .37 + COLOR.r * 91., n * .11 + 3.);
	float a = h(g), b = h(g + 1.7), on = step(COLOR.r, dense) * step(u, 1.); vec3 p, v; float e;
	if (ciel > .5) { float l = a * 6.2832; p = vec3(cos(l), .13 + b * .32, sin(l)) * 235.; v = vec3(-sin(l), -.55, cos(l)) * 60.; e = 1.3; }
	else { p = vec3(a * 20. - 13., 5. + b * 4., h(g + 5.1) * 16. - 11.); v = vec3(4.6, -3.4, 3.2); e = .07; }
	vec3 o = (MODELVIEW_MATRIX * vec4(p + v * (u - (1. - UV.x) * .45), 1.)).xyz, w = mat3(VIEW_MATRIX) * v;
	VERTEX = (o + normalize(cross(w, o)) * (UV.y - .5) * 2. * e) * on; f = force * on * sin(clamp(u, 0., 1.) * 3.1416);
}
void fragment() { float b = UV.y * (1. - UV.y) * 4., x = UV.x; ALBEDO = mix(vec3(.45, .6, 1.), vec3(1., .95, .75), x * x); ALPHA = min(1., f * 1.6) * b * x * x * (1. - smoothstep(.94, 1., x)); }

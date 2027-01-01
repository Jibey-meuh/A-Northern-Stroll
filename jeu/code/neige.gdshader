shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, skip_vertex_transform;
// Les flocons restent à leur place dans le monde quand on marche ; seul le bloc de 26 cases qui les contient suit le joueur
uniform vec3 c; uniform float t; uniform float derive; uniform float dense; uniform float lum;
void vertex() {
	float s = COLOR.r * 40.; vec3 p = vec3(VERTEX.x - c.x + derive + sin(t * .8 + s) * .5, VERTEX.y - t * (.9 + COLOR.r * .8), VERTEX.z - c.z + sin(t * .6 + s * 2.) * .5);
	p = vec3(mod(p.x, 26.) - 13., mod(p.y, 12.) - .3, mod(p.z, 26.) - 13.);
	float e = (.022 + COLOR.r * .026) * step(COLOR.g, dense) * smoothstep(13., 10.5, max(abs(p.x), abs(p.z)));
	VERTEX = (MODELVIEW_MATRIX * vec4(p, 1.)).xyz + vec3(UV * e, 0.);
}
void fragment() { ALBEDO = vec3(.96, .98, 1.) * lum; }

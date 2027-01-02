shader_type spatial;
// Aurore boréale (ciel.gd) : deux rideaux ondulants. ciel = 1 : tout autour de l'horizon ; 0 : suspendus au-dessus du paysage, derrière le joueur
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, blend_add;
uniform float ciel; uniform float force; uniform float t; varying float l; varying float k;
void vertex() {
	k = COLOR.r * 2.; l = UV.x * 6.2832;
	if (ciel > .5) {
		float y = .06 + k * .09 + .045 * sin(l * 3. + t * .11 + k * 2.) + .025 * sin(l * 7. - t * .17), e = .2 + .07 * sin(l * 4. + t * .23 + k * 3.);
		VERTEX = vec3(cos(l), y + UV.y * e, sin(l)) * 240.;
	} else {
		float x = UV.x - .5; VERTEX = vec3(x * 22., 1.9 + k * .9 + .35 * sin(l * 1.3 + t * .3) + UV.y * (2.6 + .7 * sin(l * 1.7 - t * .37 + k)), -3.2 - k * 2.2 + 1.1 * sin(l * 1.1 + t * .21 + k * 2.) + .4 * sin(l * 3. - t * .4));
	}
}
void fragment() {
	float y = UV.y, r = .5 + .5 * sin(l * mix(9., 34., ciel) + 2.5 * sin(l * 5. + t * .35 + k)); r = .35 + .5 * r + .15 * sin(l * mix(31., 130., ciel) - t * .6);   // les plis du rideau
	ALBEDO = mix(mix(vec3(.85, .25, .5), vec3(.1, .9, .5), smoothstep(0., .16, y)), vec3(.38, .22, .95), smoothstep(.3, .9, y));
	ALPHA = force * mix(.38, .7, ciel) * r * smoothstep(0., .1, y) * pow(1. - y, 1.5) * (ciel > .5 ? 1. : smoothstep(0., .2, UV.x) * smoothstep(1., .8, UV.x));
}

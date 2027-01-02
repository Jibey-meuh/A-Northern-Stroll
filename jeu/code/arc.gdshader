shader_type spatial;
// Arc-en-ciel (ciel.gd) : UV.y va du violet, dedans, au rouge, dehors ; les pieds et les bords s'effacent
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, blend_mix;
uniform float force;
void fragment() {
	float h = (1. - UV.y) * .78; vec3 c = clamp(abs(mod(h * 6. + vec3(0., 4., 2.), 6.) - 3.) - 1., 0., 1.);
	ALBEDO = mix(c, vec3(1.), .25);
	ALPHA = force * .6 * smoothstep(0., .22, UV.y) * smoothstep(1., .8, UV.y) * smoothstep(0., .16, min(UV.x, 1. - UV.x));
}

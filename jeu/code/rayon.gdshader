shader_type spatial;
// Rayons du matin et du soir (ciel.gd) : rubans couchés dans le sens du soleil, qui restent à leur place dans le monde quand on marche (comme la neige)
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, blend_add, skip_vertex_transform;
uniform vec3 c; uniform vec3 vers; uniform vec3 lueur : source_color; uniform float force; uniform float t; varying float f;
void vertex() {
	vec3 p = vec3(mod(COLOR.g * 22. - c.x, 22.) - 11., 0., mod(COLOR.b * 22. - c.z, 22.) - 11.);
	vec3 o = (VIEW_MATRIX * vec4(p + c, 1.)).xyz, x = mat3(VIEW_MATRIX) * vers, n = normalize(cross(x, o));
	f = force * smoothstep(11., 7.5, max(abs(p.x), abs(p.z))) * (.7 + .3 * sin(t * .5 + COLOR.r * 40.)) * smoothstep(1.5, 5., -o.z);
	VERTEX = o + x * (UV.x * 11. - .6) + n * (UV.y - .5) * (.7 + COLOR.g * 1.5) * (1. - UV.x * .35);
}
void fragment() { float b = UV.y * (1. - UV.y) * 4.; ALBEDO = lueur; ALPHA = f * .28 * b * b * smoothstep(0., .12, UV.x) * smoothstep(1., .35, UV.x); }

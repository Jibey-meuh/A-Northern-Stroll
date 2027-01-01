shader_type spatial;
// Murs et planchers soudés (rendu.gd, _souder). UV = pied de la pièce (x, z), UV2 = (y du pied, 1 pour un mur). Même règle que decor.gdshader : un mur s'abaisse devant le joueur, à son étage seulement
render_mode diffuse_lambert, specular_disabled;
uniform vec3 joueur; uniform vec2 versCam; uniform float dedans; uniform float nuit;
uniform vec4 choc; uniform float penche;   // mur tout juste posé ou frappé : son pied, puis son étirement
void vertex() {
	vec3 p = vec3(UV.x, UV2.x, UV.y), o = (MODEL_MATRIX * vec4(p, 1.)).xyz, v = VERTEX - p; vec2 r = o.xz - joueur.xz;
	if (UV2.y > .5 && dedans > .5 && dot(r, versCam) > .3 && length(r) < 9. && abs(o.y - joueur.y) < 1.) v.y = min(v.y, .28) + max(v.y - .28, 0.) * .012;
	if (UV2.y > .5 && distance(o, choc.xyz) < .05) { v.x += penche * max(v.y, 0.); v.xz *= 1. - choc.w * .5; v.y *= 1. + choc.w; }
	VERTEX = p + v;
}
void fragment() { ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2)); ROUGHNESS = 1.; EMISSION = ALBEDO * (1. - COLOR.a) * nuit * 1.6; }

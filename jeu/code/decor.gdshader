shader_type spatial;
// Tout le décor. Un mur ne s'abaisse que s'il est au même étage que le joueur. Données par objet (INSTANCE_CUSTOM) : x inclinaison (coup reçu), y prise au vent, z étirement (rebond), w type (0 simple, 1 cache la vue à l'horizon, 2 mur, 3 fleurs qui s'ouvrent la nuit)
render_mode diffuse_lambert, specular_disabled;
uniform float temps; uniform float phase; uniform float vent;   // phase = balancement cumulé : le vent peut changer sans à-coup
uniform vec3 joueur; uniform vec2 versCam; uniform float horizon; uniform float dedans; uniform float nuit;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0., 0., 0., 1.)).xyz; vec2 r = o.xz - joueur.xz;
	float a = dot(r, versCam), c = abs(r.x * versCam.y - r.y * versCam.x);
	if (INSTANCE_CUSTOM.w > 1.5 && INSTANCE_CUSTOM.w < 2.5 && dedans > .5 && a > .3 && length(r) < 9. && abs(o.y - joueur.y) < 1.) VERTEX.y = min(VERTEX.y, .28) + max(VERTEX.y - .28, 0.) * .012;   // mur abaissé devant le joueur
	if (INSTANCE_CUSTOM.w > .5 && INSTANCE_CUSTOM.w < 1.5 && horizon > .5 && a > .3 && c < 4.5) VERTEX *= 0.;   // arbre devant la caméra
	if (INSTANCE_CUSTOM.w > 2.5 && COLOR.a < .99) VERTEX = mix(vec3(0., .27, 0.), VERTEX, .5 + .5 * nuit);   // le jour, les pétales sont cachés dans le feuillage
	float y = max(VERTEX.y, 0.), ph = o.x * .7 + o.z * .5, f = vent * INSTANCE_CUSTOM.y * y * .55;
	VERTEX.x += sin(phase + ph) * f + f * vent * 2. + INSTANCE_CUSTOM.x * y; VERTEX.z += cos(temps * 1.3 + ph) * f * .5;
	VERTEX.xz *= 1. - INSTANCE_CUSTOM.z * .5; VERTEX.y *= 1. + INSTANCE_CUSTOM.z;
}
void fragment() { ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2)); ROUGHNESS = 1.; EMISSION = ALBEDO * (1. - COLOR.a) * nuit * 1.6; }   // couleur un peu transparente = vitre ou lanterne, qui brille la nuit

shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled, shadows_disabled;
uniform vec3 haut : source_color; uniform vec3 bas : source_color; uniform vec3 cs : source_color; uniform vec3 astre; uniform float nuit; uniform float temps;
uniform vec3 lueur : source_color; uniform float feu;   // lever et coucher de soleil
varying vec3 d;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
void vertex() { d = normalize(VERTEX); }
void fragment() {
	vec3 v = normalize(d); float y = max(v.y, 0.); vec3 c = mix(bas, haut, pow(smoothstep(0., .55, y), .7)); float a = max(dot(v, astre), 0.);
	if (feu > .01) {   // l'horizon s'embrase du côté du soleil, et des voiles de nuages prennent sa couleur
		float k = .5 + .5 * dot(normalize(v.xz + vec2(.0001)), normalize(astre.xz)); k *= k;
		c = mix(c, lueur, feu * exp(-y * 6.) * (.12 + .78 * k));
		float u = v.y * 42. + sin(v.x * 6. + temps * .012) * 1.5 + sin(v.z * 9. + 1.) * .9, n = smoothstep(.35, 1., sin(u) * .6 + sin(u * .37 + v.x * 7. - v.z * 4.) * .6) * smoothstep(.02, .08, v.y) * smoothstep(.5, .15, v.y);
		c = mix(c, mix(vec3(.75, .3, .45), vec3(1., .72, .36), k), n * feu * (.25 + .45 * k));
	}
	c += cs * (pow(a, 14.) * (.35 - feu * .2) * (1. - nuit) + pow(a, 90.) * .5);
	float disque = smoothstep(.9975 - feu * .0012, .9982 - feu * .0011, a); c = mix(c, mix(mix(vec3(1., .94, .7), vec3(1., .78, .42), feu), vec3(.85, .89, 1.), nuit * (1. - feu)), disque);
	if (nuit > .01) {   // étoiles qui scintillent, de deux grandeurs, et Voie lactée
		float s = smoothstep(.02, .2, y) * nuit * (1. - disque), m = dot(v, vec3(.48, .6, -.64)), l = atan(v.z, v.x);
		float q = exp(-m * m * 26.) * (.75 + .25 * sin(l * 9. + sin(v.y * 17.) * 2.)); c += vec3(.2, .2, .34) * q * s * .55;
		vec2 g = vec2(l * 38., v.y * 60.); float e = h(floor(g)); c += step(.955 - q * .05, e) * smoothstep(.16, .02, length(fract(g) - .5)) * s * (.7 + .3 * sin(temps * 2.5 + e * 900.));
		g = vec2(l * 13., v.y * 21. + .3); e = h(floor(g) + 7.); c += mix(vec3(.7, .82, 1.), vec3(1., .86, .66), fract(e * 57.)) * step(.9, e) * smoothstep(.1, .02, length(fract(g) - .5)) * s * (.75 + .35 * sin(temps * 1.7 + e * 700.));
	}
	ALBEDO = c;
}

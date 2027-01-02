shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float temps; uniform float lum; uniform float marais; uniform vec3 ciel : source_color; varying vec3 p;
uniform vec3 lueur : source_color; uniform float feu; uniform float etoiles; uniform float aurore;   // le ciel se reflète, même vu de loin
float h(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5); }
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	float a = sin(p.x * 1.7 + temps * .9 + sin(p.z * 1.3 + temps * .6) * 1.4) + sin(p.z * 2.1 - temps * .7 + sin(p.x * .9) * 1.6);
	float f = pow(1. - max(dot(NORMAL, VIEW), 0.), 2.);
	vec3 c = mix(mix(vec3(.056, .451, .584), vec3(.07, .25, .2), marais) * lum, ciel, .03 + f * .55) + smoothstep(1.55, 1.8, a) * .1 * lum;
	if (feu > .01) c = mix(c, lueur, feu * (.2 + .12 * a * .5 + .5 * smoothstep(.5, 1., sin(p.x * 5. + a * 1.5 + temps * .8) * sin(p.z * 8. - a * 2. + temps * 1.1)) * smoothstep(-1., 1.5, a)));
	if (aurore > .01) { float l = p.x * .22 + p.z * .3 + a * .25; c += mix(vec3(.04, .5, .3), vec3(.25, .14, .6), .5 + .5 * sin(l * 1.7 - temps * .15)) * aurore * .5 * smoothstep(.1, 1., sin(l + temps * .22)); }
	if (etoiles > .01) { vec2 g = p.xz * 1.3 + a * .05; float e = h(floor(g)); c += step(.9, e) * smoothstep(.1, .03, length(fract(g) - .5)) * etoiles * (.45 + .35 * sin(temps * 2. + e * 900.)); }
	ALBEDO = c; ALPHA = .9;
}

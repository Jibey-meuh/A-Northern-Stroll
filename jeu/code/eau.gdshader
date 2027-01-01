shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float temps; uniform float lum; uniform float marais; uniform vec3 ciel : source_color; varying vec3 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	float a = sin(p.x * 1.7 + temps * .9 + sin(p.z * 1.3 + temps * .6) * 1.4) + sin(p.z * 2.1 - temps * .7 + sin(p.x * .9) * 1.6);
	float f = pow(1. - max(dot(NORMAL, VIEW), 0.), 2.);
	ALBEDO = mix(mix(vec3(.056, .451, .584), vec3(.07, .25, .2), marais) * lum, ciel, .03 + f * .55) + smoothstep(1.55, 1.8, a) * .1 * lum; ALPHA = .9;
}

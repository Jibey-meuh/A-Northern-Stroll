shader_type spatial;
render_mode unshaded, depth_draw_never, fog_disabled, shadows_disabled, blend_mix;
uniform float t; uniform float vent; uniform float o;
void vertex() { float y = mod(VERTEX.y - t * 17., 14.); VERTEX.x += y * vent + COLOR.r * .55 * vent; VERTEX.y = y + COLOR.r * .55; }
void fragment() { ALBEDO = vec3(.65, .82, 1.); ALPHA = o; }

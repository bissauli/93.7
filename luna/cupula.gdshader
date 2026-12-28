shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never;
#include "res://luna/cielo.gdshaderinc"
varying vec3 dir;
void vertex() { dir = VERTEX; }
void fragment() { ALBEDO = cielo(normalize(dir), 1.0, AHORA); }

shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// La tapa del album con sus calcos (tapa_album.py). El borde se gasta contra la tela.
#include "res://luna/planeta.gdshaderinc"
uniform sampler2D dibujo : repeat_disable, filter_linear_mipmap_anisotropic;
varying float luz;
void vertex() {
	luz = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(curvar((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD), 1.0));
}
void fragment() { ALBEDO = texture(dibujo, vec2(mix(0.07, 1.0, UV.x), UV.y)).rgb * mix(vec3(0.62, 0.58, 0.74), vec3(1.0), smoothstep(-0.1, 0.8, luz)); }

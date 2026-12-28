shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_never;
// La sombra del album sobre la mesa.
#include "res://luna/planeta.gdshaderinc"
uniform vec4 caja = vec4(0.0, 0.0, 1.0, 0.6); // centro y medio tamano
uniform float alto = 0.0;
varying vec2 p;
void vertex() {
	p = VERTEX.xz;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(curvar((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD), 1.0));
}
void fragment() {
	vec2 d = abs(p - caja.xy - vec2(0.03, 0.04) * (1.0 + alto * 3.0)) - caja.zw + 0.05;
	float l = length(max(d, 0.0)) - 0.05;
	ALBEDO = vec3(0.05, 0.03, 0.11);
	ALPHA = 0.55 * smoothstep(0.13 + alto * 0.4, -0.02, l) / (1.0 + alto * 2.0);
}
